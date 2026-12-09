# Changelog — ARA 331

## 1.0.0 — 2026-12-09

Primeira versão do ARA 331, agente de teoria da informação em Perl 5.38.2
(primeiro ARA em Perl, zero dependências externas — só módulos do core).

- Entropia de Shannon em bits (moeda justa = 1 bit; dado justo = log2(6)
  ≈ 2,585 bits), entropia conjunta, entropia condicional, informação
  mútua, divergência de Kullback-Leibler e entropia cruzada.
- Códigos de Huffman com árvore determinística (ABRACADABRA: comprimento
  médio 23/11, eficiência 97,58%, Kraft = 1) e Shannon-Fano, com
  comparação no mesmo texto (frequências 35/17/17/16/15: Huffman 2,30
  contra Shannon-Fano 2,31 bits/símbolo).
- Hamming(7,4): codifica 1011 em 0110011, detecta e corrige 1 bit errado
  pela síndrome, bit de paridade, distância de Hamming e taxa 4/7.
- Canal binário simétrico: capacidade C = 1 - H(p) (p = 0,1 → 0,531004
  bits) e entropia de fonte de Markov de 2 estados (0,553306
  bits/símbolo).
- CLI (`bin/ara331`): demo, entropia, huffman, shannon-fano, hamming,
  canal, serve, --version.
- Servidor web local (127.0.0.1:3310) com página em pt-BR e API JSON/SVG:
  /api/entropia, /api/huffman, /api/hamming, /api/canal, /api/arvore.svg.
- Testes com Test::More, todos passando.
