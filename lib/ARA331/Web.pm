# Web.pm — servidor HTTP do ARA 331 (IO::Socket::INET do core) e API JSON.
#
# ARA 331 — Teoria da Informação, por allyxzs.
# Rotas: / /api/entropia /api/huffman /api/hamming /api/canal /api/arvore.svg
# Contrato: 400 sem parâmetro ou com parâmetro inválido, 404 rota
# desconhecida, 405 não-GET. Respostas JSON via JSON::PP.
package ARA331::Web;

use strict;
use warnings;

use Exporter qw(import);
use IO::Socket::INET;
use JSON::PP;
use Encode qw(encode_utf8);
use ARA331::Entropia qw(entropia entropia_texto);
use ARA331::Huffman qw(
    frequencias construir_arvore codigos comprimento_medio eficiencia
    kraft codificar svg_arvore
);
use ARA331::Codigos qw(
    hamming_codificar hamming_corrigir hamming_decodificar taxa_hamming
);
use ARA331::Canal qw(capacidade_bsc entropia_markov);

our @EXPORT_OK = qw(responder servidor pagina_inicial);

my $JSON = JSON::PP->new->utf8->canonical;

# Decodifica um valor de query string (%XX e +).
sub _decodifica_url {
    my ($s) = @_;
    $s =~ s/\+/ /g;
    $s =~ s/%([0-9A-Fa-f]{2})/chr( hex($1) )/ge;
    return $s;
}

# Extrai os parâmetros da query string para um hash.
sub _parametros {
    my ($query) = @_;
    my %p;
    return %p if !defined $query || $query eq '';
    for my $par ( split /&/, $query ) {
        my ( $k, $v ) = split /=/, $par, 2;
        $p{ _decodifica_url($k) } = defined $v ? _decodifica_url($v) : '';
    }
    return %p;
}

sub _json_ok {
    my ($dados) = @_;
    return ( 200, 'application/json; charset=utf-8', $JSON->encode($dados) );
}

sub _json_erro {
    my ( $status, $mensagem ) = @_;
    return ( $status, 'application/json; charset=utf-8',
        $JSON->encode( { erro => $mensagem } ) );
}

# Página inicial (HTML em pt-BR).
sub pagina_inicial {
    return <<'HTML';
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>ARA 331 — Teoria da Informação</title>
</head>
<body>
<h1>ARA 331 — Teoria da Informação</h1>
<p><em>Medir a surpresa, domar o ruído.</em></p>
<p>Agente de teoria da informação em Perl, por allyxzs. Entropia de
Shannon, códigos de Huffman e Shannon-Fano, Hamming(7,4) e capacidade
do canal binário simétrico.</p>
<h2>API</h2>
<ul>
<li><code>/api/entropia?texto=ABRACADABRA</code> — entropia do texto</li>
<li><code>/api/huffman?texto=ABRACADABRA</code> — códigos de Huffman</li>
<li><code>/api/hamming?bits=1011</code> — codifica Hamming(7,4); com 7 bits, corrige</li>
<li><code>/api/canal?p=0.1</code> — capacidade do canal binário simétrico</li>
<li><code>/api/arvore.svg</code> — árvore de Huffman de ABRACADABRA</li>
</ul>
<p>Exemplos: moeda justa H = 1 bit; dado justo H = 2.584963 bits;
BSC com p = 0.1 tem capacidade 0.531004 bits.</p>
</body>
</html>
HTML
}

# Despacha uma requisição. Devolve (status, content-type, corpo em bytes).
sub responder {
    my ( $metodo, $caminho, $query ) = @_;
    return _json_erro( 405, 'método não permitido, use GET' )
        if $metodo ne 'GET';

    if ( $caminho eq '/' ) {
        return ( 200, 'text/html; charset=utf-8',
            encode_utf8( pagina_inicial() ) );
    }

    if ( $caminho eq '/api/entropia' ) {
        my %p = _parametros($query);
        return _json_erro( 400, 'parâmetro texto é obrigatório' )
            if !defined $p{texto} || $p{texto} eq '';
        my $freq = frequencias( $p{texto} );
        return _json_ok(
            {
                texto     => $p{texto},
                entropia  => entropia_texto( $p{texto} ),
                alfabeto  => scalar( keys %$freq ),
                tamanho   => length( $p{texto} ),
                frequencias => $freq,
            }
        );
    }

    if ( $caminho eq '/api/huffman' ) {
        my %p = _parametros($query);
        return _json_erro( 400, 'parâmetro texto é obrigatório' )
            if !defined $p{texto} || $p{texto} eq '';
        my $freq = frequencias( $p{texto} );
        my $arv  = construir_arvore($freq);
        my $cod  = codigos($arv);
        my $h    = entropia_texto( $p{texto} );
        my $l    = comprimento_medio( $cod, $freq );
        return _json_ok(
            {
                texto             => $p{texto},
                codigos           => $cod,
                comprimento_medio => $l,
                entropia          => $h,
                eficiencia        => eficiencia( $h, $l ),
                kraft             => kraft($cod),
                codificado        => codificar( $p{texto}, $cod ),
            }
        );
    }

    if ( $caminho eq '/api/hamming' ) {
        my %p = _parametros($query);
        return _json_erro( 400, 'parâmetro bits é obrigatório' )
            if !defined $p{bits} || $p{bits} eq '';
        if ( $p{bits} =~ /^[01]{4}$/ ) {
            return _json_ok(
                {
                    dados   => $p{bits},
                    palavra => hamming_codificar( $p{bits} ),
                    taxa    => taxa_hamming(),
                }
            );
        }
        if ( $p{bits} =~ /^[01]{7}$/ ) {
            my ( $corr, $pos ) = hamming_corrigir( $p{bits} );
            my ( $dados, undef ) = hamming_decodificar( $p{bits} );
            return _json_ok(
                {
                    recebido      => $p{bits},
                    corrigido     => $corr,
                    posicao_erro  => $pos,
                    dados         => $dados,
                }
            );
        }
        return _json_erro( 400,
            'bits deve ter 4 bits (codificar) ou 7 bits (corrigir)' );
    }

    if ( $caminho eq '/api/canal' ) {
        my %p = _parametros($query);
        return _json_erro( 400, 'parâmetro p é obrigatório' )
            if !defined $p{p} || $p{p} eq '';
        return _json_erro( 400, 'p deve ser um número entre 0 e 1' )
            if $p{p} !~ /^(0(\.\d+)?|1(\.0+)?)$/;
        my $c = capacidade_bsc( $p{p} + 0 );
        my ( $hm, $pi0, $pi1 ) = entropia_markov( 0.9, 0.8 );
        return _json_ok(
            {
                p              => $p{p} + 0,
                capacidade     => $c,
                markov_entropia => $hm,
                markov_pi      => [ $pi0, $pi1 ],
            }
        );
    }

    if ( $caminho eq '/api/arvore.svg' ) {
        return ( 200, 'image/svg+xml; charset=utf-8',
            encode_utf8( svg_arvore('ABRACADABRA') ) );
    }

    return _json_erro( 404, 'rota desconhecida' );
}

my %STATUS_TEXTO = (
    200 => 'OK',
    400 => 'Bad Request',
    404 => 'Not Found',
    405 => 'Method Not Allowed',
);

# Sobe o servidor HTTP em 127.0.0.1:$porta. Roda até receber SIGTERM.
sub servidor {
    my ($porta) = @_;
    my $srv = IO::Socket::INET->new(
        LocalAddr => '127.0.0.1',
        LocalPort => $porta,
        Proto     => 'tcp',
        Listen    => 5,
        ReuseAddr => 1,
    ) or die "não consegui abrir a porta $porta: $!\n";
    $| = 1;
    print "ARA 331 servindo em http://127.0.0.1:$porta\n";
    while ( my $cli = $srv->accept() ) {
        my $linha = <$cli>;
        next unless defined $linha;
        my ( $metodo, $alvo ) = split / /, $linha;
        my $cabecalho = '';
        while ( defined( my $l = <$cli> ) ) {
            last if $l =~ /^\r?\n$/;
            $cabecalho .= $l;
        }
        my ( $caminho, $query ) = split /\?/, ( $alvo // '/' ), 2;
        my ( $status, $tipo, $corpo ) =
            eval { responder( $metodo // 'GET', $caminho, $query ) };
        if ($@) {
            ( $status, $tipo, $corpo ) = (
                400, 'application/json; charset=utf-8',
                $JSON->encode( { erro => 'requisição inválida' } ),
            );
        }
        my $texto = $STATUS_TEXTO{$status} // 'OK';
        print $cli "HTTP/1.1 $status $texto\r\n";
        print $cli "Content-Type: $tipo\r\n";
        print $cli "Content-Length: " . length($corpo) . "\r\n";
        print $cli "Connection: close\r\n";
        print $cli "\r\n";
        print $cli $corpo;
        close $cli;
    }
    return 1;
}

1;
