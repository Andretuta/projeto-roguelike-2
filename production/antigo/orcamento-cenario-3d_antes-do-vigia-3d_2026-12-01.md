# Orçamento do pacote do navegador e da memória de vídeo (3D em tudo)

**[2] Diretor Técnico, 01/12/2026. Ordem geral do chefe e2145bb8 (decisões novas do usuário).** Substitui a versão de 01/12 com o teto de 14 MB só para o cenário (`production/antigo/orcamento-cenario-3d_teto-14MB_2026-12-01.md`). Vale para o jam, até 15/12. Vira ADR depois do envio.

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
| **Cenário** (`assets/art/environment/`) | **27** | 6,3 | torre01, Casa dos Pesos e a arena do Vigia em 3D, cor + relevo |
| **Bonecos e armas** (`assets/art/characters/`, `assets/art/weapons/`) | **20** | 5,9 | herói, Corda-Curta, Tique, Atirador e Vigia, com tiros e armas. Herói hoje: 4,8 |
| Áudio | 7 | 4,5 | música OGG e efeitos QOA, mais os sons dos tiros |
| Interface e cartas (12 ilustrações) | 5 | 0,8 | |
| Efeitos (`src/vfx`, `assets/art/vfx`) | 3 | 0,03 | |
| **Fontes** | **1,5** | **7,9** | **Estoura hoje:** 7,5 MB são as 5 fontes Monaspace do LimboConsole, que é ferramenta de teste (item 4.1) |
| Código, cenas e dados | 3 | 0,6 | |
| Addons e outros | 2,5 | 0,1 | |
| **Total** | **~79** | **36,2** | |

Um grupo acima do teto é cortado **dentro do próprio grupo**, pela ordem do §5. Ele não come a folga de outro grupo sem o meu OK.

## 3. Memória de vídeo por sala (≤ 256 MB)

**Na Web (gl_compatibility), toda textura vira RGBA8 na placa:** 4 bytes por pixel, mais 1/3 com mipmaps. A compressão do arquivo (com perda ou sem perda) só reduz o download, **não a memória de vídeo**. Uma peça de 1024 × 1024 custa 5,6 MB de vídeo, seja qual for o formato.

| Grupo carregado na sala | Teto | Hoje |
|---|---|---|
| **Cenário da sala** (kit + subida + fundo, ou a arena) | **96 MB** | 19 a 25 MB |
| **Bonecos e armas presentes** (herói + tipos de inimigo da sala + tiros) | **80 MB** | herói 17,7 MB |
| Cada tipo de inimigo (cor + relevo) | ≤ 16 MB | — |
| Vigia | ≤ 24 MB | — |
| Interface, cartas e efeitos | 32 MB | — |
| Resto (telas de efeito, mapa de luz, fontes) | ~48 MB | — |

Uma sala com herói e 3 tipos de inimigo fica em ~66 MB de bonecos. A arena do Vigia tem herói + Vigia + ajudantes.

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
5. **Mipmaps** só em peça que aparece reduzida (zoom, subida, boneco ao longe). Peça sempre em 1:1 fica sem eles (−25% de vídeo).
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
9. **Assets grátis da internet:** só CC0, MIT ou CC BY, com linha em `production/CREDITOS.md`. Eles passam pelas mesmas regras de tamanho e formato. Modelo grátis entra renderizado em tiras, como os nossos.

### 4.1 Ganhos já vistos (a fazer, com dono)

| Ganho | Quanto | Dono | Como |
|---|---|---|---|
| Tirar as 5 fontes Monaspace do LimboConsole do pacote Web | **−7,5 MB** de download | [2] Programador Líder + [2] Release Manager | O console usa a fonte do jogo, ou o LimboConsole sai da exportação junto com o `DevToolsGate` (FERRAMENTAS §17). Não apague as fontes: o autoload as carrega |
| `tests/`, `tools/` e `prototypes/` fora do pacote (filtro da exportação) | −0,1 MB | [2] Release Manager | Filtro de exclusão no preset |
| Cor do herói com perda | ~−2,5 MB (a medir) | Diretor de Arte decide | Item 4.2 |

## 5. Corte, se um grupo estourar (nesta ordem)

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
- A memória de vídeo de inimigo 3D: ainda não há nenhum no jogo. Os tetos de 16 e 24 MB vêm do herói.
