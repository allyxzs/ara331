# Huffman.pm — códigos de Huffman e de Shannon-Fano, com árvore em SVG.
#
# ARA 331 — Teoria da Informação, por allyxzs.
# A construção é determinística: a fila de prioridade desempata por
# (frequência, ordem de inserção), então o mesmo texto sempre gera os
# mesmos códigos.
package ARA331::Huffman;

use strict;
use warnings;

use Exporter qw(import);
use List::Util qw(sum);

our @EXPORT_OK = qw(
    frequencias construir_arvore codigos comprimento_medio eficiencia
    kraft codificar decodificar shannon_fano svg_arvore
);

# Frequências dos caracteres de um texto: { caractere => contagem }.
sub frequencias {
    my ($texto) = @_;
    my %f;
    $f{$_}++ for split //, $texto;
    return \%f;
}

# Constrói a árvore de Huffman de um hash de frequências.
# Nós: { freq, simbolo?, esq?, dir?, seq }. O primeiro nó retirado da
# fila vira o filho da esquerda (bit 0) e o segundo, o da direita (bit 1).
sub construir_arvore {
    my ($freq) = @_;
    my $seq = 0;
    my @nos;
    for my $s ( sort keys %$freq ) {
        push @nos, { freq => $freq->{$s}, simbolo => $s, seq => $seq++ };
    }
    return $nos[0] if @nos == 1;
    while ( @nos > 1 ) {
        @nos = sort {
                 $a->{freq} <=> $b->{freq}
              || $a->{seq}  <=> $b->{seq}
        } @nos;
        my ( $x, $y ) = splice @nos, 0, 2;
        push @nos,
            {
            freq => $x->{freq} + $y->{freq},
            esq  => $x,
            dir  => $y,
            seq  => $seq++,
            };
    }
    return $nos[0];
}

# Códigos prefixos { caractere => "010..." } a partir da árvore.
# Um texto com um único símbolo distinto recebe o código "0".
sub codigos {
    my ($raiz) = @_;
    my %c;
    my $percorre;
    $percorre = sub {
        my ( $no, $prefixo ) = @_;
        if ( exists $no->{simbolo} ) {
            $c{ $no->{simbolo} } = $prefixo eq '' ? '0' : $prefixo;
            return;
        }
        $percorre->( $no->{esq}, $prefixo . '0' );
        $percorre->( $no->{dir}, $prefixo . '1' );
    };
    $percorre->( $raiz, '' );
    return \%c;
}

# Comprimento médio do código, em bits por símbolo.
sub comprimento_medio {
    my ( $codigos, $freq ) = @_;
    my $total = sum( values %$freq );
    return 0 if $total == 0;
    my $s = 0;
    $s += $freq->{$_} * length( $codigos->{$_} ) for keys %$freq;
    return $s / $total;
}

# Eficiência do código: entropia / comprimento médio (1 = ótimo).
sub eficiencia {
    my ( $h, $l ) = @_;
    return 0 if $l <= 0;
    return $h / $l;
}

# Soma de Kraft: sum(2^-comprimento). Um código prefixo tem Kraft <= 1;
# um código prefixo completo tem Kraft = 1.
sub kraft {
    my ($codigos) = @_;
    my $s = 0;
    $s += 2**( -length($_) ) for values %$codigos;
    return $s;
}

# Codifica um texto com os códigos dados.
sub codificar {
    my ( $texto, $codigos ) = @_;
    return join '', map { $codigos->{$_} } split //, $texto;
}

# Decodifica uma sequência de bits com a árvore de Huffman.
sub decodificar {
    my ( $bits, $raiz ) = @_;
    return $raiz->{simbolo} x length($bits) if exists $raiz->{simbolo};
    my $out = '';
    my $no  = $raiz;
    for my $b ( split //, $bits ) {
        $no = $b eq '0' ? $no->{esq} : $no->{dir};
        die "bits inválidos para esta árvore\n" unless $no;
        if ( exists $no->{simbolo} ) {
            $out .= $no->{simbolo};
            $no = $raiz;
        }
    }
    die "bits truncados: sequência incompleta\n" unless $no == $raiz;
    return $out;
}

# Códigos de Shannon-Fano: ordena por frequência decrescente e divide
# cada grupo em dois de soma o mais próxima possível, recursivamente.
# Em caso de empate no melhor corte, fica o primeiro (menos símbolos
# à esquerda).
sub shannon_fano {
    my ($freq) = @_;
    my @simbolos = sort {
             $freq->{$b} <=> $freq->{$a}
          || $a cmp $b
    } keys %$freq;
    my %codigos;
    my $divide;
    $divide = sub {
        my ( $lista, $prefixo ) = @_;
        if ( @$lista == 1 ) {
            $codigos{ $lista->[0] } = $prefixo eq '' ? '0' : $prefixo;
            return;
        }
        my $total = 0;
        $total += $freq->{$_} for @$lista;
        my $melhor_i = 1;
        my $melhor_d;
        my $acum = 0;
        for my $i ( 1 .. $#$lista ) {
            $acum += $freq->{ $lista->[ $i - 1 ] };
            my $d = abs( $acum - ( $total - $acum ) );
            if ( !defined $melhor_d || $d < $melhor_d ) {
                $melhor_d = $d;
                $melhor_i = $i;
            }
        }
        $divide->( [ @$lista[ 0 .. $melhor_i - 1 ] ],     $prefixo . '0' );
        $divide->( [ @$lista[ $melhor_i .. $#$lista ] ], $prefixo . '1' );
    };
    $divide->( \@simbolos, '' );
    return \%codigos;
}

# Desenha a árvore de Huffman de um texto como SVG.
sub svg_arvore {
    my ($texto) = @_;
    my $freq    = frequencias($texto);
    my $raiz    = construir_arvore($freq);
    my $codigos = codigos($raiz);

    my $dx      = 95;
    my $dy      = 72;
    my $margem  = 55;
    my $x       = 0;
    my $prof    = 0;
    my $posiciona;
    $posiciona = sub {
        my ( $no, $nivel ) = @_;
        $prof = $nivel if $nivel > $prof;
        if ( exists $no->{simbolo} ) {
            $no->{x} = $x;
            $no->{y} = $nivel;
            $x += $dx;
            return;
        }
        $posiciona->( $no->{esq}, $nivel + 1 );
        $posiciona->( $no->{dir}, $nivel + 1 );
        $no->{x} = ( $no->{esq}{x} + $no->{dir}{x} ) / 2;
        $no->{y} = $nivel;
    };
    $posiciona->( $raiz, 0 );

    my $nfolhas = scalar keys %$freq;
    my $largura = $margem * 2 + ( $nfolhas - 1 ) * $dx;
    my $altura  = $margem + $prof * $dy + 55;

    my $esc = sub {
        my ($s) = @_;
        $s =~ s/&/&amp;/g;
        $s =~ s/</&lt;/g;
        $s =~ s/>/&gt;/g;
        return $s;
    };

    my @partes;
    my $texto_esc = $esc->($texto);
    push @partes,
        qq{<svg xmlns="http://www.w3.org/2000/svg" width="$largura" height="$altura" viewBox="0 0 $largura $altura">};
    push @partes, qq{<rect x="0" y="0" width="$largura" height="$altura" fill="#ffffff"/>};
    push @partes,
        qq{<text x="@{[$largura / 2]}" y="24" text-anchor="middle" font-family="sans-serif" font-size="16" font-weight="bold" fill="#1a5276">Árvore de Huffman — "$texto_esc"</text>};

    my $desenha;
    $desenha = sub {
        my ($no) = @_;
        my $cx = $margem + $no->{x};
        my $cy = 40 + $no->{y} * $dy;
        return if exists $no->{simbolo};
        for my $filho ( [ $no->{esq}, '0' ], [ $no->{dir}, '1' ] ) {
            my ( $f, $bit ) = @$filho;
            my $fx = $margem + $f->{x};
            my $fy = 40 + $f->{y} * $dy;
            push @partes,
                qq{<line x1="$cx" y1="$cy" x2="$fx" y2="$fy" stroke="#1a5276" stroke-width="2"/>};
            my $mx = ( $cx + $fx ) / 2 + 8;
            my $my = ( $cy + $fy ) / 2 - 4;
            push @partes,
                qq{<text x="$mx" y="$my" font-family="sans-serif" font-size="13" font-weight="bold" fill="#c0392b">$bit</text>};
            $desenha->($f);
        }
    };
    $desenha->($raiz);

    my $rotula;
    $rotula = sub {
        my ($no) = @_;
        my $cx = $margem + $no->{x};
        my $cy = 40 + $no->{y} * $dy;
        if ( exists $no->{simbolo} ) {
            my $s    = $esc->( $no->{simbolo} );
            my $code = $codigos->{ $no->{simbolo} };
            push @partes,
                qq{<rect x="@{[$cx - 30]}" y="@{[$cy - 16]}" width="60" height="34" rx="6" fill="#d5f5e3" stroke="#1a5276" stroke-width="1.5"/>};
            push @partes,
                qq{<text x="$cx" y="@{[$cy + 3]}" text-anchor="middle" font-family="sans-serif" font-size="14" font-weight="bold" fill="#1a5276">$s · $code</text>};
            push @partes,
                qq{<text x="$cx" y="@{[$cy + 34]}" text-anchor="middle" font-family="sans-serif" font-size="11" fill="#555555">freq $no->{freq}</text>};
            return;
        }
        push @partes,
            qq{<circle cx="$cx" cy="$cy" r="15" fill="#1a5276"/>};
        push @partes,
            qq{<text x="$cx" y="@{[$cy + 4]}" text-anchor="middle" font-family="sans-serif" font-size="12" font-weight="bold" fill="#ffffff">$no->{freq}</text>};
        $rotula->( $no->{esq} );
        $rotula->( $no->{dir} );
    };
    $rotula->($raiz);

    push @partes, '</svg>';
    return join( "\n", @partes ) . "\n";
}

1;
