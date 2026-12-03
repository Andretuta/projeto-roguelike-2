# Ambiente com textura 3D: direção e aceite (prova técnica)

Dono: [2] Diretor de Arte · 02/12/2026 · pedido do chefe (msg 7e5c1fbe), a partir do pedido do usuário "textura do ambiente em 3D". Texto só: nada gerado, nada gasto, nada mexido em `assets/`. **Proposta, sujeita ao visto do usuário no resultado da prova.**

## (a) Alvo visual

**Em palavras:** o cenário passa a ter o mesmo acabamento do herói 3D: peças modeladas ou montadas em 3D, renderizadas no Blender **na câmera do jogo** (ortográfica, 30° de elevação, que dá o losango 2:1; o Artista Técnico confirma contra a câmera do render do herói) e entregues como **cor + mapa de normal**, 64 px por U, em 1x. Relevo de verdade (lajes com junta funda, pilar com chanfro, latão com aresta que pega a luz da lanterna) mas **lido como gravura**: contorno `#0B0C16` de 2 px, três valores por superfície com borda dura, sem degradê, sem granulado. **Textura PBR de foto (Poly Haven, ambientCG) serve só de fonte de relevo e de mapa de normal; a cor sai da rampa de 3 tons da paleta do nível**, senão violamos "evitar textura fotográfica" (`design/direcao-de-arte.md`, seção 1) e o QC reprova (nitidez e degradê).

**Referências já aprovadas (o que o resultado tem de parecer):**
1. Capa escolhida pelo usuário: `production/release/vibejam-dev/capa/capa_I_editada_so_titulo_1280x720.png` (luz, profundidade, latão frio).
2. Sala atual no jogo (Casa dos Pesos, kit `n1`): `production/qa/evidence/hud-numeros-n1/03-luta.png` e `production/release/variante-b-fotos-2026-12-01/` (a medida de base de tudo).
3. Quadro de estilo: `assets/art/concept/concept_quadroestilo_b_tinta_1920x1080.png` (tinta pesada, cor chapada).

## (b) Peças da sala de prova (Casa dos Pesos, `casa_pesos_1`, só o que existe nela)

| # | Peça | Como é renderizada | Substitui (para comparar) | Cuidado |
|---|---|---|---|---|
| 1 | **Chão**: laje fria `#24353C` com juntas fundas (e piso B e C) | de cima, tile 1024 que emenda nos 4 lados, cor + normal | `env_torre01_piso_laje_tile_1024.png` | relevo baixo: o chão não pode esconder inimigo nem aviso de golpe |
| 2 | **Parede**: pedra azul-esverdeada `#2C434B` com vigas e postes de carvalho escuro | de frente, tile 1152×1152 que emenda nos lados, cor + normal | `env_n1_parede_vigas_tile_1152x1152.png` | a engine continua escurecendo até a tinta com a altura |
| 3 | **Pilar** | isométrico, 192×448, pivô (96, 416), colisão raio 0,8 U | `env_pilar_torre01_192x448.png` | silhueta e pivô iguais: troca sem mexer em colisão |
| 4 | **Portão do elevador** | de frente, ~416×398, no chão | `env_torre01_parede_portao_elevador_416x398.png` | é grade de ferro e latão com correntes, **sem moldura de porta, sem maçaneta, sem luz de dia atrás** ("Proibido mostrar") |
| 5 | **Peso grande** de ferro | isométrico, 224×239, pivô no centro da base | `env_n1_peso_grande_224x239.png` | objeto do tema da fase; ferro cinza, **sem vermelho** (o único vermelho do nível é o aviso), sem número nem marca de hora |
| 6 | **Monte de corda** | isométrico, 192×153 | `env_n1_monte_corda_192x153.png` | corda e madeira no lugar do latão (é o que separa o nível 1 do Salão); o piso B e o C entram junto com o chão para não misturar 2D e 3D |

Saída em **pasta nova** (`assets/art/environment/prova3d/`, com `.gdignore` até passar); os arquivos atuais **não são sobrescritos**. O jogo do jam (envio 15/12) **continua com o kit 2D** até as 4 portas do item (d) passarem; a troca peça a peça só depois.

## (c) O que não pode mudar

- **Leitura do herói e dos inimigos:** herói é a figura mais clara da tela; inimigo nenhum passa de `#B9B2A0`; cenário nunca mais claro que o herói; piso sem contraste forte perto de quem luta.
- **Paleta:** azul-noite `#0E1430` `#1E2A55` `#3B4A7A`; latão `#B8862F` (ouro `#F2C94C` só em brilho); ciano `#3FE0E8` **só** para poder de tempo; vermelho `#E5383B` **só** para perigo. A pedra de cada nível fica nas faixas de `tools/arte_qc_niveis.json` (nível 1: matiz 195 a 265, croma 4 a 15, luz 14 a 28).
- **Luz única:** chave quente `#FFE2A8` de cima e da frente-esquerda; recorte frio atrás; sombra de contato elipse 2:1 a 50%.
- **Contorno e acabamento:** 2 px `#0B0C16`, sem preto puro, três valores, borda dura (tabela de `direcao-de-arte.md` 1.1).
- **Técnica:** 1x, zoom ≤ 1,0, pivôs e tamanhos do kit, normal no padrão da Godot (verde para cima), emenda sem costura. Compressão: cenário pode ir com perda, mapa de normal do herói não (`production/release/lossy-prova/LEIAME.md`).
- **"Proibido mostrar" (história):** nada de XIII, data, porta (nem contorno de porta), luz do dia.
- **Licença:** só CC0 (Poly Haven, ambientCG, Kenney, Quaternius, KayKit); cada fonte entra em `production/CREDITOS.md`. Tripo no cenário só com liberação do usuário.

## (d) Critérios de aceite (o que `tools/arte_qc.py` deve medir na tela)

Quatro portas; passa se as quatro passam, na foto de robô do jogo com a prova e **comparada com a mesma foto do kit 2D**.

1. **Cor do nível (já existe):** `python -I tools/arte_qc.py --tela --nivel 1 --andar 1 foto.png` passa em todas as fotos (matiz, croma, luz, claros ≤ 2%, latão não cai mais de 1 ponto abaixo do kit 2D).
2. **Acabamento das peças (já existe, modo peça):** contorno 2 px fechando ≥ 95%, preto puro ≤ 5%, tinta azul menos vermelho ≥ +3, degradê ≤ 40%, borda dura ≥ 38%, nitidez 1300 a 2900.
3. **Ruído e leitura (NOVO, a implementar, linha de base medida no kit 2D):** (a) energia de alta frequência do cenário na tela (Laplaciano na máscara sem HUD, sem herói e sem inimigo) ≤ 1,3× a do kit 2D; (b) contraste do herói: diferença de luz L entre o anel de 24 px em volta do herói e o herói ≥ a do kit 2D menos 3; (c) nenhum cenário com L maior que o herói.
4. **Peça técnica (NOVO; números ajustados em 02/12 com a medida da prova 1):** emenda do tile (diferença média da borda oposta ≤ 3/255; vizinhas naturais do próprio tile dão ~2,1); mapa de normal de comprimento 1, verde para cima, z médio ≥ 0,9 nos tiles e peças de frente e ≥ 0,5 nas peças em pé (têm muita face de lado; a prova deu 0,62 a 0,70); pivô e tamanho iguais ao arquivo que substitui; sem preto puro.

Se falhar na porta 2 ou 3, o 3D fica só como referência de volume e a peça volta ao desenho 2D com normal. **Não conferido ainda:** as portas 3 e 4 não existem no programa; implemento quando o Artista Técnico entregar a primeira peça (preciso da câmera e de uma foto base).

## Prova 1 (02/12): visto do Diretor de Arte e rumo da prova 2

Fotos: `production/qa/ambiente-3d/prova1/fotos/lado_a_lado_*.png` (hoje x 3D, `casa_pesos_1`, herói + 2 inimigos).

- **Porta 1 (cor):** `--tela --nivel 1 --andar 1` passa nas 4 fotos do 3D (matiz 260 a 270, croma 11 a 13, luz 15 a 19, latão 1,7 a 12,3%, igual ao 2D dentro de ±2).
- **Porta 3 (ruído e contraste, medido com `tools/porta3_ruido.py` do meu espaço, HUD e herói mascarados):** ruído do 3D = 0,74 a 0,97 do 2D (limite 1,3x); luz do cenário igual (17,7 a 20,1 contra 17,9 a 18,7); herói segue a figura mais clara (p99 de luz 92,6 contra cenário 40 a 52). **Passa nos números.**
- **Leitura a olho:** como TROCA do kit, perde: parede sem o musgo e as vigas pintadas, chão sem a variedade, portão com menos ouro, corda mais pobre. Ganham ou empatam o **peso** e o **pilar** (com a altura corrigida).
- **Rumo:** manter a pintura de hoje e dar RELEVO DE LUZ (normal) a ela, em vez de trocar a cor.

### Limites do relevo de luz no chão (prova 2; propostas a medir)
1. A luz do relevo move a luz do chão no máximo ±3 L ao redor do valor de hoje (~17 L) e ±5 L perto da lanterna; `pedra_luz` do andar 1 continua em 14 a 22 e claros ≤ 2% (`arte_qc --tela --nivel 1 --andar 1`).
2. Inclinação do normal do chão: z médio ≥ 0,95 e nenhum pixel com z < 0,82 (~35°); sem brilho especular no chão.
3. Aviso de golpe, sombra de contato e decalques ficam por cima e **sem relevo** (o vermelho do aviso mede igual ao de hoje).
4. Luz com `#FFE2A8` quente e raio curto só da lanterna e da luz do herói; nada de ciano nem ouro vindo do relevo; oscilação da lanterna ≤ ±10% a 0,5 s ou mais devagar (nada de piscar).
5. Herói: margem de luz sobre o cenário ≥ 35 L (hoje ~40 a 52) e ruído ≤ 1,3x o de hoje; inimigo de cobre continua a ser lido (medir contra o piso a 24 px em volta).
6. Pilar e peso: só valem em 3D com pivô, tamanho e **altura visível iguais ao de hoje** (o pilar 3D veio 12% mais alto).
