# Codigos.pm — Hamming(7,4), bit de paridade e distância de Hamming.
#
# ARA 331 — Teoria da Informação, por allyxzs.
# Hamming(7,4): bits de paridade nas posições 1, 2 e 4 (1-indexado);
# bits de dados nas posições 3, 5, 6 e 7. Distância mínima 3: detecta
# até 2 erros e corrige 1.
package ARA331::Codigos;

use strict;
use warnings;

use Exporter qw(import);

our @EXPORT_OK = qw(
    hamming_codificar hamming_sindrome hamming_corrigir
    hamming_decodificar paridade distancia_hamming taxa_hamming
);

# Codifica 4 bits de dados ("1011") numa palavra de 7 bits.
sub hamming_codificar {
    my ($bits) = @_;
    die "esperava 4 bits (0/1)\n" unless defined $bits && $bits =~ /^[01]{4}$/;
    my @d  = map { $_ + 0 } split //, $bits;
    my $p1 = $d[0] ^ $d[1] ^ $d[3];
    my $p2 = $d[0] ^ $d[2] ^ $d[3];
    my $p3 = $d[1] ^ $d[2] ^ $d[3];
    return join '', ( $p1, $p2, $d[0], $p3, $d[1], $d[2], $d[3] );
}

# Síndrome de uma palavra de 7 bits: 0 = sem erro; 1..7 = posição
# (1-indexada) do bit errado.
sub hamming_sindrome {
    my ($bits) = @_;
    die "esperava 7 bits (0/1)\n" unless defined $bits && $bits =~ /^[01]{7}$/;
    my @b  = map { $_ + 0 } split //, $bits;
    my $s1 = $b[0] ^ $b[2] ^ $b[4] ^ $b[6];
    my $s2 = $b[1] ^ $b[2] ^ $b[5] ^ $b[6];
    my $s3 = $b[3] ^ $b[4] ^ $b[5] ^ $b[6];
    return $s3 * 4 + $s2 * 2 + $s1;
}

# Corrige até 1 bit errado. Devolve (palavra_corrigida, posicao_erro),
# com posicao_erro = 0 quando não havia erro.
sub hamming_corrigir {
    my ($bits) = @_;
    my $pos = hamming_sindrome($bits);
    return ( $bits, 0 ) if $pos == 0;
    my @b = split //, $bits;
    $b[ $pos - 1 ] = $b[ $pos - 1 ] eq '0' ? '1' : '0';
    return ( join( '', @b ), $pos );
}

# Decodifica uma palavra de 7 bits (corrige 1 erro, se houver).
# Devolve (dados_de_4_bits, posicao_erro).
sub hamming_decodificar {
    my ($bits) = @_;
    my ( $corr, $pos ) = hamming_corrigir($bits);
    my @b = split //, $corr;
    return ( join( '', @b[ 2, 4, 5, 6 ] ), $pos );
}

# Bit de paridade de uma sequência de bits: 'par' (padrão) ou 'impar'.
sub paridade {
    my ( $bits, $tipo ) = @_;
    $tipo //= 'par';
    die "bits inválidos\n" unless defined $bits && $bits =~ /^[01]+$/;
    my $n = 0;
    $n += $_ for split //, $bits;
    my $impar = $n % 2;
    return $tipo eq 'par' ? ( $impar ? '1' : '0' ) : ( $impar ? '0' : '1' );
}

# Distância de Hamming: número de posições em que duas strings diferem.
sub distancia_hamming {
    my ( $a, $b ) = @_;
    die "strings de tamanhos diferentes\n" unless length($a) == length($b);
    my $d = 0;
    for my $i ( 0 .. length($a) - 1 ) {
        $d++ if substr( $a, $i, 1 ) ne substr( $b, $i, 1 );
    }
    return $d;
}

# Taxa do código Hamming(7,4): 4 bits de dados em 7 bits transmitidos.
sub taxa_hamming { return 4 / 7; }

1;
