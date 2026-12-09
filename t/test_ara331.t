# Testes do ARA 331 — Teoria da Informação.
# Rode na raiz do projeto: prove -Ilib t/  (ou: make test)
use strict;
use warnings;

use Test::More;
use FindBin qw($Bin);
use lib "$Bin/../lib";
use JSON::PP;

use ARA331::Entropia qw(
    log2 entropia entropia_binaria entropia_texto
    entropia_conjunta entropia_condicional informacao_mutua
    kl entropia_cruzada
);
use ARA331::Huffman qw(
    frequencias construir_arvore codigos comprimento_medio eficiencia
    kraft codificar decodificar shannon_fano svg_arvore
);
use ARA331::Codigos qw(
    hamming_codificar hamming_sindrome hamming_corrigir
    hamming_decodificar paridade distancia_hamming taxa_hamming
);
use ARA331::Canal qw(capacidade_bsc entropia_markov);
use ARA331::Demo qw(demo_texto);
use ARA331::Web qw(responder pagina_inicial);

my $RAIZ = "$Bin/..";
my $JSON = JSON::PP->new->utf8;

sub aprox {
    my ( $got, $esp, $tol, $nome ) = @_;
    $tol //= 1e-6;
    ok( abs( $got - $esp ) <= $tol, "$nome (obteve $got, esperava $esp)" );
}

# ---------- Entropia ----------

aprox( log2(8), 3, 1e-9, 'log2(8) = 3' );
aprox( log2(2), 1, 1e-9, 'log2(2) = 1' );
aprox( entropia_binaria(0.5), 1, 1e-9, 'moeda justa: H = 1 bit' );
aprox( entropia( [ ( 1 / 6 ) x 6 ] ), 2.584963, 1e-6,
    'dado justo: H = log2(6)' );
aprox( entropia_binaria(0.25), 0.811278, 1e-6, 'moeda viciada p=0.25' );
aprox( entropia_binaria(0),   0, 1e-9, 'moeda determinística: H = 0' );
aprox( entropia_binaria(1),   0, 1e-9, 'moeda determinística: H = 0' );
aprox( entropia( [ 0.5, 0.5, 0, 0 ] ), 1, 1e-9,
    'probabilidades nulas são ignoradas' );
aprox( entropia( [] ), 0, 1e-9, 'distribuição vazia: H = 0' );
aprox( entropia_texto('ABRACADABRA'), 2.040373, 1e-6,
    'entropia de ABRACADABRA' );
aprox( entropia_texto('AAAA'), 0, 1e-9, 'texto de um só símbolo: H = 0' );
aprox( entropia_texto(''),     0, 1e-9, 'texto vazio: H = 0' );

my $indep = [ [ 0.25, 0.25 ], [ 0.25, 0.25 ] ];
aprox( entropia_conjunta($indep), 2, 1e-9,
    'H(X,Y) de duas moedas independentes = 2' );
aprox( entropia_condicional($indep), 1, 1e-9,
    'H(Y|X) de duas moedas independentes = 1' );
aprox( informacao_mutua($indep), 0, 1e-9,
    'I(X;Y) de moedas independentes = 0' );

my $igual = [ [ 0.5, 0 ], [ 0, 0.5 ] ];
aprox( entropia_conjunta($igual), 1, 1e-9, 'H(X,Y) com Y = X é 1' );
aprox( entropia_condicional($igual), 0, 1e-9, 'H(Y|X) com Y = X é 0' );
aprox( informacao_mutua($igual), 1, 1e-9, 'I(X;Y) com Y = X é 1' );

aprox( kl( [ 0.5, 0.5 ], [ 0.25, 0.75 ] ), 0.207519, 1e-6,
    'D_KL((0.5,0.5)||(0.25,0.75))' );
aprox( kl( [ 0.5, 0.5 ], [ 0.5, 0.5 ] ), 0, 1e-9, 'D_KL(P||P) = 0' );
aprox( entropia_cruzada( [ 0.5, 0.5 ], [ 0.25, 0.75 ] ), 1.207519, 1e-6,
    'entropia cruzada = H(P) + D_KL' );

# ---------- Huffman ----------

my $freq_abra = frequencias('ABRACADABRA');
is_deeply( $freq_abra, { A => 5, B => 2, R => 2, C => 1, D => 1 },
    'frequências de ABRACADABRA' );

my $cod_abra = codigos( construir_arvore($freq_abra) );
is_deeply(
    $cod_abra,
    { A => '0', B => '110', C => '100', D => '101', R => '111' },
    'códigos de Huffman de ABRACADABRA'
);
aprox( comprimento_medio( $cod_abra, $freq_abra ), 23 / 11, 1e-9,
    'comprimento médio de ABRACADABRA = 23/11' );
aprox( eficiencia( 2.040373, 23 / 11 ), 0.975831, 1e-6,
    'eficiência de Huffman em ABRACADABRA' );
aprox( kraft($cod_abra), 1, 1e-9, 'Kraft de Huffman em ABRACADABRA = 1' );
is( codificar( 'ABRACADABRA', $cod_abra ), '01101110100010101101110',
    'codificação de ABRACADABRA' );
is( decodificar( '01101110100010101101110', construir_arvore($freq_abra) ),
    'ABRACADABRA', 'decodificação volta ao texto original' );

my $cod_um = codigos( construir_arvore( frequencias('AAAA') ) );
is_deeply( $cod_um, { A => '0' }, 'um só símbolo recebe o código 0' );

my $fc = { a => 35, b => 17, c => 17, d => 16, e => 15 };
my $cod_fc = codigos( construir_arvore($fc) );
is_deeply(
    $cod_fc,
    { a => '0', b => '110', c => '111', d => '101', e => '100' },
    'códigos de Huffman do exemplo 35/17/17/16/15'
);
aprox( comprimento_medio( $cod_fc, $fc ), 2.30, 1e-9,
    'Huffman do exemplo: 2.30 bits/símbolo' );

my $sf_fc = shannon_fano($fc);
is_deeply(
    $sf_fc,
    { a => '00', b => '01', c => '10', d => '110', e => '111' },
    'códigos de Shannon-Fano do exemplo 35/17/17/16/15'
);
aprox( comprimento_medio( $sf_fc, $fc ), 2.31, 1e-9,
    'Shannon-Fano do exemplo: 2.31 bits/símbolo' );
ok( comprimento_medio( $cod_fc, $fc ) < comprimento_medio( $sf_fc, $fc ),
    'Huffman vence Shannon-Fano no exemplo' );

my $sf_abra = shannon_fano($freq_abra);
aprox( comprimento_medio( $sf_abra, $freq_abra ), 23 / 11, 1e-9,
    'Shannon-Fano empata com Huffman em ABRACADABRA' );
aprox( kraft($sf_abra), 1, 1e-9, 'Kraft de Shannon-Fano = 1' );

# ---------- Hamming(7,4) ----------

is( hamming_codificar('1011'), '0110011', 'Hamming(7,4): 1011 -> 0110011' );
is( hamming_codificar('1010'), '1011010', 'Hamming(7,4): 1010 -> 1011010' );
is( hamming_codificar('0000'), '0000000', 'Hamming(7,4): 0000 -> 0000000' );
is( hamming_codificar('1111'), '1111111', 'Hamming(7,4): 1111 -> 1111111' );
is( hamming_sindrome('0110011'), 0, 'síndrome da palavra correta é 0' );
is( hamming_sindrome('0110111'), 5, 'síndrome aponta o bit 5' );
is( hamming_sindrome('1110011'), 1, 'síndrome aponta o bit 1' );
my ( $corr, $pos ) = hamming_corrigir('0110111');
is( $corr, '0110011', 'correção do bit 5' );
is( $pos,  5,         'posição do erro corrigido' );
my ( $corr2, $pos2 ) = hamming_corrigir('0110011');
is( $corr2, '0110011', 'palavra correta não muda' );
is( $pos2,  0,         'sem erro: posição 0' );
my ( $dados, undef ) = hamming_decodificar('0110011');
is( $dados, '1011', 'decodificação de 0110011' );
for my $dado ( '0000', '0001', '0101', '1011', '1110', '1111' ) {
    my ( $dec, undef ) =
        hamming_decodificar( hamming_codificar($dado) );
    is( $dec, $dado, "codifica+decodifica $dado" );
}
is( paridade('1011'),       '1', 'paridade par de 1011 é 1' );
is( paridade('1011', 'impar'), '0', 'paridade ímpar de 1011 é 0' );
is( paridade('1100'),       '0', 'paridade par de 1100 é 0' );
is( distancia_hamming( '1011', '1001' ), 1, 'distância 1011 x 1001 = 1' );
is( distancia_hamming( '0000', '1111' ), 4, 'distância 0000 x 1111 = 4' );
aprox( taxa_hamming(), 4 / 7, 1e-9, 'taxa do Hamming(7,4) = 4/7' );

# ---------- Canal ----------

aprox( capacidade_bsc(0.1),  0.531004, 1e-6, 'BSC p=0.1: C = 0.531004' );
aprox( capacidade_bsc(0.2),  0.278072, 1e-6, 'BSC p=0.2: C = 0.278072' );
aprox( capacidade_bsc(0.05), 0.713603, 1e-6, 'BSC p=0.05: C = 0.713603' );
aprox( capacidade_bsc(0.25), 0.188722, 1e-6, 'BSC p=0.25: C = 0.188722' );
aprox( capacidade_bsc(0.5),  0,        1e-9, 'BSC p=0.5: C = 0' );
aprox( capacidade_bsc(0),    1,        1e-9, 'BSC p=0: C = 1' );
my ( $hm, $pi0, $pi1 ) = entropia_markov( 0.9, 0.8 );
aprox( $hm,  0.553306, 1e-6, 'fonte de Markov (0.9/0.2): H = 0.553306' );
aprox( $pi0, 2 / 3,    1e-9, 'estacionária pi0 = 2/3' );
aprox( $pi1, 1 / 3,    1e-9, 'estacionária pi1 = 1/3' );

# ---------- CLI ----------

my $bin = "$RAIZ/bin/ara331";
ok( -x $bin, 'bin/ara331 é executável' );
is( `$^X -I$RAIZ/lib $bin --version`, "ARA 331 1.0.0\n",
    'CLI --version' );
my $demo1 = `$^X -I$RAIZ/lib $bin demo`;
my $demo2 = `$^X -I$RAIZ/lib $bin demo`;
is( $demo1, $demo2, 'demo é determinístico' );
like( $demo1, qr/1011 -> 0110011/, 'demo mostra Hamming(7,4)' );
like( $demo1, qr/p = 0\.10: C = 0\.531004/, 'demo mostra capacidade do BSC' );
my $huff_cli = `$^X -I$RAIZ/lib $bin huffman ABRACADABRA`;
like( $huff_cli, qr/A: 0/, 'CLI huffman mostra A: 0' );
my $sf_cli = `$^X -I$RAIZ/lib $bin shannon-fano ABRACADABRA`;
like( $sf_cli, qr/A: 0/, 'CLI shannon-fano mostra A: 0' );
my $ham_cli = `$^X -I$RAIZ/lib $bin hamming 1011`;
like( $ham_cli, qr/1011 -> 0110011/, 'CLI hamming codifica' );
my $canal_cli = `$^X -I$RAIZ/lib $bin canal 0.1`;
like( $canal_cli, qr/C = 0\.531004/, 'CLI canal 0.1' );
system("$^X -I$RAIZ/lib $bin comando-invalido >/dev/null 2>&1");
is( $? >> 8, 1, 'comando inválido sai com código 1' );
system("$^X -I$RAIZ/lib $bin >/dev/null 2>&1");
is( $? >> 8, 1, 'sem comando sai com código 1' );
system("$^X -I$RAIZ/lib $bin hamming 12 >/dev/null 2>&1");
is( $? >> 8, 1, 'hamming inválido sai com código 1' );

# ---------- Web (despachante, sem socket) ----------

my ( $st, $ct, $corpo ) = responder( 'GET', '/', undef );
is( $st, 200, 'GET / retorna 200' );
like( $ct, qr{text/html}, 'GET / é HTML' );
like( $corpo, qr/ARA 331/, 'página inicial menciona ARA 331' );

( $st, $ct, $corpo ) = responder( 'GET', '/api/entropia', 'texto=ABRACADABRA' );
is( $st, 200, 'GET /api/entropia retorna 200' );
my $ent = $JSON->decode($corpo);
aprox( $ent->{entropia}, 2.040373, 1e-6, 'API entropia de ABRACADABRA' );
is( $ent->{alfabeto}, 5, 'API entropia: alfabeto de 5 símbolos' );

( $st, undef, $corpo ) = responder( 'GET', '/api/entropia', undef );
is( $st, 400, 'GET /api/entropia sem texto retorna 400' );

( $st, undef, $corpo ) = responder( 'GET', '/api/huffman', 'texto=ABRACADABRA' );
is( $st, 200, 'GET /api/huffman retorna 200' );
my $huf = $JSON->decode($corpo);
is( $huf->{codigos}{A}, '0', 'API huffman: A = 0' );
aprox( $huf->{comprimento_medio}, 23 / 11, 1e-9, 'API huffman: comprimento médio' );
aprox( $huf->{kraft}, 1, 1e-9, 'API huffman: Kraft = 1' );

( $st, undef, $corpo ) = responder( 'GET', '/api/hamming', 'bits=1011' );
is( $st, 200, 'GET /api/hamming?bits=1011 retorna 200' );
my $ham = $JSON->decode($corpo);
is( $ham->{palavra}, '0110011', 'API hamming codifica 1011' );

( $st, undef, $corpo ) = responder( 'GET', '/api/hamming', 'bits=0110111' );
is( $st, 200, 'GET /api/hamming com 7 bits retorna 200' );
$ham = $JSON->decode($corpo);
is( $ham->{corrigido},    '0110011', 'API hamming corrige o bit 5' );
is( $ham->{posicao_erro}, 5,         'API hamming: posição do erro' );

( $st, undef, $corpo ) = responder( 'GET', '/api/hamming', 'bits=12' );
is( $st, 400, 'GET /api/hamming com bits inválidos retorna 400' );

( $st, undef, $corpo ) = responder( 'GET', '/api/canal', 'p=0.1' );
is( $st, 200, 'GET /api/canal?p=0.1 retorna 200' );
my $can = $JSON->decode($corpo);
aprox( $can->{capacidade}, 0.531004, 1e-6, 'API canal: C(0.1)' );

( $st, undef, $corpo ) = responder( 'GET', '/api/canal', 'p=abc' );
is( $st, 400, 'GET /api/canal com p inválido retorna 400' );
( $st, undef, $corpo ) = responder( 'GET', '/api/canal', undef );
is( $st, 400, 'GET /api/canal sem p retorna 400' );

( $st, $ct, $corpo ) = responder( 'GET', '/api/arvore.svg', undef );
is( $st, 200, 'GET /api/arvore.svg retorna 200' );
like( $ct,   qr{image/svg}, 'árvore é SVG' );
like( $corpo, qr/ABRACADABRA/, 'SVG da árvore menciona ABRACADABRA' );

( $st, undef, $corpo ) = responder( 'GET', '/api/inexistente', undef );
is( $st, 404, 'rota desconhecida retorna 404' );
( $st, undef, $corpo ) = responder( 'POST', '/', undef );
is( $st, 405, 'POST retorna 405' );

# ---------- SVGs ----------

my $logo = do {
    open my $fh, '<', "$RAIZ/assets/logo.svg" or die $!;
    local $/;
    <$fh>;
};
like( $logo, qr/<svg/, 'logo.svg é um SVG' );
like( $logo, qr/ARA 331/, 'logo.svg menciona ARA 331' );

my $arvore = do {
    open my $fh, '<', "$RAIZ/assets/arvore.svg" or die $!;
    local $/;
    <$fh>;
};
like( $arvore, qr/<svg/, 'arvore.svg é um SVG' );
like( $arvore, qr/A · 0/,   'arvore.svg mostra A com código 0' );
like( $arvore, qr/C · 100/, 'arvore.svg mostra C com código 100' );
like( $arvore, qr/B · 110/, 'arvore.svg mostra B com código 110' );

# ---------- README: bloco de demo byte a byte igual à saída real ----------

my $readme = do {
    open my $fh, '<', "$RAIZ/README.md" or die $!;
    local $/;
    <$fh>;
};
my ($bloco) = $readme =~ /```text\n(.*?)```/s;
ok( defined $bloco, 'README tem bloco de demo em ```text' );
is( $bloco, demo_texto(), 'bloco de demo do README é igual à saída real' );

done_testing();
