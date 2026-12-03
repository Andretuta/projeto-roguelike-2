# Direção de arte: Torre das Horas (primeira versão jogável)

Dono: [2] Diretor de Arte · 29/11/2026 · rota leve (substitui a art bible por enquanto).
Base: `design/game-brief.md` e `design/combate-e-cartas.md` (inimigos, golpes do herói, naipes e vagas; os nomes lá são provisórios). Palavras do usuário: "DESENHO A MAO ISOMETRICA COM 2D ILUSTRADO E UM EFEITO 3D BEM DEFINITO". Referência: Hades.
Estado: **estilo aprovado em 29/11/2026** (decisão passada pelo chefe): o quadro B, tinta pesada, com os personagens na escala do quadro C. A referência visual de tudo o que for produzido é `assets/art/concept/concept_quadroestilo_b_tinta_1920x1080.png`; a escala é a de `concept_quadroestilo_c_tinta_escala_real_1920x1080.png`. O quadro A (pintado) fica arquivado como alternativa.

**Retrabalho de 29/11/2026, pedido pelo usuário:** "o campo de area tem que ser maior que nem em hades tem que ter mais direcao artistica de uma torre onde vai ter a cena de subir a camera acompanhando e etc a arena esta muito pequena". O estilo B, o herói e a moldura das cartas ficam. Mudam: a sala vira um kit de peças para salas maiores que a tela (seção 5), a torre ganha identidade e progressão de andares (seção 6), entra a cena de subida (seção 7) e a arte passa a ser feita sem gastar créditos (seção 8). Tamanhos de sala e câmera: [2] Game Designer, `design/combate-e-cartas.md`, seção 6. Regra técnica das peças: [2] Diretor Técnico, `production/TIME.md`, itens "Chão, mundo e câmera", "Cenário modular" e "Cena de subida".

## 1. Estilo em palavras

**Frase-guia:** gravura a tinta pintada à mão, com volume de escultura. No quadro aprovado isso quer dizer: contorno grosso de pincel, sombras em manchas sólidas de tinta, cor chapada em dois ou três tons de borda dura, e a frente da sala aberta, sem mureta na frente dos personagens.

- **Traço:** desenho à mão, linha com peso variável (grossa por fora, fina por dentro). Nada de linha vetorial uniforme.
- **Contorno:** tinta azul-preta `#0B0C16`, nunca preto puro. **Uma caneta só: 2 px no tamanho final (1x, 1080p), em personagens, peças de esqueleto e cenário, de qualquer tamanho de figura** (do Tique ao Mestre do Pêndulo: a grossura da caneta não cresce com o boneco, senão a tela mistura "pixels" de tamanhos diferentes). Dentro da figura, linhas de detalhe de 1 px. O cenário tem o mesmo 2 px, com menos contraste, para os personagens saltarem. **Esclarecimento de 30/11/2026 (item 6 do controle de qualidade):** a primeira versão deste guia dizia "4 a 5 px por fora" para personagens. Isso vale para a imagem **gerada** a cerca de 2,2 vezes a altura final (regra de gerar grande e reduzir, seção 8): reduzida para a altura final, dá os 2 px. O que o `tools/arte_qc.py` mede é o tamanho final, e o herói, o Atirador e o cenário já medem 2 px.
- **Como nasce o "efeito 3D bem definido":**
  1. **Três valores por superfície** (luz, base, sombra) com borda dura, mais **manchas de tinta** sólidas nas dobras e por baixo (25 a 35% da figura). Sem degradê suave.
  2. **Uma luz só, sempre igual:** luz principal quente (`#FFE2A8`) vinda de cima e da frente-esquerda. Nos personagens, a luz é pintada quase de cima (cabeça, ombros e topo dos braços claros), para o sprite poder ser espelhado sem a luz "trocar de lado".
  3. **Luz de recorte fria** (ciano-azulada) na borda de trás de cada personagem: separa a figura do fundo.
  4. **Regra das três faces no cenário:** topo claro, face esquerda média, face direita escura. Sombras projetadas curtas, para baixo e para a direita.
  5. **Sombra de contato:** elipse 2:1 de tinta a 50% sob tudo que pisa no chão.
  6. **Profundidade por camadas:** objetos de frente escuros e sem detalhe; fundo distante mais azul e com menos contraste; engrenagens gigantes girando devagar atrás do piso.
- **Hierarquia do olhar:** herói (figura mais clara da tela) > avisos de golpe > inimigos > cartas e prêmios > cenário.
- **Evitar:** pixel art; degradê de aerógrafo; textura fotográfica; luz vindo de lados diferentes; piso tão detalhado que esconde inimigo; vermelho ou ciano usados como enfeite; contorno colorido brilhante.
- **Depois, não agora:** mapas de normal com luz 2D dinâmica (trabalho do technical-artist). Fica fora da primeira versão.

**Contorno em tinta azul-escura, nunca preto puro (30/11/2026, medição do [2] Artista Técnico, aceita pelo Diretor de Arte).** O traço do herói tem a mesma grossura do cenário (2 px); o que pesava era o preto puro. Toda arte nova de personagem e de peça de esqueleto pede contorno na tinta do jogo `#0B0C16` (azul quase preto), sem preto `#000000` e sem auréola clara. Na engine, o shader de ator já troca o preto da arte por essa tinta (`lighting.ink` e `ink_mix` em `assets/data/actor_sprites.json`); a regra vale para a arte nascer certa. Ajuste de luz do herói no salão (30/11/2026): ambiente `5a6cae` com mistura 0,9 (o casaco no lado escuro fica em torno de `#646E96`, cinza-azulado), `light_gain` 2,0 (2,6 estourava o casaco em branco perto de qualquer luz), `rim_gain` 3,8 e `key_rim` 1,0 (a luz quente marca a borda, não o corpo), `rim_dark` 0,3.

### 1.1 Acabamento único dos bonecos (30/11/2026, fechado pelo [2] Diretor de Arte)

Do controle de qualidade (`production/FERRAMENTAS.md`, seção 10): três bonecos tinham três acabamentos (herói com preto puro, Corda-Curta com 3 px, mole e marrom, Atirador duro). **Valem para todo boneco novo, antes de os 14 inimigos novos serem desenhados.** A régua é o herói (`idle`) e os números abaixo estão em `REGRAS` do `tools/arte_qc.py`; a arte nova que não passa não entra no jogo nem vai ao usuário.

| Medida (programa) | Valor que vale | Alvo | Medido hoje (depois do conserto de bancada) |
|---|---|---|---|
| Contorno (`contorno_px`) | **2 px, exato**, fecha a figura em ≥ 95% | 2 px | herói, Atirador e Corda-Curta: 2 px |
| Preto puro na tinta | ≤ 5% | 0% | herói 0 a 2%, Corda-Curta 0% |
| Tinta, azul menos vermelho | ≥ +3 (a `#0B0C16` dá +11; marrom dá negativo) | +6 a +8 | 3,6 a 7,9 |
| Nitidez (`nitidez`) | 1300 a 2900 | 1500 a 2500 | herói 1460 a 2360, Corda-Curta 1740 a 2210, Atirador 2280 a 2770 |
| Degradê suave | ≤ 40% | 15 a 30% | 15 a 31% |
| Borda dura | ≥ 38% | 45 a 80% | 41 a 83% |
| Margem de cada quadro | ≥ 2 px transparentes | — | 9 a 27 px |

Textura do sombreado (decisão): **três valores por superfície em manchas de borda dura, sem granulado fino e sem textura de foto**. É o granulado fino que deixa a figura mole, e é o que o programa pega pela nitidez e pelo degradê. Rebites, painéis e costuras do **objeto** (o barril do Corda-Curta) são detalhe de desenho e valem; o que não vale é o sombreado "areado". Com essa régua o Corda-Curta antigo (nitidez 650 a 1030) era mole, e o herói da corrida (nitidez 2940 e 3370) era duro.

Como se aplica: o herói e o Corda-Curta atuais ganharam um conserto de bancada (`tools/arte_conserta.py`, que nunca sobrescreve: grava em `production/qa/arte-qc/consertos/` e quem aplica, o [2] Artista Técnico, move o original para `antigo/`); a arte nova nasce já assim, e o pedido ao Ilustrador leva as três linhas do acabamento (contorno, tinta, nada de granulado). O que o programa **não** vê continua sendo olho: direção da luz, anatomia, silhueta de longe.

## 2. Paleta e o papel de cada cor

Proporção na tela: **azul-noite de 60 a 75%, latão de 6 a 12%, o resto acentos** (madeira, tapete, luz quente, janelas). **Correção de 30/11/2026:** o "60% azul e 30% latão" do primeiro rascunho nunca foi o que o quadro aprovado mostra (o quadro B mede 86% de azul e 4% de latão; o alvo do Salão por dentro, 74% e 8,5%). A régua é o alvo, e o que se mede é a **pedra**: mediana de croma Lab de 14 a 21 e de luz L de 16 a 22. O jogo estava em croma 30 a 33 e luz 8 a 13 (azul quase o dobro de saturado e metade da luz); `python -I tools/arte_qc.py --tela captura.png` confere (croma ≤ 26, luz ≥ 14, latão ≥ 6%). Mudança sobre o palpite do brief: **o latão é acento do cenário, não a base**. Piso e paredes são de pedra azul-noite com trilhos, engrenagens e incrustações de latão; um piso todo dourado engoliria os inimigos e a interface.

| Papel | Cores | Regra |
|---|---|---|
| Cenário (base) | azul-noite `#0E1430`, `#1E2A55`, ardósia iluminada `#3B4A7A` | Pouca saturação; nunca mais claro que o herói. |
| Cenário (torre) | latão escuro `#6B4A1E`, latão `#B8862F`, ouro `#F2C94C` (só brilhos) | Mecanismos, molduras, portas. |
| Herói | marfim `#F4EAD5`, azul-marinho `#232B5C`, acento ciano na arma | A silhueta mais clara do jogo. |
| Inimigos | ferro `#4A4F5C`, cobre queimado `#A5522A`, olhos ou núcleo em vermelho | Mais escuros que o herói, mais quentes que o piso. |
| Perigo | vermelho `#E5383B` | Na arena, vermelho só quer dizer "isto vai te machucar": aviso de golpe, área de dano, projétil. A área vermelha no chão tem o tamanho exato do golpe. |
| Tempo | ciano `#3FE0E8`, brilho `#C9FBFF` | Só para poder de tempo: rastro da esquiva, câmera lenta, efeito de carta. |
| Golpes do herói | branco-marfim `#F4EAD5` com fio ciano | Corte do ataque, anel da Badalada e rastro da esquiva. Quando há carta na vaga (Ataque, Especial ou Esquiva), o efeito daquela vaga ganha a cor do naipe da carta. |
| Cartas (naipes) | Pressa `#FF9F1C` · Pausa `#3FE0E8` · Eco `#9B6BFF` · Ferrugem `#5FBF7A` (azinhavre, a ferrugem verde do latão) | Cada naipe tem cor **e** ícone de forma própria; nunca só a cor. A Ferrugem é verde de propósito: laranja se confundiria com Pressa e com o perigo. |
| UI | painel `#0E1430` a 88%, borda latão `#B8862F`, texto marfim `#F4EAD5`, vida `#E5383B` | Texto mínimo de 22 px em 1080p. **Fontes decididas em 30/11/2026:** Cinzel (Bold) nos títulos e nos números do HUD ("Andar 1", vida, título da carta) e Alegreya Sans (Regular e Bold) no texto corrido. As duas são SIL Open Font License 1.1 (conferido no repositório `google/fonts`: `ofl/cinzel/OFL.txt` e `ofl/alegreyasans/OFL.txt`; uso comercial livre, vale embutir no jogo, o crédito vai em `production/CREDITOS.md`; a OFL só proíbe vender a fonte sozinha). Arquivos no mesmo repositório: `ofl/cinzel/Cinzel[wght].ttf`, `ofl/alegreyasans/AlegreyaSans-Regular.ttf` e `-Bold.ttf`, para `assets/fonts/`. Quem baixa e liga no tema da interface é o [2] Programador Líder (`assets/fonts/` está vazia hoje e o HUD usa a fonte padrão da engine). |

## 3. Câmera e medidas

Números confirmados pelo [2] Diretor Técnico em 29/11/2026, com os ajustes dele já incluídos aqui e na seção 4.

- **Ângulo:** isométrico 2:1 (losango com largura igual a duas vezes a altura). **A câmera segue o herói** (desde o retrabalho de 29/11/2026): ele nunca passa de 20% da tela a partir do centro, e a câmera adianta um pouco na direção da mira. Zoom 1,0 nas salas comuns e 0,85 no Mostrador; nunca acima de 1,0, porque a arte é 1x e borraria.
- **Resolução base:** 1920×1080 (16:9). Arte feita em 1x para 1080p, filtro linear (não é pixel art). A tela escala inteira mantendo 16:9, com faixas pretas em monitor de outra proporção. Com zoom 1,0 a tela mostra uma janela de 30 U de largura por 34 U de altura de chão. A janela de teste abre em 1280×720.
- **Tile lógico:** losango de 128×64 px, só como régua de design e colisão. O piso é uma textura que se repete, desenhada vista de cima (seção 5).
- **Unidade do Game Designer (U):** o combate é medido em U no plano do chão, com 1 U = 64 px antes da projeção. Com a projeção 2:1, na tela 1 U mede 64 px na horizontal e 32 px na vertical; um círculo de raio R vira uma elipse de 128R × 64R px; o losango de 128×64 tem 2 U de ponta a ponta. Conversão confirmada pelo [2] Diretor Técnico; a fórmula oficial está em `production/TIME.md`, seção "Técnico", item "Chão e tela". A altura não é achatada: personagens e paredes são pixel direto.
- **Salas** (números do Game Designer): **Salão** de 44×30 U, a sala padrão (piso de 3349×1674 px, 1,7 tela de largura; a tela mostra 68% dele); **Galeria** de 56×22 U (3530×1765 px); **Mostrador**, a sala do guardião, um círculo de raio 18 U (2304×1152 px); **Antecâmara** de 20×12 U, o pé da torre, sem combate. Em todas: duas paredes ao fundo, duas bordas abertas na frente para o vão da torre, entrada embaixo e saídas nas paredes do fundo. Avançar é sempre subir na tela.
- **Antecâmara:** é a sala de 20×12 U já pintada, sem retoque. Cabe inteira na tela, com a câmera parada: losango de 1448×724 px, cantos do piso na imagem em (779, 238) no topo, (1684, 690) à direita, (1141, 962) embaixo e (236, 510) à esquerda. Nessa pintura as paredes do fundo têm de 190 a 280 px de altura, contando a capa de pedra.
- **Paredes das salas novas:** face de 256 px na fileira da base (1,8 vez o herói) e, acima dela, a parede continua subindo e escurece até a tinta. Não há capa no topo: a parede de uma torre não acaba na altura da tela.
- **Tamanhos na tela:** herói com 144 px de altura (13% da tela); Corda-Curta com 112 px; Atirador de Ponteiros com 136 px; depois, Pêndulo com cerca de 200 px e Cuco-Bomba com cerca de 80 px.
- **Pivô:** nos pés, no ponto de contato com o chão: centro horizontal do quadro, 32 px acima da base, no mesmo pixel em todos os quadros do mesmo personagem. Vale para personagens e objetos.
- **Direções:** 4 diagonais. Desenhamos 2 (`se` de frente, `ne` de costas) e a engine espelha para `sw` e `nw`. O corte da arma é um efeito separado que gira livre até o ângulo do mouse. Subir para 8 direções depois não muda os nomes.
- **Animação:** `corrida` e `andar` a 12 quadros por segundo; `idle` a 6 (uma respiração por segundo; a 12 o herói parece ofegante). Golpes não têm duração fixa: os tempos são botões de ajuste do Game Designer e as cartas os mudam, então a tira só define as poses e a engine toca cada fase (preparo, ativo, recuperação) no tempo dos dados.
- **Ordem de profundidade, de trás para a frente:** (1) fundo com paralaxe, em três camadas; (2) bordas da plataforma; (3) paredes do fundo; (4) piso; (5) decalques, avisos de golpe e sombras; (6) camada ordenada por Y pelo pivô dos pés: personagens, pilares, objetos; (7) objetos de frente, que ficam meio transparentes quando cobrem herói, inimigo ou aviso; (8) efeitos; (9) silhuetas da frente (correntes e vigas, só nas bordas da tela); (10) HUD.

## 4. Specs dos primeiros assets

Formato geral: PNG RGBA de 8 bits, sRGB, fundo transparente, alfa normal (não pré-multiplicado). Cada animação é uma tira horizontal, uma por direção. Nome: `[categoria]_[nome]_[animação]_[direção]_[tamanho do quadro].png`, só com minúsculas, números e `_`, sem acento nem espaço. Pastas (já criadas): `assets/art/characters/` (herói e inimigos), `environment/`, `ui/`, `vfx/`. Placeholder leva `_ph` antes da extensão.

Regras técnicas do [2] Diretor Técnico:
- Nenhum lado de textura passa de 4096 px. Se uma tira passar, vira grade com mais linhas e o mesmo tamanho de quadro.
- Pelo menos 2 px transparentes em toda a borda de cada quadro, para o quadro vizinho não vazar.
- Orçamento provisório: herói com até 160 quadros no total, cada tipo de inimigo com até 80. Os números abaixo cabem com folga.

**Herói**: quadro de 256×256, pivô em (128, 224). Arquivos `char_heroi_[animação]_[se|ne]_256.png`.

| Animação | Quadros | Nota |
|---|---|---|
| `idle` | 6, em laço | respiração |
| `corrida` | 8, em laço | `se` refeita pose por pose em 29/11/2026 e escolhida pelo chefe: `char_heroi_corrida_se_256.png`. É um passo de 4 poses (1 contato, 2 passagem com o pé recolhido, 3 joelho à frente, 4 passada aberta, 4 px fora do chão), tocado duas vezes; no segundo passo os quadros 6 e 7 são as poses de pernas trocadas do lote 8b (passagem com o punho baixo e joelho de lá à frente). As outras duas poses do lote 8b não entraram: o contato e a passada vieram 15 a 18 px mais baixos, e o herói mancaria. Corpo com 141 a 144 px, pé de apoio na linha do chão, espada para trás. Cada pose veio numa imagem própria (a ferramenta obedece à pose numa imagem só, não numa lista dentro de uma folha) e o traço foi engrossado na bancada antes de reduzir. Limite: a figura desenhada sozinha sai um pouco mais esguia que a das folhas. A corrida anterior (galope, com a mesma perna sempre à frente) está em `assets/art/concept/antigo_char_heroi_corrida_se_256_galope.png`. Provas: `assets/art/concept/prova_heroi_corrida_se_r3_compara.gif` e `prova_heroi_corrida_se_r3_folha.png` |
| `ataque1` | 4 | golpe 1 do combo: 1 preparo, 2 ativo, 3 e 4 recuperação |
| `ataque2` | 4 | golpe 2, de volta pelo outro lado; mesmas fases. `se` feita em 29/11/2026: `char_heroi_ataque2_se_256.png` (1 preparo embaixo à esquerda, 2 corte estendido à direita, 3 a espada segue por cima até o alto à esquerda, 4 volta à guarda) |
| `ataque3` | 6 | golpe 3, o forte: 1 e 2 preparo, 3 ativo, 4 a 6 recuperação; pose mais larga e avanço do corpo. `se` feita em 29/11/2026: `char_heroi_ataque3_se_256.png`, uma estocada longa (a ponta da espada chega a 124 px à frente do pivô) |
| `especial` | 6 | Badalada, golpe em círculo: 1 e 2 preparo, 3 ativo, 4 a 6 recuperação; o anel no chão é efeito à parte |
| `esquiva` | 4 | 1 partida, 2 e 3 deslize, 4 chegada; o rastro é efeito da engine. Pode cortar qualquer golpe, então não há quadro de transição. `se` feita em 29/11/2026: `char_heroi_esquiva_se_256.png`, deslize rasteiro com uma perna esticada |
| `dano` | 3 | o piscar da invencibilidade é da engine |
| `morte` | 10, só `se` | `char_heroi_morte_se_256.png` |

Total: 92 quadros em 17 tiras. A maior tira mede 2560×256.

**Feitas em 29/11/2026 (teste de animação, aprovado):** `char_heroi_idle_se_256.png` e `char_heroi_ataque1_se_256.png`, em `assets/art/characters/`. Elas fixam o desenho do herói: cabelo branco espetado, casaco marfim de duas abas, cinto com fivela de engrenagem, calça azul-marinho, botas e luvas marrons, e uma espada fina em forma de ponteiro (pomo em anel de latão, lâmina escura, ponta ciano em seta). Toda tira nova do herói usa essas duas como referência.

**Herói refeito na proporção nova (29/11/2026).** O idle e o `ataque1` antigos vieram do Higgsfield e tinham cabeça menor e corpo mais comprido que os golpes feitos depois pelo [2] Ilustrador; na troca de animação a cabeça mudava de tamanho. O chefe decidiu que a proporção oficial é a dos golpes novos. Feito: `char_heroi_ataque1_se_256.png` novo (4 quadros, mesmo movimento do antigo) e `char_heroi_idle_se_256.png` novo (6 quadros): o idle é o último quadro do `ataque1` com a respiração feita na bancada por deformação leve (o peito sobe 1,6 px e alarga 1,2%), então o rosto e o traço não mudam entre quadros e o golpe volta exatamente para a pose de espera. A corrida provisória foi ampliada para a mesma proporção (144 px de altura de corpo). As tiras antigas estão guardadas em `assets/art/concept/antigo_char_heroi_idle_se_256.png` e `antigo_char_heroi_ataque1_se_256.png`. Provas: `assets/art/concept/prova_heroi_conjunto_se_folha.png` (as seis animações na mesma escala) e `prova_heroi_conjunto_se_encadeado.gif` (idle, ataque1, ataque2, ataque3, idle). Regra para as próximas tiras: a referência do personagem é `assets/art/concept/brutos-ilustrador/ref_heroi_proporcao_nova_1536x1024.png`, e a figura em pé mede de 140 a 146 px.

**Outras direções do herói (liberadas pelo chefe em 29/11/2026).** Conferido o que sai por espelhamento: a `sw` é a `se` espelhada na horizontal, quadro por quadro, e a `nw` será a `ne` espelhada. Como o pivô fica no centro horizontal do quadro (x = 128 de 256), o espelho da engine (`flip_h`) cai no mesmo ponto dos pés: não há arquivo `sw` nem `nw`. O que muda no espelho e foi aceito: a espada passa para a outra mão e a mecha ciano do cabelo troca de lado; a luz não troca, porque nos personagens ela é pintada quase de cima (seção 2). Só a `ne` (de costas, em três quartos) precisa de desenho novo: mesmas seis animações, mesmos números de quadros, mesmo quadro de 256 e mesmo pivô, com a referência `ref_heroi_proporcao_nova_1536x1024.png` e uma referência de costas feita primeiro (`ref_heroi_ne_1536x1024.png`).

**Herói de costas, direção `ne` (30/11/2026).** Seis tiras em `assets/art/characters/`, mesmo quadro de 256, mesmo pivô e mesmo número de quadros da `se`: `char_heroi_idle_ne_256.png` (6; o quadro 4 do ataque1 com a respiração feita na bancada), `_corrida_ne_` (8), `_ataque1_ne_` (4), `_ataque2_ne_` (4), `_ataque3_ne_` (6) e `_esquiva_ne_` (4). A escala foi igualada pelo tamanho do tufo ciano do cabelo, que a `se` e a `ne` têm; a figura em pé mede 146 px. Limites: (1) na corrida, as poses de passagem foram refeitas (lote 10b) para a espada ficar sempre na mão direita; a mão livre dessas duas poses saiu aberta em vez de punho; (2) os dois passos da corrida são idênticos; (3) no ataque1 e no ataque2 a espada muda de mão entre quadros, como já acontece nos golpes de ida e volta da `se`; (4) esquiva e ataque3 não foram conferidos no jogo. Provas: `assets/art/concept/prova_heroi_conjunto_ne_folha.png`, `prova_heroi_conjunto_ne_encadeado.gif` e `prova_heroi_corrida_ne.gif`.

**Corda-Curta** (corpo a corpo, sala 1): autômato de corda baixo e redondo, com uma chave grande nas costas e um braço maior que o outro. Cobre queimado (puxado para o marrom, não para o vermelho), 112 px de altura. **Desde 29/11/2026 o quadro e o pivô são os do herói:** 256×256, pivô em (128, 224), para a engine usar o mesmo carregador e nenhuma pose correr risco de corte. Arquivos `char_cordacurta_[animação]_[se|ne]_256.png`. O olho é âmbar apagado; ele e as garras só ficam vermelhos (`#E5383B`) no fim do `aviso` e no quadro ativo do `ataque`. Feito em 30/11/2026 (lote 11); `andar` com 4 quadros e `brecha` com 3.

| Animação | Quadros | Nota |
|---|---|---|
| `idle` | 4, em laço | a chave gira devagar |
| `andar` | 6, em laço | |
| `aviso` | 4 | ergue o braço grande; o quadro 4 é a pose travada, que a engine segura e faz piscar |
| `ataque` | 4 | patada em arco: 1 ativo, 2 a 4 recuperação |
| `brecha` | 4, em laço | sem corda depois do golpe: corpo caído, chave parada. É a hora de bater, tem que ser lida de longe |
| `dano` | 2 | |
| `morte` | 6, só `se` | desmonta em peças |

Total: 54 quadros em 13 tiras.

**Atirador de Ponteiros** (à distância, sala 1): autômato alto e fino, cabeça de mostrador de relógio, um braço que é uma besta carregada de ponteiros. Ferro escuro com mostrador de latão, 136 px de altura. A silhueta fina e alta é o contrário da do Corda-Curta de propósito. **Desde 29/11/2026 o quadro e o pivô são os do herói:** 256×256, pivô em (128, 224). Arquivos `char_atirador_[animação]_[se|ne]_256.png`. O centro do mostrador é âmbar apagado; ele e a ponta do ponteiro carregado só ficam vermelhos no fim do `aviso`. Feito em 30/11/2026 (lote 11), com o ferro 20% mais claro que o pedido para não sumir no piso azul-noite; `andar` com 4 quadros.

| Animação | Quadros | Nota |
|---|---|---|
| `idle` | 4, em laço | |
| `andar` | 6, em laço | serve para avançar e para recuar |
| `aviso` | 4 | mira; o quadro 4 é a pose travada, que a engine segura e faz piscar. A linha vermelha é da engine |
| `ataque` | 3 | disparo e coice |
| `dano` | 2 | |
| `morte` | 6, só `se` | |

Total: 44 quadros em 11 tiras. O projétil é `vfx_projetil_ponteiro_64.png`: 1 quadro de 64×64, um ponteiro vermelho de 56×16 px apontando para a direita, que a engine gira.

**Depois da sala 1** (specs completas quando entrarem na produção):
- **Pêndulo** (bruto, investida, sala 3 em diante): o maior inimigo comum, cerca de 200 px num quadro de 320×320, pivô em (160, 288); corpo maciço com um peso de pêndulo como aríete. Além do básico, precisa de `aviso` recuando, `investida` em laço e `tonto`.
- **Cuco-Bomba** (explode, sala 4 em diante): o menor, cerca de 80 px num quadro de 128×128, pivô em (64, 96); relógio cuco com pernas. Precisa de `inchar` (o aviso) e de uma explosão de 282×141 px no chão.

Em todos, `aviso` é o golpe anunciado: pose bem lida, piscar e a área vermelha no chão.

**Sala da torre:** as salas de combate são montadas com o kit da seção 5. A pintura única `env_sala_torre01_piso_1920x1080.png` (piso de 20×12 U e paredes do fundo com a porta) deixa de ser sala de combate e vira a Antecâmara. `env_fundo_torre_longe_1920x1080.png` (vazio azul-noite com névoa e engrenagens distantes) e `env_engrenagem_grande_512.png` (engrenagem de frente, que a engine gira) continuam em todas as salas e na subida. O pilar muda de 128×320 para 192×448 (seção 5).

**Setas de borda** (pedidas pelo Game Designer para o que está fora da tela): triângulo desenhado pela engine, sem arquivo, com contorno de tinta `#0B0C16` de 3 px. Cobre queimado `#A5522A` para inimigo e onda surgindo (pulsa durante o aviso de 0,8 s); ouro `#F2C94C` para porta e elevador com a sala limpa. Nunca vermelho: vermelho é só golpe.

**Efeitos** (`vfx_`). Os de chão (cortes, anel, patada) são desenhados vistos de cima, a 64 px por U e sem achatar; a engine gira para o ângulo do golpe e achata a altura pela metade, para deitarem no piso.

| Arquivo | Quadro | Quadros | Conteúdo |
|---|---|---|---|
| `vfx_corte_heroi_leve_256.png` | 256×256 | 4 | arco de 120° com 102 px de raio, apontando para a direita; golpes 1 e 2 (no 2, espelhado) |
| `vfx_corte_heroi_forte_320.png` | 320×320 | 5 | arco de 160° com 128 px de raio; golpe 3 |
| `vfx_badalada_anel_384.png` | 384×384 | 6 | anel que cresce até 154 px de raio, com forma de onda de sino |
| `vfx_patada_cordacurta_256.png` | 256×256 | 3 | arco de 100° com 122 px de raio, vermelho |
| `vfx_impacto_128.png` | 128×128 | 4 | faísca de acerto |
| `vfx_sombra_contato_128x64.png` | 128×64 | 1 | elipse de sombra |

Avisos de golpe (arco, linha, faixa e círculo vermelhos) e o rastro da esquiva são formas desenhadas pela engine no tamanho exato dos dados, sem arquivo.

**Moldura das cartas** (**feita**, em `assets/art/ui/`): carta na proporção 2:3, mostrada no tamanho do arquivo, 480×720, na escolha de 3 (três cartas com 60 px de vão ocupam 1560 px). Mudou em relação à primeira versão desta página, que previa 360×540: no tamanho cheio o texto de 22 px cabe em 5 linhas.

| Arquivo | Tamanho | Conteúdo |
|---|---|---|
| `ui_carta_moldura_base_480x720.png` | 480×720 | moldura de latão sobre azul-noite, com a janela da arte transparente; a faixa do título e a gema vêm brancas |
| `ui_carta_moldura_faixa_480x720.png` | 480×720 | só a faixa do título e a gema, em branco; a engine desenha por cima da base, pintada com a cor do naipe |
| `ui_carta_naipe_[pressa\|pausa\|eco\|ferrugem]_96.png` | 96×96 | ícone do naipe em branco com contorno de tinta; a engine pinta com a cor do naipe. Formas: seta dupla, pausa num aro, espiral, engrenagem rachada |
| `ui_carta_vaga_[ataque\|especial\|esquiva]_64.png` | 64×64 | ícone da vaga em branco com contorno; a engine pinta de marfim. Formas: espada, sino, bota com asa |
| `ui_carta_nivel_pino_24.png` | 24×24 | pino de nível, branco, que a engine pinta de ouro e acende (até 3) |
| `ui_carta_verso_480x720.png` | 480×720 | verso com mostrador de relógio sem números |
| `ui_carta_arte_[id]_392x256.png` | 392×256 | ilustração da carta, **ainda não feita**; `id` é o do Game Designer, como `pressa_ataque`. São 12; o passo 2 usa 6 |

Zonas medidas na moldura pronta, em pixels do arquivo de 480×720 (ordem de desenho: arte, base, faixa pintada, ícones, texto):

| Zona | Onde | Como usar |
|---|---|---|
| Arte | 392×256 com o canto em (44, 83) | fica atrás da moldura; a janela visível mede 376×240 |
| Naipe | centro (80, 110) | ícone do naipe reduzido para 72×72 |
| Vaga | centro (407, 110) | ícone da vaga reduzido para 46×46 |
| Título | faixa de x 70 a 410, y 356 a 402 | 28 a 32 px, em tinta escura `#0B0C16` (a faixa é clara nas quatro cores), centrado |
| Nível | centros (173, 433), (239, 433) e (304, 433) | um pino de 24×24 por nível |
| Descrição | painel de x 52 a 427, y 470 a 623 | 22 px em marfim, margem de 12 px, até 5 linhas |
| Gema | centro (240, 669) | já pintada pela faixa |

A carta de combo (passo 4) usa a mesma moldura, com a faixa dividida nas cores dos dois naipes. Montagem de exemplo com as quatro cores: `assets/art/concept/prova_carta_montada.png`.

## 5. Kit modular da sala

Regra do [2] Diretor Técnico (ADR-0002): **superfície plana é desenhada sem perspectiva, a 64 px por U, e a engine projeta; só o que tem volume é desenhado já em isométrico.** Na prática: piso e decalques são vistos de cima; parede, borda, porta e janela são vistas de frente, com a base da imagem na linha do chão; pilar, lanterna e grade são desenhados em isométrico. Para a arte isso é bom: ninguém precisa acertar o ângulo 2:1 nas peças que emendam, e uma textura serve às duas paredes e às duas bordas (a engine espelha e escurece a da direita).

Um kit por andar, com o nome no arquivo: `torre01`, `torre02`, `torre03`. Salas do mesmo andar usam o mesmo kit e mudam forma, decalques, enfeites e objetos. Arquivos em `assets/art/environment/`. Peça provisória leva `_ph` no fim do nome; a definitiva entra com o nome da spec.

**Kit do `torre01`, pronto em 29/11/2026.** Tudo abaixo foi desenhado pelo [2] Ilustrador (lotes 1, 2 e 3, 18 imagens, sem custo), aprovado e acabado na bancada, e está em `assets/art/environment/`. O tamanho no nome é o tamanho real do arquivo. Os brutos ficam em `assets/art/concept/brutos-ilustrador/`.

| Peça | Como é desenhada | Arquivo | Como entra na sala |
|---|---|---|---|
| Piso A, lajes grandes | de cima, emenda nos 4 lados | `env_torre01_piso_tile_1024.png` | textura base do chão, repetida (16×16 U por repetição). Desde 29/11/2026 os tiles A e B não têm mais a junta reta a cada 8 U: cada emenda é coberta por outra cópia do desenho, recortada pelas juntas das lajes (mesmo nome e tamanho de arquivo; a Godot só reimporta). O C fica como estava, porque o recorte quebra os fios de latão; ele só aparece em zonas pequenas |
| Piso B, lajes pequenas e gastas | de cima, emenda nos 4 lados | `env_torre01_piso_b_tile_1024.png` | zonas com polígono próprio: faixa irregular de até 3 U junto às duas paredes, remendos soltos e o meio-fio de 1 U nas duas bordas abertas (a 80% de brilho) |
| Piso C, lajes com filetes de latão | de cima, emenda nos 4 lados | `env_torre01_piso_c_tile_1024.png` | miolo livre de 16×12 U e o entorno do elevador |
| Medalhão | de cima, transparente | `env_torre01_decal_medalhao_640.png` | mostrador de 10 U no centro da sala |
| Placa do elevador | de cima, transparente | `env_torre01_decal_elevador_512.png` | 8×8 U encostada na parede do fundo; a seta aponta para o portão |
| Decalques pequenos | de cima, transparentes | `env_torre01_decal_rachadura_a_160.png`, `_b_` e `_c_`; `env_torre01_decal_oleo_a_160.png` e `_b_`; `env_torre01_decal_azinhavre_a_160.png` e `_b_`; `env_torre01_decal_arrasto_a_160.png`; `env_torre01_decal_ralo_a_128.png` | espalhados com semente fixa (regras abaixo); no Salão, 30 |
| Parede lisa | de frente, emenda nos 4 lados | `env_torre01_parede_lisa_tile_1152x256.png` | repete para os lados e para cima, cada fileira deslocada; a engine escurece até a tinta entre 330 e 1150 px de altura |
| Rodapé de latão | de frente, emenda nos lados | `env_torre01_parede_rodape_512x46.png` | no pé da parede |
| Friso entalhado | de frente, emenda nos lados | `env_torre01_parede_friso_512x40.png` | base a 224 px do chão; repete a 748 px |
| Cano com braçadeiras | de frente, emenda nos lados | `env_torre01_parede_cano_512x48.png` | base a 406 px do chão |
| Pilastra | de frente, emenda em cima e embaixo | `env_torre01_parede_pilastra_tile_84x978.png` | sobe a parede inteira; uma a cada 6 a 10 U e nas pontas |
| Corrente | de frente, emenda em cima e embaixo | `env_torre01_parede_corrente_tile_30x393.png` | desce a parede inteira até atrás do rodapé; em silhueta, serve às camadas do meio e da frente do fundo |
| Janela alta | de frente, transparente | `env_torre01_parede_janela_256x512.png` e `env_torre01_parede_janela_vao_256x512.png` | base a 150 px do chão. O vão vai atrás da moldura, pintado com o céu da hora (hora I: de `#24336E` em cima a `#6F8AD6` embaixo) e não escurece com a parede |
| Mecanismos chapados (substituídos) | de frente, transparentes | `env_torre01_parede_mecanismo_a_256.png` (engrenagem com mancal) e `env_torre01_parede_mecanismo_b_256.png` (guincho com contrapeso) | **deixam de valer**: entram as partes com volume, descritas logo abaixo da tabela |
| Estandarte e placa de mostradores | de frente, transparentes | `env_torre01_parede_estandarte_150x272.png`, `env_torre01_parede_placa_124x230.png` | base a 200 px e a 120 px do chão. A placa chapada **deixa de valer** quando o painel em partes entrar |
| Porta de saída | de frente, transparente | `env_torre01_parede_porta_264x338.png` | no chão. Substitui a `env_torre01_parede_porta_320x256.png`, recortada da sala antiga |
| Portão do elevador | de frente, transparente | `env_torre01_parede_portao_elevador_416x398.png` | no chão, atrás da placa |
| Pilar em pé | isométrico, ordenado por Y | `env_pilar_torre01_192x448.png` | pivô em (96, 416); colisão em círculo de raio 0,8 U |
| Lanterna de parede | isométrica, para a parede que desce para a direita | `env_torre01_lanterna_braco_74x77.png` e `env_torre01_lanterna_corpo_67x97.png` (a inteira, `env_torre01_lanterna_84x150.png`, deixa de valer) | centro a 168 px do chão; espelhada na outra parede. O corpo balança pendurado no braço. O brilho é sprite aditivo da engine, `#FFE2A8` |
| Objetos em pé | isométricos, ordenados por Y, sem colisão | `env_braseiro_torre01_78x128.png`, `env_caixote_torre01_106x118.png`, `env_engrenagem_caida_torre01_122x150.png`, `env_contrapeso_torre01_94x120.png` (com um pedaço de corrente partida), `env_automato_sentado_torre01_93x108.png`, `env_automato_caido_torre01_106x98.png` (os dois em bronze apagado e frio desde a revisão das capturas do Salão: sucata não pode ter o cobre vivo do Corda-Curta nem chegar perto do vermelho de perigo) | pivô no centro da base, 14 px acima do fim da imagem; só a até 2 U das paredes e nas pontas da plataforma |
| Borda da plataforma | de frente, emenda nos lados | `env_torre01_borda_tile_1024x512.png` | faixa de latão rebitada em cima, pedra com vigas de ferro, e a pedra escurece até virar tinta na linha 489; daí para baixo a engine continua com tinta. Substitui a `env_torre01_borda_tile_1024x256_ph.png`, que era a face da laje antiga |
| Ponta de parede e sombras | formas da engine | sem arquivo | ponta: faixa escura de 1 U de espessura no fim de cada parede. Sombra de contato: tinta a 50% até 0,45 U da parede e a 25% até 1 U. Sombra curta sob pilares e objetos |

Todas as peças planas de parede têm o pivô no centro da base. A parede da esquerda é a mesma arte espelhada, a 78% de brilho. Provisórios que deixam de valer e podem sair do projeto quando a cena não usar mais: `env_torre01_piso_tile_2464x1456_ph.png`, `env_torre01_parede_tile_1024x256_ph.png`, `env_torre01_parede_tile_b_1536x256_ph.png`, `env_torre01_decal_engrenagem_128_ph.png`, `env_torre01_lanterna_96x128_ph.png` e `env_torre01_parede_porta_320x256.png`.

**Mecanismos de parede em partes, com volume (29/11/2026).** O usuário viu o Salão e disse que as engrenagens "parecem 2d travada na parede". A resposta é desenhar cada mecanismo **de frente e em partes soltas**, e deixar a engine dar o volume: cada parte fica a uma distância da parede, a roda ganha espessura, projeta sombra, tem um eixo que sai da parede e gira. A parede do kit nunca teve mecanismo pintado, então não sobra versão antiga por baixo e não é preciso faixa de parede limpa.

Regras das partes (combinadas com o [2] Programador Líder):
- Vista exatamente de frente, sem perspectiva, fundo transparente, pelo menos 4 px vazios em toda a volta, alfa cheia no metal, sem brilho nem sombra projetada pintados.
- **Luz neutra**: o sombreado é em anel, igual em toda a volta, porque a peça gira. A luz de verdade vem do mapa de normais (`_n`, padrão da Godot, verde para cima; chanfro nas bordas e nos dentes, miolo plano), que a engine gira junto com a peça.
- A engine faz por código, sem arquivo: o afastamento da parede (dado em `assets/data/scenery_kits.json`), a espessura (lateral em `#3A2810` com contorno de tinta), a sombra projetada (a alfa da própria peça, borrada), o trecho de eixo entre a parede e a roda, o giro e a paralaxe.
- Ordem de trás para a frente: suporte, sombra, coroa, cubo, eixo. Na montagem de bancada usei: suporte a 4 px da parede; face da coroa a 36 px, com 14 px de espessura; cubo a 44 px; eixo a 50 px.

| Engrenagem | Dentes | Quadro | Diâmetro primitivo | Diâmetro externo | Arquivos (`env_torre01_mec_engrenagem_<g/m/p>_...`) |
|---|---|---|---|---|---|
| g, 6 raios e aro rebitado | 22 | 256 | 220 px | 240 px | `_g_coroa_256.png`, `_g_coroa_n_256.png`, `_g_cubo_80.png`, `_g_cubo_n_80.png`, `_g_eixo_48.png` (porca), `_g_suporte_160.png` (losango com rolamento) |
| m, disco com 5 furos | 16 | 192 | 160 px | 180 px | `_m_coroa_192.png`, `_m_coroa_n_192.png`, `_m_cubo_64.png`, `_m_cubo_n_64.png`, `_m_eixo_48.png` (ponta com pino), `_m_suporte_168.png` (anel de 3 orelhas) |
| p, cruz de 4 braços | 10 | 128 | 100 px | 120 px | `_p_coroa_128.png`, `_p_coroa_n_128.png`, `_p_cubo_56.png`, `_p_cubo_n_56.png`, `_p_eixo_32.png` (ponta quadrada), `_p_suporte_192.png` (braço em L, com o cotovelo no centro) |

Todas têm o pivô no centro do quadro, que é o centro de giro. As três usam o mesmo módulo (10 px de diâmetro por dente), então **engrenam entre si**: distância entre centros g–m 190 px, m–p 130 px, g–p 160 px. Em todo arquivo há um dente apontando para a direita (ângulo 0). Giro: velocidade2 = −velocidade1 × N1/N2. Fase, com φ = ângulo da linha que vai do centro da 1 ao centro da 2: ângulo2 = φ + π − π/N2 − (ângulo1 − φ) × N1/N2. O número de dentes, a largura do dente (metade do passo) e a simetria são garantidos pela bancada (`tools/mec.py` na pasta do Diretor de Arte): ela pega o dente mais típico da pintura e o repete em volta do centro, e faz o mesmo com um setor do miolo.

| Parte | Arquivo | Pivô (px no arquivo) | Como entra |
|---|---|---|---|
| Guincho, base | `env_torre01_mec_guincho_base_265x94.png` | (132,5; 33): centro da linha dos mancais | presa na parede; mancais em x = 45 e x = 221 |
| Guincho, tambor parado | `env_torre01_mec_guincho_tambor_189x102.png` | centro | versão simples: o tambor inteiro, sem rolar |
| Guincho, tambor que rola | `env_torre01_mec_guincho_tambor_corrente_tile_135x84.png` + `env_torre01_mec_guincho_tambor_moldura_189x102.png` | centro da moldura | a corrente emenda em cima e embaixo e rola na vertical entre x = 27 e x = 162 da moldura; a moldura (flanges, sombra do cilindro e fios de tinta) vai por cima |
| Guincho, manivela | `env_torre01_mec_guincho_manivela_143x106.png` | (25,1; 80,8): centro do cubo redondo | gira; a peça mais à frente, sobre o mancal da direita (88,5 px à direita do centro da base) |
| Guincho, contrapeso | `env_torre01_mec_guincho_contrapeso_89x96.png` | (44,4; 18,7): furo da argola | pendurado na `env_torre01_parede_corrente_tile_30x393.png` a 60%, que desce do tambor; sobe e desce |
| Painel, chapa | `env_torre01_mec_painel_chapa_169x305.png` | centro | presa na parede; rebaixos em (84; 101), (52; 214) e (116; 214) |
| Painel, mostradores | `env_torre01_mec_painel_mostrador_g_136.png`, `env_torre01_mec_painel_mostrador_p_64.png` | centro | afastados da chapa, cobrindo o aro do rebaixo: o grande a (−0,5; −51,5) do centro da chapa, os pequenos a (−32,5; +61,5) e (+31,5; +61,5) |
| Painel, ponteiros | `env_torre01_mec_painel_ponteiro_g_19x58.png`, `env_torre01_mec_painel_ponteiro_p_13x31.png` | (9,6; 48,5) e (6,6; 24,4): furo da base | no centro de cada mostrador, um pouco à frente; a engine balança. Ponta para cima no arquivo |
| Painel, volante | `env_torre01_mec_painel_volante_96.png` | centro | gira devagar; solto na parede ou sobre o cano |
| Lanterna, braço | `env_torre01_lanterna_braco_74x77.png` | (17; 64): onde o corpo pendura | preso na parede, desenhado na frente do elo |
| Lanterna, corpo | `env_torre01_lanterna_corpo_67x97.png` | (34; 3): elo de cima | balança; centro do vidro (para o brilho) 59 px abaixo do pivô |

Onde a receita do Salão diz "mecanismo A" entra um trem de engrenagens (g + m + p, ou só g + p); onde diz "mecanismo B", o guincho; onde diz "placa", o painel. Deixam de valer, e podem sair do projeto quando a cena não usar mais: `env_torre01_parede_mecanismo_a_256.png`, `env_torre01_parede_mecanismo_b_256.png`, `env_torre01_parede_placa_124x230.png` e `env_torre01_lanterna_84x150.png`.

Provas em `assets/art/concept/`: `prova_mecanismos_partes_folha.png` (todas as partes, com tamanho e pivô), `prova_mecanismos_partes_montagem.png` (montagem de bancada sobre a parede do kit, em dois instantes do giro) e `prova_mecanismos_partes_giro.gif`. A montagem imita o volume de frente; a captura de verdade é a do jogo, do Programador Líder.

Limites conhecidos destas partes: (1) o guincho não fecha como máquina de verdade: a manivela gira no plano da parede e o tambor rola deitado; lê bem, mas não é mecânica correta; (2) o contrapeso e a manivela foram pintados com um pouco de volume próprio (facetas, cano redondo), não chapados; (3) o mapa de normais só sabe da silhueta e das linhas de tinta: dá chanfro em bordas, dentes, furos e frisos, não o relevo dos rebites; se ficar pobre, o Programador resolve por código; (4) cubo, eixo e suporte ficaram como pintados, com sombreado leve que não é perfeitamente igual em toda a volta (some no tamanho do jogo); (5) a lanterna continua em isométrico (é peça de volume) e só serve espelhada na outra parede, como antes.

**Receita do Salão da prova** (44×30 U; posição em U ao longo de cada parede, a partir do canto do fundo):
- Parede que desce para a direita: mecanismo A 3; janela 9; porta 13; placa 17; portão do elevador 22; estandarte 27; porta 33; mecanismo B 36,5; janela 41. Pilastras em 0, 11, 15, 29, 30,8 e 43,6. Correntes em 5, 19,2, 24,8 e 38,6. Lanternas em 6, 15,5, 28,5 e 38.
- Parede que desce para a esquerda: mecanismo B 3; janela 8; porta 13; estandarte 19; mecanismo A 22,5; janela 27. Pilastras em 0,7, 10,5, 16, 24,6 e 29,6. Correntes em 5,2 e 20,6. Lanternas em 5,5, 17 e 26,5.
- Pilares em (10; 7,5), (34; 7,5), (9; 22,5), (33; 23,5) e (22; 25,5). Elevador com centro em (22; 4). Medalhão em (22; 15).
- Objetos: braseiros em (2; 2), (42,4; 28,4) e (2,2; 28,3); caixotes em (41,6; 1,8), (1,9; 10,6) e (15,6; 1,7); engrenagens caídas em (1,6; 23,5) e (30,2; 1,6).
- Luz: poça quente sob cada lanterna (raio de 4,2 U, 20%); mancha fria no chão diante de cada janela (2,2×6,5 U, 16%); cor do andar `#DCE6FF` multiplicando o cenário.

**Ritmo das paredes:** um enfeite a cada 8 U (mecanismo, janela, lanterna), nunca dois iguais seguidos; portas de saída com 12 U ou mais entre elas; o elevador de 8×8 U encostado na parede do fundo, com a placa no chão e o portão na parede atrás dele.

**Variedade de superfície** (pedido do usuário em 29/11/2026: "a arena tem que ser mais polida tem que ter mais texturas"). Um kit que só se repete fica uniforme. A variedade vem das camadas abaixo, dentro dos limites do Diretor Técnico (60 sprites de cenário e 40 decalques por sala). O que já existe está na tabela de cima; o resto da lista é para os próximos lotes.

| Camada | O que é | Nome e tamanho |
|---|---|---|
| Piso em 3 texturas | A, lajes grandes (a base); B, lajes pequenas e gastas; C, lajes com incrustação de latão. B e C entram em zonas com polígono próprio: miolo, faixa junto às paredes, entorno do elevador | `env_torre01_piso_tile_1024.png`, `env_torre01_piso_b_tile_1024.png`, `env_torre01_piso_c_tile_1024.png` |
| Remendos de piso | manchas grandes de outro calçamento, com a borda irregular seguindo as juntas, para quebrar a repetição | `env_torre01_decal_remendo_a_512.png` e `_b_` |
| Faixa de borda do piso | meio-fio com friso de latão ao longo das quatro bordas; de cima, emenda no comprimento | `env_torre01_piso_faixa_512x64.png` |
| Decalques pequenos | rachaduras (3), manchas de óleo (2), azinhavre e ferrugem (2), marcas de arrasto de engrenagem (2), ralo, números de relógio de I a XII em latão, engrenagem embutida (3 tamanhos), trilho reto e curvo | `env_torre01_decal_<nome>_<tamanho>.png`, de 128 a 256 |
| Medalhão | um mostrador grande embutido no miolo da sala | `env_torre01_decal_medalhao_1024.png` |
| Arremates de parede | rodapé de latão; friso na emenda dos 256 px; cano horizontal com braçadeiras. De frente, emendam nos lados | `env_torre01_parede_rodape_512x46.png`, `env_torre01_parede_friso_512x40.png`, `env_torre01_parede_cano_512x48.png` |
| Enfeites de parede | 3 mecanismos diferentes, janela alta, placa rebitada, nicho, estandarte com o símbolo do relógio, corrente pendurada | `env_torre01_parede_<nome>_<LxA>.png` |
| Objetos em pé | pilar (2 variações), braseiro de pé, caixote de peças, engrenagem caída e encostada, contrapeso pousado, autômato desligado | `env_<nome>_<LxA>.png`, pivô nos pés |
| Luz e movimento (engine) | poça de luz quente sob cada lanterna (aditiva), luz fria de recorte, poeira, faíscas e vapor | partículas pequenas e de borda dura, como o estilo: poeira em pontos marfim de 2 a 4 px; faísca em traço curto de ouro; vapor em sopro chapado (`vfx_vapor_128.png`, 4 quadros, pedido ao Ilustrador) |

- **Regra de densidade** (o que "polido" quer dizer aqui): em qualquer tela do Salão aparecem ao mesmo tempo pelo menos 2 texturas de piso, 3 decalques diferentes, 1 arremate e 1 enfeite de parede, 1 objeto em pé e 1 coisa se movendo no fundo.
- **Sem padrão à vista:** semente fixa por sala; decalques giram em passos de 90° e espelham; a mesma peça nunca fica a menos de 6 U de outra igual.
- **Sem atrapalhar a luta:** objetos sem colisão ficam a até 2 U das paredes e nas pontas da plataforma, fora do miolo livre do Game Designer; no miolo, só decalques. Nenhum decalque usa vermelho ou ciano, e só o latão fino pode ser mais claro que `#3B4A7A`.

**Fundo, em três camadas** (fatores de paralaxe do Diretor Técnico):
- **Longe (0,1):** `env_fundo_torre_longe_1920x1080.png`, ampliada 1,2 vez pela engine. A engine escurece a metade de cima até a tinta (o alto do vão é escuro, a névoa clara fica embaixo) e pinta a névoa com a cor da hora (seção 6).
- **Meio (0,3):** engrenagens gigantes girando (a peça de 512 ampliada de 1,2 a 2,6 vezes, com 20 a 35% de opacidade, uma volta a cada 40 a 90 s, vizinhas em sentidos opostos); os andares de baixo (a pintura da Antecâmara reduzida a 28 a 40% e misturada com 55 a 70% de `#1E2A55`, uma cópia por andar já subido); o pêndulo gigante, quando existir.
- **Frente (1,3):** correntes e vigas em silhueta de tinta, só nas bordas da tela, nunca sobre o miolo do combate.

**Leitura do combate:** vale a hierarquia da seção 1. O piso fica mais escuro e menos saturado que o herói; latão só nas paredes e em decalques finos; nada de ouro em área grande do piso; aviso vermelho sempre por cima dos decalques.

**Provas** em `assets/art/concept/`. Com o kit novo (a que vale): `prova_salao_v2_visao_geral.png` (o Salão inteiro de 44×30 U, com o retângulo da tela) e, no que a câmera mostra em 1:1, `prova_salao_v2_camera_centro.png`, `_camera_fundo.png`, `_camera_elevador.png`, `_camera_canto.png` e `_camera_borda.png`. São montagens de bancada que imitam a engine (projeção, ordem por Y, luz aditiva, paralaxe de 0,1, 0,3 e 1,3); servem de alvo visual para a cena da Godot. As três `prova_salao_*.png` sem `v2` são a primeira prova, só com recortes, e ficam como registro.

**Salão por dentro de um prédio (30/11/2026, pedido do usuário; vale no lugar do "vão com borda" desta seção).** O usuário viu a plataforma "flutuando": agora o piso vai até o pé de quatro paredes e fora dele não existe vão, só parede e a massa do prédio. Regras (a técnica é do ADR-0002, revisão 1, e de `production/TIME.md`):
- **Paredes do fundo** (altas, 18 U = 1152 px): peça única `env_torre01_parede_alta_[a|b]_tile_1152x1152.png`, pedra com tijolo à mostra, reboco caindo, placas e duas cintas de latão (uma a 2/3 da altura, outra a 2 U do chão). Emenda só dos lados. O pé tem 64 px de pedra lisa para o rodapé do kit entrar por cima. A engine escurece de cima para baixo (de 560 a 1150 px) até a tinta; por isso a peça não tem degradê próprio. `b` é outro recorte da mesma imagem, espelhado; alternar `a` e `b`.
- **Paredes da frente** (as duas que a câmera vê de fora): cortadas, como decidiu o Diretor Técnico: a 160 px de altura (aceita 128 a 192), com o tampo (`env_torre01_tampo_tile_1024x96.png`, 1,5 U de espessura, lajes claras vistas de cima com um friso de latão na beira de dentro, em cima) e a massa do prédio (`env_torre01_massa_tile_512.png`) abaixo. Sem enfeite, janela, porta nem mecanismo. Isto **substitui** a ideia de cortar a 384 px com cornija, combinada antes com o [2] Programador Líder: a cornija não foi feita. A parede da frente não precisa de peça de parede nenhuma; só tampo, massa e uma quina em pé em cada canto (`env_torre01_quina_128x488.png`, isométrica, pivô nos pés da coluna: centro do quadro em x, a 12 px da base em y).
- **Janelas** (até 6 por sala, só nas paredes do fundo): moldura `env_torre01_parede_janela_alta_moldura_320x588.png` (vidro vazado, só os caixilhos de latão ficam) por cima de um sprite de vista na abertura: retângulo (62, 56, 195 × 481) dentro da moldura, com a textura `env_torre01_vista_tile_512.png` (emenda dos lados, a engine anda de 5 a 10% da câmera). `env_torre01_parede_janela_alta_320x588.png` é a mesma janela com a vista já pintada no vidro: serve de reserva e para a prova. O arco e o capitel cobrem os cantos do retângulo de vista, como o ADR pede.
- **Parapeito da frente, revisão (30/11/2026, o chefe comparou a captura com a imagem-alvo):** o tampo de faixa contínua parecia beirada de mesa e a massa chapada não tinha face. Entram duas peças que **substituem** `env_torre01_tampo_tile_1024x96.png` (mantido, sem uso): `env_torre01_tampo_blocos_tile_1024x96.png`, o topo visto de cima em 10 blocos de 80 a 128 px (1 a 2 U), cada um com chanfro, junta de tinta e friso de latão na beira de dentro; e `env_torre01_parede_frente_arcos_tile_768x448.png`, a face: fiada de blocos de topo com placas de latão nas juntas, seis arcos em relevo com guarnição de latão e pedra fechada no fundo, degradê até a tinta no pé (a engine não precisa escurecer essa peça; abaixo dela entra a massa). Emenda dos lados nas placas de latão; 12 U de largura. A face vai com o topo na linha do corte e o tampo por cima dela.
- **Teto:** faixa `env_torre01_teto_viga_tile_1024x256.png` (vigas de ferro e madeira, emenda dos lados, o pé dela some em 60 px de transparência), 1 peça no alto da tela com paralaxe baixa, e de 3 a 4 lustres `env_torre01_lustre_283x320.png` (o gancho no alto do quadro, pivô em (141, 0); a engine balança). A luz vem das chamas: brilho aditivo de latão quente (#F2C94C) a 18% em volta de cada lanterna.
- **Onde ficam os lustres (30/11/2026, pedido do chefe depois de ver o lustre translúcido sobre o herói):** no máximo 2 lustres grandes por sala, e o gancho de cada um (o ponto do chão sob ele) a até 3 U de uma parede do fundo ou de um canto de fundo, nunca no miolo livre de combate nem a menos de 6 U do elevador ou de uma porta. O lustre pende alto (a base dele a 5 U ou mais acima do chão), de modo que na tela ele cobre a parede e não o piso onde se luta; quando a câmera o puser sobre alguém, a opacidade do lustre cai (0,35 para 0,15 sobre o herói). A poça de luz quente no chão continua sob cada lustre. No alvo (`alvo_salao_interior_2688x1520.png`) os lustres pendem perto das paredes e dos cantos, nunca no meio do chão. Lustre no meio do Salão, como na captura de 30/11 (`camera-1-lustre.png`), é erro de receita, não de arte.
- **Mais textura no piso:** além de `piso_tile`, `piso_b_tile` e `piso_c_tile`, entram `env_torre01_piso_laje_tile_1024.png` (lajes gastas e um caminho mais claro; usar como trilha, não espalhado, porque a faixa clara se repete a cada 16 U), `env_torre01_piso_chapa_tile_1024.png` (ferro rebitado com tiras de latão e grades de ventilação; 16 U cobrem 3 × 3 células) e `env_torre01_piso_madeira_tile_1024.png` (tábuas azul-noite com pregos e placas de latão). Mais a passadeira `env_torre01_decal_passadeira_256x1280.png` (bordô apagado, não vermelho de perigo; gira em passos de 90°).
- **Enfeites das paredes do fundo:** pilastra alta `env_torre01_parede_pilastra_alta_260x1152.png` (vista de frente, pivô centro-baixo, de 4 a 6 por parede) e lanterna de parede `env_torre01_parede_lanterna_192x242.png` (vela acesa; pivô na chapa, à esquerda). O que a engine escurece em cima vale também para elas.
- **Cores:** as peças saíram do Higgsfield mais claras e frias que o kit; foram baixadas na bancada para o tom do kit (pedra `#1E2A55` a `#3B4A7A`, latão `#B8862F`). O vermelho continua só de perigo.
- **Origem e custo:** 13 imagens do Higgsfield (GPT Image 2.6, 2 K), 26 dos 50 créditos aprovados, tudo em `production/CREDITOS.md`. Prova da parede do fundo montada na bancada: `assets/art/concept/prova_salao_interior_pecas_parede_1920x1080.png`. Imagem-alvo: `assets/art/concept/alvo_salao_interior_2688x1520.png`.
- **Limites:** o lustre e as lanternas são retratos de frente (a engine não os gira); a faixa clara da laje repete; a quina e a pilastra não foram desenhadas junto com a parede, então a luz delas vem da esquerda (como a do kit) mas a sombra no chão é da engine.

## 6. Identidade de torre

**Imagem-guia:** a torre é um relógio oco e gigantesco. No meio fica o **vão**, por onde passa o mecanismo inteiro: correntes com contrapesos, o trem de engrenagens e um pêndulo do tamanho de um prédio. Cada sala é **fechada** (decisão do usuário de 30/11/2026: piso até as paredes, nada flutuando): uma casa da máquina dentro da torre, e o vão só aparece pelas janelas e na subida de elevador. No nível 5 o pêndulo passa por uma fenda no chão e no teto de uma sala fechada e comprida. Quando o dia volta, as casas de cada nível giram como o tambor de uma caixinha de música e cada porta passa a dar em outra sala (`design/narrativa.md`). O jogador não vê uma sala com enfeite de relógio: vê que está dentro da máquina, e que ela continua para cima e para baixo.

O que faz sentir a torre:
1. **Vertical em toda tela.** Paredes que sobem até sumir no escuro; correntes e trilhos que atravessam a tela de cima a baixo; nunca um teto.
2. **O vão à vista nas janelas e na subida** (as bordas da frente são parapeito fechado, não abertas). Lá embaixo aparecem os andares já subidos, cada vez menores e mais azuis: um a mais a cada subida. É o medidor de altura do jogo.
3. **A máquina nunca para.** Em toda sala alguma coisa grande se move devagar no fundo: engrenagens, o pêndulo cruzando, contrapesos subindo e descendo. Movimento lento e regular, no ritmo de um tique-taque (a combinar com o [2] Diretor de Áudio). Nada que pisque ou dispute atenção com os avisos.
4. **Cada andar é uma hora.** A cor da luz e da névoa muda de andar para andar, o número do andar aparece em algarismo romano na parede do vão e no HUD, e o ponteiro da torre avança uma hora a cada subida.
5. **O mecanismo muda conforme sobe,** na ordem de um relógio de torre de verdade: o pêndulo embaixo, depois pesos e correntes, depois o trem de engrenagens, e no alto o mostrador visto por dentro.
6. **Janelas altas e estreitas** nas paredes do fundo, com o vão aceso na cor do céu daquela hora e um facho de luz chapado descendo pelo piso (forma da engine, mistura aditiva fraca). Mostram que existe um lado de fora, cada vez mais longe.

**Atenção (30/11/2026): a tabela abaixo é a proposta antiga de um bloco de 5 lugares, e fica só como histórico.** Os seis níveis que valem (Casa dos Pesos, Casa das Molas, Casa dos Sinos, A Oficina, Câmara do Pêndulo, Salão da Meia-Noite), com cor, luz e lista de arte, estão em `design/niveis-visual.md`. A arena do Vigia, no pé da torre, é redonda, com um mostrador no piso e o IV marcado, **sem** vidro gigante nem "bloco lá embaixo"; o relógio grande visto por dentro é só do nível 6.

**Progressão do primeiro bloco, proposta antiga** (Antecâmara, 3 andares de 3 salas e Mostrador):

| Lugar | Hora | Tema e mecanismo | Luz do cenário (`modulate`) | Névoa do fundo | No vão |
|---|---|---|---|---|---|
| Antecâmara | meia-noite | Pé do pêndulo. A pintura pronta; o peso do pêndulo passa enorme, rente à plataforma | neutra (a pintura como está) | `#1E2A55` | nada embaixo, tudo em cima |
| Andar 1, kit `torre01` | I | Casa dos pesos: correntes, contrapesos e guinchos (as bobinas que já existem nas paredes) | fria, `#DCE6FF` | `#1E2A55` | 1 andar embaixo; a haste do pêndulo |
| Andar 2, kit `torre02` | II | Trem de engrenagens: engrenagens gigantes rentes à plataforma, e outras girando encostadas nas paredes | lilás, `#E8DCFF` | `#2A2A66` | 2 andares; engrenagens maiores e mais perto |
| Andar 3, kit `torre03` | III | Escape: a âncora que bate e solta a roda, o tique-taque à vista; as primeiras frestas de luz vindo do alto | rosada, `#FFE9DC` | `#3B4A7A` | 3 andares; luz descendo de cima |
| Mostrador (guardião; **corrigido em 30/11/2026**) | IV, o primeiro clarão | Arena redonda no pé da torre, com o mostrador no piso e o IV marcado; a sombra dos ponteiros varre o piso. **Sem** vidro gigante e **sem** "bloco lá embaixo" (isso é do nível 6) | dourada pálida, `#FFF0D0` | `#4A5A8A`, com clarão `#FFE2A8` na janela | só pelas janelas |

Regras da progressão:
- A base azul-noite e a proporção 60/30/10 da seção 2 não mudam. A cor da hora é um tom leve aplicado só ao cenário; herói, inimigos, avisos e HUD não recebem esse tom.
- Mesmo no clarão do Mostrador, nada no cenário fica mais claro que o herói, e a luz dourada não usa o laranja da Pressa nem o vermelho do perigo.
- Para caber na produção, os kits `torre02` e `torre03` começam como o `torre01` com outra luz e outros enfeites. Textura própria de piso e parede para eles só depois de o `torre01` estar completo.
- No Mostrador, o piso é o tile do kit num polígono redondo, mais decalques grandes vistos de cima (aro, números, ponteiros), sem imagem única.
- As horas e os temas dos andares são proposta da arte, para dar ordem à luz e ao mecanismo. Não mudam regra nem pilar; a narrativa pode trocar os nomes. Aceitos pelo chefe em 29/11/2026 como proposta provisória: a arte segue com eles e a narrativa revisa depois.

## 7. Cena de subida

Regras do Game Designer: acontece 4 vezes no bloco, dura 5 s (7 s na última), o herói continua jogando no elevador de 8×8 U, a vida sobe +25 e, depois de vista uma vez, a cena pode ser pulada. Truque do Diretor Técnico: ninguém sobe; elevador e herói ficam parados e o cenário desce em camadas. O que a câmera mostra:

| # | Tempo | Momento | O que se vê |
|---|---|---|---|
| 1 | 0,0 a 0,6 s | Engate | O portão fecha atrás do herói. As correntes esticam, o aro da placa do elevador acende em ouro (não em ciano: ciano é poder de tempo) e as lanternas da sala tremem |
| 2 | 0,6 a 1,8 s | A sala fica para trás | A sala desce, acelerando. Por um instante ela aparece inteira, vista de cima, e vira mais um andar pequeno no vão |
| 3 | 1,8 a 3,0 s | O vão | Velocidade de cruzeiro. A parede do vão corre para baixo com trilhos e correntes; engrenagens gigantes giram no meio; o pêndulo cruza a tela uma vez, por trás; vigas em silhueta passam rápidas pela frente |
| 4 | perto de 2,5 s | A hora vira | Passa na parede a placa com o número do andar seguinte. A luz troca da cor da hora antiga para a nova em 0,8 s, e o ponteiro do HUD avança |
| 5 | 3,0 a 3,8 s | A laje | A laje do andar de cima passa em corte: uma faixa de tinta quase preta cobre a tela por dois ou três quadros. É o corte que esconde a troca de sala |
| 6 | 3,8 a 5,0 s | Chegada | A sala nova desce freando e encaixa. As lanternas acendem em fila a partir do elevador, o portão abre e há um andar a mais no vão. Os inimigos esperam 1,5 s |

**Última subida (7 s):** entre os momentos 4 e 5 o vão se abre e o mostrador aparece por baixo, aceso por trás, com a sombra dos ponteiros girando. A laje não cobre a tela: o elevador entra pelo piso do Mostrador.

Peças que a cena exige (R = reaproveita o que existe; E = resolve na engine; I = pedido ao Ilustrador):

| Peça | Tamanho e nome | Marca |
|---|---|---|
| Placa do elevador, vista de cima | 512×512, `env_torre01_decal_elevador_512.png` | I |
| Grade do elevador, de frente (a engine projeta, como parede): um painel que emenda nos lados e um poste de canto | `env_elevador_grade_tile_288x96.png` e `env_elevador_grade_poste_39x133.png`, pivô no centro da base. Os lados do fundo entram antes do herói e os da frente depois, pela ordem em Y | **pronto** (lote 7) |
| Portão do elevador, enfeite de parede | 512×384, `env_torre01_parede_portao_elevador_512x384.png` | I |
| Parede do vão, emenda nos 4 lados, escura | 1024×1024, `env_poco_parede_tile_1024.png` | E primeiro (a parede lisa do kit a 45% de brilho); I depois |
| Trilho do poço, emenda na vertical | `env_poco_trilho_tile_64x192.png` (uma braçadeira por repetição); a corrente é a do kit, `env_torre01_parede_corrente_tile_30x393.png` | **pronto** (lote 7) |
| Engrenagens do meio | `env_engrenagem_grande_512.png` | R |
| Pêndulo: haste e peso, de frente; a engine balança | `env_poco_pendulo_512x1536.png`, pivô em (256; 0), no alto da haste; peso de 508 px de largura. A engine tinge com a cor da névoa do andar | **pronto** (lote 7) |
| Vigas da frente, em silhueta | 2 variações de 1920×256, `env_poco_viga_frente_a_1920x256.png` e `_b_` | E (formas chapadas de tinta); pintadas só se fizer falta |
| Laje do andar em corte | 1920×384, `env_poco_laje_corte_1920x384.png` | E (a borda do kit repetida, com tinta embaixo) |
| A sala antiga vista de cima e o andar a mais no vão | o próprio cenário da sala, reduzido e azulado | R + E |
| Placa do número do andar | `env_poco_placa_andar_260x88.png`, com o campo do meio escuro e vazio; o algarismo romano é texto da engine (fonte Cinzel), em ouro | **pronto** (lote 7) |
| Mostrador e ponteiro da torre no HUD | `ui_hud_torre_mostrador_128.png` (12 marcas, sem números) e `ui_hud_torre_ponteiro_128.png` (pivô no centro do quadro, ponta para cima; a engine gira), em `assets/art/ui/` | **pronto** (lote 7) |
| Fundo distante, troca de luz, brilho do aro, fila de lanternas | sem arquivo | R + E |

## 8. Produção: como a arte é feita e em que ordem

**Como a arte é feita, desde 29/11/2026.** O Higgsfield está suspenso: nada é gerado lá. Ordem de preferência: (1) reaproveitar e recortar o que já existe e resolver na engine (repetição, espelho, cor por código, paralaxe); (2) imagem nova feita pelo [2] Ilustrador, com o GPT Image do ChatGPT, que não gasta créditos. O Diretor de Arte escreve o pedido, aprova ou devolve, e faz o acabamento na bancada. Os gastos antigos estão em `production/CREDITOS.md`.

Caminho de uma peça nova:
1. **Pedido:** o que é, a vista (de cima, de frente ou isométrica), o tamanho final e o tamanho a gerar, o nome do arquivo, as referências e o que evitar.
2. **Bruto:** o Ilustrador grava em `assets/art/concept/brutos-ilustrador/` (a Godot não importa essa pasta), com o nome final mais `_r1`, `_r2` e assim por diante.
3. **Aprovação:** o Diretor de Arte confere o estilo B, a paleta, a vista, as medidas e a ausência de brilho, e aprova ou devolve com a correção.
4. **Acabamento na bancada:** limpeza de borda (alfa abaixo de 40 vira 0; acima de 235 vira 255), recorte, redução para o tamanho final, emenda de textura e alinhamento de pivô. O arquivo final vai para `assets/art/` com o nome da spec.

Regras fixas de todo pedido, aprendidas no teste de parede do Ilustrador (`assets/art/concept/teste_ilustrador_parede.png`: pedra, latão e contorno certos; brilho em volta da peça e perspectiva sem medida, errados):
- Sem brilho, sem halo, sem sombra projetada no fundo. Borda dura. Brilho de lanterna e de janela é da engine.
- Textura plana (piso, parede): preenche o quadro inteiro, com luz uniforme, sem perspectiva, sem vinheta e sem um detalhe único que denuncie a repetição.
- Peça solta: fundo transparente, a peça inteira dentro do quadro, com 5% de folga.
- Gerar com 2 a 3 vezes o tamanho final e reduzir na bancada: o traço fica firme.
- Peça em isométrico: pintar por cima da guia de medidas que vai com o pedido.
- Lotes pequenos, de 4 a 6 imagens. Várias peças pequenas podem ir numa folha só (a bancada recorta), com 60 px de vazio entre elas.
- O que a ferramenta entrega, medido em três lotes: pede-se 1024×1024 e vem 1254×1254; 1536×1024 e 1024×1536 vêm certos; o fundo transparente vem com um halo fraco, que a limpeza de borda tira; a medida e a proporção pedidas não são garantidas (a bancada reduz e encaixa); as bordas das texturas acabam em junta, e a emenda é feita na bancada com quatro versões da mesma imagem (normal, virada e girada) em amarração de tijolo. O lote 3 veio com o latão mais amarelo e a pedra mais cinza que os lotes 1 e 2: a bancada puxa para a paleta (latão a 86%, pedra mais saturada e mais escura, marfim dos mostradores a 62%, porque marfim claro é do herói).

Personagens: cada animação sai numa folha com todos os quadros numa fileira, mais uma figura parada no começo para acertar a escala; depois os quadros são recortados, reduzidos para a altura da spec e alinhados pelo pivô dos pés. As duas tiras prontas do herói são a referência de todas as outras.

**Lista de produção, em ordem de prioridade.** R = reaproveita o que existe; E = resolve na engine; I = pedido ao Ilustrador.

| # | Peça | Marca | Estado |
|---|---|---|---|
| | **A. Salão jogável já, sem imagem nova** | | |
| 1 | Piso do Salão e da Galeria | R | substituído pelo kit definitivo (linhas 11, 15 e 16c) |
| 2 | Paredes, fileira da base | R | substituídas pelo kit definitivo (linhas 10, 13 e 16) |
| 3 | Parede que sobe, ponta de parede, sombra de contato | E | a parede lisa repetida e escurecida até a tinta; ponta e sombras são formas da engine |
| 4 | Bordas abertas da plataforma | R | pronta; pode ficar |
| 5 | Porta de saída | R | substituída pela porta nova do lote 3 |
| 6 | Lanterna e engrenagem de chão | R | substituídas pelo kit definitivo |
| 7 | Fundo: longe, engrenagens girando, andares de baixo | R + E | arquivos prontos; movimento e cor por código |
| 8 | Luz por andar, brilho de lanterna e de janela, setas de borda | E | sem arquivo |
| 9 | Antecâmara | R | a pintura pronta, sem retoque |
| | **B. Kit definitivo do `torre01`** | | |
| 10 | Parede lisa que emenda | I | **pronta** (lote 1) |
| 11 | Piso A, lajes grandes | I | **pronto** (lote 1) |
| 12 | Pilar em pé (o Salão pede de 4 a 6) | I | **pronto** (lote 1) |
| 13 | Arremates de parede: rodapé, friso e cano | I | **prontos** (lote 1) |
| 14 | Decalques pequenos de chão (rachaduras, óleo, azinhavre, arrasto, ralo) | I | **prontos**, 9 (lote 2). Na bancada: o reflexo dourado do óleo virou reflexo frio e o azinhavre foi apagado, para não brigar com o herói |
| 15 | Piso B (lajes pequenas e gastas) | I | **pronto** (lote 2); os remendos são zonas da engine com essa textura |
| 16 | Mecanismos de parede (engrenagem com eixo; guincho com contrapeso) e janela alta (moldura e vão) | I | janela **pronta** (lote 2); os mecanismos chapados do lote 2 foram substituídos pela linha 16e |
| 16e | Mecanismos de parede em partes, com volume: 3 engrenagens que engrenam (coroa, cubo, eixo, suporte, normais), guincho (base, tambor, manivela, contrapeso), painel (chapa, mostradores, ponteiros, volante), lanterna (braço e corpo) | I | **prontos** (lote 5, 5 imagens, sem custo); 32 arquivos em `assets/art/environment/`. O terceiro mecanismo da lista está coberto pelas três engrenagens |
| 16a | Objetos em pé: braseiro, caixote, engrenagem caída; lanterna de parede; pilastra, corrente, estandarte e placa de mostradores | I | **prontos** (lote 3). O contrapeso pousado e os dois autômatos desligados (sentado e caído) vieram no lote 7 |
| 16b | Elevador: placa e portão; porta de saída nova | I | **prontos** (lote 3). A grade veio no lote 7, de frente (painel que emenda e poste) |
| 16c | Piso C e medalhão | I | **prontos** (lote 3). Faixa de borda: resolvida na engine com o piso B. Números soltos e trilhos de latão: não fazem falta, saem da lista |
| 16d | Poça de luz, luz de recorte, poeira e faíscas | E | sem arquivo; o vapor é pedido (lote 4) |
| | **C. Subida** | | |
| 17 | Trilho, pêndulo, placa do andar, mostrador e ponteiro do HUD, borda nova da plataforma | I | **prontos** (lote 7, 5 imagens, sem custo). A parede do vão continua sendo a parede lisa do kit a 45% de brilho |
| 18 | Vigas, laje em corte, troca de luz, fila de lanternas | E | sem arquivo |
| | **D. Personagens e o resto** | | |
| 19 | Herói: `corrida`, resto do combo, Badalada, esquiva, `dano`, `morte` e toda a direção `ne` | I | `se` fechada em 29/11/2026 com idle, corrida, ataque1, ataque2, ataque3 e esquiva. `sw` não tem arquivo: é a `se` espelhada pela engine (prova: `assets/art/concept/prova_heroi_conjunto_sw_folha.png`). `ne` feita em 30/11/2026 (lote 10) com idle, corrida, ataque1, ataque2, ataque3 e esquiva (`char_heroi_*_ne_256.png`); `nw` é a `ne` espelhada pela engine. Faltam Badalada, `dano` e `morte` nas duas direções |
| 20 | Corda-Curta e Atirador de Ponteiros, direção `se`: parado, andar, aviso, ataque, brecha (só o Corda-Curta), dano e morte | I | **prontos** em 30/11/2026 (lote 11): `char_cordacurta_*_se_256.png` (idle 4, andar 4, aviso 4, ataque 4, brecha 3, dano 2, morte 6) e `char_atirador_*_se_256.png` (idle 4, andar 4, aviso 4, ataque 3, dano 2, morte 6). Provas: `prova_cordacurta_se_folha.png`, `prova_atirador_se_folha.png`, os GIFs `_aviso_golpe` e `prova_inimigos_no_piso.png`. Falta a `ne` dos dois |
| 21 | Efeitos (`vfx_`) | E primeiro, I depois | as formas da engine da seção 4 já bastam para jogar |
| 22 | Mostrador: aro, números e ponteiros do piso; vidro do mostrador | E + I | aro e números saem da engine (círculos e texto em Cinzel); o vidro e os ponteiros são pedido |
| 23 | As 12 ilustrações das cartas | I | o passo 2 usa 6 |
| 24 | Textura própria para `torre02` e `torre03`; Pêndulo e Cuco-Bomba | I | por último |
| 25 | Salão por dentro de um prédio: parede alta, janela com vista, tampo, massa, quina, pilastra alta, lanterna de parede, lustre, vigas do teto, 3 pisos novos e passadeira | I (Higgsfield, aprovado pelo usuário) | **prontos** em 30/11/2026, 13 imagens, 26 de 50 créditos; ver a seção 5 e `production/CREDITOS.md` |
| 26 | Bonecos novos (14 inimigos, Cuco-Bomba, Pêndulo e 6 guardiões): revisão de silhueta, famílias, visual da Hora Parada, ordem e pedidos | I (ainda não pedido) | **texto pronto** em 30/11/2026: `design/bonecos-visual.md`. Nada gerado nem enviado; depende da ordem do chefe e do teste do Tripo |
| 27 | Seis níveis: paletas, luz, 23 desenhos novos, regras `arte_qc.py --nivel`, pedido de desenho para o Tripo e tira de amostras | I (ainda não pedido) + B (troca de cor) | **texto e tira prontos** em 30/11/2026: `design/niveis-visual.md`. Nada gerado nem enviado. O vidro do mostrador (linha 22) vale só para o nível 6 |
| 28 | Torre de 3 níveis (Casa dos Pesos, Casa das Molas, Salão): análise das salas, luz por andar, 31 peças trocadas de cor por nível, duas prévias e plano do Higgsfield (12 imagens, 24 créditos, teto 48) | I (Higgsfield, **só com o limite do usuário**) + B | **texto, peças trocadas e prévias prontos** em 30/11/2026: `design/niveis-visual.md` seção 8 e `production/higgsfield-plano-3-niveis.md`. Nada gerado, nada enviado, nenhum crédito gasto |

**O que dá e o que não dá sem imagem nova.**
- **Dá, e está pronto:** o Salão e a Galeria montados no tamanho novo (piso, paredes da base, bordas, porta, lanterna, engrenagem de chão), o fundo em camadas com engrenagens girando e os andares de baixo, a luz por andar, a parede que sobe no escuro, a Antecâmara e boa parte da cena de subida (vigas, laje, troca de luz, pêndulo em silhueta).
- **Dava só como provisório, e já foi trocado pelo kit do Ilustrador:** piso, paredes e pilar. O pêndulo ainda sai como forma chapada da engine.
- **Não dá:** nenhuma animação nova de personagem, os dois inimigos, as ilustrações das cartas e o vidro do mostrador. Tudo isso é imagem nova. (Pilar, janela, elevador e corrente já foram feitos pelo Ilustrador.)
- **Risco em aberto:** a consistência do herói entre quadros foi provada no Higgsfield, com imagens de referência. Com a ferramenta do Ilustrador ainda não foi. Antes de pedir as 15 tiras que faltam, vale um teste: a `corrida` em `se`, com as duas tiras prontas como referência. Aprovado pelo chefe em 29/11/2026, para depois do kit da sala.

**Placeholders dos personagens** (enquanto as tiras não chegam): herói, cápsula marfim de 48×144 com a metade de baixo azul-marinho e um triângulo ciano apontando para onde ele olha; Corda-Curta, gota cobre `#A5522A` de 72×112; Atirador de Ponteiros, retângulo fino ferro `#4A4F5C` de 48×136; os dois com um ponto vermelho no lugar do olho; projétil, traço vermelho de 56×16. Aviso de golpe: forma vermelha no chão, do tamanho do golpe, que enche até ele sair. Corda-Curta na brecha: cor mais apagada. Dano recebido: piscar branco de 80 ms. Corte, Badalada e rastro da esquiva: formas em marfim com borda ciano. Sombra de contato sob todos. O placeholder não pode quebrar a leitura do aviso vermelho, o herói como figura mais clara e os tamanhos da seção 3.

**Feito até aqui:** quadro de estilo (B aprovado, na escala do C; o A fica arquivado; os três em `assets/art/concept/`); herói `idle` e `ataque1` em `se`; a sala de 20×12 U, hoje Antecâmara, com fundo e engrenagem; moldura das cartas, com ícones e verso; o kit provisório do `torre01` e a primeira prova do Salão; o kit definitivo do `torre01` (33 arquivos, lotes 1 a 3 do Ilustrador) e a prova nova do Salão.

## 9. Polimento de efeitos, cartas, menu, carregamento e HUD (02/12/2026, pedido do usuário, prioridade 1)

Fonte de verdade das 5 a 8 linhas de direção que o Diretor de Arte mandou a cada programador. Quem muda estas regras é o Diretor de Arte; ninguém inventa estilo.

**Linguagem comum.** Torre das Horas: azul-noite `#0E1430`/`#1E2A55`, latão `#B8862F` (brilhos em ouro `#F2C94C`, só brilho), marfim `#F4EAD5` para luz de golpe e do herói, ciano `#3FE0E8` só para poder de tempo, naipes `#FF9F1C` Pressa, `#3FE0E8` Pausa, `#9B6BFF` Eco, `#5FBF7A` Ferrugem. Vermelho `#E5383B` só para perigo e dano. Contorno de tinta `#0B0C16`. Fontes: Cinzel Bold (títulos e números), Alegreya Sans (texto). Luz quente `#FFE2A8` de cima e da frente-esquerda. Evitar em tudo: neon, vidro fosco, gradiente roxo "de app", branco chapado que apaga o desenho, vermelho fora de perigo, piscar acima de 3 vezes por segundo, texto menor que 22 px.

**Ritmo.** Entradas: 0,25 a 0,40 s, saída suave (ease-out), no máximo 12% de "mola". Saídas e voos: 0,35 a 0,50 s, entrada suave (ease-in). Escalonar itens em 80 a 100 ms. Da escolha de carta até a luz chegar no herói: no máximo 0,9 s (jogo de ação). Repouso: movimento lento (engrenagem de 60 a 90 s por volta), nunca competindo com a luta.

**Cartas.** Três cartas entram viradas (verso `ui_carta_verso_480x720.png`, que já existe e vale), em leque, e viram uma a uma (escala em x de 1 a 0 a 1 em 0,28 s, sem perspectiva forte; a face troca no ponto zero; lampejo marfim de 60 ms e faíscas na cor do naipe). Escolhida: halo aditivo do naipe, vira esfera de luz (núcleo `#F4EAD5`, rastro do naipe) que voa em curva até o herói, as outras duas escurecem a 35% e descem. Aura no herói: cor do naipe, atrás do corpo, quase parada.

**Impacto.** O golpe "pesa" com: parada de quadro (hit-stop) de 50 a 80 ms (100 ms no golpe 3, no máximo 120), tremor de câmera de 4 a 6 px por 0,12 s (8 px e 0,18 s ao apanhar), lascas e poeira, o inimigo achatando 8% por 2 quadros, flash branco de 1 quadro. Efeito nunca mente sobre o alcance e nunca estoura o casaco do herói (corpo do herói sempre a mais de +20% de luz acima do normal é falha).

**Menu e carregamento.** Fundo em 4 camadas de paralaxe (céu, torre, vigas, frente), engrenagens girando por código, ponteiros em tique de 1 s, 12 a 20 faíscas douradas subindo (20 a 35% de opacidade). Título Cinzel Bold em ouro `#F2C94C`, contorno de tinta 6 px, brilho que passa 1 vez a cada 6 a 8 s. Botões: painel `#0E1430` a 88%, borda latão 3 px; passar o mouse = borda de ouro e sobe 4 px; clique afunda 2 px. Carregamento: mostrador no centro, ponteiro de minuto = progresso real, engrenagens engatadas, "Carregando" em Cinzel; nada de barra genérica.

**HUD.** Mais claro, não mais poluído: moldura de latão em volta das barras que já existem (as barras não mudam de lugar nem de tamanho), vermelho só na vida, rastro do dano em marfim por 0,4 s, ciano só no especial e nas cargas, nada de texto novo. Vida abaixo de 25%: pulso lento do contorno (1,2 s), sem piscar rápido.

**Peças de arte pedidas ao Ilustrador (02/12):** `ui_menu_fundo_{ceu,torre,vigas,frente}_2112x1188.png`, `ui_carga_mostrador_512.png`, `ui_carga_ponteiro_{minuto,hora}_512.png`, `ui_carga_engrenagem_{grande_384,media_256,pequena_160}.png`, `ui_hud_vida_moldura_480x56.png`, `ui_hud_especial_moldura_320x32.png`, `ui_hud_carga_{cheia,vazia}_32.png`, `ui_hud_vaga_moldura_96.png`. O verso da carta já existe e não se repete.
