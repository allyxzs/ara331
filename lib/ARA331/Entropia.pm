# Linguagem principal: Perl.
# Entropia.pm — entropia de Shannon e medidas de informação (em bits).
#
# ARA 331 — Teoria da Informação, por allyxzs.
# Zero dependências externas: só o core do Perl.
package ARA331::Entropia;

use strict;
use warnings;

use Exporter qw(import);

our @EXPORT_OK = qw(
    log2 entropia entropia_binaria entropia_texto
    entropia_conjunta entropia_condicional informacao_mutua
    kl entropia_cruzada
);

# Logaritmo na base 2.
sub log2 {
    my ($x) = @_;
    return log($x) / log(2);
}

# Entropia de Shannon H(P) = -sum(p * log2(p)), em bits.
# Recebe uma referência para a lista de probabilidades. Probabilidades
# nulas são ignoradas (0 * log 0 = 0 por convenção).
sub entropia {
    my ($p) = @_;
    my $h = 0;
    for my $pi (@$p) {
        next if $pi <= 0;
        $h -= $pi * log2($pi);
    }
    return $h;
}

# Entropia de uma variável binária com P(1) = $p.
sub entropia_binaria {
    my ($p) = @_;
    return entropia( [ $p, 1 - $p ] );
}

# Entropia de Shannon de um texto, a partir das frequências dos caracteres.
sub entropia_texto {
    my ($texto) = @_;
    return 0 if !defined $texto || length($texto) == 0;
    my %freq;
    $freq{$_}++ for split //, $texto;
    my $n = length $texto;
    return entropia( [ map { $_ / $n } values %freq ] );
}

# Entropia conjunta H(X, Y) de uma matriz de probabilidades p(x, y).
# Linhas = valores de X, colunas = valores de Y.
sub entropia_conjunta {
    my ($m) = @_;
    my $h = 0;
    for my $linha (@$m) {
        for my $p (@$linha) {
            next if $p <= 0;
            $h -= $p * log2($p);
        }
    }
    return $h;
}

# Entropia condicional H(Y|X) = -sum(p(x,y) * log2(p(y|x))).
sub entropia_condicional {
    my ($m) = @_;
    my $h = 0;
    for my $linha (@$m) {
        my $px = 0;
        $px += $_ for @$linha;
        next if $px <= 0;
        for my $p (@$linha) {
            next if $p <= 0;
            $h -= $p * log2( $p / $px );
        }
    }
    return $h;
}

# Informação mútua I(X;Y) = H(X) + H(Y) - H(X,Y).
sub informacao_mutua {
    my ($m) = @_;
    my @px;
    for my $i ( 0 .. $#$m ) {
        $px[$i] = 0;
        $px[$i] += $_ for @{ $m->[$i] };
    }
    my $ncol = scalar @{ $m->[0] };
    my @py;
    for my $j ( 0 .. $ncol - 1 ) {
        $py[$j] = 0;
        $py[$j] += $m->[$_][$j] for 0 .. $#$m;
    }
    return entropia( \@px ) + entropia( \@py ) - entropia_conjunta($m);
}

# Divergência de Kullback-Leibler D_KL(P||Q), em bits.
sub kl {
    my ( $p, $q ) = @_;
    my $d = 0;
    for my $i ( 0 .. $#$p ) {
        next if $p->[$i] <= 0;
        die "q[$i] = 0 com p[$i] > 0: divergência infinita\n"
            if $q->[$i] <= 0;
        $d += $p->[$i] * log2( $p->[$i] / $q->[$i] );
    }
    return $d;
}

# Entropia cruzada H(P, Q) = -sum(p * log2(q)) = H(P) + D_KL(P||Q).
sub entropia_cruzada {
    my ( $p, $q ) = @_;
    my $h = 0;
    for my $i ( 0 .. $#$p ) {
        next if $p->[$i] <= 0;
        die "q[$i] = 0 com p[$i] > 0\n" if $q->[$i] <= 0;
        $h -= $p->[$i] * log2( $q->[$i] );
    }
    return $h;
}

1;
