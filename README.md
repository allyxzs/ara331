# ARA 331 — Teoria da Informação

![ARA 331](assets/logo.svg)

> **“Medir a surpresa, domar o ruído.”**

Agente de teoria da informação em **Perl 5.38.2** (primeiro ARA em Perl, zero dependências externas — só módulos do core: `Test::More`, `IO::Socket::INET`, `JSON::PP` e `List::Util`). Mede a surpresa com a entropia de Shannon, comprime com os códigos de Huffman e Shannon-Fano, protege bits com o Hamming(7,4) e mede o limite do canal com o teorema de Shannon. Tudo com CLI em pt-BR e servidor web local com API JSON e gráficos em SVG.

## O que é

Teoria da informação é a matemática da surpresa: quantos bits valem uma mensagem? A resposta de Shannon é a **entropia** — a moeda justa vale 1 bit, o dado justo vale log2(6) ≈ 2,585 bits, e nenhum código pode comprimir abaixo da entropia sem perder informação. O ARA 331 cobre o ciclo completo: medir (entropia, informação mútua, divergência de Kullback-Leibler), comprimir (Huffman ótimo e Shannon-Fano), proteger (Hamming(7,4) corrige 1 bit errado) e transmitir (a capacidade do canal é o teto de qualquer comunicação confiável).

![Print do ARA 331: demonstração](assets/print.png)

![Animação da demonstração](assets/demo.gif)

![Árvore de Huffman de ABRACADABRA](assets/arvore.svg)

## Demonstração

```text
ARA 331 — Teoria da Informação
Medir a surpresa, domar o ruído.

Entropia de Shannon (bits)
  moeda justa: H = 1.000000
  dado justo: H = 2.584963
  moeda viciada p = 0.25: H = 0.811278
  H(X, Y) de duas moedas independentes: 2.000000
  H(Y|X) de duas moedas independentes: 1.000000
  I(X; Y) de duas moedas independentes: 0.000000
  I(X; Y) com Y = X: 1.000000
  D_KL((0.5, 0.5) || (0.25, 0.75)): 0.207519
  H_cruzada((0.5, 0.5), (0.25, 0.75)): 1.207519

Huffman — "ABRACADABRA"
  A: 0
  B: 110
  C: 100
  D: 101
  R: 111
  comprimento médio: 2.090909 bits/símbolo
  entropia: 2.040373 bits/símbolo
  eficiência: 97.58%
  Kraft: 1.000000

Huffman x Shannon-Fano (frequências 35, 17, 17, 16, 15)
  Huffman: 2.300000 bits/símbolo
  Shannon-Fano: 2.310000 bits/símbolo

Hamming(7,4)
  1011 -> 0110011
  0110111 (erro no bit 5) -> 0110011 (corrigido)
  0110011 decodifica para 1011
  taxa: 4/7 = 0.571429
  distância mínima: 3

Canal binário simétrico
  p = 0.10: C = 0.531004 bits
  p = 0.20: C = 0.278072 bits
  p = 0.50: C = 0.000000 bits
  fonte de Markov (0.9/0.2): H = 0.553306 bits/símbolo
```

## Entropia de Shannon

A entropia de uma distribuição é `H = -Σ p·log2(p)`, em bits. Alguns valores canônicos:

| Distribuição | H (bits) |
| --- | --- |
| Moeda justa | 1,000000 |
| Dado justo | 2,584963 |
| Moeda viciada (p = 0,25) | 0,811278 |
| Moeda determinística (p = 0 ou 1) | 0,000000 |

Além da entropia simples, o ARA 331 calcula entropia conjunta, entropia condicional e informação mútua. Duas moedas justas e independentes têm `H(X, Y) = 2` bits, `H(Y|X) = 1` bit e `I(X; Y) = 0` — saber X não diz nada sobre Y. Já com `Y = X`, `H(X, Y) = 1`, `H(Y|X) = 0` e `I(X; Y) = 1` bit: saber X revela Y por inteiro.

A **divergência de Kullback-Leibler** mede o preço de usar a distribuição errada: `D_KL((0,5; 0,5) || (0,25; 0,75)) = 0,207519` bits. A **entropia cruzada** soma esse preço à entropia verdadeira: `H_cruzada = 1 + 0,207519 = 1,207519` bits.

## Huffman e Shannon-Fano

Para o texto `ABRACADABRA` (A:5, B:2, R:2, C:1, D:1), a árvore de Huffman gera:

| Símbolo | Código |
| --- | --- |
| A | 0 |
| C | 100 |
| D | 101 |
| B | 110 |
| R | 111 |

O comprimento médio é 23/11 = 2,090909 bits por símbolo, contra uma entropia de 2,040373 — eficiência de 97,58%. A soma de Kraft vale exatamente 1: o código é prefixo e completo, e nenhum código prefixo pode fazer melhor que a entropia (o teorema da codificação de fonte de Shannon).

O Shannon-Fano empata com o Huffman em `ABRACADABRA`, mas nem sempre é assim. Com as frequências 35, 17, 17, 16, 15, o Huffman chega a 2,300000 bits por símbolo e o Shannon-Fano fica em 2,310000 — o Huffman é ótimo entre os códigos prefixos, o Shannon-Fano nem sempre.

## Hamming(7,4)

O código de Hamming(7,4) protege 4 bits de dados com 3 bits de paridade (posições 1, 2 e 4). Passo a passo, para os dados `1011`:

1. Coloque os dados nas posições 3, 5, 6 e 7: `_ _ 1 _ 0 1 1`.
2. `p1` (posições 1, 3, 5, 7) = 1 ⊕ 0 ⊕ 1 = 0.
3. `p2` (posições 2, 3, 6, 7) = 1 ⊕ 1 ⊕ 1 = 1.
4. `p3` (posições 4, 5, 6, 7) = 0 ⊕ 1 ⊕ 1 = 0.
5. Palavra transmitida: `0110011`.

Se o bit 5 chegar errado (`0110111`), a síndrome vale 5 — a posição exata do erro — e o código corrige sozinho. A taxa é 4/7 ≈ 0,571429 e a distância mínima é 3: o código corrige 1 erro e detecta 2.

## Canal binário simétrico

A capacidade do canal binário simétrico com probabilidade de erro `p` é `C = 1 - H(p)`, em bits por uso do canal:

| p | C (bits) |
| --- | --- |
| 0,00 | 1,000000 |
| 0,05 | 0,713603 |
| 0,10 | 0,531004 |
| 0,20 | 0,278072 |
| 0,25 | 0,188722 |
| 0,50 | 0,000000 |

Com 10% de erro, cada uso do canal carrega só 0,531004 bits de informação — o teorema de Shannon diz que é possível transmitir de forma confiável a qualquer taxa abaixo disso, e impossível acima.

O ARA 331 também mede a entropia de uma **fonte de Markov** de 2 estados. Com transições 0,9 (ficar no estado 0) e 0,8 (ficar no estado 1), a distribuição estacionária é (2/3, 1/3) e a entropia por símbolo é 0,553306 bits — menor que 1 bit, porque a memória da fonte torna o próximo símbolo parcialmente previsível.

## Uso

```bash
./bin/ara331 demo                 # demonstração completa
./bin/ara331 --version            # ARA 331 1.0.0
./bin/ara331 entropia ABRACADABRA # entropia do texto
./bin/ara331 huffman ABRACADABRA  # códigos de Huffman
./bin/ara331 shannon-fano         # códigos de Shannon-Fano
./bin/ara331 hamming 1011         # 1011 -> 0110011
./bin/ara331 hamming --corrige 0110111
./bin/ara331 hamming --decodifica 0110011
./bin/ara331 canal 0.1           # C = 0.531004 bits
./bin/ara331 canal               # tabela de capacidades
./bin/ara331 serve               # servidor web em 127.0.0.1:3310
```

Uso inválido sai com código 1 e mensagem em português.

## Web e API

O servidor web local usa só `IO::Socket::INET` do core do Perl:

| Rota | Descrição |
| --- | --- |
| `/` | página inicial em pt-BR |
| `/api/entropia?texto=ABRACADABRA` | entropia, alfabeto e frequências |
| `/api/huffman?texto=ABRACADABRA` | códigos, comprimento médio, eficiência, Kraft |
| `/api/hamming?bits=1011` | codifica (4 bits) ou corrige (7 bits) |
| `/api/canal?p=0.1` | capacidade do BSC |
| `/api/arvore.svg` | árvore de Huffman de ABRACADABRA em SVG |

O contrato é: 400 sem parâmetro ou com parâmetro inválido, 404 rota desconhecida, 405 não-GET. As respostas são JSON (`JSON::PP`).

## Testes

```bash
make test    # prove -Ilib t/
make build   # checagem de sintaxe de todos os módulos
make demo    # demonstração
make version # ARA 331 1.0.0
```

Os testes usam `Test::More` e cobrem entropia, Huffman, Shannon-Fano, Hamming(7,4), canal, CLI, SVGs e a API JSON — incluindo a conferência de que o bloco de demo deste README é byte a byte igual à saída real de `bin/ara331 demo`.

## Estrutura

```
ara331/
├── bin/ara331               # lançador (Perl, executável)
├── lib/ARA331/
│   ├── Entropia.pm          # entropia, informação mútua, KL, cruzada
│   ├── Huffman.pm           # Huffman, Shannon-Fano, árvore em SVG
│   ├── Codigos.pm           # Hamming(7,4), paridade, distância
│   ├── Canal.pm             # capacidade do BSC, fonte de Markov
│   ├── Web.pm               # servidor HTTP e API JSON
│   └── Demo.pm              # demonstração determinística
├── t/test_ara331.t          # testes (Test::More)
├── tools/make_gifs.py       # gera demo.gif e print.png (PIL)
├── assets/                  # logo.svg, arvore.svg, demo.gif, print.png
├── Makefile
└── .github/workflows/ci.yml
```

Requisitos: Perl 5.38 ou superior, zero dependências externas — só módulos do core. Para gerar os GIFs, `tools/make_gifs.py` precisa de Python 3 com PIL.

---

*ARA 331 — Teoria da Informação, por allyxzs.*
