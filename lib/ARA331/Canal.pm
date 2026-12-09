# Canal.pm — capacidade do canal binário simétrico e fontes de Markov.
#
# ARA 331 — Teoria da Informação, por allyxzs.
# Capacidade do BSC com probabilidade de erro p: C = 1 - H(p), em bits
# por uso do canal (teorema de Shannon).
package ARA331::Canal;

use strict;
use warnings;

use Exporter qw(import);
use ARA331::Entropia qw(entropia_binaria);

our @EXPORT_OK = qw(capacidade_bsc entropia_markov);

# Capacidade do canal binário simétrico com erro p, em bits/uso.
sub capacidade_bsc {
    my ($p) = @_;
    die "p deve estar entre 0 e 1\n" if !defined $p || $p < 0 || $p > 1;
    return 1 - entropia_binaria($p);
}

# Entropia por símbolo de uma fonte de Markov de 2 estados, com matriz
# de transição P = [[a, 1-a], [1-b, b]].
# Devolve (entropia, pi0, pi1), onde (pi0, pi1) é a distribuição
# estacionária.
sub entropia_markov {
    my ( $a, $b ) = @_;
    my $den = 2 - $a - $b;
    die "cadeia sem distribuição estacionária única\n" if $den == 0;
    my $pi0 = ( 1 - $b ) / $den;
    my $pi1 = ( 1 - $a ) / $den;
    my $h = $pi0 * entropia_binaria( 1 - $a )
          + $pi1 * entropia_binaria( 1 - $b );
    return ( $h, $pi0, $pi1 );
}

1;
