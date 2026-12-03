# Ambiente em 3D, prova 1: relatório ([2] Artista Técnico, 01/12/2026)

Pedido: "textura do ambiente em 3D". A prova mostra peças do cenário modeladas e renderizadas no Blender (sem janela) e postas numa sala de verdade do jogo.
- 0 créditos gastos.
- Nenhum arquivo oficial mudou: a sala de prova roda numa cópia do projeto em `E:\TIMERUSH-rascunhos-at\ambiente3d\projeto-copia`.
- Regras seguidas: as de `design/ambiente-3d.md`, combinadas com o [2] Diretor de Arte.

## Resposta curta

**Vale como técnica, ainda não vale como troca do kit do jam.**

O caminho funciona de ponta a ponta:
- modelo por script → passes de luz, tipo, normal e linha → pós-processo com rampa de 3 tons + aresta com luz → peça com o mesmo nome e tamanho;
- passa no arte_qc e na porta 4;
- custa menos memória e menos pacote que as peças de hoje.

A leitura, porém, ainda não é "mais 3D" que o 2D de hoje em todas as peças:
- Ganham: portão, pilar, peso e chão.
- Empata: a parede.
- Perde: o monte de corda.

**Recomendação:**
- Não trocar o kit inteiro agora.
- Se o DA der o visto da porta 3, usar 3D só nas peças que ganham.
- O resto fica 2D.

## O que foi feito

1. **Levantamento da sala 1 do jam** (`casa_pesos_1`, kit `n1`):
   - 30 texturas de cenário;
   - cerca de 56 MB de memória de vídeo estimada;
   - 2,27 MB de `.ctex` no pacote.
   - O cenário de hoje NÃO lê mapa de normais em adereços, pilar, chão e parede. Isso precisa do passo de motor do [2] Programador Líder.
2. **Fontes:**
   - 4 texturas de relevo CC0: Poly Haven (dark_rock, dark_wood, green_metal_rust) e ambientCG (Rope001).
   - Estão em `assets/art/concept/ambiente-3d/fontes/` (com `.gdignore`) e registradas em `production/CREDITOS.md`.
   - Nenhum modelo baixado: as 8 peças são modeladas por script.
3. **Peças:** 8 peças (cor + normal), com o mesmo nome e tamanho das de hoje, em `pecas/`:
   - 3 chãos;
   - parede com vigas;
   - pilar;
   - portão do elevador;
   - peso grande;
   - monte de corda.

   Ferramentas em `ferramentas/`: `ambiente3d.py` (Blender) e `pos_ambiente3d.py`.
4. **Rodada 2**, pedida pelo DA depois da rodada 1 (a rodada 1 está em `pecas/antigo_rodada1/`):
   - 4º tom "aresta com luz" nos chanfros e rebites;
   - corda com 3 pernas torcidas, corrente, gancho, pontas desfiadas e 2 abraçadeiras de latão, em verde-acinzentado;
   - parede com postes e vigas mais grossos de chanfro largo, rodapé com capa e manchas de umidade de borda dura;
   - portão com moldura azul maior, moldura de latão rebitada no arco, relógio maior (só marcas, ponteiros em 4:00) e grade mais grossa;
   - peso com tinta azul-esverdeada com lascas e rebites em meia esfera;
   - pilar com 3 cintas e blocos chanfrados;
   - chão com algumas lajes mais claras ou escuras.
5. **Sala de prova na cópia**, fotos nos dois drivers:
   - herói + 2 inimigos;
   - câmera normal e de perto;
   - janelas na tela = 0, foco roubado = não.
   - Ferramenta: `ferramentas/sala3d_jogo.gd` (+ `.tscn`).

## Fotos lado a lado (hoje × 3D)

Pasta `fotos/`, arquivos `lado_a_lado_<driver>_<cena>.png`:
- drivers: `opengl3` e `opengl3_angle`;
- cenas: `a_portao_1_normal`, `a_portao_2_perto`, `b_corda_pilar_1_normal`, `b_corda_pilar_2_perto`.

As fotos cruas estão em `fotos/hoje_*` e `fotos/prova3d_*`.

O "hoje" no `opengl3_angle` foi tirado na cópia com as peças 2D de volta. O projeto oficial deu erro de script (`RunPlan`) nessa hora porque outro colega estava editando.

## Medidas

**Tempo de quadro, sala inteira, 160 quadros (mediana; p95):**

| | quadro (ms) | render CPU (ms) | render GPU (ms) | chamadas de desenho |
|---|---|---|---|---|
| hoje, opengl3, cena a | 6,06; 6,65 | 1,61 | 1,77 | 149 |
| 3D, opengl3, cena a | 6,07; 7,25 | 1,62 | 2,10 | 149 |
| hoje, opengl3, cena b | 6,06; 7,17 | 1,61 | 1,60 | 135 |
| 3D, opengl3, cena b | 6,06; 6,40 | 1,46 | 1,95 | 135 |
| hoje, opengl3_angle, cena a | 10,14; 17,15 | 4,35 | (sem medida) | 149 |
| 3D, opengl3_angle, cena a | 8,46; 11,04 | 3,75 | (sem medida) | 154 |

- O quadro está preso na sincronia do monitor (cerca de 6 ms): a troca não muda o tempo de quadro.
- As chamadas de desenho são as mesmas, porque as peças são as mesmas texturas com o mesmo nome.
- A diferença de GPU (+0,3 ms) está dentro do ruído entre rodadas.

**Memória de vídeo:**
- Texturas: 109,8 → 111,5 MB (+1,7 MB, cerca de +1,5%).
- Memória de vídeo total no monitor do Godot: 140,3 → 131,9 MB. Varia com a cena, então vale como "não pesa".

**Pacote:**
- As 8 peças de cor em `.ctex` (modo com perda, como hoje): 0,70 MB → 0,38 MB (−45%). A peça 3D tem menos ruído e comprime melhor.
- A sala inteira (30 texturas) tem hoje 2,27 MB no pacote de 36 MB. Mesmo que toda ela virasse 3D com o mesmo ganho, o pacote mudaria menos de 1 MB.
- Mapas de normais, se forem usados no jogo: cerca de +6 MB de memória de vídeo por sala (estimativa) com RGTC, e cerca de 3 MB a mais no pacote sem compressão. Não medido com compressão.

**QC:**
- `tools/arte_qc.py`:
  - nas peças: 8/8 passam (`qc/pecas_3d/`);
  - `--tela --nivel 1 --andar 1` nas fotos: 4/4 passam no 3D e 4/4 passam hoje (`qc/fotos_3d/`, `qc/fotos_hoje/`).
- Porta 4 (`qc/porta4.json`):
  - emenda: chão 0,08–1,23, parede 2,72 (limite 3);
  - normal z: 0,97–0,99 nos tiles, 0,92 no portão, 0,64–0,70 nas peças em pé (limite 0,5);
  - tamanhos iguais;
  - preto puro 0%.

## Achados que importam

- **Mapas de normais entram como "variação" de cor.** O `RoomKit` escolhe variações por começo de nome: `env_..._tile_n_1024.png` casa com `env_..._tile`. Numa primeira rodada eles entraram no jogo como piso e parede (+20 MB). Na cópia, tirei os `_n` das pastas.
  - Para usar normais no cenário, o passo de motor do PL precisa ignorar `_n_` na busca.
  - Outra saída é guardar os normais em outra pasta.
- **O pilar 3D ficou mais alto que o 2D na tela** (mesmo pivô, mas a silhueta chega ao topo do quadro). Para a porta 4 "mesmo tamanho", falta reduzir a escala do modelo em cerca de 12%.
- **A corda é a peça mais fraca.** Um monte bagunçado de corda com corrente por cima é difícil de modelar por script e ficou mais pobre que o 2D. A corda deve ficar 2D. Outra saída seria um modelo pronto, mas não encontrei um modelo CC0 de monte de corda com corrente e gancho que sirva; não procurei em serviço pago.

## Trabalho para os 5 níveis (estimativa)

- A base já existe (ferramentas, regras, QC, sala de prova).
- Cada peça nova leva de 1 a 3 horas de agente: modelo por script, pós, calibrar a cor e revisar.
- Um nível tem cerca de 25–30 texturas de cenário; cerca de 10–15 são peças "com volume" (adereços, pilares, portas, paredes).
- Só as peças que ganham, nos 5 níveis: cerca de 50–70 peças, ou seja, 2–3 semanas de agente, mais as rodadas do DA.
- Para os normais valerem no jogo: o passo de motor do PL e o custo medido por ele.

## Não conferido

- Sem medida de GPU no `opengl3_angle`: o driver não deu o tempo de GPU.
- Build Web não testada.
- Porta 3 do DA (ruído ≤ 1,3× e o herói como a figura mais clara): falta o visto do DA nas fotos.
- Os mapas de normais não foram vistos no jogo: o cenário não os lê.
- Rascunho pesado em `E:\TIMERUSH-rascunhos-at\ambiente3d\`: passes, rodadas e cópia do projeto (cerca de 0,9 GB). A cópia pode ser apagada quando o chefe quiser; não apaguei nada.
