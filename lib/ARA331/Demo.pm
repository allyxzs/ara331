# Demo.pm — demonstração determinística do ARA 331.
#
# ARA 331 — Teoria da Informação, por allyxzs.
# A saída é determinística: o bloco de demo do README é byte a byte
# igual à saída de `bin/ara331 demo`.
package ARA331::Demo;

use strict;
use warnings;

use Exporter qw(import);
use ARA331::Entropia qw(
    entropia entropia_binaria entropia_texto
    entropia_conjunta entropia_condicional informacao_mutua
    kl entropia_cruzada
);
use ARA331::Huffman qw(
    frequencias construir_arvore codigos comprimento_medio eficiencia
    kraft shannon_fano
);
use ARA331::Codigos qw(
    hamming_codificar hamming_corrigir hamming_decodificar taxa_hamming
);
use ARA331::Canal qw(capacidade_bsc entropia_markov);

our @EXPORT_OK = qw(demo demo_texto);

sub f6 { return sprintf( "%.6f", $_[0] ); }

# Devolve o texto completo da demonstração.
sub demo_texto {
    my $out = '';

    $out .= "ARA 331 — Teoria da Informação\n";
    $out .= "Medir a surpresa, domar o ruído.\n";
    $out .= "\n";

    $out .= "Entropia de Shannon (bits)\n";
    $out .= "  moeda justa: H = " . f6( entropia_binaria(0.5) ) . "\n";
    $out .= "  dado justo: H = " . f6( entropia( [ ( 1 / 6 ) x 6 ] ) ) . "\n";
    $out .= "  moeda viciada p = 0.25: H = " . f6( entropia_binaria(0.25) ) . "\n";
    my $indep = [ [ 0.25, 0.25 ], [ 0.25, 0.25 ] ];
    $out .= "  H(X, Y) de duas moedas independentes: " . f6( entropia_conjunta($indep) ) . "\n";
    $out .= "  H(Y|X) de duas moedas independentes: " . f6( entropia_condicional($indep) ) . "\n";
    $out .= "  I(X; Y) de duas moedas independentes: " . f6( informacao_mutua($indep) ) . "\n";
    my $igual = [ [ 0.5, 0 ], [ 0, 0.5 ] ];
    $out .= "  I(X; Y) com Y = X: " . f6( informacao_mutua($igual) ) . "\n";
    $out .= "  D_KL((0.5, 0.5) || (0.25, 0.75)): "
        . f6( kl( [ 0.5, 0.5 ], [ 0.25, 0.75 ] ) ) . "\n";
    $out .= "  H_cruzada((0.5, 0.5), (0.25, 0.75)): "
        . f6( entropia_cruzada( [ 0.5, 0.5 ], [ 0.25, 0.75 ] ) ) . "\n";
    $out .= "\n";

    my $texto = 'ABRACADABRA';
    my $freq  = frequencias($texto);
    my $arv   = construir_arvore($freq);
    my $cod   = codigos($arv);
    my $h     = entropia_texto($texto);
    my $l     = comprimento_medio( $cod, $freq );
    $out .= "Huffman — \"$texto\"\n";
    for my $s ( sort keys %$cod ) {
        $out .= "  $s: $cod->{$s}\n";
    }
    $out .= "  comprimento médio: " . f6($l) . " bits/símbolo\n";
    $out .= "  entropia: " . f6($h) . " bits/símbolo\n";
    $out .= sprintf( "  eficiência: %.2f%%\n", 100 * eficiencia( $h, $l ) );
    $out .= "  Kraft: " . f6( kraft($cod) ) . "\n";
    $out .= "\n";

    my $fc = { a => 35, b => 17, c => 17, d => 16, e => 15 };
    my $ch = comprimento_medio( codigos( construir_arvore($fc) ), $fc );
    my $cs = comprimento_medio( shannon_fano($fc), $fc );
    $out .= "Huffman x Shannon-Fano (frequências 35, 17, 17, 16, 15)\n";
    $out .= "  Huffman: " . f6($ch) . " bits/símbolo\n";
    $out .= "  Shannon-Fano: " . f6($cs) . " bits/símbolo\n";
    $out .= "\n";

    my $palavra = hamming_codificar('1011');
    my ( $corr, $pos ) = hamming_corrigir('0110111');
    my ( $dados, undef ) = hamming_decodificar($palavra);
    $out .= "Hamming(7,4)\n";
    $out .= "  1011 -> $palavra\n";
    $out .= "  0110111 (erro no bit $pos) -> $corr (corrigido)\n";
    $out .= "  $palavra decodifica para $dados\n";
    $out .= sprintf( "  taxa: 4/7 = %.6f\n", taxa_hamming() );
    $out .= "  distância mínima: 3\n";
    $out .= "\n";

    $out .= "Canal binário simétrico\n";
    $out .= "  p = 0.10: C = " . f6( capacidade_bsc(0.1) ) . " bits\n";
    $out .= "  p = 0.20: C = " . f6( capacidade_bsc(0.2) ) . " bits\n";
    $out .= "  p = 0.50: C = " . f6( capacidade_bsc(0.5) ) . " bits\n";
    my ( $hm, undef, undef ) = entropia_markov( 0.9, 0.8 );
    $out .= "  fonte de Markov (0.9/0.2): H = " . f6($hm) . " bits/símbolo\n";

    return $out;
}

# Imprime a demonstração na saída padrão.
sub demo {
    print demo_texto();
    return 1;
}

1;
