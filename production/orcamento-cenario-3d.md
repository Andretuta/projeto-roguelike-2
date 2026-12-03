# Orçamento do pacote do navegador e da memória de vídeo (3D em tudo)

**[2] Diretor Técnico, 01/12/2026. Ordem geral do chefe e2145bb8 (decisões novas do usuário).** Substitui a versão de 01/12 com o teto de 14 MB só para o cenário (`production/antigo/orcamento-cenario-3d_teto-14MB_2026-12-01.md`). Vale para o jam, até 15/12. Vira ADR depois do envio.

**Revisão de 01/12 (noite), pedido do chefe 4aaefe3d: memória de vídeo do Vigia 3D.** Decisão A + M na §3.1: o Vigia sobe para **≤ 80 MB** na conta do robô (≤ 64 MB reais), a arena tem teto próprio de **230 MB**, os outros inimigos são liberados ao entrar nela e os atlas de boneco ficam **sem mipmaps**. Versão anterior: `production/antigo/orcamento-cenario-3d_antes-do-vigia-3d_2026-12-01.md`.

O que mudou: herói, inimigos, armas, terreno e arena passam a ser 3D. Eles continuam renderizados no Blender e entram no jogo como tiras de cor + relevo (caminho A, `production/decisao-bonecos-3d.md`). Acabou o teto fixo do pacote. A regra agora é **tamanho razoável e otimização obrigatória**.

## 1. Os tetos

| O quê | Meta | Alerta | Limite que nunca se passa | Hoje (01/12) |
|---|---|---|---|---|
| **Download do navegador**: soma dos arquivos depois do gzip, que é como o itch.io serve | **≤ 80 MB** | **100 MB**: nenhuma arte nova entra até cortar | itch.io (abaixo) | **36,2 MB** (motor 10,1 + pck 26,0 + js 0,1) |
| **Memória de textura na GPU numa sala** (`RENDER_TEXTURE_MEM_USED`) | **≤ 256 MB** | **200 MB** | — | 121,8 MB (medida do chefe) |
| **Chamadas de desenho numa sala** | ≤ 400 (ADR-0003) | 300 | — | 117 a 211 |

**Limites do itch.io para HTML5.** Fonte: `https://itch.io/docs/creators/html5`, lida pelo [2] Release Manager em 01/12 e registrada em `production/release/vibejam-dev-envio.md` §3.
- No máximo **500 MB** extraídos; nós temos 66,6 MB.
- No máximo **200 MB** por arquivo; o nosso maior é o `index.wasm`, com 39,5 MB.
- No máximo **1.000 arquivos**; nós temos 9.
- Caminho com até **240 caracteres**.
- Precisa de `index.html` na raiz.
- O itch comprime html, js, wasm e pck com gzip sozinho.

Por isso a regra do projeto é **`index.pck` ≤ 150 MB bruto**, com folga para os 200 MB.

**Regra do vibejam.dev** (v1.5, mesma fonte): "Mostre uma tela de carregamento se o jogo demorar mais de alguns segundos." Pelo cálculo, sem cache e antes de compilar o motor, os 80 MB levam **~32 s a 20 Mb/s** e ~13 s a 50 Mb/s. Hoje são 14 s e 6 s. **A meta de 80 MB é um teto, não um alvo:** cada MB a menos é jogador que não desiste na barra. Acima de ~60 MB, recomendo a tela de carregamento com a cara do jogo (`html/custom_html_shell`, Release Manager).

## 2. Divisão do download (MB depois do gzip)

| Grupo (como o `tools/medir_pacote.py` conta) | Teto | Hoje | O que cabe |
|---|---|---|---|
| Motor (`index.wasm` + `index.js`) | fixo | 10,1 | — |
| **Cenário** (`assets/art/environment/`) | **21** | 6,3 | torre01, Casa dos Pesos e a arena do Vigia em 3D, cor + relevo |
| **Bonecos e armas** (`assets/art/characters/`, `assets/art/weapons/`) | **26** | 5,9 | herói, Corda-Curta, Tique, Atirador e Vigia, com tiros e armas. Herói hoje: 4,8. Projeção de 02/12: ~20 MB (hoje 5,9 + Vigia v3 ~10 + golpes do herói em 5 vistas ~3,5; limite de parada dos golpes: 6 MB) |
| Áudio | 7 | 4,5 | música OGG e efeitos QOA, mais os sons dos tiros |
| Interface e cartas (12 ilustrações) | 5 | 0,8 | |
| Efeitos (`src/vfx`, `assets/art/vfx`) | 3 | 0,03 | |
| **Fontes** | **1,5** | **7,9** | **Estoura hoje:** 7,5 MB são as 5 fontes Monaspace do LimboConsole, que é ferramenta de teste (item 4.1) |
| Código, cenas e dados | 3 | 0,6 | |
| Addons e outros | 2,5 | 0,1 | |
| **Total** | **~79** | **36,2** | |

Um grupo acima do teto é cortado **dentro do próprio grupo**, pela ordem do §5. Ele não come a folga de outro grupo sem o meu OK.

Em 01/12 (noite) passei 6 MB do cenário (27 → 21) para os bonecos (20 → 26), por causa do Vigia 3D. O cenário usa 6,3 hoje. O `tools/medir_pacote.py` já usa os tetos novos.

## 3. Memória de vídeo por sala (≤ 256 MB)

**Na Web (gl_compatibility), toda textura vira RGBA8 na placa:** 4 bytes por pixel, mais 1/3 com mipmaps. A compressão do arquivo (com perda ou sem perda) só reduz o download, **não a memória de vídeo**. Uma peça de 1024 × 1024 custa 5,6 MB de vídeo, seja qual for o formato.

**Duas réguas:**
- **Real**: largura × altura × 4 sem mipmaps. É o que a placa usa, e o que a linha "por grupo" do robô mostra para textura sem mipmaps.
- **Robô**: a linha `[bot] memória de textura na GPU no fim` (`RENDER_TEXTURE_MEM_USED`). Ela conta toda textura **como se tivesse mipmaps**, mesmo sem eles: ×1,26 a ×1,33 da régua real. Medi em 01/12: um atlas de 4096 × 3072 sem mipmaps aparece como 64 MB no robô e ocupa 48 MB na placa. No herói, 22,0 MB reais dão 27,8 MB no robô.

**Regra:**
- O teto da **sala inteira** usa a régua do robô (a linha do total).
- Os tetos **por grupo e por boneco** usam a régua real.
- Nunca some número real com o total do robô sem converter (×4/3, para ficar do lado seguro).

| Grupo carregado na sala | Régua | Teto | Hoje |
|---|---|---|---|
| **Cenário da sala** (kit + subida + fundo, ou a arena) | real | **96 MB** | 19 a 25 MB |
| **Bonecos e armas presentes** (herói + tipos de inimigo da sala + tiros) | real | **80 MB** (na arena: **110 MB**) | sala comum ~53 MB projetados; arena ~89 MB projetados (02/12) |
| **Herói** (atlas oficial + os 3 golpes em 5 vistas, que substituem o atlas de preparo) | real | **≤ 44 MB**; atlas dos golpes ≤ 26 MB | 22,0 MB medidos (chefe, 02/12) → **~40 MB** projetados (golpes: ~23 MB, a partir do ataque1 medido em 7,0 MB) |
| Cada tipo de inimigo (cor + relevo) | real | ≤ 16 MB | Atirador 3,1; Tique 0,8; Corda-Curta ~9 (tiras com mipmaps) |
| **Vigia** (cor + relevo, atlas único + vidro trincado) | real | **≤ 64 MB** (≤ 80 no robô) | **48,6 MB** (atlas v3, 128 quadros, conta do chefe em 02/12) |
| Interface, cartas e efeitos | real | 32 MB | — |
| Resto (telas de efeito, mapa de luz, fontes) | real | ~48 MB | — |
| **Sala inteira, arena do Vigia** (`mostrador_iv`) | **robô** | **≤ 230 MB**: exceção ao alerta de 200, nunca acima de 256 | **142,8 MB** medidos (02/12, corpo provisório, liberação ligada) → **~218 a 223 MB** projetados com o Vigia 3D e os golpes novos |

A arena do Vigia tem só herói + Vigia (onda 1/1, sem ajudantes).

**Conta da arena inteira (02/12), na régua do robô:**
- Os 142,8 medidos.
- − ~9 das tiras do Corda-Curta.
- \+ o Vigia: 48,6 reais × 1,26 a 1,33.
- \+ o aumento do herói: 18 reais × 1,26 a 1,33.
- = **~218 a 223 MB**.

A folga até 230 fica entre 7 e 12 MB. Se o herói bater o limite de parada (golpes com 26 MB), a arena vai a ~227.

**Se a medida real da arena passar de 220:** liberar as peças da subida na arena (−16 MB no robô) passa a ser obrigatório. Hoje é o item 2(c) da §3.1, "se der".

### 3.1 Decisão do Vigia 3D (01/12, pedido do chefe 4aaefe3d): A + M

**Pergunta.** O plano do animador (`production/qa/tripo-inimigos/plano_vigia.md` §5) dá ao Vigia 128 quadros em 2 lados + espelho, corpo de 300 px e ~88 mil px recortados por quadro. Isso dá ≈ 56 MB de vídeo, contra o teto antigo de 24 MB, que tinha vindo do herói.

**Medida.** Fiz um atlas falso do tamanho do Vigia: 128 quadros de toon com contorno de 2 px, empacotados com a eficiência do atlas do herói (0,875). Deu **4096 × 3072 de cor** e **2048 × 1536 de relevo**. Rodei sem janela (`tools/run_hidden.py`, área de trabalho oculta, `janelas_na_tela=0`), um processo por variante, numa RTX 3060. A memória da placa foi lida pelo contador do Windows "GPU Process Memory". Sonda e números: pasta `scratch/vigia-vram` do Diretor Técnico.

| Atlas | `opengl3`, placa dedicada | `opengl3_angle` (o caminho do Chrome e do Edge no Windows): dedicada + compartilhada | Conta do robô |
|---|---|---|---|
| Vigia sem mipmaps | **60,0 MB** | 85,5 + 63,5 MB | 80,0 MB |
| Vigia com mipmaps (o padrão de importação de hoje) | 80,3 MB | 85,6 + 85,4 MB | 80,0 MB |
| Herói (2 atlas) como importado hoje, com mipmaps | 36,2 MB | 36,2 + 37,0 MB | 27,8 MB |
| Herói sem mipmaps | 19,4 MB | 36,2 + 29,4 MB | 27,8 MB |

Outras medidas da mesma sonda:
- Ler o atlas de cor: 37 a 45 ms em WebP sem perda e 132 a 142 ms em PNG.
- Enviar o atlas à placa: 16 a 23 ms sem mipmaps.
- Isso é no computador. No navegador, espere algumas vezes mais.

**Sala do chefe, antes × depois** (robô parado 20 s na sala, `--room=mostrador_iv --torre=vigia`):

| | Conta do robô | `opengl3` real (processo todo) | `opengl3_angle` real (processo todo) |
|---|---|---|---|
| Sala comum, `casa_pesos_1`, hoje | 130,3 MB | 196,9 + 74,4 MB | 149,0 + 116,3 MB |
| Arena hoje, Vigia provisório em tiras do Corda-Curta | 150,6 MB | 217,9 + 78,4 MB | 166,1 + 127,3 MB |
| Arena com o Vigia 3D, **sem** liberar nada, vindo dos andares 1 a 4 com 3 inimigos 3D na memória | **~270 MB** (estoura 256) | — | — |
| Arena com o Vigia 3D, **com A + M** | **~206 a 222 MB** | ~271 + ~95 MB | ~243 + ~182 MB |

As linhas de projeção somam a medida da arena com a medida do atlas falso e tiram as tiras do Corda-Curta (~9 MB). Elas são cálculo, não medida da arena com o Vigia de verdade.

**Saídas avaliadas:**

- **A, escolhida: subir o teto do Vigia e liberar os outros inimigos ao entrar na arena.**
  - Na onda 1/1 não há Corda-Curta, Atirador nem Tique. A sala do chefe fica perto de uma sala comum cheia.
  - Hoje os atlas **nunca são liberados**: o `ActorSprite` guarda `_atlases` e `_strips` em variável estática, e a textura fica viva até o fim do jogo. Liberar precisa de código (abaixo).
- **M, junto com A: atlas de boneco sem mipmaps.**
  - O `ActorSprite` desenha com `TEXTURE_FILTER_LINEAR` (sem mipmaps), e o `normal_tex` do shader é `filter_linear`. Os mipmaps importados hoje (`mipmaps/generate=true` no herói e no Atirador) **nunca são lidos**.
  - Tirar os mipmaps não deve mudar a imagem. O ganho medido é de −25% na placa no `opengl3` e de −25% na memória compartilhada no ANGLE. A dedicada do ANGLE não muda.
- **B, recusada: textura por índice de paleta (R8 + tabela de cores).**
  - O ganho seria de 60 para ~24 MB. Só a cor encolhe: o relevo não tem paleta e continua RGBA8.
  - O custo:
    - uma ferramenta de quantização;
    - importação em R8;
    - no `actor_sprite.gdshader`, o filtro linear tem de ser feito à mão (4 leituras de índice + 4 de paleta por pixel), e as 12 leituras de alfa da borda e do recorte passam pela paleta;
    - testes e a aprovação do Diretor de Arte.
  - São ~3 a 4 dias de Artista Técnico + Animador + Programador de Inimigos, a 2 semanas do envio.
  - O risco: a redução 4× do render cria muito mais de 256 pares de cor e alfa no contorno anti-serrilhado, e a quantização quebra justamente o contorno de 2 px.
- **C, recusada: tirar o relevo só do chefe.**
  - Ganharia −20%, mas o chefe ficaria com luz diferente do herói e dos outros inimigos. Isso fere a regra do usuário "mesmo acabamento em tudo".
  - Fica como corte de emergência na §5, se a medida real passar de 230.
- **D, recusada: compressão de VRAM (S3TC, BPTC, ETC2) na Web.**
  - O S3TC tem 2 cores por bloco de 4 × 4. Um contorno de 2 px entre duas cores chapadas dá 3 cores no bloco, e ele mancha. Sem o recorte 4× aprovado pelo Diretor de Arte, não entra.
  - Também exigiria 2 formatos (desktop e celular), o que dobra essas texturas no download, e o BPTC não existe no Safari.

**Riscos que ficam com a decisão A + M:**
- **Placa integrada e navegador.** No ANGLE, o atlas ocupa memória dedicada e também uma cópia na compartilhada. Numa placa integrada, tudo isso é memória do sistema: ~425 MB na arena, contra ~265 MB numa sala comum. Em máquina de 8 GB isso cabe. Com 4 GB, há risco de perda do contexto WebGL; não medi.
- **Tamanho de uma textura.** Um lado de 4096 cabe no limite do WebGL2 em qualquer placa de computador. Acima disso, não.
- **Travada ao carregar.** Ler e enviar o atlas leva ~60 ms no computador. No navegador, espere 0,2 a 0,5 s. Por isso o atlas carrega **durante a subida** para a arena, nunca no primeiro quadro dela.

**O que cada dono faz:**

1. **[2] Animador 3D de Inimigos** (renderiza): a arte não muda, só o empacotamento.
   - **Atlas de cor único com no máximo 4096 × 3072** (12,6 milhões de px). Nenhum lado passa de 4096.
   - Relevo em **meia resolução** (≤ 2048 × 1536), na mesma disposição.
   - Empacotar com eficiência **≥ 0,85** (o herói tem 0,875).
   - Cor e relevo **sem perda**.
   - O `.import` dos dois com **`mipmaps/generate=false`**.
   - Se os 128 quadros não couberem nesse retângulo, corte quadros de idle e de andar, nunca a resolução nem os avisos.
   - Mande ao chefe a medida dos primeiros quadros: px recortados por quadro e a projeção do atlas.
2. **[2] Programador de Inimigos e Projéteis** (põe no jogo):
   - (a) Criar uma função estática no `ActorSprite` que libera o cache (`_atlases` e `_strips`) das artes que não estão na sala. O herói nunca sai. Chamar ao montar a sala `mostrador_iv`, antes de o Vigia aparecer.
   - (b) Pré-carregar o atlas do Vigia durante a cena de subida para a arena.
   - (c) Se der, liberar também as peças da subida na arena (−16 MB na conta do robô).
   - (d) Um teste GUT, sem janela: depois de entrar na arena, as texturas do Corda-Curta, do Atirador e do Tique não estão no cache (`ResourceLoader.has_cached`) e a do herói está.
   - (e) A linha do robô na arena: `[bot] memória de textura na GPU no fim` ≤ 230.
   - Esse lote toca o `ActorSprite`. Revisão minha.
3. **Mipmaps fora dos atlas que já existem** (`char_heroi*`, `char_atirador*`): mesma troca do `.import`, com uma foto antes e depois na mesma semente, passando no `tools/arte_qc.py`.
   - Quem faz é o dono de cada atlas. O chefe distribui.
   - O teto de 16 MB por inimigo vale **sem mipmaps**.
4. **Eu:** confiro a medida da arena com o atlas real (07/12) e reviso o lote do item 2.

## 4. Regras de otimização (obrigatórias)

1. **Texturas do tamanho necessário:**
   - 1 pixel da textura por pixel da tela em 1920 × 1080 com zoom 1. Mais que isso é desperdício.
   - Lado máximo: **2048 px no cenário**, **4096 px em atlas de boneco** (o herói tem 1276 × 2836).
   - Peça que se repete (piso, parede): ≤ 1024 × 1024.
   - Fundo: ≤ 1920 × 1080, um por sala.
2. **Compressão com perda:**
   - **Cor do cenário: com perda** (WebP, `compress/mode=1`, `lossy_quality` 0,7, como os 54 arquivos de hoje). **Obrigatório.**
   - **Cor dos bonecos e das armas:** com perda **só se** o `arte_qc.py` e o Diretor de Arte aprovarem na foto da sala, porque o contorno de tinta de 2 px sofre. Sem aprovação, fica sem perda.
   - **Relevo (`_n`): sempre sem perda**, porque a perda estraga os vetores. Hoje 1 arquivo fora da regra: `env_torre01_mec_engrenagem_g_coroa_n_256.png` está com perda. Quem conserta é o dono do kit.
3. **Relevo em meia resolução** (como o herói). Só ganha relevo a peça que a luz alcança. Piso de fundo e paisagem pela janela ficam sem.
4. **Atlas:**
   - Peças pequenas e soltas (< 512 px) vão para páginas de 2048 por kit, com cor e relevo na mesma disposição.
   - Animação de boneco vai em atlas de grade, não em tira longa, para respeitar os 4096 px.
   - Peça que se repete não vai para atlas.
5. **Mipmaps** só em peça que aparece reduzida (zoom, subida, boneco ao longe) **e** que é desenhada com filtro que lê mipmaps (`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`). Peça sempre em 1:1 fica sem eles (−25% de vídeo).
   - **Atlas e tiras de boneco: sempre `mipmaps/generate=false`.** O `ActorSprite` não lê mipmaps (§3.1).
6. **Áudio:**
   - Música e ambiente longo (> 5 s) em **OGG Vorbis**, que é como as 12 músicas de hoje já estão.
   - Efeito curto em WAV importado com **QOA** (`compress/mode=2`), como os 81 de hoje. Ele toca leve com muitas vozes; o OGG em efeito curto pesa no processador da Web.
   - Nada em WAV sem compressão.
7. **Só o jogo vai no pacote:**
   - GLB, `.blend`, referências do Tripo, `concept/`, `antigo/`, `production/` e `design/` ficam fora.
   - `concept/` já tem `.gdignore`. **Todo GLB novo do Tripo vai para uma pasta com `.gdignore`**: sem ele, a Godot importa o modelo e ele entra no pacote.
   - O jogo só usa as tiras renderizadas, nunca o GLB.
8. **Compressão para a placa** (S3TC, ETC2): **não usar no jam.**
   - Ela cortaria a memória de vídeo para 1/4, mas aumenta o download.
   - Celular e Mac pedem um 2º formato, o que dobra essas texturas.
   - Volta à mesa só se a memória de vídeo passar do alerta de 200 MB.
   - Foi avaliada e recusada para o Vigia em 01/12 (§3.1, saída D). A arena tem a exceção de 230 MB.
9. **Assets grátis da internet:** só CC0, MIT ou CC BY, com linha em `production/CREDITOS.md`. Eles passam pelas mesmas regras de tamanho e formato. Modelo grátis entra renderizado em tiras, como os nossos.

### 4.1 Ganhos já vistos (a fazer, com dono)

| Ganho | Quanto | Dono | Como |
|---|---|---|---|
| Tirar as 5 fontes Monaspace do LimboConsole do pacote Web | **−7,5 MB** de download | [2] Programador Líder + [2] Release Manager | O console usa a fonte do jogo, ou o LimboConsole sai da exportação junto com o `DevToolsGate` (FERRAMENTAS §17). Não apague as fontes: o autoload as carrega |
| `tests/`, `tools/` e `prototypes/` fora do pacote (filtro da exportação) | −0,1 MB | [2] Release Manager | Filtro de exclusão no preset |
| Cor do herói com perda | ~−2,5 MB (a medir) | Diretor de Arte decide | Item 4.2 |

## 5. Corte, se um grupo estourar (nesta ordem)

Para a arena do Vigia acima de 230 MB, a ordem é outra:
1. Liberar as peças da subida.
2. Quadros de idle e andar do Vigia.
3. Relevo do Vigia em 1/3 da resolução.
4. Por último, a saída C: o Vigia sem relevo, com o OK do Diretor de Arte.

Para os outros grupos:

1. Relevo nas peças longe da luz.
2. Mipmaps em peça 1:1.
3. Quadros por segundo em parado e andando (antes dos golpes).
4. Peças repetidas reduzidas para 768 px.
5. Variações do mesmo piso.
6. Quadro do boneco de 256 para 192 px.

Se ainda faltar, a decisão é do chefe, com o usuário: tirar conteúdo ou dividir o pacote. A divisão seria um `.pck` extra baixado durante as primeiras salas (`ProjectSettings.load_resource_pack`). Isso é código novo e não está no plano do jam.

## 6. Como medir a cada pacote

**1. Download e limites do itch**, a cada exportação, pelo [2] Release Manager, antes de dizer pronto:

```
python -I tools/medir_pacote.py build/itch-vibejam/timerush-navegador.zip --json build/itch-vibejam/medida.json
```

- Mostra o bruto e o gzip de cada arquivo, o total contra 80/100 MB e os limites do itch.
- Mostra o `index.pck` aberto por grupo, com o teto da §2, e as 10 maiores entradas.
- Sai com código 1 se algo passar do limite.
- Lê o zip ou a pasta, não grava nada, a não ser o `--json`.
- Medida de 01/12: 36,19 MB; só o grupo "fontes" acima do teto.

**2. Memória de vídeo e chamadas de desenho por sala**, com o robô (`tests/playtest/autoplay_bot.gd`) pelo `tools/run_hidden.py`, com o renderizador de verdade. O `--headless` dá zero.
- Linhas do robô: `[bot] memória de textura na GPU no fim` (teto 256), `[bot] texturas carregadas por grupo` e `chamadas de desenho (máximo)` (teto 400).
- Rodar no salão, na `casa_pesos_1` e, quando existir, na arena do Vigia.
- **Pedido ao dono do robô:** hoje o grupo "kit" conta só `torre01`. Ele precisa contar todo o `assets/art/environment/` fora da subida, para pegar a Casa dos Pesos e a arena. Hoje elas caem em "resto".

**3. Arte nova:** passa no `python -I tools/arte_qc.py` e no `--tela --nivel N` da foto da sala, como sempre.

**4. Quem mede o quê:**
- O Release Manager anota a linha de total e os grupos em cada envio de pacote ao chefe.
- O dono de cada arte nova manda a linha do robô da sala onde ela entra.
- Eu confiro quando um grupo passa do teto.

## 7. Não medido

- Navegador com placa integrada e em celular.
- O tempo de download real; os números acima são cálculo.
- O custo da cor com perda nos bonecos (contorno de 2 px).
- A memória de vídeo de inimigo 3D: ainda não há nenhum no jogo. O teto de 16 MB vem do herói.
- O Vigia de verdade. A medida de 01/12 usa um atlas falso do mesmo tamanho; o atlas real sai em 07/12.
- O navegador de verdade (Chrome, Firefox, Safari), placa integrada e Mac. A medida foi no `opengl3` e no `opengl3_angle` do executável, numa RTX 3060.
- A arena com o Vigia 3D e a liberação ligada: os números da §3.1 são projeção.
