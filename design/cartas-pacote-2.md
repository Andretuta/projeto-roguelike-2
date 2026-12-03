# TIMERUSH — Pacote Roguelike 2: as 12 cartas, combos e estados visíveis

**[GD] 01/12/2026.** Pedido do chefe (`8fbcc9a1`). Base: `design/combate-e-cartas.md` §3–§4, `design/versao-jam-dados.md` §6, `design/direcao-de-arte.md` §2 e §4 ("Moldura das cartas"), `assets/data/cards.json` e `src/gameplay/cards/*`.
**Dados prontos para copiar (JSON e testes):** `design/versao-jam-dados.md` §6.1.
**Nomes de cartas e combos novos:** provisórios para revisão do `[2] Diretor de Narrativa` e da `[2] Líder de Localização`.

---

## 0. A grade completa (4 naipes × 3 vagas = 12 cartas + 4 combos)

| Naipe (cor oficial · ícone) | Ataque | Especial | Esquiva | Combos do naipe (4ª vaga) |
|---|---|---|---|---|
| **Pressa** (`#FF9F1C` · seta dupla) | **Mão Ligeira** *(no jogo)* | **Badalada Rápida** *(nova)* | **Passo Duplo** *(no jogo)* | Pós-imagem · Fricção |
| **Pausa** (`#3FE0E8` · pausa num aro) | **Golpe Arrastado** *(nova)* | **Badalada Muda** *(no jogo)* | **Instante Perfeito** *(nova)* | Estilhaço · Tempo Guardado |
| **Eco** (`#9B6BFF` · espiral) | **Golpe em Eco** *(nova)* | **Badalada Dupla** *(no jogo)* | **Passo em Eco** *(nova)* | Tempo Guardado · Pós-imagem |
| **Ferrugem** (`#5FBF7A` · engrenagem rachada) | **Lâmina Corroída** *(no jogo)* | **Badalada Oxidante** *(nova)* | **Rastro de Ferrugem** *(nova)* | Estilhaço · Fricção |

> **Regra universal de cartas × Hora Parada × "Na hora" × Oferta da Porta:**
> - **Hora Parada:** golpes e esquivas dentro da Hora Parada **não** ativam efeitos de carta nem de combo (cartas não entram na Marca). Estados já ativos no inimigo (`Lento`, `Parado` de carta, `Ferrugem`), ecos já agendados e rastros no chão **pausam** durante os 3,0 s e retomam na volta. **Exceção única:** o combo `Tempo Guardado` soma `+25%` ao dano do `Estalo` (respeitando o teto de `288` no Vigia).
> - **Relógio "Na hora":** só a Hora Parada para o relógio da sala. `Lento` e `Parado` de carta **não** param o relógio. Limpar dentro de `par_seconds` dá `+1 nível` (máx. 3) em qualquer das 12 cartas comuns; combos têm nível único e não recebem `+1 nível`.
> - **Oferta da Porta:** a partir da 2ª tentativa (`mortes >= 1`), abre antes da sala 1 só com cartas **Novas** (qualquer uma das 12, respeitando 3 naipes distintos e ≥ 1 de Ataque). Nenhum combo aparece ali porque as 3 vagas estão vazias.

---

## 1. As 7 cartas novas (fechando as 12)

Todas usam os ganchos que já existem em `CombatModifier` (`src/gameplay/combat_modifier.gd`) e `Hero` (`src/gameplay/hero.gd`). Nenhuma carta entra em `is_echo`.

### 1.1 `pausa_ataque` — Golpe Arrastado (Pausa · Ataque)
- **Números (N1 / N2 / N3):** cada golpe do ataque que acerta aplica **Lento** de **`30% / 40% / 50%`** (`time_factor` = `0,70 / 0,60 / 0,50`) por **`2,0 s`**; o **golpe 3** (`combo_index == 2`) também deixa **Parado** por **`0,6 s`** (fixo nos 3 níveis; elite e Vigia × `0,4` = **`0,24 s`**; após acabar, **`2,0 s`** de imunidade a Parado, compartilhada com `Badalada Muda`).
- **Gancho:** `on_strike_hit` (`KIND_ATTACK`, `not is_echo`).
- **Interações:** `Lento` vale 100% em elite e Vigia. Durante a Hora Parada não aplica nem renova; Lento já ativo pausa e volta depois. Não para o relógio "Na hora". Elegível como Ataque na Oferta da Porta.
- **Aceite (GUT, 60 e 144 qps):**
  1. Golpe 1 N1/N2/N3 em inimigo comum deixa `time_factor == 0,70 / 0,60 / 0,50` por `2,0 s` e volta a `1,0` depois.
  2. Golpe 3 N1 deixa comum Parado por `0,6 s`, elite por `0,24 s`, e imune a novo Parado por `2,0 s` (mesmo vindo de `Badalada Muda`).
  3. Golpe dentro da Hora Parada não aplica Lento nem Parado; eco de ataque não aplica.

### 1.2 `eco_ataque` — Golpe em Eco (Eco · Ataque)
- **Números (N1 / N2 / N3):** cada golpe do ataque agenda um eco **`0,6 s`** depois, no mesmo `origin` e `direction` de quando o ativo começou, com **`35% / 50% / 65%`** do dano arredondado (golpes 1–2: `7 / 10 / 13`; golpe 3: `12 / 18 / 23`), mesmo empurrão (`0,3` / `1,5 U`) e `is_echo = true` (`cancels_telegraph = false` no eco para não interromper o inimigo de graça duas vezes).
- **Gancho:** `on_strike_started` (`KIND_ATTACK`, `not is_echo`) → `world.schedule_strike(0.6, echo)`.
- **Interações:** durante a Hora Parada não agenda eco; ecos agendados antes pausam durante os 3,0 s e disparam na volta. Não gera outro eco nem ativa Lâmina/Golpe Arrastado/Badalada Rápida. Elegível como Ataque na Oferta da Porta.
- **Aceite (GUT, 60 e 144 qps):**
  1. Golpe 1 N1/N2/N3 acerta boneco parado de novo após `0,6 s` com `7 / 10 / 13` de dano; golpe 3 N1 com `12`; nunca sai 3º acerto.
  2. Se o herói andar depois do golpe 1, o eco ainda acerta o ponto original (`origin`).
  3. Golpe na Hora Parada agenda 0 ecos; eco agendado `0,3 s` antes da Hora Parada dispara `0,3 s` depois que ela termina.

### 1.3 `pressa_especial` — Badalada Rápida (Pressa · Especial)
- *(Renomeada de "Corda Cheia" em 01/12/2026 após revisão da Narrativa, para não colidir com o medidor `Corda` da Hora Parada.)*
- **Números (N1 / N2 / N3):** cada golpe do ataque que acerta **pelo menos 1 inimigo** tira **`0,40 / 0,55 / 0,70 s`** da recarga da Badalada (`hero.reduce_special_cooldown()`). **Conta uma vez por golpe, nunca por inimigo** (acertar 5 Tiques no mesmo arco reduz uma única vez — evita Badalada infinita).
- **Gancho:** `on_strike_hit` (`KIND_ATTACK`, `not is_echo`, `victims.size() > 0`).
- **Interações:** durante a Hora Parada não reduz a recarga (a recarga natural de 4,0 s já corre durante os 3,0 s). Com `Mão Ligeira`, acelera muito a frequência da Badalada sem quebrar a janela de 4 s (cai para ~1,5–2,0 s). Ajuda direto no relógio "Na hora".
- **Aceite (GUT, 60 e 144 qps):**
  1. Badalada em recarga (`4,0 s`) + 1 golpe de ataque acertando 1 inimigo tira `0,40 / 0,55 / 0,70 s` em N1/N2/N3.
  2. 1 golpe acertando 4 Tiques simultâneos tira exatamente `0,40 s` no N1 (não `1,60 s`).
  3. Golpe que erra, eco ou golpe na Hora Parada tira `0,0 s`.

### 1.4 `ferrugem_especial` — Badalada Oxidante (Ferrugem · Especial)
- **Números (N1 / N2 / N3):** quem a Badalada acerta recebe **`3 / 4 / 5` pilhas de Ferrugem** (teto global `5` pilhas, duração `4,0 s` renovada, pulsos a cada `0,5 s`, dano base `4` por segundo por pilha → `+48 / +64 / +80` de dano em 4 s por alvo, além dos 40 da Badalada).
- **Gancho:** `on_strike_hit` (`KIND_SPECIAL`, `not is_echo`) usando o **serviço/estado único de Ferrugem** no inimigo (ver §3).
- **Interações:** se o herói também tem `Lâmina Corroída`, as pilhas se somam no mesmo contador (máx. 5) e usam o **maior** `damage_per_stack_per_second` entre as cartas de Ferrugem equipadas (`4 / 5 / 6`). Vale 100% em elite e Vigia. Não aplica na Hora Parada; continua pulsando durante `Parado` de carta.
- **Aceite (GUT, 60 e 144 qps):**
  1. Badalada N1/N2/N3 em inimigo sem ferrugem aplica `3 / 4 / 5` pilhas e causa `48 / 64 / 80` de dano total de `KIND_DOT` em `4,0 s`.
  2. Com `Lâmina Corroída` N3 (`6` dps/pilha) + `Badalada Oxidante` N1 (`3` pilhas), o alvo recebe 3 pilhas a `6` dps/pilha (`72` em 4 s) e nunca passa de `5` pilhas.
  3. Badalada na Hora Parada aplica 0 pilhas.

### 1.5 `pausa_esquiva` — Instante Perfeito (Pausa · Esquiva)
- **Números (N1 / N2 / N3):** quando um golpe ou projétil inimigo atravessa o herói invencível pela esquiva (`on_hit_avoided`), **todos os inimigos vivos da sala** (inclusive elite e Vigia) ficam **Lentos `50%`** (`time_factor = 0,50`) por **`2,0 / 2,5 / 3,0 s`**. Recarga interna de **`4,0 s`** (no relógio do herói, evitando disparos múltiplos no mesmo golpe ou em enxame).
- **Gancho:** `on_hit_avoided` + `tick` (recarga de `4,0 s`).
- **Interações:** não congela projéteis já no ar (simplifica o motor e mantém o perigo legível); reduz em 50% movimento, aviso e recuperação de todos os inimigos vivos. Se o inimigo já tinha Lento mais fraco (`30%`), sobe para `50%` e renova a duração. Na Hora Parada nada atravessa o herói, então não dispara; Lento ativo pausa e volta depois. Não para o relógio "Na hora".
- **Aceite (GUT, 60 e 144 qps):**
  1. Esquivar através de golpe inimigo com N1/N2/N3 deixa todos os inimigos vivos (incluindo elite) com `time_factor == 0,50` por `2,0 / 2,5 / 3,0 s`.
  2. Segundo golpe evitado `1,0 s` depois não dispara de novo; após `4,0 s` volta a disparar.
  3. Não para o relógio da sala.

### 1.6 `eco_esquiva` — Passo em Eco (Eco · Esquiva)
- **Números (N1 / N2 / N3):** ao iniciar a esquiva, agenda um golpe circular no **ponto de partida (`origin`)** **`0,4 s`** depois: `Shape.CIRCLE`, raio **`1,8 U`**, dano **`25 / 35 / 45`**, empurrão leve **`0,6 U`**, `cancels_telegraph = false`, `is_echo = true`, `kind = Strike.KIND_DODGE`.
- **Gancho:** `on_dodge_started` → `world.schedule_strike(0.4, echo)`.
- **Interações:** não ativa efeitos de carta nem gera outro eco. Na Hora Parada não agenda eco; se agendado antes, pausa durante os 3,0 s e dispara na volta. Mata Tiques (`20` de vida) no N1.
- **Aceite (GUT, 60 e 144 qps):**
  1. Esquivar saindo de `(10, 10)` com inimigo a `1,5 U` de `(10, 10)` causa `25 / 35 / 45` de dano após `0,4 s` em N1/N2/N3; inimigo a `2,5 U` leva `0`.
  2. Não cancela anúncio inimigo nem aplica Ferrugem/Lento.
  3. Esquivar na Hora Parada não agenda eco.

### 1.7 `ferrugem_esquiva` — Rastro de Ferrugem (Ferrugem · Esquiva)
- **Números (N1 / N2 / N3):** a esquiva deixa uma faixa no chão de **`3,2 × 1,0 U`** (segmento de `origin` até `origin + direction × min(3,2, distancia_percorrida)`, meia-largura `0,5 U`) por **`2,5 / 3,5 / 4,5 s`**. Cada inimigo que pisa na faixa (distância ao segmento ≤ `0,5 + body_radius`) ganha **1 pilha de Ferrugem ao entrar** e mais **1 pilha a cada `0,5 s`** enquanto continuar pisando (temporizador de `0,5 s` **por inimigo**, não por faixa, para duas faixas sobrepostas não estourarem pilhas). Máximo **`3`** faixas simultâneas (a 4ª apaga a mais antiga). Dano base `4` dps/pilha (ou o maior da `Lâmina Corroída` equipada).
- **Gancho:** `on_dodge_started` + `tick`.
- **Interações:** compartilha o estado único de Ferrugem (máx. 5 pilhas, 4,0 s renovados). Na Hora Parada não cria rastro; rastros existentes pausam duração e não aplicam pilhas durante os 3,0 s. Em `Parado` de carta, o rastro continua aplicando se o inimigo ficou parado em cima dele.
- **Aceite (GUT, 60 e 144 qps):**
  1. Esquiva cria faixa com duração `2,5 / 3,5 / 4,5 s`; inimigo sobre a faixa ganha 1 pilha em `0,0 s`, 2ª em `0,5 s`, 3ª em `1,0 s`, até máx. `5`.
  2. Inimigo fora da faixa (`> 0,5 + body_radius`) ganha `0` pilhas.
  3. Criar 4 rastros mantém no máximo `3` ativos; durante a Hora Parada o rastro não vence nem aplica pilhas.

---

## 2. Combos (4ª vaga: `combo`)

Entram **4 combos** no jam — **exatamente 2 combos por naipe** (nenhum naipe fica sem combo, e os 4 estilos de partida têm um combo assinatura). Os 2 pares restantes (Pressa+Pausa e Eco+Ferrugem) ficam para depois do jam (§6).

| ID | Nome (provisório) | Naipes | Efeito (nível único) |
|---|---|---|---|
| `combo_estilhaco` | **Estilhaço** | Pausa + Ferrugem | Golpe real (`ATTACK` ou `SPECIAL`, não eco) em inimigo **Lento ou Parado** consome todas as pilhas de Ferrugem dele e causa **`15` de dano por pilha** de uma vez (até `75` com 5 pilhas). Ordem no `on_strike_hit`: 3 vagas primeiro, Combo por último (assim `Badalada Muda` em alvo enferrujado ou `Golpe Arrastado` em alvo da `Badalada Oxidante` estilhaçam na hora). |
| `combo_tempo_guardado` | **Tempo Guardado** | Pausa + Eco | (1) Quando o **Parado** de carta acaba, o inimigo sofre de novo **`50%`** (arredondado) de todo dano real sofrido enquanto esteve Parado (`is_echo = true`). (2) O **Estalo** da Hora Parada causa **`+25%`** de dano (mantendo o teto de `288` no Vigia). |
| `combo_pos_imagem` | **Pós-imagem** | Pressa + Eco | Após iniciar uma esquiva (fora da Hora Parada), o próximo golpe de ataque em até **`1,5 s`** agenda um eco **`0,35 s`** depois, no mesmo lugar e direção, com **`100%`** do dano (`20 / 20 / 35`, `is_echo = true`, `cancels_telegraph = false`). Acumula separado do `Golpe em Eco` (cadência `0,35 s` e `0,60 s`). |
| `combo_friccao` | **Fricção** | Pressa + Ferrugem | O intervalo entre pulsos da Ferrugem cai de `0,50 s` para **`0,33 s`**, mantendo o dano de cada pulso (`damage_per_stack × pilhas × 0,5`). Em `4,0 s`, uma pilha pulsa **`12` vezes** (`12 × 0,33 = 3,96 s`, longe da borda de `4,0 s` em qualquer taxa de quadros) em vez de `8`: **`+50%`** de dano total de Ferrugem (`24 / 30 / 36` por pilha em N1/N2/N3). |

### Regra de oferta e ativação dos combos (calibrada para 4–5 ofertas do jam)
Em `combate-e-cartas.md` §4 (feito para 9 salas), a chance era `25%` com garantia na 4ª oferta. No jam só há **2 a 3 ofertas elegíveis** por partida; com `25%` a garantia nunca disparava. Para o jam (botões em `cards.json`):
1. **Elegibilidade:** o herói tem equipadas ≥ 1 carta de cada um dos 2 naipes do combo E não tem esse combo equipado na 4ª vaga.
2. **Chance na oferta:** quando há ≥ 1 combo elegível (nunca na primeira oferta), há **`45%`** de chance (`combo_chance = 0.45`) de a **3ª carta da oferta** ser um combo elegível.
3. **Garantia (pity):** depois de **`1` oferta elegível seguida sem combo** (`combo_pity_after = 1`), a próxima oferta elegível **traz 1 combo garantido** na 3ª posição. No máximo `1` combo por oferta.
4. **Se já há um combo na 4ª vaga:** outro combo elegível entra como **Troca** (conta no limite `max_troca = 1`).
5. **Nível único e "Na hora":** combos não têm nível (sempre 1); numa oferta "Na hora", o selo `+1 nível` aparece só nas cartas comuns da oferta, nunca no combo.
6. **Perda de naipe:** se o herói trocar uma carta e perder um dos 2 naipes exigidos, o combo permanece na 4ª vaga mas fica **inativo (apagado no HUD)** até o naipe voltar.

### Aceite por teste automático dos combos (GUT, 60 e 144 qps)
1. **Estilhaço:** inimigo com 4 pilhas de Ferrugem + Lento (ou atingido por `Badalada Muda` com 4 pilhas) toma `+60` de dano imediato e cai para `0` pilhas; inimigo sem Lento/Parado não estilhaça; na Hora Parada não estilhaça.
2. **Tempo Guardado:** inimigo Parado por `Badalada Muda` que recebe `75` de dano toma `+38` ao voltar a andar; Estalo que daria `190` em comum dá `238` (`round(190 × 1,25)`); no Vigia não passa de `288`.
3. **Pós-imagem:** esquiva + golpe 3 em `0,8 s` dispara eco de `35` de dano `0,35 s` depois no mesmo ponto; golpe após `1,6 s` não dispara eco; esquiva na Hora Parada não arma a janela.
4. **Fricção:** 1 pilha de `Lâmina Corroída` N1 com `Fricção` causa exatamente `24` de dano em `4,0 s` (12 pulsos de 2) a 60 e 144 qps; sem `Fricção` (ou com `Fricção` apagada por falta de Pressa) causa `16`.
5. **Oferta e desativação:** em 10 000 ofertas, nenhum combo aparece sem os 2 naipes; após 1 oferta elegível sem combo, a seguinte traz 1 combo; trocar uma carta tirando um dos naipes marca `combo_active == false` e desliga o efeito; recolocar o naipe religa.

---

## 3. Estados que o jogador VÊ no inimigo e no HUD

### Alinhamento de cores (correção necessária no código)
Hoje `src/ui/card_slots.gd` usa cores provisórias trocadas (`pressa #f2c94c`, `ferrugem #c8683a`, `eco #3fe0e8`, `pausa #8b9bd0`). Para o Pacote 2, **toda UI, vaga, estado e efeito usa as cores oficiais de `design/direcao-de-arte.md` §2** (sempre com **forma + cor**, nunca só cor):
- **Pressa:** `#FF9F1C` (âmbar) · seta dupla
- **Pausa:** `#3FE0E8` (ciano) · pausa num aro
- **Eco:** `#9B6BFF` (violeta) · espiral
- **Ferrugem:** `#5FBF7A` (verde-azinhavre) · engrenagem rachada *(verde de propósito para não colidir com Pressa nem com o cobre dos inimigos)*

### Regras de estado no inimigo (estado único compartilhado entre cartas)
As cartas não podem manter dicionários separados de Ferrugem, Lento ou Parado que briguem entre si: os estados moram no inimigo (ou num controlador único de estados por inimigo) com estas regras:

| Estado | Cor oficial | Acumular / Renovar | Elite e Vigia | Na Hora Parada | No inimigo (mundo) | No HUD / números de dano |
|---|---|---|---|---|---|---|
| **Parado** | `#3FE0E8` | Não acumula: `max(restante, novo)`. Ao acabar, **`2,0 s` de imunidade** compartilhada entre `Badalada Muda` e `Golpe Arrastado`. Aviso pausa (não cancela). | Duração `× 0,4`; imunidade `2,0 s`. | Pausa o temporizador e retoma na volta. | Sprite congela no quadro; verniz/borda ciano no corpo; ícone **pausa num aro** (`18 px`) acima da barra de vida com barra fina de duração; **sem anel no chão** (`cartas-arte.md`). | Barra do Vigia mostra o mesmo ícone + barra fina de duração à direita do nome. |
| **Lento** | `#8BEBF0` (ciano frio) | Vale a **maior lentidão** (`min(time_factor)`). Duração = `max(restante, nova)`. | **Vale 100%** (sem redução, sem imunidade). | Pausa o temporizador e retoma na volta. | Anel de chão tracejado de 12 marcas de relógio (`2 px`, nunca linha fechada) + ícone de pausa/ampulheta junto à barra de vida com barra fina de duração; animação e aviso correm lentos (`cartas-arte.md`). | Barra do Vigia mostra o ícone + barra de duração. |
| **Ferrugem** | `#5FBF7A` | Acumula até **`5` pilhas** (compartilhadas entre `Lâmina Corroída`, `Badalada Oxidante` e `Rastro de Ferrugem`). Toda pilha nova **renova** para `4,0 s`. Dano/s por pilha = **maior** valor das cartas de Ferrugem equipadas (base `4`, ou `4/5/6` da Lâmina). Pulsa a cada `0,5 s` (`0,33 s` com `Fricção`). | **Vale 100%**. | **Congela inteira:** não soma, não renova, não pulsa, não perde tempo. **No Parado de carta, continua pulsando.** | Até **5 pinos verdes quadrados de `6 px`** em arco sobre a cabeça (sem numeral) + clarão verde de `120 ms` por pulso (`cartas-arte.md`). | **Números flutuantes** verde `#5FBF7A` (`18–20 px`, leves, sem tremor) a cada pulso; na barra do Vigia mostra os pinos `1–5`. |
| **Marca** | `#3FE0E8` / `#E8FFFF` | Acumula dano de golpes reais durante os 3,0 s. | Vigia: teto **`288`** (12%). Ao bater no teto, selo pulsa em ouro `#F2C94C`. | Exclusiva da Hora Parada; detonada pelo Estalo. | Selo ciano acima da cabeça com até 6 pinos (já existe em `hora_parada_marca.gd`). | No Estalo, número grande ciano-branco (`30 px`); com `Tempo Guardado`, borda violeta. |
| **Eco** | `#9B6BFF` | Cada eco agendado é independente; nunca dispara carta nem gera outro eco (`is_echo = true`). | **Vale 100%**. | Não cria ecos; ecos já agendados pausam e disparam na volta. | **No chão/ar antes de bater:** contorno violeta de `2 px` sem preenchimento (no máximo **2 fantasmas de eco visíveis** ao mesmo tempo) com anel/círculo que fecha até o instante do golpe (`0,35` / `0,4` / `0,6` / `0,8 s`). Regra de chão limpo (alfa ≤ 45%, aviso vermelho sempre por cima): `design/cartas-arte.md`. | **Números flutuantes** violeta `#C4A6FF` (`22–24 px`) no instante em que o eco acerta. |

### O que tem de aparecer na tela e no HUD para a escolha ser sentida
1. **Números flutuantes de dano** (no mundo, acima do inimigo, duração `0,55 s`, sobem `34 px`, sem cobrir avisos vermelhos):
   - Golpe direto: marfim `#F4EAD5` (`22 px` leve, `26 px` golpe 3 e Badalada).
   - Ferrugem (`KIND_DOT`): verde `#5FBF7A` (`18 px`, sem tremor).
   - Eco (`is_echo`): violeta `#C4A6FF` (`22 px`).
   - Combo (`Estilhaço` / `Tempo Guardado`): bicolor (verde-ciano / violeta-ciano, `28 px`, contorno `#0B0C16`).
   - Estalo: ciano-branco `#C9FBFF` (`30 px`).
2. **Cor do efeito de cada vaga:** como manda `direcao-de-arte.md` §2, equipar carta em Ataque, Especial ou Esquiva tinge o brilho/fio do corte, do anel ou do rastro daquela vaga com a cor oficial do naipe.
3. **HUD das 4 vagas (`CardSlots`):** Ataque, Especial, Esquiva (com cor oficial do naipe, mini-ícone e pinos 1–3) + **4ª vaga `COMBO`** logo abaixo de Esquiva (faixa bicolor dos dois naipes; se um naipe saiu, fica cinza apagada a 40% de opacidade).
4. **Micro-indicadores do herói:**
   - Recarga de `Instante Perfeito` (`4,0 s`): pequeno anel ciano sob a barra da Esquiva.
   - Janela armada de `Pós-imagem` (`1,5 s`): fio âmbar-violeta na espada do herói + pulso na vaga do Combo.

---

## 4. Encomendas por carta e combo (visual, som e ilustração)

- **Arte de carta (`ui_carta_arte_[id]_392x256.png`):** encomenda do `[2] Diretor de Arte` e do `[2] Ilustrador Gemini` (**especificação visual final em `design/cartas-arte.md`**, que prevalece sobre este resumo: 392×256, contorno de **3 px** `#0B0C16`, **sem vermelho** nas ilustrações, sem herói inteiro em `Passo em Eco` / `Rastro de Ferrugem` / `Pós-imagem`, e combos em duas metades com as cores dos dois naipes).
- **Vê e ouve:** encomenda do `[2] Artista Técnico` (formas/cores/chão limpo fechados em `design/cartas-arte.md` §c; tempos e tamanhos ficam aqui) e do `[2] Diretor de Áudio`.

| ID · Nome | O que o jogador VÊ e OUVE (Artista Técnico · Áudio) | O que a ILUSTRAÇÃO mostra (Diretor de Arte · Ilustrador Gemini) |
|---|---|---|
| `pressa_ataque` · **Mão Ligeira** | Corte ganha fio âmbar `#FF9F1C` com rabo mais curto e esticado; som do corte sobe de tom e fica mais seco e estalado. | Mão enluvada do herói girando a espada-ponteiro em três rastros âmbar sobrepostos, faíscas curtas no arco. |
| `ferrugem_ataque` · **Lâmina Corroída** | Corte ganha fio verde-azinhavre `#5FBF7A` que solta flocos no acerto; som metálico áspero de raspagem + chiado fino nos pulsos de ferrugem. | Lâmina escura da espada-ponteiro coberta de crosta verde-azinhavre descascando, com engrenagens miúdas se desfazendo em pó verde. |
| `pausa_ataque` · **Golpe Arrastado** | Corte deixa uma película ciano fria `#3FE0E8` no ar e anel de ponteiros lentos nos pés do alvo (no golpe 3, um clique seco de trava); som grave e arrastado no corte + tranco de relógio no 3º golpe. | Espada-ponteiro cortando um mostrador de vidro rachado em faíscas ciano, com gotas de tempo paradas no ar ao redor da lâmina. |
| `eco_ataque` · **Golpe em Eco** | Fica um arco fantasma violeta `#9B6BFF` suspenso no ponto do corte que fecha em `0,6 s` e rasga de novo; som de corte normal seguido `0,6 s` depois por um corte oco com eco metálico. | Dois cortes paralelos da mesma espada-ponteiro: o da frente sólido em marfim, o de trás translúcido em violeta com espiral no cabo. |
| `pressa_especial` · **Badalada Rápida** | Cada acerto de ataque lança uma faísca âmbar `#FF9F1C` que puxa para a barra da Badalada (e um brilho curto quando zera a recarga); som de toque curto de bronze/catraca a cada acerto, mais agudo perto de encher. | Sino de latão da Badalada vibrando com três rastros âmbar do badalo em movimento rápido, soltando chispas para fora. |
| `ferrugem_especial` · **Badalada Oxidante** | Anel da Badalada nasce verde-azinhavre `#5FBF7A` e deixa névoa baixa de pó verde nos atingidos; sino mais abafado e rouco, seguido de estalos úmidos de metal corroendo. | Sino de latão rachado e tomado por azinhavre verde, expelindo uma onda circular de pó e lascas corroídas. |
| `eco_especial` · **Badalada Dupla** | Primeiro anel deixa contorno violeta `#9B6BFF` fixo no chão que se contrai por `0,8 s` até estourar no segundo anel; badalada normal seguida de uma segunda batida mais oca e reverberada. | Dois anéis concêntricos de onda saindo de um sino suspenso, o externo em violeta brilhante ecoando a silhueta do primeiro. |
| `pausa_especial` · **Badalada Muda** | Anel ciano `#3FE0E8` envolve os atingidos e trava as poses deles num verniz gelado; batida de sino seca, abafada na hora (sem cauda), como uma mão segurando o bronze. | Sino de bronze envolvido por um aro de relógio ciano congelado, com o badalo imóvel a um dedo da borda. |
| `pressa_esquiva` · **Passo Duplo** | Duas silhuetas curtas âmbar `#FF9F1C` ficam no rastro de cada deslize e os pinos de esquiva brilham; som de passo aéreo duplo e ligeiro, com vento cortado. | Duas silhuetas sobrepostas das botas e abas do casaco do herói deslizando em velocidade, ligadas por setas duplas âmbar. |
| `pausa_esquiva` · **Instante Perfeito** | Clarão curto em aro ciano `#3FE0E8` em volta do herói + onda fria que tinge o chão por `0,25 s` quando o golpe atravessa; som de pêndulo travando + mergulho curto de filtro grave (`0,2 s`). | Lâmina vermelha de um inimigo passando a um fio do casaco do herói enquanto estilhaços e ponteiros ao redor param em brilho ciano. |
| `eco_esquiva` · **Passo em Eco** | Fica a silhueta violeta `#9B6BFF` do herói agachado no ponto de partida dentro de um círculo de `1,8 U` que explode em `0,4 s`; som de zumbido curto subindo e estalo oco na explosão. | Silhueta fantasma violeta do herói no ponto de partida cercada por um anel de estilhaços espirais, enquanto o herói real já desliza ao fundo. |
| `ferrugem_esquiva` · **Rastro de Ferrugem** | Faixa de `3,2 × 1,0 U` de crosta e vapor verde-azinhavre `#5FBF7A` borbulha no chão até apagar; som de arrasto metálico áspero no deslize e chiado baixo enquanto alguém pisa. | Rastro raso de engrenagens corroídas e névoa verde-azinhavre saindo das botas do herói em deslize sobre lajes escuras. |
| `combo_estilhaco` · **Estilhaço** *(Pausa+Ferrugem)* | Explosão de cacos verde-ciano (`#5FBF7A` + `#3FE0E8`) saindo do inimigo quando as pilhas somem + número bicolor grande; som seco de vidro e metal quebrando juntos. | Engrenagem verde-ferrugem presa em gelo ciano se partindo em dezenas de cacos pontudos que voam para fora. |
| `combo_tempo_guardado` · **Tempo Guardado** *(Pausa+Eco)* | Fio violeta-ciano (`#9B6BFF` + `#3FE0E8`) envolve o inimigo Parado e estala em raio ao fim do Parado (no Estalo, o clarão ganha borda violeta); som de mola segurada que dispara num estalo duplo reverberado. | Ampulheta de vidro rachada contendo uma espiral violeta e faíscas ciano comprimidas prestes a romper o vidro. |
| `combo_pos_imagem` · **Pós-imagem** *(Pressa+Eco)* | Espada ganha aura âmbar-violeta (`#FF9F1C` + `#9B6BFF`) após esquivar; o ataque seguinte deixa um corte fantasma rápido (`0,35 s`) de brilho duplo; som de zumbido agudo ao armar + duplo golpe cortante. | Herói avançando em rastro âmbar enquanto sua sombra violeta completa um golpe de espada exatamente atrás dele. |
| `combo_friccao` · **Fricção** *(Pressa+Ferrugem)* | Flocos de ferrugem no inimigo giram mais rápido com faíscas âmbar (`#FF9F1C` + `#5FBF7A`) a cada pulso acelerado; som de engrenagem raspando em rotação alta (`zzzz-tique`). | Duas engrenagens corroídas de azinhavre girando atritadas em alta velocidade, jorrando faíscas âmbar e pó verde. |

---

## 5. Sinergias, 4 estilos de partida e verificação numérica

### 5.1 Matriz de sinergias principais

| Peça A | Peça B | Por que funcionam juntas |
|---|---|---|
| **Mão Ligeira** (`pressa_ataque`) | **Hora Parada** | Mais golpes cabem nos `3,0 s` (de 8 para 10–12 golpes = até +50% de Marca). |
| **Mão Ligeira** (`pressa_ataque`) | **Badalada Rápida** (`pressa_especial`) | Mais golpes/s derrubam a recarga da Badalada para ~`1,5 s`. |
| **Golpe em Eco** (`eco_ataque`) | **Badalada Muda** (`pausa_especial`) | Inimigo Parado não sai do lugar: 100% dos ecos acertam (e alimentam `Tempo Guardado`). |
| **Golpe Arrastado** (`pausa_ataque`) | **Badalada Dupla** (`eco_especial`) | Inimigo Lento não foge do anel fixo do eco, subindo o acerto do 2º anel. |
| **Badalada Oxidante** (`ferrugem_especial`) | **Lâmina Corroída** (`ferrugem_ataque`) | Badalada coloca 3–5 pilhas na sala toda; Lâmina eleva o dano para 5–6 dps e renova os 4 s. |
| **Badalada Oxidante** (`ferrugem_especial`) | **Golpe Arrastado** + **Estilhaço** | 4–5 pilhas na Badalada → 1 golpe aplica Lento e estilhaça `60–75` de dano imediato em área. |
| **Instante Perfeito** (`pausa_esquiva`) | **Lâmina Corroída** / **Rastro** + **Estilhaço** | Esquiva perfeita deixa a sala toda Lenta: todo inimigo enferrujado vira alvo imediato de Estilhaço. |
| **Passo Duplo** (`pressa_esquiva`) | **Pós-imagem** (`combo_pos_imagem`) | Mais esquivas disponíveis = mais ataques dobrados em `100%` com segurança. |
| **Passo em Eco** (`eco_esquiva`) | **Badalada Rápida** (`pressa_especial`) | Esquiva limpa Tiques atrás de você enquanto o combo foca o Corda-Curta e puxa a Badalada. |
| **Rastro de Ferrugem** (`ferrugem_esquiva`) | **Fricção** (`combo_friccao`) | Esquivar fugindo de perseguidores já derrete o bando 50% mais rápido sem precisar ficar parado. |

### 5.2 Os 4 estilos de partida

| # | Estilo | Naipes · Combo | Cartas típicas | Fantasia e força | Ponto fraco / risco |
|---|---|---|---|---|---|
| 1 | **Relâmpago** | Pressa + Eco · **Pós-imagem** | Mão Ligeira + Badalada Dupla + Passo em Eco (ou Passo Duplo) | Jogo agressivo e rápido; limpa salas bem abaixo de `par_seconds` ("Na hora") e enche a Marca rápido na Hora Parada. | Sem `Lento` nem `Parado`: exige esquiva boa contra o Vigia e ondas de Atiradores. |
| 2 | **Relógio Parado** | Pausa + Eco · **Tempo Guardado** | Golpe em Eco + Badalada Muda + Instante Perfeito | Segurança máxima: trava o ritmo da sala, acerta 100% dos ecos em alvos parados e explode no fim do Parado e no Estalo (+25%). | Menor velocidade de ataque puro; depende de acertar Badalada e esquivas no tempo certo. |
| 3 | **Praga Lenta** | Pausa + Ferrugem · **Estilhaço** | Golpe Arrastado + Badalada Oxidante + Rastro de Ferrugem (ou Lâmina + Badalada Muda) | Controle constante + explosões em área de até `75` de dano ao estilhaçar pilhas. Brilha em enxames de Tiques e ondas cheias. | Sem mobilidade extra na esquiva; exige gerir a sequência de aplicar Ferrugem antes de estilhaçar. |
| 4 | **Corrosão Acelerada** | Pressa + Ferrugem · **Fricção** | Lâmina Corroída + Badalada Rápida + Passo Duplo (ou Badalada Oxidante + Rastro) | Pressão sem parar: 2–3 esquivas, Badalada a cada ~2 s e Ferrugem pulsando a `0,33 s` que derrete o elite e o Vigia mesmo enquanto você corre. | Dano espalhado ao longo de 4 s: contra Tiques de 20 HP o DoT mal aparece (precisa da Badalada/ataque). |

### 5.3 Simulação e contas: nenhum estilo é obrigatório nem inútil

#### A) Simulador de 10 000 ofertas e 10 000 partidas (`calc/sim_pacote2.py`, mesma regra do `CardOffer.roll` + combos)
Também rodei o simulador atual do jogo em headless (`tests/unit/test_card_offer.gd`, GUT: **7/7, 154 883 verificações** em 5,07 s) e estendi a mesma regra para 12 cartas + 4 combos em 10 000 sementes:

- **10 000 ofertas isoladas** (5 baralhos variados, de vazio a 3× N3): **0 violações** de regra.
- **10 000 partidas aleatórias com 4 ofertas (1ª tentativa, sem Oferta da Porta):**
  - Toda carta aparece em pelo menos uma oferta entre **63,4% e 67,8%** das partidas (as 4 de Ataque ~67,3% pela regra da 1ª oferta; as 8 de Especial/Esquiva 63,4%–65,1%). **Nenhuma carta some nem monopoliza.**
  - Os 4 combos aparecem em **10,2% a 11,5%** cada; entre partidas elegíveis a combo (59,3%), **71,7%** recebem oferta de combo.
- **10 000 partidas aleatórias com 5 ofertas (2ª tentativa em diante, com Oferta da Porta):**
  - Toda carta aparece em **68,6% a 72,0%** das partidas; cada combo em **16,5% a 18,0%**; entre elegíveis (72,4%), **85,2%** recebem oferta de combo.
- **10 000 partidas mirando cada um dos 4 estilos** (jogador escolhendo cartas dos 2 naipes do estilo):
  - **4 ofertas:** fecha os 2 naipes em **60,0%–60,9%** e recebe o combo em **78,5%–79,5%** das elegíveis (termina com combo em **42,6%–43,3%**).
  - **5 ofertas:** fecha os 2 naipes em **61,4%–62,4%** e recebe o combo em **94,2%–94,6%** das elegíveis (termina com combo em **56,4%–57,3%**).
  - Diferença entre os 4 estilos: **< 1,0 ponto percentual** — simetria completa.

#### B) Conta de DPS equivalente (1 alvo, 70% tempo batendo; `calc/dps_pacote2.py`, dados de `combat_hero.json`)
Linha de base sem cartas: `55,7 DPS` (`65,2 × 0,70` ataque + `10,0` Badalada).
- **Cartas isoladas (N1 / N2 / N3):** todas entregam ganho real sem nenhuma virar obrigatória:
  - Ataque: Mão Ligeira `+21/+30/+40%` · Lâmina Corroída `+32/+40/+49%` (alvo duro; menos em Tiques) · Golpe em Eco `+23/+33/+43%` (80% acerto médio) · Golpe Arrastado `+8/+11/+15%` DPS + **−30/−40/−50% velocidade/aviso e Parado 0,6 s** (troca DPS puro por controle).
  - Especial: Badalada Rápida `+13/+18/+23%` (recarga cai para ~`2,3 / 2,0 / 1,8 s`) · Badalada Oxidante `+22/+29/+36%` (+48/64/80 AoE) · Badalada Dupla `+8/+11/+13%` (alto em zona/Tiques/Vigia) · Badalada Muda `+10/+13/+16%` + **Parado 1,5–2,5 s em grupo**.
  - Esquiva: Passo Duplo `+7/+10/+13%` + **2–3 esquivas** · Instante Perfeito `+10/+12/+15%` + **Lento 50% na sala toda** · Passo em Eco `+13/+19/+24%` (AoE mata Tique no N1) · Rastro de Ferrugem `+14/+18/+22%` (dano fugindo).
- **4 estilos completos (3 cartas N2 + combo) em 1 alvo (70% uptime):**
  1. Relâmpago: **102,8 DPS** (segurança média)
  2. Relógio Parado: **100,2 DPS** (segurança muito alta)
  3. Praga Lenta: **90,9 DPS** (segurança alta + melhor explosão em área)
  4. Corrosão Acelerada: **108,1 DPS** (segurança média-alta)
  - Razão maior/menor DPS = **`1,19×`** (faixa saudável `< 1,25×`). **Atenção para o Vigia:** com build fechada de 12 cartas + combo, o jogador fica ~70–90% mais forte que sem cartas; se o robô de 70% derrubar o Vigia em menos de `65 s` quando as 12 cartas + combos entrarem, subir a vida do Vigia de `2400` para `2700–3000` (botão já previsto em `versao-jam.md` §5).

#### C) Medição real no robô headless (`--seed=7 --dodge=0.70 --ate-o-fim --no-shots`, 5 cartas atuais)
Rodado em 01/12/2026 sem janela (`casa_pesos_1:A → 3:A → 2:B → 4:A`, ainda sem Vigia e sem Q):

| Corrida | Cartas escolhidas (ofertas 1 → 2 → 3) | Combate 4 salas | Tempo total | Vida perdida | Sala 4 (elite) |
|---|---|---|---|---|---|
| Sem cartas (base) | — | 108,2 s | 132,1 s | 36 | 22,8 s / 0 dano |
| `--carta=0` | Lâmina Corroída N1 → Badalada Dupla N1 → Mão Ligeira N1 (troca) | **100,1 s** | 128,7 s | 45 | **20,5 s** / 8 dano |
| `--carta=1` | Badalada Dupla N1 → Mão Ligeira N1 → Passo Duplo N1 | 102,5 s | 129,6 s | **31** | 23,5 s / **0 dano** |
| `--carta=2` | Passo Duplo N1 → Badalada Muda N1 → Badalada Muda N2 *(sem Ataque)* | 106,2 s | 134,7 s | 69 | 25,8 s / **0 dano** |

**Conclusão medida:** vence sem carta nenhuma (`108,2 s`), vence sem carta de Ataque (`--carta=2`, `0` dano no elite com Badalada Muda N2), e cada caminho entrega vantagem visível (tempo menor no `--carta=0`, menor dano total no `--carta=1`, elite zerado no `--carta=1` e `--carta=2`).

### 5.4 O que o robô mede para dizer que os 4 estilos funcionam (critério do P5 e do P14; 02/12)

**Rodada:** torre `vigia` (5 andares), sem janela, 60 qps, esquiva 70%, sementes 1 a 20. Seis grupos de 20 corridas: os 4 estilos (`--build=<estilo>`, 3 cartas no N2; na 2ª medida, mais o combo), **base** (sem cartas) e **controle** (escolhe ao acaso em cada oferta real). Para cada grupo: mediana e pior valor.

| # | Medida | Passa quando |
|---|---|---|
| 1 | Mortes nas 20 corridas | **0** em cada estilo; base pode morrer no Vigia em no máximo **5 de 20** |
| 2 | Tempo de combate das salas 1–4 | cada estilo **≥ 15% mais rápido** que a base, **ou** perde **≥ 25% menos vida** que ela |
| 3 | Salas "Na hora" (≤ `par_seconds`) | cada estilo **≥ 75%** das salas; base ≥ 50% |
| 4 | Tempo para derrubar o Vigia | mediana de cada estilo entre **80 e 120 s** |
| 5 | Vida perdida no Vigia | mediana de cada estilo entre **40 e 60** |
| 6 | Nenhum estilo obrigatório | (mais lento ÷ mais rápido) no Vigia e na torre **≤ 1,25×**; vida perdida do pior **≤ 1,5×** a do melhor |
| 7 | Nenhuma carta inútil | cada carta de dano da build faz **≥ 5%** do dano do estilo (fontes separadas: ataque, Badalada, eco, ferrugem, combo, Estalo); Passo Duplo: o estilo com ele perde **≥ 15% menos vida** que o mesmo estilo com a esquiva de base; Instante Perfeito: Lento ativo em **≥ 15%** do tempo de combate |
| 8 | Combo (2ª medida) | o combo sobe o dano por segundo do estilo entre **8% e 20%** (nem enfeite, nem obrigatório) |
| 9 | Controle (cartas ao acaso) | tempo do Vigia **≤ 1,35×** o do estilo mais lento |
| 10 | Modelo do GD (P5) | ganho de cada carta sozinha (`--carta`, N1 e N3) dentro de **±25%** do valor de §5.3 B; simulador do código real com 10 000 ofertas: cada carta em **60% a 75%** das partidas, cada combo em **8% a 20%**, **0** violações |

**Decisão da vida do Vigia (minha, em 10/12):** com a mediana dos 4 estilos com combo, vida nova = `vida_medida × 100 ÷ mediana_s` (alvo: 100 s), arredondada para 100 e limitada entre **2400 e 3600** (`boss_vigia.json`), medida com **`--uptime=0.5`** (o ritmo de uma pessoa) e com a torre do corte (`design/corte-do-jam.md`: 6 salas + Vigia, vida provisória 3000). Se a medida 5 falhar para cima (mais de 60 de vida perdida), a vida **não** sobe e o problema vai ao golpe do Vigia, não aos números.
**Se uma medida falhar:** o robô manda o número; eu mexo só na carta ou no estilo que falhou (um botão de `cards.json` por vez) e o robô roda de novo.

---

## 6. Ordem de corte e o que NÃO entra no jam

### Ordem de corte do Pacote 2 (nunca atrasar Vigia 11/12, relógio 11/12 e Oferta da Porta 12/12)
Se o prazo de **08/12 (12 cartas)** ou **10/12 (combos)** apertar, corta-se nesta ordem exata (do primeiro que sai ao último):
1. **Ilustrações dos 4 combos** (usa a moldura bicolor com os dois ícones de naipe já prontos — custo zero de arte).
2. **Combos (4ª vaga):** em corte por prazo de código (`Estalo` de G passar de `09/12`), sai **`Tempo Guardado` primeiro** (é o único combo caro em código, pois grava dano no Parado e mexe no `Estalo`; `Estilhaço` e `Fricção` são baratos no `EnemyStatus` e `Pós-imagem` é médio — o estilo `Relógio Parado` segue de pé pela sinergia `Golpe em Eco` + `Badalada Muda` + `Instante Perfeito`). Fora desse gargalo, se precisar enxugar 1 combo, sai `Fricção` (ficam os 3 de `combate-e-cartas.md` §4); se apertar mais, sai a 4ª vaga inteira e ficam as 12 cartas.
3. **Números flutuantes de dano coloridos** (ficam só os ícones de estado nos inimigos e as cores nas vagas).
4. **3 cartas de Esquiva/Especial mais caras em efeito no chão:** `Rastro de Ferrugem` (faixa no chão) → `Instante Perfeito` (Lento global) → `Passo em Eco` (fica com 9 cartas).
5. **Restante das 7 cartas novas:** `Golpe em Eco` → `Golpe Arrastado` → `Badalada Oxidante` → `Badalada Rápida` (volta para as 5 cartas já prontas e testadas hoje).
- **Nunca cortar do Pacote 2:** alinhamento das 4 cores oficiais dos naipes e ícones de `Parado` / `Ferrugem` nos inimigos (baratos e multiplicam a leitura das 5 cartas que já existem).

### O que NÃO entra no jam (com motivo)
- **Raridade (Comum / Raro / Épico):** os níveis `N1 / N2 / N3` + o bônus `"Na hora: +1 nível"` já fazem a carta escalar com clareza; raridade cria uma segunda camada de sorte que polui a leitura numa partida de 6 minutos e atrasa UI/balanceamento.
- **Moeda e loja entre salas:** introduz economia (fonte, ralo, preços, sala de loja, tela de compra e balanceamento de inflação) numa torre de apenas 4 salas; o jogador já tem uma decisão de alto peso após cada sala (1 de 3 cartas) e a pressão de tempo do `"Na hora"`.
- **Níveis nos combos (N1–N3):** combos já são o pico raro da 4ª vaga; nível único mantém a oferta limpa em 4–5 escolhas.
- **Os outros 2 combos (`Pressa + Pausa` e `Eco + Ferrugem`):** 4 combos já dão 2 combos por naipe e 1 por estilo de partida; ficam guardados para a torre de 3 níveis depois do jam.

---

## 7. O que não conferi

- **As 7 cartas novas e os 4 combos ainda não rodaram no jogo:** os números de combate vêm do modelo matemático (`calc/dps_pacote2.py`) e da simulação de 10 000 ofertas/partidas (`calc/sim_pacote2.py`), não do robô nem de pessoas.
- **Vigia ainda em calibração (P14 em 08/12 e 10/12):** o robô de G sem as 12 cartas marcou `42–46 s` e `80–117` de vida perdida a 70% de esquiva (contra meta `80–120 s` e `40–60` perdidos) e apontou que a Estocada D não é escapável correndo em linha reta (a confirmar pelo Programador Líder). A decisão de subir a vida do Vigia (`2400 → 2700–3000`) e ajustar o golpe D sai após a rodada P14 com `--build=<estilo>` em `08/12` (12 cartas) e `10/12` (com combos).
- **Sensação visual na tela cheia:** poluição visual com `Golpe em Eco` + `Pós-imagem` + `Rastro de Ferrugem` juntos precisa de revisão de captura em `run_hidden.py` quando o Artista Técnico ligar os efeitos.
