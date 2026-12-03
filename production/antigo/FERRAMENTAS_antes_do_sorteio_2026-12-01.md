# Ferramentas e materiais gratuitos: análise de 30/11/2026

Feita pelo chefe a pedido do usuário. Regras que filtram tudo aqui:
- ADR-0001: código do jogo só em GDScript; C# e GDExtension (código nativo) só com ADR nova. Shader só `canvas_item`, nos dois drivers.
- Engine 4.7.2: addon só entra se a versão dele declarar 4.7, ou se o [2] Diretor Técnico testar.
- Licença: CC0 e MIT entram direto. CC BY entra com crédito na tela de créditos e em `production/CREDITOS.md`. Sem licença clara, não entra.
- Personagens e cenário de fora não entram como arte final: brigam com o desenho à mão do jogo. Servem só de provisório.
- Download fica numa pasta nova e própria (`tools/externos/<nome>/` para programas, `addons/<nome>/` para addons). Programa portátil, sem instalador com administrador.
- **Espaço no disco C: (regra de 01/12/2026):** material bruto ou intermediário de teste acima de **200 MB** (renders 4×, sequências longas de captura de quadro, cópias de rascunho de release) vai **direto para `E:\TIMERUSH-arquivo-qa-<data>\`**, mantendo a árvore relativa, e **nunca fica no C:**. No C: ficam apenas relatórios `.md`, medições `.json`, folhas finais, GIFs, scripts e as fotos citadas em relatórios.

## 1. Addons da Godot (dentro do jogo)

| Addon | O que poupa | Licença | Godot 4.7 | Quando |
|---|---|---|---|---|
| GUT 9.7.x (bitwes/Gut, ramo `godot_4_7`) | Testes automáticos de verdade no lugar dos scripts soltos de `tests/smoke` | MIT | sim, versão própria para 4.7 | já |
| Beehave 2.9.3 (bitbrain/beehave) | IA dos inimigos em árvore de comportamento, com editor visual; serve para elite e guardião | MIT | sim, a 2.9.3 declara 4.7 | passo 5 (guardião) |
| LimboConsole (limbonaut) | Console de testes dentro do jogo: dar carta, criar inimigo, pular de andar | conferir | conferir | passo 2 (cartas) |
| Maaack's Game Template / Menus Template | Menu principal, opções salvas, pausa e tela de créditos que lê `ATTRIBUTION.md` | MIT (conferir o LICENSE) | a loja diz "For Godot 4.7" | antes do primeiro .exe para o usuário |
| Input Helper (nathanhoad) | Detecta teclado ou controle e permite trocar botões | MIT | a versão 4.7.0 existe | junto com os menus |
| Godot State Charts (derkork) | Máquina de estados visual | MIT | conferir | só se o código do herói ficar difícil |

### Parecer do [2] Diretor Técnico (30/11/2026)

Conferido contra o ADR-0001 (só GDScript, renderer Compatibility) e a Godot 4.7.2. Cada addon foi baixado do GitHub oficial, na versão marcada, numa pasta à parte (`scratch/addons_eval` do workspace do Diretor Técnico), e aberto sem janela (`--headless`: importação, jogo e editor). Fora o GUT, nada foi instalado no projeto.

| Addon | Versão conferida | Licença (lida no LICENSE) | Teste na 4.7.2 | Parecer | Entra em |
|---|---|---|---|---|---|
| GUT | 9.7.1 (a tag `v9.7.1` é igual ao ramo `godot_4_7`); o projeto dele declara 4.7 | MIT | importa sem erro; 5 testes de prova passam; um teste que falha de propósito faz sair com 1; o `combat_sim_check` continua 102 de 102 | **Aprovado e instalado** em `addons/gut` | já |
| LimboConsole | 0.8.0 (a última) | **MIT** (confirmada, Serhii Snitsaruk, 2024) | importa, abre no editor e roda sem erro; os 5 comandos do jogo foram executados sem janela (30/11) | **Instalado em 30/11** em `addons/limbo_console`, com `addons/limbo_console.cfg` (`disable_in_release_build=true`). Abre com a tecla ` (crase). Comandos nossos em `addons/torre_console/torre_console_commands.gd` (autoload `TorreConsole`, só em build de teste): `inimigo [id] [quantos]`, `andar <n>`, `sala [id]` (abre só essa sala, por exemplo `casa_pesos_1`; sem nome volta ao salão), `subir`, `curar [vida]`, `badalada` | já |
| Maaack's Game Template | 1.8.0; o projeto declara 4.7; renderer Compatibility | MIT (confirmada no `LICENSE.txt`) | roda e abre no editor sem erro. Na primeira importação dá 16 erros de tradução que somem na segunda (os arquivos de tradução são gerados na mesma passada) | **Aprovado**, só os addons de menu, opções e créditos. Entra antes do primeiro .exe (ordem do chefe, 30/11); antes, conferir que ele não briga com o `main.tscn` e o HUD | antes do primeiro .exe para o usuário |
| Beehave | 2.9.3; o projeto declara 4.7 | MIT | não testado (não foi pedido agora) | **Aprovado; entra com a IA do Vigia** (ordem do chefe, 30/11). Copiar só `addons/beehave`: o repositório traz um gdUnit4 com C# que não entra | passo 5 (guardião) |
| Input Helper | 4.7.0 (é a versão do addon, não da Godot: o projeto dele declara 4.4) | MIT (Nathan Hoad) | importa e carrega sem erro na 4.7.2 (30/11) | **Instalado em 30/11** em `addons/input_helper`, sem `InputHelper.cs` e o `.uid` dele (ADR-0001: nada de C#). Autoload `InputHelper`. Ninguém usa ainda: entra no código com os menus e a tela de ajuda | já instalado; uso junto com os menus |
| Godot State Charts | 0.22.5 | **MIT** (confirmada, Jan Thomä, 2023) | não testado; o projeto de exemplo é C# com Forward+ | **Recusado por agora**: o herói é uma máquina de estados em GDScript que já funciona e tem 102 conferências. Reabrir só se o código do herói ficar difícil; se entrar, sem a pasta `csharp/` | — |

Fora por enquanto:
- LimboAI: é GDExtension, pede ADR nova. O Beehave cobre o mesmo uso em GDScript.
- Phantom Camera: a câmera já segue as regras 6.5 do GD; trocar seria refazer.
- GdUnit4: a última versão confirmada é para Godot 4.5.
- Dialogic e Dialogue Manager: diálogo está fora do escopo.
- Parecer do [2] Diretor Técnico: concordo com os quatro. Nota para o preset de exportação: `addons/gut/` e `tests/` ficam fora do .exe (filtro de exclusão), porque o GUT é só ferramenta de teste.

## 2. Programas para fazer arte e som (fora do jogo, sem ADR)

| Programa | Para que serve no nosso jogo | Licença |
|---|---|---|
| Laigter 1.14 | Gera mapa de normais (o relevo que o shader acende) direto das imagens do Ilustrador: herói, inimigos, engrenagens e paredes | programa GPLv3; o mapa gerado é nosso |
| Material Maker 1.8 | Texturas que se repetem sem emenda (pedra, tijolo, latão, madeira), já com mapa de normais. Resolve a "massa do prédio" que não pode ser preto chapado | MIT |
| Blender 5.2.5 LTS (portátil) | Modelar engrenagem e mecanismo em 3D e renderizar em quadros isométricos, com mapa de normais. Dá giro 3D de verdade às engrenagens que saem da parede | GPL; o que ele renderiza é nosso |

**Em uso, por ordem do usuário (30/11).** Blender, Laigter e Material Maker estão em `E:\ferramentas` (zips originais em `E:\ferramentas\_downloads`). Esta ordem vale sobre o "Recusado por ora" do parecer do Diretor de Arte abaixo. Regra de sempre: nenhum programa abre janela na tela do usuário, todo comando tem tempo limite e é encerrado no fim, nada fica parado esperando clique.

| Programa | Caminho | Como rodar sem janela | Conferido |
|---|---|---|---|
| Blender 5.2.5 LTS | `E:\ferramentas\blender-5.2.5-windows-x64\blender.exe` | `blender.exe -b --factory-startup --python <script.py>` (com `timeout`); render em EEVEE (`BLENDER_EEVEE`), fundo transparente (`film_transparent`), saída por `render.filepath` | sim: `E:\ferramentas\_teste	este.py` renderizou um cilindro 128×128 (`RENDER_OK`) |
| Laigter 1.14 | `E:\ferramentas\laigter\laigter-windows\laigter.exe` | `laigter.exe --no-gui -d <pasta ou imagens> -n [-l <pasta de saída>] [--flatten]` (com `timeout`); `-c`, `-o`, `-p` geram especular, oclusão e paralaxe; `-r <preset>` carrega um preset | a ajuda da linha de comando responde; o mapa normal das partes do herói vai ser a primeira prova real |
| Material Maker 1.8 | `E:\ferramentas\material_maker\material_maker_1_8_windows\material_maker.exe` | ainda **sem** caminho sem janela conferido. É um programa feito na Godot; até alguém provar a exportação pela linha de comando com tempo limite, só roda pelo mesmo esquema do `tools/run_hidden.py` (área de trabalho escondida) | não |
| rembg | Tira o fundo das imagens geradas no próprio computador, sem gastar crédito | código MIT; conferir a licença do modelo escolhido |

## 3. Materiais prontos

| Material | Uso | Licença |
|---|---|---|
| Kenney Particle Pack (80 sprites) e Smoke Particles | Faíscas de golpe, vapor dos canos, poeira na luz da janela, brilho de carta; tingir com a paleta | CC0 |
| Kenney Input Prompts | Ícones de tecla e botão de controle na linha de ajuda da tela | CC0 |
| game-icons.net (mais de 4.000 ícones) | Base dos símbolos de naipe e de carta; o Diretor de Arte redesenha por cima | CC BY 3.0: crédito ao autor de cada ícone |
| Poly Haven (texturas) | Só como mapa de normais e de detalhe embaixo da pintura, nunca como cor visível (é foto e brigaria com o estilo) | CC0 |
| godotshaders.com | Shaders prontos de dissolver, piscar e contorno: morte do inimigo virando faísca | por shader (CC0 ou MIT); conferir cada página |

### Parecer do [2] Diretor de Arte (30/11/2026)

> Superado em parte em 30/11: o usuário mandou usar Blender, Laigter e Material Maker (quadro acima). O resto do parecer continua valendo.

Nada foi instalado: nenhuma peça do Salão precisou de programa novo, e instalar o que não vai ser usado só gasta disco e atenção. Decisão por item:

| Item | Decisão | Motivo |
|---|---|---|
| Material Maker | **Recusado por ora** | A massa do prédio, a parede e os pisos saíram da imagem do Higgsfield (crédito já aprovado) ou da própria parede, com emenda feita na bancada (`tools/salao4_pecas.py`): 512×512, sem emenda nos 4 lados e no tom da tinta. Não foi conferido se o Material Maker exporta sem abrir janela; sem essa prova, não entra. |
| Laigter | **Recusado por ora** | O relevo das paredes já vem do `wall_relief.gdshader`; o mapa de normais é opcional. Se o Programador Líder pedir o mapa, ele sai da própria imagem, em Python (filtro Sobel sobre a luz da pintura), sem janela e sem instalar. Não foi testado. |
| Blender (portátil) | **Recusado por ora** | A engrenagem que gira hoje é sprite girando dentro de um nó inclinado e passou nas provas. Volta a ser uma opção só se o usuário pedir giro 3D de verdade. `-b` roda sem janela, mas não foi testado aqui. |
| rembg | **Recusado** | O fundo transparente já vem pronto do Higgsfield (`background: transparent`) e do [2] Ilustrador; o que sobra de halo sai com `clean_alpha` e `dehalo` da bancada. O modelo do rembg é um download grande e a licença dele ainda teria de ser conferida. |
| Kenney Particle Pack | **Aprovado em princípio, não baixado** | CC0, serve para vapor, poeira na luz da janela e faísca. Hoje nenhuma peça pede: os fachos de janela e as partículas são formas da engine, por decisão técnica. O site da Kenney devolveu 403 para o `curl` simples e a ligação de download não aparece no HTML da página; baixar exigiria o navegador. Quando o Programador Líder pedir vapor ou poeira, o primeiro caminho é desenhar o sprite mole (círculo com degradê) na bancada, sem licença nenhuma; se não bastar, baixar o pacote e registrar em `production/CREDITOS.md`. |

## 4. O que dá para acrescentar ao jogo com isso

- Inimigo morre dissolvendo em faíscas e engrenagens (shader de dissolver + faíscas Kenney).
- Vapor saindo dos canos e poeira flutuando nas faixas de luz das janelas do salão.
- Engrenagens renderizadas no Blender, girando com volume real.
- Ícones certos de teclado ou controle na tela de ajuda.
- Menu, opções, pausa e créditos prontos para o primeiro .exe.
- Console de testes para provar as cartas do passo 2 sem jogar a sala inteira.

## 5. Rodada 2 (30/11/2026): mais mecânica e visual

Já temos no código, então não entra addon para isso: tremor de tela, pausa no impacto (hitstop) e rastro do herói na esquiva (`combat_world.gd`, `hero.gd`, `room_camera.gd`). Fica de fora o Whumpkit Lite (antigo Wallop Lite, MIT), que faz o mesmo.

### Mecânica (addons em GDScript; o [2] Diretor Técnico confere licença e 4.7.2)

| Item | Para que serve aqui | Licença | Versão / Godot | Recomendação |
|---|---|---|---|---|
| Debug Menu (godot-extended-libraries) ou o fork da Antz | Mostra na tela FPS, tempo de quadro, CPU e GPU; o fork mostra também chamadas de desenho e VRAM. Fecha o item 7 (FPS) e as contas de teto do ADR-0002 | MIT (o original) | 1.2.0, Godot 4.2+ | **já**, só em build de teste |
| GodotGAS | Efeitos com duração e acúmulo (lento, ferrugem que corrói, pressa) feitos como Resource. É o núcleo das cartas de tempo | conferir | declara 4.7+ | avaliar no passo 2 |
| Stats Leveling (Coding Quests) | Atributos com modificadores fixos e em % marcados pela origem (a carta X dá +20% de dano) | conferir | declara 4.7+ | alternativa ao GodotGAS; escolher um só |
| Tiled + YATI | Desenhar o layout da sala (pilares, pontos de surgimento, decalques) num editor visual, em vez de escrever o `combat_rooms.json` à mão. Mapa ortogonal: a engine continua projetando | Tiled GPL (programa); YATI MIT | YATI 2.2.9, Godot 4.3+ | passo 3 (sequência de salas). O YATI avisa sobre a ordem de desenho no mapa isométrico, por isso usar mapa reto |
| AStarGrid2D e NavigationServer2D (da própria Godot) | Inimigo contornar pilar em vez de travar nele | da engine | 4.7 | já existe na engine; usar quando a sala fechada tiver pilares no meio |
| Card Framework (chun92) | Mão de cartas com arrastar e soltar | MIT | 1.4.0, Godot 4.6 | **recusado**: escolher 1 de 3 não precisa disso |
| Gaea 2.0 | Geração procedural de mapas | MIT | Godot 4.6, "early development" | **recusado**: as salas são feitas à mão |

### Visual

| Item | Para que serve aqui | Licença | Recomendação |
|---|---|---|---|
| Esqueleto 2D da Godot (Skeleton2D + Polygon2D) | Animar um desenho cortado em partes (braço, cabeça, tronco) com ossos: movimento suave com uma imagem só. Ideal para o guardião, que é grande e caro de desenhar quadro a quadro | da engine (documentação 4.7) | **forte candidato** para o guardião (passo 5) |
| Stylized 2D VFX Lite | Corte de espada em meia-lua com borda quente, pronto | MIT | testar no lugar do arco ciano de hoje |
| Trail2D | Rastro genérico para a lâmina | MIT | alternativa ao de cima |
| VFX 2D Free | 4 efeitos, inclusive corte; GDScript; roda no Compatibility; testado na 4.7 | CC BY 4.0 (crédito obrigatório); feito com ajuda de IA | só se os dois acima não servirem |
| ComfyUI + FLUX.1 schnell (ou Flux.2 Klein 4B) | Gerar imagem **neste computador, sem crédito e sem limite**. A RTX 3060 de 12 GB roda; o disco E: tem 123 GB livres. Roda como servidor, sem janela | ComfyUI: conferir (GPL); schnell e Klein 4B: Apache 2.0 (uso comercial liberado) | **maior ganho**; instalação pesada (~20 a 30 GB), esperar o sim do usuário |
| TripoSR (ou SF3D) + Blender sem janela | Transformar o desenho de uma engrenagem em modelo 3D e renderizar quadros girando, com mapa de normais | TripoSR MIT | junto com o ComfyUI, se o usuário quiser giro 3D de verdade |
| Real-ESRGAN (linha de comando) | Ampliar imagem barata (1K) para 2K no computador, sem gastar crédito de alta qualidade | conferir (o Upscayl, que usa ele, é AGPL) | junto com o ComfyUI |

Fora: OpenToonz e Krita (bons, mas são para uma pessoa desenhar com janela aberta; nenhum bot usa); glow 2D da engine (no renderer Compatibility é limitado e não ajustável).

### Parecer do [2] Diretor Técnico, rodada 2 (30/11/2026)

Conferido contra o ADR-0001 (só GDScript, renderer Compatibility, shader só `canvas_item` nos dois drivers) e a Godot 4.7.2. Cada item foi baixado do repositório oficial indicado pela loja da Godot, numa pasta à parte (`scratch/addons_eval2` do workspace do Diretor Técnico). Licença lida no arquivo LICENSE. Os testes rodaram sem janela: `--import`, `--headless --editor --quit`, script de teste herdando de `SceneTree`, e imagem por `tools/run_hidden.py` nos drivers `opengl3` e `opengl3_angle`. Só o Debug Menu foi instalado. ComfyUI, TripoSR e Real-ESRGAN não foram tocados.

| Item | Versão conferida | Licença (lida) | Só GDScript? | Teste na 4.7.2 | Parecer | Passo |
|---|---|---|---|---|---|---|
| **Debug Menu: fork da Antz** (escolhido no lugar do original) | 1.3.0 (`antzGames/Antz-Debug-Menu`, 29/06/2026); o projeto dele declara 4.7 e Compatibility | MIT (Hugo Locurcio e colaboradores; a Antz mantém o mesmo arquivo) | sim, 3 scripts | carrega e roda sem erro; no jogo, nos dois drivers, mostra chamadas de desenho (184 no Salão) e VRAM (90 MB); as 108 conferências e os 5 testes do GUT continuam passando | **Aprovado e instalado** em `addons/debug_menu`. O original 1.2.0 (MIT, 2 scripts) não mostra chamadas de desenho nem VRAM, que é o que precisamos medir | já |
| GodotGAS | 1.1.2 (`yulrun/godot-gas`, 13/10/2026); declara Godot 4.6+ | MIT (Matthew Janes, 2026; o arquivo está em `GodotGAS/LICENSE`, não na raiz) | sim, 51 scripts | os 43 scripts do addon carregam sem erro, desde que o autoload `GameplayCueManager` esteja registrado (sem ele, falham na análise) | **Recusado para as cartas de tempo**: pesado (tags, cues, autoload, painel no editor) e repete o `CombatModifier` que já existe. Os efeitos contam o tempo no `_process` da engine e em timers, fora do relógio da simulação (`world.step`), então não andariam nos testes sem janela. O efeito periódico dele é voltado a turnos (`tick_on_turn_start`) | — |
| Stats Leveling (Coding Quests) | 1.0.0 (`CodingQuests/godot-stats-leveling`, 08/10/2026); declara 4.7 e Compatibility, "testado na 4.7.2" | MIT (CodingQuests, 2026) | sim, 5 scripts | importa e roda sem erro; o `Stat` cria e lê os modificadores | **Dos dois, é o que combina**, mas só em parte: modificador fixo e em %, marcado pela origem (`set_modifier("carta/pressa_ataque", ...)`), serve para **Pressa** e para o **Lento** (o maior vale). Não tem duração, pilhas nem pulsos (**Ferrugem**: 5 pilhas, 4 de dano/s em pulsos de 0,5 s), nem repetição atrasada (**Eco**, que já tem gancho: `world.schedule_strike`). XP e níveis não servem. Recomendação: no passo 2, um componente de estados nosso, de umas 100 linhas, no relógio da simulação; se quiserem atalho, copiar só a ideia do `Stat` com modificador por origem | passo 2 decide |
| Stylized 2D VFX Lite (REEBOO) | 1.0.0 da loja (commit `0fb078c`, 26/10/2026); o projeto dele é Forward+, declara 4.4 | MIT (REEBOO Labs, 2026) | sim: 4 scripts e 7 shaders `canvas_item` (`blend_premul_alpha, unshaded`, sem ler a tela) | forçado em Compatibility, o corte em meia-lua (`slash_arc`) desenha sem erro em `opengl3` e `opengl3_angle`; o teste dele mesmo (4 efeitos, dois de cada ao mesmo tempo) passou | **Aprovado para testar** no lugar do arco ciano. Ao adotar: copiar só o efeito usado e o shader dele para `src/shaders/`, com a nota da licença (regra do ADR-0001: shader fica em `src/shaders/`), e conferir com a nossa luz e o `screen_grade`. O pacote completo (26 efeitos) é pago no itch: fora | passo 2 ou acabamento do golpe |
| Trail2D (Gabbinetto) | sem versão (commit `ab3fb5e`, 16/11/2022); declara 4.0 | MIT (Gabbinetto, 2022) | sim, 20 linhas (`extends Line2D`) | desenha sem erro nos dois drivers | **Recusado**: é um `Line2D` que guarda as últimas posições. Fazemos o mesmo em poucas linhas, já no relógio da simulação (o dele usa `_physics_process`), como o rastro da esquiva. O VFX Lite acima é o melhor candidato para o corte | — |
| YATI (importador do Tiled) | 2.2.9 no `plugin.cfg` da ponta do repositório (a tag mais nova é v2.2.10); declara 4.3+; usar a pasta `GDScript/` (há uma cópia separada em C#) | MIT (Roland Helmerichs, 2023-2026) | sim, na pasta `GDScript/` | importa e abre no editor sem erro | **Recusado para o passo 3, por agora**: o YATI gera `TileMapLayer`, e as nossas salas não são feitas de tiles (são JSON em U, projetados pela engine). E o Tiled só funciona com janela aberta, que nenhum bot usa. Se o usuário quiser desenhar as salas ele mesmo, a rota é: Tiled em mapa ortogonal, 1 tile = 1 U, camadas de objeto (pilares, surgimento, decalques, props), exportar `.tmj` (JSON) e um conversor nosso, pequeno, de `.tmj` para `combat_rooms.json`, sem YATI | passo 3, só se o usuário for desenhar |
| Esqueleto 2D da Godot (`Skeleton2D` + `Bone2D` + `Polygon2D` com pesos) | da engine 4.7.2 | da engine (MIT) | sim | um braço de 2 ossos com pesos dobra suave nos dois drivers do Compatibility; 1 chamada de desenho por parte | **Aprovado para o guardião** (passo 5). **Atualizado pelo ADR-0003 (30/11): vale também para o herói e os elites, com um atlas por personagem e até 6 chamadas de desenho cada.** Cabe no ADR-0001: não precisa de shader nem de código nativo. Custo: 1 chamada de desenho por parte (um guardião de 10 a 14 partes usa 10 a 14 das 160 chamadas livres para a luta) e o cálculo dos ossos na CPU, desprezível nesse tamanho. Antes de produzir a arte: testar uma parte com o nosso `actor_sprite.gdshader` (piscar e luz de borda) e pedir ao [2] Diretor de Arte a imagem cortada em partes com sobra nas juntas | passo 5 (guardião) |

**Debug Menu, como ficou instalado:**
- `addons/debug_menu/`: o addon da Antz, sem mudança. `addons/debug_menu_gate/debug_menu_gate.gd`: autoload `DebugMenu` (única linha nova em `project.godot`) que só carrega o menu em build de teste (`OS.is_debug_build()`): editor, testes e .exe de depuração. No .exe de lançamento ele se apaga sem carregar nada. O plugin de editor do addon não foi ligado: ele mexeria no `project.godot`.
- No jogo: F3 mostra ou esconde (compacto, detalhado), F4 muda o tamanho da letra, F5 salva uma foto em `user://screenshots`. Começa escondido.
- Para medir sem tecla: `python tools/run_hidden.py --shot <arquivo.png> --frames 180 --scene res://scenes/rooms/combat_room.tscn -- -- --debug-menu=detailed`. Com o `--shot`, o FPS mostrado não vale (a gravação força o ritmo); chamadas de desenho e VRAM valem. O FPS real se lê em execução normal pelo `run_hidden.py` sem `--shot`, com a placa de vídeo livre.
- Preset de exportação de lançamento: excluir `addons/debug_menu/*`, `addons/gut/*` e `tests/*`. O `addons/debug_menu_gate/` fica, porque é o autoload.
- Imagens: `docs/architecture/img/ferramentas-*.png` (Debug Menu no Salão, corte do VFX Lite, Trail2D, esqueleto 2D).

## 6. ComfyUI deste computador, código aberto comparado e ElevenLabs (30/11/2026, chefe)

### ComfyUI em G:\comfy-studio (já instalado pelo usuário)
- ComfyUI 0.44.0 (GPL-3.0; o que ele gera é nosso), Python 3.12, torch 2.8 com CUDA, RTX 3060 12 GB, 16 GB de RAM.
- Modelos: Z-Image Turbo int8 (Apache 2.0, no F:), FLUX.1 schnell GGUF Q5 (Apache 2.0), SDXL base 1.0 (OpenRAIL++), IP-Adapter Plus SDXL (copia o estilo de uma imagem de referência), Wan 2.2 TI2V 5B e Wan 2.2 Animate 14B Q3 (vídeo e animação de personagem, Apache 2.0), pré-processadores de ControlNet (sem modelo de ControlNet baixado).
- **O G: tem menos de 1 GB livre.** A pasta `G:\comfy-studio\ComfyUI\output` e os arquivos `ep01` são de outro projeto do usuário: não mexer.
- Como usar: `powershell -NoProfile -File tools\comfy\comfy_local.ps1 ligar|desligar|estado`. Liga sem janela, com entrada, saída e temporários em `E:\roguelike2-comfy`. Desligar ao terminar.
- Teste do chefe: o img2img (variação a partir de uma imagem) do Z-Image Turbo, a partir da imagem-alvo do Salão, com força 0,5, 10 passos e 1344×768. Gerou 2 imagens em 132 s, de graça. Estão em `production/qa/evidence/comfy-teste/`.
- **Decisão do usuário (30/11/2026): "a imagem está horrível". O ComfyUI está fora da arte do jogo, inclusive para completar partes.** O script `tools/comfy/comfy_local.ps1` fica só como registro.
- **Veredito do teste: não serve como arte do jogo.** O modelo enche o chão de objetos sem sentido (um cano gigante e uma passarela cruzando a arena), mistura perspectivas, deixa uma textura de "redemoinho" em parede e piso, perde o traço limpo do alvo e sai em metade da resolução. A arte final continua com o GPT Image (Ilustrador e Higgsfield).
- Para que o ComfyUI serve: muitas tentativas de graça em coisas pequenas e controladas. Variação de cor com força baixa (0,25 a 0,35), textura que repete, completar partes escondidas de personagem (inpainting) e testes de animação com o Wan. Cada uso precisa ser comparado com o alvo antes de entrar no jogo.

### Código aberto comparado com o nosso
- Tremor de tela: o Whumpkit Lite (MIT) é melhor. Tem trauma que se acumula, tremor que cresce como trauma ao quadrado e ruído suave com semente. Vai para o `room_camera.gd` pelo [2] Programador Líder, com o aviso MIT.
- Pausa no impacto: o nosso é melhor (congela só a simulação e guarda o comando do jogador); o deles para o jogo inteiro pelo `Engine.time_scale`. Fica o nosso, com o teto de 0,4 s copiado deles.
- Trail2D: 21 linhas e nada além do nosso rastro de esquiva.

### ElevenLabs
- Conectada pelo usuário em 30/11/2026 (Marketplace). Plano Starter, ativo: 25.101 de 51.185 créditos usados no mês; a conta renova por volta de 6/12/2026. Tem efeito sonoro v3 com opção de laço sem emenda, música (eleven_music_v2_5) e voz.
- Preço dos efeitos sonoros (páginas da ElevenLabs divergem; conferir no painel): no site, 40 créditos por segundo quando a duração é fixada (200 por geração com duração automática); na API, 11 créditos por segundo ou 100 por geração.
- Uso mínimo proposto: só os dois sons que não têm gravação livre (engrenagem girando e elevador), em laço curto de 3 s, com 2 tentativas cada. São 12 s, cerca de 130 a 480 créditos, conforme a tabela que valer. Gastar só com o limite liberado pelo usuário.

## Fontes

- Godot 4.7: https://godotengine.org/releases/4.7/
- GUT para 4.7: https://gut.readthedocs.io/en/v9.7.0/ e https://raw.githubusercontent.com/bitwes/Gut/main/README.md
- Beehave: https://github.com/bitbrain/beehave/releases
- LimboConsole: https://github.com/limbonaut/limbo_console (asset 3338 na biblioteca da Godot)
- Maaack: https://github.com/Maaack/Godot-Game-Template e https://store.godotengine.org/asset/maaack/maaacks-game-template/
- Input Helper: https://github.com/nathanhoad/godot_input_helper
- Godot State Charts: https://godotengine.org/asset-library/asset/1778
- LimboAI: https://github.com/limbonaut/limboai
- GdUnit4: https://godotengine.org/asset-library/asset/4390
- Laigter: https://azagaya.itch.io/laigter e https://laigter.readthedocs.io/en/latest/Introduction/intro.html
- Material Maker: https://www.cgchannel.com/?p=179645
- rembg: https://github.com/danielgatis/rembg
- Kenney: https://kenney.nl/assets/particle-pack , https://kenney.nl/assets/smoke-particles , https://kenney.nl/assets/input-prompts
- game-icons.net: https://game-icons.net/about.html
- Poly Haven: https://polyhaven.com/license
- godotshaders.com: https://godotshaders.com/shader-license/mit/
- Rodada 2:
  - Debug Menu: https://github.com/godot-extended-libraries/godot-debug-menu e fork da Antz https://store.godotengine.org/asset/antz/antz-debug-menu/
  - GodotGAS: https://store.godotengine.org/asset/indiegamedad/godotgas/
  - Stats Leveling: https://store.godotengine.org/asset/codingquests/stats-leveling/
  - YATI: https://github.com/Kiamo2/YATI
  - Card Framework: https://godotengine.org/asset-library/asset/3616
  - Gaea: https://gaea-docs.readthedocs.io/
  - Whumpkit/Wallop Lite: https://godotengine.org/asset-library/asset/5526
  - Esqueleto 2D: https://docs.godotengine.org/en/4.7/tutorials/animation/2d_skeletons.html
  - Stylized 2D VFX Lite: https://godotengine.org/asset-library/asset/5564
  - Trail2D: https://godotengine.org/asset-library/asset/edit/6604
  - VFX 2D Free: https://godotengine.org/asset-library/asset/5496
  - FLUX.1 schnell no ComfyUI: https://huggingface.co/Comfy-Org/flux1-schnell/blob/main/README.md e https://docs.comfy.org/tutorials/flux/flux-1-text-to-image
  - TripoSR: https://github.com/VAST-AI-Research/TripoSR
  - Upscayl/Real-ESRGAN: https://sourceforge.net/mirror/upscayl/
  - Glow no Compatibility: https://github.com/godotengine/godot/issues/66455
  - Repositórios conferidos pelo Diretor Técnico: https://github.com/antzGames/Antz-Debug-Menu , https://github.com/yulrun/godot-gas , https://github.com/CodingQuests/godot-stats-leveling , https://github.com/REEBO0/godot-stylized-2d-vfx-lite , https://github.com/Gabbinetto/Trail2D-addon , https://github.com/Kiamo2/YATI

## 7. Blender, Laigter e Material Maker em uso (30/11/2026, [2] Artista Técnico)

O "recusado por ora" da seção 3 caiu: o usuário mandou usar. Os três estão portáteis em `E:\ferramentas` (instalados pelo chefe). Regra que vale para os três: nenhuma janela na tela do usuário; processo escondido e com tempo limite. Licenças e resultado em `production/CREDITOS.md`.

| Programa | Versão e licença | Como roda sem janela | Testado | Uso hoje |
|---|---|---|---|---|
| Blender | 5.2.5 LTS, GPL (o render é nosso) | `blender.exe -b --factory-startup --python <script> -- <args>`, com `Start-Process -WindowStyle Hidden`, saída redirecionada e tempo limite | sim: EEVEE, Freestyle, câmera ortográfica 30°/45° conferida contra o piso do jogo (1 U em gx = (45,25; 22,63) px; 64 px de altura = 64 px) | engrenagens G, M e P em giro 3D: `tools/blender/engrenagens.py` e `tools/blender/montar_previa.py`. Prévia em `production/qa/evidence/engrenagens-blender/`, esperando aprovação do chefe |
| Laigter | 1.14, GPLv3 (o mapa é nosso) | `laigter.exe --no-gui -d <imagem ou pasta> -n -l <saída> --flatten`, escondido, com tempo limite (não abriu interface em nenhuma rodada) | sim: as 12 tiras do herói | mapas de normais do herói (`tools/normais/normais_personagem.py laigter`). Comparado com o Sobel nosso (`... sobel`): o Laigter deu volume mais limpo e ficou |
| Material Maker | 1.8, MIT | `material_maker.exe --export-material --target "<alvo>" -o <saída> <arquivo.ptex>` | **falhou.** Com `--headless` não gera arquivo (ele precisa da placa de vídeo para calcular a textura). Na área de trabalho oculta (`tools/run_hidden_exe.py`, nenhuma janela na tela) ele fecha com erro de acesso à memória (0xC0000005) logo depois de "Exporting...", com os alvos "Godot/Godot 4 Standard" e "Blender" e com os drivers Vulkan, D3D12 e OpenGL. Também avisa "Cannot open user://export_targets" | **não usado.** Só funcionaria abrindo a janela, o que a regra proíbe. A massa do prédio segue com a textura de hoje |

Ferramenta nova do Artista Técnico: `tools/run_hidden_exe.py` roda qualquer programa na mesma área de trabalho oculta do `tools/run_hidden.py` (sem o `--path` da Godot) e sai com 125 se alguma janela aparecer ou pegar o foco.

Acréscimo (30/11/2026, [2] Artista Técnico), 2ª tentativa das engrenagens:
- `tools/blender/contorno_pintura.py` (Python puro, numpy e Pillow): tira o contorno do alfa de uma peça pintada e grava os polígonos em JSON.
- `tools/blender/engrenagens_pintadas.py` (Blender `-b`): extruda esse contorno com chanfro e põe a pintura do kit na face. Grava a vista do jogo e o mapa de normais de frente de cada peça.
- `tests/playtest/engrenagem_normais_probe.tscn`: troca, só durante a execução, os mapas de normais da G no jogo, para comparar.

Acréscimo (30/11/2026, [2] Artista Técnico), 3ª tentativa das engrenagens. Decisão do chefe: o giro fica liso na engine; o Blender faz só o chanfro e a cor da lateral; a espessura vem da silhueta empilhada.
- `tools/blender/engrenagens_relevo.py` (Blender `-b`): grava o mapa de normais de frente, com chanfro, da coroa e do cubo de G, M e P. Grava também a faixa da lateral `lateral_latao.png` (512 × 32, latão escuro gasto, sem emenda na volta).
- `tools/blender/normais_1x.py` (numpy e Pillow): reduz o mapa de 4x para o tamanho da pintura.
- `prototypes/engrenagem_espessura/` reúne o protótipo:
  - `espessura.gdshader` é uma cópia de `wall_relief.gdshader`, com a lateral nova;
  - `espessura_probe.tscn` troca o material das peças só durante a execução e grava fotos, os quadros do GIF, as chamadas de desenho e o tempo de quadro.
  - Não entra no jogo sem a aprovação do chefe e do Diretor de Arte.

Troca no jogo (30/11/2026, [2] Artista Técnico; decisão (a) do chefe e do Diretor de Arte): os 6 mapas `_n` das engrenagens (coroa e cubo de G, M e P) em `assets/art/environment/` agora vêm do Blender (`tools/blender/engrenagens_relevo.py` + `normais_1x.py`), com o mesmo nome, tamanho e importação. Os de antes estão em `assets/art/environment/antigo/*_antes_do_blender.png`. Pintura, giro e kit sem mudança. Provas em `production/qa/evidence/engrenagens-blender/v3-no-jogo/`. Nenhuma outra peça de metal pintada tem `_n` hoje (só as engrenagens e o herói), então o processo não foi aplicado a mais nada.

Integração da v3 (30/11/2026, [2] Artista Técnico; aprovada pelo chefe, estilo pelo Diretor de Arte, autorizada pelo Programador Líder): a lateral empilhada do WallRelief agora segue o material da borda de cada peça, em todas as peças com volume.
- Tabela `wall.relief_sides` em `scenery_kits.json`: latão e ferro com faixa do Blender (`assets/art/environment/env_torre01_lateral_{latao,ferro}_512x32.png`), pedra e tecido com cor lisa. Cada peça diz o seu material em `"side"`.
- Código (diff em `production/qa/evidence/engrenagens-blender/v4/lateral_v3.diff`):
  - `src/shaders/wall_relief.gdshader`: seção 3 e uniforms novas;
  - `src/gameplay/wall_relief.gd`: `sides` e `set_side`;
  - `src/gameplay/wall_machine.gd` e `src/gameplay/room_scenery.gd`: só as chamadas.
- Mapas `_n` das engrenagens refeitos com chanfro de 3 px (`engrenagens_relevo.py --chanfro 3`). Os originais estão em `antigo/`, e os de 2 px ficam em `production/qa/evidence/engrenagens-blender/v3/normais-1x/`.
- Sonda de conferência: `tests/playtest/relevo_pecas_probe.tscn`. Ela fotografa cada peça da primeira sala no jogo e com a lateral lisa de antes.

Render padrão do herói 3D (01/12/2026, [2] Artista Técnico; ordem do chefe depois da troca do casaco consertado). Daqui em diante todo render do herói usa isto, para não voltar ao casaco antigo (`P = production/qa/tripo-heroi/pesos-casaco-2026-12-01`):
- **Modelo:** `P/heroi_casaco_consertado_v1_meshopt.glb` (pesos do casaco do [2] Animador Técnico 3D), com `limpa_pesos=0`.
- **Script:** `P/render-jogo/ferramentas/render_casaco_e5.py` = `render_e4.py` da etapa 4 + `liga_ossos_casaco(arm)` (de `P/liga_casaco.py`, ligado por padrão: `liga_casaco=1`); os ossos `Coat_*` ficam fora da mistura de pés e pernas.
- **Chamada:** `P/render-jogo/ferramentas/roda_render_casaco.sh <saída> <anims> <dirs> [kv extra]`. Já leva os parâmetros da etapa 5: `parametros_e4.txt` + ataque1 5b (`a1_fonte`, `a1_idle_w`) + `a3_giro_se=5`.
- **Depois do render:** `pos_e3.py --protege-ciano 0.7 --cabecas P/render-jogo/cabecas_casaco.json` e o reempacote do atlas único (ver `P/render-jogo/NOTA_TROCA_OFICIAL.md`).
- **Não usar mais:** o GLB antigo nem `etapa4/ferramentas/render_e4.py` sozinho para o herói (ficam só como histórico).
- Oficial trocado em 01/12/2026: `assets/art/characters/char_heroi_atlas_unico*` = `P/render-jogo/atlas/`; o anterior (etapa 5, casaco antigo) está em `assets/art/characters/antigo/heroi_3d_e5_2026-12-01/`. Provas em `production/qa/tripo-heroi/rodada6-golpes/troca-casaco/`.

## 8. Tripo AI: modelos 3D por IA (30/11/2026, chefe, a pedido do usuário)

> **Plano de gasto:** `production/tripo-plano.md` lista as 37 ferramentas da conexão `tripo-studio`, o que cada uma faz, o que usamos e o orçamento por fase (805 créditos mais 275 de reserva). Nada foi gerado até 30/11/2026.

- **O que é:** serviço que transforma texto ou um desenho em modelo 3D (GLB, FBX), e também põe textura, esqueleto e animação. Conta do usuário, região internacional.
- **Onde está:** programa oficial `tripo-cli` 0.11.4 em `E:\ferramentas\tripo-cli` (rodar com `node E:\ferramentas\tripo-cli\node_modules\tripo-cli\dist\cli.js <comando>`). No OpenBot, conexão `tripo` com 5 ferramentas: `tripo_make`, `tripo_task_get`, `tripo_task_wait`, `tripo_balance`, `tripo_history`. A chave fica em `%USERPROFILE%\.tripo`, fora do projeto.
- **Regras de uso:**
  - Sempre com `--no-open` (o programa abre navegador e visualizador se deixar) e `--json`.
  - `--dry-run` antes de qualquer geração: mostra o plano e a estimativa de créditos sem gastar nada.
  - Gera crédito do usuário (1 crédito = 0,01 dólar): só com limite aprovado, pedido pelo chefe. Sem limite, só `balance`, `history`, `models` e `--dry-run`.
  - Modelo `tripo-v3.1` por padrão (texto 20 créditos, imagem 30 com textura). O padrão do programa é o `P2`, que custa 110 ou mais: só usar se a malha limpa for necessária.
  - Não usar os modelos de imagem `banana*` (são Gemini; regra do usuário).
  - O modelo 3D não entra no jogo. Ele vai para o Blender sem janela, que gera os quadros 2D na câmera do jogo, com mapa de normais e contorno de tinta. Tudo é mostrado ao usuário antes de entrar no jogo.
- **Preços conferidos em 30/11/2026** (https://developers.tripo3d.ai/en/pricing): texto para 3D 10 sem textura e 20 com; imagem para 3D 20 e 30; textura HD +10; esqueleto automático 25; animação pronta 10 cada; converter formato 5 ou 10.
- **Saldo em 30/11/2026:** 0 créditos. Nenhuma geração feita.

### Duas carteiras do Tripo (30/11/2026)

O Tripo tem dois saldos que não se misturam (a ajuda do Tripo diz: "Web App credits are not API credits"):

| Carteira | Onde se vê | Saldo em 30/11 | Conexão no OpenBot |
|---|---|---|---|
| **Tripo Studio** (o site studio.tripo3d.ai, plano Starter do usuário) | no topo do site | 1.080 créditos | `tripo-studio` (endereço `https://msapi.tripo3d.ai/mcp`, entrada pela conta do usuário) |
| **Tripo API** (developers.tripo3d.ai) | `tripo balance` | 0 | `tripo` (programa `tripo-cli`) |

- **Usar a `tripo-studio`**, que é onde está o saldo. A `tripo` só serve se o usuário comprar créditos de API.
- Skill oficial instalada: `tripo-studio-mcp` (do repositório `Tripo-Developer/Tripo-Studio-MCP`, versão 0.1.2), para o chefe e para o [2] Artista Técnico. Ler a skill antes de chamar as ferramentas.
- Preços de referência do Studio (da skill, não são cobrança confirmada): modelo HD v3.1 a partir de texto ou de uma imagem 15; textura 2K +10, 4K +20; P1 35; P2 100; esqueleto 20; animação 20; exportar o próprio modelo não gasta crédito, mas o plano Starter tem cota de 45 por mês.
- A regra de gasto é a mesma: nenhuma geração sem limite aprovado pelo usuário, pedido pelo chefe.

## 9. Parar o tempo e muitos inimigos (30/11/2026, [2] Diretor Técnico, pedido do chefe)

Conferência para a Hora Parada e para o limite de inimigos vivos de `design/bonecos-e-niveis.md`. Os três projetos foram baixados numa pasta à parte, fora do projeto, e compilados num projeto de teste próprio na 4.7.2, sem janela (`--headless`, com tempo limite). Nada foi instalado no jogo.

| Projeto | Versão conferida | Licença (lida no LICENSE) | Só GDScript? | Compila na 4.7.2 | Relógio | Veredito |
|---|---|---|---|---|---|---|
| godot-timeflow (zekostudio) | commit `3f7e3f5`, 20/02/2026; plugin 1.0; o projeto dele declara 4.6 e Compatibility | **MIT** (zekostudio, 2024) | sim (0 arquivos C#) | sim: 25 scripts, 0 erros (com o autoload `Timeflow` que o plugin registra) | `_process` da engine: cada `TimeflowClock` soma `delta × time_scale` no próprio `_process`, em árvore de relógios (pai × filho) | **Copiar só a ideia.** Instalado, ele correria fora do `world.step` e brigaria com a pausa no acerto e com os testes quadro a quadro. Aproveitar: relógios com nome dentro do `CombatWorld` (`heroi`, `inimigos`, `projeteis`, `cenario`), escala do filho = pai × local, e os "adaptadores" que copiam a escala para `AnimationPlayer.speed_scale` e partículas. O módulo de rebobinar não interessa |
| godot-steering-ai-framework (GDQuest) | commit `9d7cf0d`, 13/09/2024 (sem versão nova desde 3.0.0); o projeto declara 4.1 | **MIT** (GDQuest, 2020) | sim (0 arquivos C#) | sim: 29 scripts, 0 erros | os comportamentos são contas puras (`calculate_steering(aceleração)`), quem chama passa o delta: andaria no nosso relógio | **Copiar só as fórmulas.** Ele trabalha em `Vector3` e cria objetos por agente e por quadro, e os agentes prontos são para `CharacterBody`/`RigidBody`, que não usamos. Aproveitar em `enemy.gd`, em U: separação com força pelo inverso do quadrado da distância, perseguir prevendo a posição do herói, chegar freando, e a mistura com pesos (`Blend`) e a prioridade (`Priority`). Nosso `world.steer` e `_separate_bodies` já cobrem o básico |
| BulletUpHell (Dark-Peace) | commit `750d816`, 13/05/2026; plugin 4.4 | **MIT** (Dark Peace, 2024) | sim (0 arquivos C#) | sim: 26 scripts, 0 erros (com o autoload `Spawning`) | `_physics_process` da engine, num autoload `Spawning` com física própria (`PhysicsServer2D`) e coordenadas de tela | **Rejeitado como addon; copiar a ideia.** Não tem escala de tempo (os tiros seguiriam voando na Hora Parada), usa física e tela, e o nosso combate é no chão, em U. Aproveitar: os parâmetros dos padrões (`PatternCircle`, `PatternLine`: quantidade, raio, ângulo total, giro por disparo, espalhamento, intervalo) e a ideia central dele, que resolve o nosso custo medido abaixo: **projétil é um registro numa lista, não um nó, e um só nó desenha todos**. A versão paga ("BLAST") fica fora |

Nada melhor apareceu para o nosso caso: os três resolvem o problema na engine (`_process`), e o nosso ponto forte é o relógio próprio da simulação. Beehave (já aprovado) continua sendo a escolha para os guardiões.

### Muitos inimigos: medida (30/11/2026)

Ferramenta: `prototypes/perf_inimigos/inimigos.gd` (`extends SceneTree`, só por `tools/run_hidden.py`). Sala 1 do Salão fechado, com a luz nova; N inimigos vivos e alertados em volta do herói (2 Corda-Curtas para cada Atirador; o herói não ataca nem morre); 1280×720, sem vsync, 900 quadros depois de 2 s. A placa de vídeo é compartilhada com outros programas: vale a comparação entre as linhas.

| Vivos | GL3: média / 99% / pior (ms) | ANGLE: média / 99% / pior (ms) | Chamadas de desenho (média) |
|---|---|---|---|
| 8 | 4,8 / 7,9 / 24,1 | 7,1 / 11,3 / 14,1 | 162 (GL3), 144 (ANGLE) |
| 14 | 5,7 / 10,4 / 15,4 | 9,0 / 14,3 / 18,1 | 169 |
| 20 | 6,7 / 10,6 / 16,0 | 11,1 / 16,1 / 20,9 | 193 (GL3), 211 (ANGLE) |
| 30 | 8,6 / 13,4 / 18,2 | 13,7 / 20,6 / 24,0 | 234 |
| 14 + 60 projéteis | 10,1 / 14,9 / 17,4 | 16,6 / 23,7 / 28,2 | 299 (máximo 347) |
| 14 + 150 projéteis | 15,1 / 23,1 / 27,3 | 27,0 / 38,5 / 42,2 | 451 (máximo 501): **passa do teto de 400** |

- Cada inimigo vivo custa cerca de 0,17 ms de CPU por quadro no GL3 e 0,30 ms no ANGLE, e cerca de 3,3 chamadas de desenho. O custo é de CPU (script e montagem do desenho), não de GPU.
- Cada projétil no ar custa cerca de 2 chamadas de desenho (sombra e traço) e 0,07 ms (GL3) a 0,12 ms (ANGLE).
- Criar um inimigo (instanciar, `setup` e entrar na árvore) custa 0,09 a 0,14 ms; criar um projétil, 0,008 ms.

**Limite seguro:** **14 vivos** (o do esboço), porque fica dentro da meta da sala cheia abaixo de 6 ms no GL3 (`production/TIME.md`). 20 vivos cabe nas chamadas e no 99% abaixo de 16,7 ms, mas passa de 6 ms no GL3 e fica no limite no ANGLE: só depois de cortar o custo por inimigo. Projéteis no ar: até **30** com o projétil de hoje (um nó cada). Padrão de tiro com mais que isso só depois do projétil em lote.

**Reaproveitamento de objetos (pooling):** não precisa, nem para inimigos nem para projéteis. Criar custa 0,1 ms e 0,008 ms. O que pesa é **um nó por projétil**, e a saída é guardar os projéteis como dados numa lista do `CombatWorld`, desenhados por um único nó (1 a 2 chamadas no total), o que já serve de pool. Proposta no ADR-0004.

## 10. Controle de qualidade da arte (30/11/2026, chefe, a pedido do usuário)

O usuário mandou capturas de uma discussão sobre um jogo feito com IA e pediu para usar as críticas como régua. As críticas: pixels de tamanhos diferentes na mesma tela, paleta enorme e sem escolha, contorno de cor diferente em cada boneco, sombra sem regra, fundo borrado, tom amarelado de imagem de IA e, por cima de tudo, **ninguém conferiu antes de mostrar**. O nosso jogo não é pixel art (`design/direcao-de-arte.md`, seção 1), mas cada crítica tem um irmão no nosso estilo.

| Crítica de lá | O irmão aqui | Como conferimos |
|---|---|---|
| Pixels de tamanhos diferentes | Traço de grossura e dureza diferentes entre bonecos e entre animações do mesmo boneco | grossura do contorno e nitidez |
| Paleta aleatória | Cor fora da paleta; vermelho ou ciano no cenário | `assets/art/paleta_torre_das_horas.gpl` e a medida de vermelho e ciano |
| Contorno de cor diferente em cada boneco | Preto puro em vez da tinta `#0B0C16`; tinta puxada para o marrom | cor da tinta |
| Borda serrilhada com sobra | Auréola clara em volta da figura recortada | borda meio transparente |
| Sombra sem regra | Luz de lados diferentes | **só a olho**, o programa não mede |
| Fundo borrado | Peça ampliada | nitidez |
| Tom amarelado | Claros puxados para o amarelo | tom dos claros |

**Ferramenta:** `tools/arte_qc.py` (Python, sem janela, não altera arte nenhuma).
- `python -I tools/arte_qc.py` confere toda a arte do jogo; `python -I tools/arte_qc.py caminho/arquivo.png` confere um arquivo novo.
- Diz REPROVADO com o motivo. Os limites estão no topo do arquivo (`REGRAS`); quem ajusta é o [2] Diretor de Arte.
- Resultado completo em `production/qa/arte-qc/arte_qc.json`.

**Primeira medida (30/11/2026): 100 de 129 arquivos passam.**
- Herói: 0 de 12. Dez tiras têm preto puro em 31 a 45% da tinta (o shader disfarça no jogo, a arte nasceu errada). As duas de corrida têm traço mais duro (nitidez 2938 e 3372 contra 1400 a 2280 das outras) e corpo mais fino.
- Corda-Curta: 0 de 7. Traço de 3 px (os outros têm 2), mais mole (nitidez 650 a 1030) e tinta puxada para o marrom.
- Atirador: 6 de 6.
- Cenário: 82 de 91. Sete com preto puro (grade e trilho do elevador, coroa da engrenagem grande, chapa e volante do painel, placa) e duas com auréola clara (`env_engrenagem_grande_512.png`, `env_sala_torre01_piso_1920x1080.png`).
- Interface: 12 de 13 (`ui_carta_vaga_esquiva_64.png`, preto puro).

- Mapas de normais (`_n`): 18 de 18. Não são cor: o programa confere só o tamanho igual ao da arte, o fundo em (128,128,255) e o comprimento do vetor. Correção de 30/11/2026, achado do [2] Artista Técnico (antes, passado o arquivo direto, o mapa era reprovado por "ciano" e por margem).

**Medida da tela do jogo** (3 capturas de 1280×720): azul em 78 a 90% da tela e latão em 3 a 7%; o guia pede 60 e 30. O azul está com saturação 34 (croma Lab) onde a paleta do guia dá uns 25. As capturas são em 1280×720 e a arte é para 1920×1080: o traço de 2 px aparece com 1,3 px.

**O que o programa não vê:** direção da luz, anatomia, se a pose lê de longe, se o boneco some no cenário. Isso continua sendo olho do Diretor de Arte e do chefe, com o alvo ao lado.

### Aseprite

- É o editor de pixel art que a discussão cita. **Pago**: R$ 67,99 no Steam (consulta de 30/11/2026). O código é aberto para ler e compilar para uso próprio, e a arte feita pode ser vendida; não pode redistribuir o programa (EULA; não é licença livre). Compilar aqui pede instalar o Visual Studio Build Tools (vários GB); hoje só há o CMake.
- Roda sem janela (`aseprite -b`), aceita script em Lua e troca de paleta por linha de comando (manual: `https://www.aseprite.org/docs/cli/`).
- Conexões para IA, todas MIT: `diivi/aseprite-mcp` (a mais usada, atualizada em 29/11/2026), `MalloyTheDev/aseprite-mcp`, `willibrandon/pixel-mcp`, `oaktreegames/aseprite-live-mcp`. Todas precisam do Aseprite instalado.
- Alternativa livre: LibreSprite (GPL-2.0, cópia antiga do Aseprite). É só ferramenta: a licença dela não passa para a arte.
- **Veredito do chefe:** não instalar agora. O jogo é desenho a tinta em alta resolução, não pixel art; o Aseprite não pinta nesse estilo. Onde ele ajudaria (paleta única, conferir tiras de animação) já está coberto pela paleta `.gpl` e pelo `arte_qc.py`. Passa a valer a pena se o usuário quiser peças em pixel art ou um jogo em pixel art. **Comprar é decisão do usuário.**

## 11. Sortear as salas da subida (30/11/2026, [2] Diretor Técnico, pedido do chefe)

**Pergunta:** existe código aberto para "sortear salas feitas à mão, com semente" que sirva aos níveis 1 a 5 de `design/niveis-esboco.md`?

**Como foi conferido:**
- Os três projetos que o chefe apontou foram baixados numa pasta própria, fora do projeto.
- O código foi lido e compilado na 4.7.2 num projeto de teste separado (`--headless`, com tempo limite).
- Mais quatro alternativas foram procuradas e conferidas pela página e pela licença no GitHub.
- Nada foi instalado no jogo.

| Projeto | Versão conferida | Licença (lida no LICENSE) | Compila na 4.7.2 | O que faz | Veredito |
|---|---|---|---|---|---|
| Gaea (gaea-godot) | 2.0 beta 6, commit `79461f6`, 18/10/2026 | **MIT** | sim: 136 scripts, 0 erros | Grafo de nós que gera uma grade e a pinta em `TileMapLayer` ou `GridMap` (os dois únicos desenhistas dele) | **Não serve.** As nossas salas não são grade de quadradinhos. Pior: cada nó chama `seed()` global (`runtime/graph_nodes/node_resource.gd`, linha 799), que é o gerador do nosso combate. Fica a ideia: semente da subida mais um "sal" por etapa |
| godot-constraint-solving (AlexeyBond), WFC | commit `45e3edd`, 13/05/2025 ("import to godot 4.4") | **MIT** | sim: 36 scripts, 0 erros | Wave Function Collapse e resolvedor de regras. Os mapeadores prontos são só `TileMap`, `TileMapLayer`, `GridMap` e mapa em camadas | **Não serve.** Arena feita à mão não é mapa por regra de vizinhança. Espalhar enfeites já é feito por semente no `RoomScenery`. Está sem commit há mais de um ano |
| SmartShape2D (SirRamEsq) | 3.3.2, commit `9617190`, 07/08/2026 | **MIT** | sim: 50 scripts, 0 erros | Polígono livre com textura de borda que segue a forma, na tela (`SS2D_Shape`, `Node2D`) | **Não serve agora.** Todos os níveis são salas fechadas (revisão do Diretor de Narrativa), e os vãos são retângulos no chão. As faces do vão usam o `Iso.wall_transform` que as paredes já usam. Só valeria com passarela curva |
| Edgar.Godot (RickyYCheng) | página de 16/06/2026 | **MIT** | não testado | Mapa de salas ligadas por portas (grafo), a partir de cenas ou de mapas do Tiled | **Não serve.** Exige a Godot com .NET ou uma extensão nativa, e o próprio autor avisa que está em desenvolvimento. A nossa torre é uma fila de salas, não um grafo |
| SimpleDungeons (majikayogames) | 02/04/2025 | **CC0** | não testado | Masmorra 3D a partir de salas prontas | **Não serve:** é 3D |
| FloorArchitect (Drejzer) | 15/12/2023, Godot 4.1 | **MIT** | não testado | Planta de salas em grade, como Isaac e Moonlighter | **Não serve:** é outro problema, e está parado desde 2023 |

**Veredito:**
- Nenhum serve. Escrevemos o nosso sorteador, de cerca de 150 linhas (ADR-0005).
- O trabalho difícil já está no jogo: a sala é um dicionário de dados, o `TowerRun` sobe por uma lista e o cenário já é espalhado por semente.
- O `RandomNumberGenerator` da Godot, com a semente posta, basta para o sorteio.
- O sorteador não pode usar o gerador global, que é do combate.

**Fontes:**
- github.com/gaea-godot/gaea
- github.com/AlexeyBond/godot-constraint-solving
- github.com/SirRamEsq/SmartShape2D
- github.com/RickyYCheng/Edgar.Godot
- github.com/majikayogames/SimpleDungeons
- github.com/Drejzer/FloorArchitect

### Perigos de sala: medida (30/11/2026)

- Ferramenta: `prototypes/perf_perigos/perigos.gd`, só por `tools/run_hidden.py`.
- Resultados brutos: `production/qa/evidence/perigos-sala/`.
- Tabela e limites: ADR-0005, item 9 e "Performance Implications".

**Resumo, com 14 vivos:**
- Cada tipo soma no máximo umas 20 chamadas de desenho.
- Todos os tipos juntos somam de 20 a 55 chamadas (pior caso visto: 227 de 400) e cerca de 1 a 1,5 ms no GL3.
- Desenhar o chão de todos por um nó só não ganhou nada.
- Regra: um tipo de perigo por sala. A lógica é uma lista de dados no relógio `cenario`, e o desenho é um nó por peça.

**Adendo à seção 8: Blender para os bonecos do Tripo (30/11/2026, [2] Artista Técnico, pedido do chefe; zero crédito)**

| O quê | Licença | Comando | Provado |
|---|---|---|---|
| `tools/blender/boneco_3d_para_tiras.py` | nosso; usa Blender 5.2.5 (GPL; o render é nosso), numpy, Pillow e SciPy | `python -I tools/blender/boneco_3d_para_tiras.py --glb <x.glb> --nome <n> --animacoes idle=idle:6 --altura 112 --saida <pasta>`. Chama o Blender com `-b --factory-startup`, sem janela (`CREATE_NO_WINDOW`) e com tempo limite | sim: um boneco de prova feito por código (`--fazer-prova`), com GLB comprimido com `EXT_meshopt_compression` (o Blender 5.2.5 grava e abre esse formato sem programa extra), 8 direções × 12 quadros em cerca de 1,5 min; `arte_qc.py` aprovou 32 de 32 (`production/qa/tripo/preparo/`) |

Nada foi baixado de terceiros: as texturas da prova foram geradas por código (`production/qa/tripo/preparo/prova_*.png`).

## 12. Skill de contar história (30/11/2026, chefe, a pedido do usuário)

- **O que é:** `storyteller`, um arquivo de instruções de escrita (estruturas de história, ficha de personagem, mostrar em vez de dizer, ritmo, gancho). Não tem programa nem comando.
- **Origem:** NickCrew/Claude-Cortex, https://github.com/NickCrew/Claude-Cortex, pasta `skills/storyteller`. **Licença MIT**, copyright 2025 Nicholas Ferguson. Baixado em 30/11/2026 e lido inteiro antes de instalar.
- **O que mudei:** cabeçalho no padrão do OpenBot, saiu a lista de "skills relacionadas" (apontava para arquivos que não existem aqui) e entrou uma seção curta sobre histórias de jogos pequenos, demos e jams. O crédito e a licença vão dentro da skill.
- **Onde está:** biblioteca local do OpenBot, skill `storyteller`, revisão 1. Instalada para o chefe e para o [2] Diretor de Narrativa. Fonte da montagem na pasta do chefe, `skills-src/storyteller`.
- **Primeiro uso:** `design/historia-vibejam-v2.md`.
- **Não escolhida:** `danjdewhurst/story-skills` (MIT, mais usada): é um pacote grande para escrever livros, com programa de linha de comando; não precisamos disso para um jogo de 18 textos.

## 13. Dois projetos de efeitos visuais analisados (30/11/2026, chefe, a pedido do usuário)

Só leitura: nada foi instalado nem executado. Li as páginas, os limites declarados e trechos do código. Cópias em `baixados/vfx-analise/` na pasta do chefe.

### maneki-vfx (francosae/maneki-vfx)

- **O que é:** complemento da Godot 4 mais uma skill para agente. O efeito é escrito em um arquivo `.vfx.json` e vira shader. No jogo: `ManekiVfx.spawn("res://vfx/hit_spark.vfx.json", self, position)`. Emite avisos de `hit_stop`, `shake` e `cue`.
- **Licença:** MIT (© Pluh Inc.). O nome Maneki e as mídias de demonstração não entram na licença.
- **Tamanho e idade:** complemento de 2,4 MB; repositório criado em 29/11/2026 (2 dias), versão 0.2.0, 43 estrelas.
- **Conteúdo:** 63 efeitos de exemplo, 12 deles 2D (`hit_spark_2d`, `slash_smear_2d`, `shockwave_2d`, `explosion_2d`, `speed_lines_2d`, `magic_burst_2d`, `electric_crackle_2d`, `low_health_pulse_2d` e outros); 12 estilos, entre eles `ink` e `flipbook_drawn`.
- **Custo declarado pelo autor:** primeira aparição 39 a 98 ms, depois cerca de 1 ms; uns 0,1 ms por quadro por efeito visível; `ManekiVfx.warm_up` evita a travada da primeira vez.
- **Riscos para nós (tirados de `docs/limits.md` e `docs/versioning.md` do próprio projeto):**
  1. O renderizador Compatibilidade **não foi testado**; o nosso jogo usa `gl_compatibility`.
  2. O desenho só foi conferido em macOS com Forward+; em Windows só passaram os testes sem imagem.
  3. O comando de render abre uma janela pequena e pede placa de vídeo: precisa rodar por `tools/run_hidden.py`.
  4. Brilho em 2D exige ligar HDR 2D, que muda a mistura de todos os desenhos 2D do jogo. Não ligar sem teste.
  5. `screen_flash` e `screen` desenham nas camadas 100 e 99: a nossa HUD teria de ficar na 101 ou acima.
  6. Em 2D, feixes e estouros presos a âncoras não foram testados; não há gravador de movimento 2D.
- **Onde serviria:** trocar as formas provisórias de `src/gameplay/combat_fx.gd` (corte, anel da Badalada, faísca, estouro), a Hora Parada, o golpe dos contrapesos, a porta de luz fria do final.
- **Veredito:** candidato, não aprovado. Só entra depois de um teste em cópia de rascunho, no nosso renderizador, sem janela.
- **Teste feito (30/11, [2] Artista Técnico; relatório em `production/qa/vfx/maneki-teste.md`):** funciona em `gl_compatibility` no Windows, nos dois drivers (opengl3 e opengl3_angle), 17 rodadas escondidas, sem erro e sem janela. O complemento ficou só na cópia de rascunho.
  - Primeira aparição trava de 46 a 121 ms (pior quadro 173 ms); `warm_up` tira só parte (primeiro quadro ainda 25 a 42 ms).
  - Aparições seguintes: cerca de 3,5 ms de CPU cada (o autor declara 0,55).
  - Custo por quadro com 0, 1, 10 e 30 efeitos: faísca 2,7 / 3,4 / 4,5 / 9,3 ms; onda de choque 3,8 / 4,4 / 7,6 / 14,1 ms (21 ms no angle). Com 30 efeitos renascendo sem parar, engasga (pior quadro de 20 a 68 ms).
  - HDR 2D: não muda a sala nem o custo; deixa o estilo `ink` mais escuro e barrento. Não ligar.
  - Avisos: o `hit_stop` chega 66 ms depois do acerto e o tremor é maior que o nosso; não ligar, o jogo fica com os dele.
  - O clarão de tela (camadas 99 e 100) cobre a nossa HUD (camada 20).
  - Os exemplos saem 3 a 4 vezes maiores que os efeitos do jogo, em creme e vermelhão (fora da paleta), e o anel não deita no chão.
  - Não conferido: luta de verdade, pausa de acerto, jogo exportado, outras máquinas, e por que a memória de vídeo sobe uns 110 MB com 30 faíscas e não volta.
- **Decisão do chefe (30/11): não entra no jogo agora.** Os exemplos prontos não servem como estão (tamanho, cor, clarão, travada da primeira vez). Fica guardado como opção para poucos momentos grandes (a décima terceira badalada, a porta de luz), com efeitos escritos por nós na nossa paleta, quando chegarmos à etapa do guardião. Os efeitos de cada golpe continuam no plano de tiras desenhadas em `combat_fx.gd`.

### vfx.lab (spellbound-labs/vfx.lab)

- **O que é:** editor de efeitos que roda no navegador (Three.js). Desenha-se um caminho em 3D e empilham-se camadas em uma linha do tempo. 26 efeitos prontos, 16 visuais, 10 paletas.
- **Licença:** MIT (© 2026 Spellbound Labs). 6 arquivos, 0,3 MB; criado em 24/11/2026, 104 estrelas.
- **Saídas:** vídeo, folha de quadros (16, 25, 36 ou 64 quadros; células de 128, 256 ou 512 px), PNG e `.json` do próprio editor.
- **Limites (lidos no código):** a folha de quadros sai **sobre fundo preto**, sem transparência, feita para mistura aditiva; é uma ferramenta de mão, com janela de navegador; carrega Three.js e fontes de servidores externos na primeira abertura; não conversa com a Godot; o `.json` só abre nele mesmo.
- **Onde serviria:** efeitos de brilho (faísca, raio, clarão) em folha de quadros, ou cenas para um trailer. Não serve para efeitos em tinta escura sobre fundo claro.
- **Veredito:** não adotar agora. Guardado como opção para trailer.

## 14. Letras do jogo: Cinzel e Alegreya Sans (30/11/2026, [2] Programador Líder, pedido do chefe)

Especificação de uso (fonte, tamanho, cor, contorno e posição de cada texto): `design/hud-letras.md`, do [2] Diretor de Arte. Aqui fica a origem, a licença e o que foi conferido na engine.

| Fonte | Arquivos em `assets/fonts/` | Versão | Licença | Origem |
|---|---|---|---|---|
| Cinzel (Natanael Gama), variável, peso 400 a 900 | `cinzel/Cinzel[wght].ttf` e `cinzel/OFL.txt` | 2.000 | SIL Open Font License 1.1, © 2020 The Cinzel Project Authors | `ofl/cinzel/` em https://github.com/google/fonts (projeto original: https://github.com/NDISCOVER/Cinzel) |
| Alegreya Sans Regular e Bold (Juan Pablo del Peral, Huerta Tipográfica) | `alegreya_sans/AlegreyaSans-Regular.ttf`, `alegreya_sans/AlegreyaSans-Bold.ttf` e `alegreya_sans/OFL.txt` | 2.004 | SIL Open Font License 1.1, © 2013 The Alegreya Sans Project Authors | `ofl/alegreyasans/` em https://github.com/google/fonts (projeto original: https://github.com/huertatipografica/Alegreya-Sans) |

- **Como veio:** baixado sem custo e sem conta, com `curl`, dos arquivos brutos do ramo `main` do repositório `google/fonts`, numa pasta nova e vazia fora do projeto (`_fontes_baixadas`, no espaço de trabalho do [2] Programador Líder). Antes de copiar: os três arquivos começam com a assinatura de fonte TrueType (`00 01 00 00`); nome, versão e licença foram lidos dentro dos próprios arquivos (OFL 1.1); o `OFL.txt` de cada uma foi lido e não declara nome reservado (a única menção a "Reserved Font Name" é a definição dentro do texto da licença). As cópias em `assets/fonts/` têm o mesmo md5 dos baixados.
- **Licença em uso:** a OFL 1.1 deixa embutir a fonte em jogo comercial; só proíbe vender a fonte sozinha. O `OFL.txt` de cada família fica ao lado dos arquivos. O crédito entra na tela de créditos quando ela existir (hoje está em `production/CREDITOS.md`).
- **Conferido na engine 4.7.2** (sem janela, servidor de texto ICU/HarfBuzz): ã ç õ é ê á í ú à â ô ü e as maiúsculas Ã Ç Õ É Ê Á Í Ú À Â Ô existem nos três arquivos (nenhum acento faltou). O Cinzel traz o eixo de peso 400 a 900; com o peso em 700 o mesmo texto fica mais largo (325 para 337 px, a 32 px), então a engine troca o peso do arquivo variável e não foi preciso uma instância estática.
- **No código:** `src/ui/ui_fonts.gd` (`UiFonts.title()` é o Cinzel em 700, `text()` a Alegreya Sans Regular, `text_bold()` a Bold); o HUD em `src/ui/combat_hud.gd` e a placa do andar em `src/gameplay/tower_shaft.gd` usam essas três.
- **Cinzel só tem maiúsculas de verdade** (as minúsculas são capitulares pequenas): o HUD passa os textos de Cinzel para caixa alta (`ANDAR 1`, `ONDA 1 / 1`, `BADALADA PRONTA`). O algarismo 1 do Cinzel é desenhado como um I romano: `ONDA 1 / 1` lê quase como `ONDA I / I`. Anotado para o Diretor de Arte decidir.

### Latão do nível 1: `tools/niveis_latao.py` (30/11/2026)

Mistura o latão das peças do kit `n1` com `6B4A1E` (padrão meio a meio), por código, sem o jogo. Acha os pixels de latão (matiz 10 a 60 graus, borda macia), guarda a versão de antes em `production/qa/arte-qc/niveis/n1/antigo/antes-do-latao/` e grava na cópia de `assets/art/environment/n1/`; as fontes aprovadas em `production/qa/arte-qc/niveis/n1/` não são tocadas. `--mede` só mede. Aplicado em `env_pilar_torre01_192x448.png` (faixas e capitel da coluna) e `env_torre01_parede_janela_alta_moldura_320x588.png` (moldura da janela). Medida do latão médio, antes e depois: coluna RGB 142,98,48 para 124,86,40 (valor 0,555 para 0,487; croma Lab 37,1 para 34,2); moldura RGB 136,96,49 para 121,85,40 (valor 0,534 para 0,473; croma Lab 34,6 para 33,1). A mistura meio a meio escurece uns 12% mas tira só uns 4 a 8% de croma: a saturação HSV não cai (o 6B4A1E é tão saturado quanto o latão). Tirar uns 30% de saturação de verdade pede um passo a mais (dessaturar), que o Diretor de Arte decide.

## 15. Áudio ligado no jogo (30/11/2026, [2] Programador Líder, pedido do chefe: lote 1b)

O jogo não tinha nenhum código de áudio: só o manifesto do [2] Diretor de Áudio (`assets/data/audio_events.json`) e os 47 arquivos. Agora tem.

**Onde:** `src/audio/audio_buses.gd` monta os barramentos pelo manifesto (Master com limitador em -1 dB; Music e Ambience com compressor de sidechain no SFX; Warnings vai para o SFX e nunca leva efeito; UI fora do abaixamento). `src/audio/audio_director.gd` (`AudioDirector`) é um nó filho de `main.gd`: ouve os sinais do jogo e toca o evento. Nada no gameplay chama o áudio; o gameplay só avisa por sinal. Nenhum nome de som, volume ou distância está no código: tudo vem do manifesto.

**Sinais novos no gameplay** (só avisos, sem mudar regra): `Hero.attack_started(combo_index)`, `special_started`, `special_ready`; `Enemy.noticed_hero`, `telegraph_started`, `aim_locked`, `telegraph_cancelled`, `struck`, `projectile_fired(projectile)`; `CombatWorld.enemy_added(enemy)` e `ground_to_global(ponto)`; `CombatRoom.spawn_warning_started(ponto)`; `ElevatorPad.gate_opened` e `gate_closed`; `RoomScenery.ambience_sources()` (fontes de som do cenário); `GameData.audio()`.

| Acontece no jogo | Evento tocado |
|---|---|
| golpe 1 e 2 do combo / golpe 3 | `hero_attack_light` / `hero_attack_heavy` |
| golpe do herói acerta (comum / pesado, `strike.heavy`) | `hero_hit_enemy` / `hero_hit_enemy_heavy` |
| Badalada começa / recarga acaba | `hero_special` / `hero_special_ready` |
| esquiva, dano no herói, morte do herói | `hero_dodge`, `hero_hurt`, `hero_death` |
| anúncio de golpe começa (Corda-Curta, Atirador) | `enemy_<chave>_telegraph` (para sozinho se o anúncio é cancelado ou o inimigo morre) |
| anúncio cancelado | `enemy_telegraph_cancelled` |
| golpe sai (Corda-Curta) / tiro sai (Atirador) | `enemy_cordacurta_strike` / `enemy_atirador_shot` + laço `enemy_atirador_projectile` preso ao projétil |
| inimigo morre | `enemy_<chave>_death` |
| aviso de surgimento abre no chão | `enemy_spawn_warning` |
| onda 2 em diante, sala limpa | `ui_wave`, `ui_room_cleared` |
| elevador acende | `elevator_power_on` |
| subida começa / termina | `elevator_ascent` (laço) + música da subida / `elevator_arrival` |
| sala começa | música de luta (camada base), `amb_room_base`, `amb_clock_tick` (cala quando a música toca) |
| 1º anúncio de golpe, sentinela nota o herói ou onda 2 | camada de tensão da música entra (2 s) |
| sala limpa, herói morre, subida começa | música de luta se despede (1,5 s, 0,3 s e 1,5 s) |
| cenário | laço posicional por engrenagem, guincho, lanterna e braseiro (só os mais próximos da câmera: 3, 2, 4 e 3) e um jato sorteado por ralo de vapor |

**Cuidados:** cada evento respeita `max_voices` (a voz mais velha sai com 30 ms de fade), `cooldown_s` (contado no tempo de simulação da sala, não no relógio) e `pitch_jitter`. Tudo o que fica pesado de começar (laços de OGG custam de 0,6 a 1,7 ms cada) é espalhado: a troca de sala gasta 0,1 ms e um passo caro por quadro, em vez de 5 ms de uma vez. Ao fechar o jogo as vozes são paradas e a thread de áudio ganha 80 ms para soltá-las (sem isso o motor acusa objetos vazados no fim).

**Guarda de tempo:** o som do anúncio foi feito para o tempo do anúncio (Corda-Curta 0,6 s com o clique da trava em 0,45 s; Atirador 0,8 s com a trava em 0,6 s; aviso de surgimento com o "tum" em 0,8 s). `tests/smoke/audio_check.gd` confere os números do jogo contra o manifesto e o tamanho do arquivo, e mede no jogo, com os sinais, quando a trava e o golpe acontecem. Se uma conferência de tempo falhar, a mensagem diz "AVISE O DIRETOR DE ÁUDIO": o número mudou e o som precisa ser refeito.

**Como conferir:**
- `godot --headless --path . -s res://tests/smoke/audio_check.gd`: 66 conferências (manifesto, barramentos, tempos, cada sinal para o seu evento, ondas, sentinela, elevador, cenário, camadas da música ao longo de 4 s, subida com o mesmo herói). Sai com 1 se algo falhar.
- `godot --headless --path . -s res://tools/audio/medir_mixagem.gd`: põe um `AudioEffectCapture` no fim de cada barramento e mede o nível de verdade (o driver Dummy mixa em tempo real, sem placa de som). Medido em 30/11/2026: a música cai uns 5,5 dB quando a Badalada toca (alvo: uns 4 dB); Warnings sai igual com e sem música (diferença 0,0 dB); tudo junto no Master chega a -1,0 dB e não passa; ligar a camada de tensão ao vivo sobe a música de 1,4 a 1,8 dB (o volume das camadas muda com o som tocando).

**O que não está ligado (e por quê):**
- Sons de carta (`ui_cards_shown`, `ui_card_focus`, `ui_card_pick`, `ui_card_suit_*`): as cartas ainda não existem no código; os sinais `cards.*` do manifesto não têm de onde sair.
- `time_effects` (música e ambiente abafados no tempo lento e parado): depende das cartas de Pausa e do tempo lento, que ainda não existem. O Warnings já nunca leva efeito.
- `amb_pendulum`: o pêndulo do vão não tem sinal de oscilação; fica para quando o Diretor de Áudio e o Artista Técnico combinarem o ponto.
- O relógio perdendo corda da morte (`design/direcao-de-audio.md`, seção 5) não é um evento do manifesto; no jogo a música apenas corta em 0,3 s.
- `elevator_power_on` toca quando o elevador acende (sala limpa). O manifesto pede "sala limpa e carta escolhida": a parte da carta entra quando as cartas existirem.
- Ninguém ouviu nada: toda a conferência é de dados, de sinais e de nível medido. O jogo oculto de `tools/run_hidden.py` roda mudo.

## 16. Números em Alegreya, latão dessaturado, teto de brilho e trava de fotos (01/12/2026, [2] Programador Líder, pedido do chefe ec224478)

Especificação: `design/hud-letras.md` (seções 1, 3 e 4), do [2] Diretor de Arte.

**Números do HUD.** Palavra em Cinzel, número em Alegreya Sans com algarismos alinhados (`lnum`) e de largura igual (`tnum`).
- Arquivos: `assets/fonts/alegreya_sans/AlegreyaSans-Bold-numeros.tres` e `AlegreyaSans-Regular-numeros.tres` (`FontVariation` com `opentype_features = {"lnum": 1, "tnum": 1}`).
- Código: `UiFonts.numbers_bold()`, `numbers_regular()`, `decimal()` (vírgula: "28,4") e `fraction()` ("73 / 100", com espaço fino U+2009 dos dois lados; o espaço comum da Alegreya tem 5 px em corpo 30 e "1 / 1" saía "1/1"). Rótulo de palavra e número: `src/ui/hud_rich_label.gd` (`HudRichLabel`, um `RichTextLabel` que só refaz o texto quando o conteúdo ou a cor mudam). As frases com número (dica "Sala vencida!", subida, painel) usam a variação inteira: os recursos só mexem nos algarismos, as letras saem iguais (medido: mesma largura em 12 trechos sem algarismo).
- **Conferido na engine 4.7.2** (sem janela): os dois arquivos aceitam `lnum` e `tnum`; com `tnum`, "1111" e "0000" medem os dois 57 px em corpo 30 (sem: 43 e 63 px), e os índices dos glifos mudam com `lnum`. Nas fotos, "100 / 100" sai com o zero alto.
- Tamanhos e lugares (tabela da seção 3): vida 30 em x 496; ANDAR 32 + número 34 em ouro; ONDA 26 + 28; segundos da Badalada e da Esquiva 26 ("ESQUIVA 0,5 s" termina em x 571, abaixo do teto de 640). Painel de mensagem em x 640 a 1280, y 30, 640 x 250, margem de 24 px e quebra de linha. Nenhum bloco do HUD mudou de lugar: `HUD_RETANGULOS` do `arte_qc` continua certo. O painel não está na máscara (só aparece na vitória e na derrota).
- Não existe número de dano no jogo ainda: as linhas 30 e 38 px da tabela ficam para quando ele existir.

**Latão do N1, passo 2: `tools/niveis_latao.py --dessatura 0.75`.** rgb' = lum + (rgb − lum) × 0,75 em cada pixel de latão (o mesmo peso macio), depois da mistura meio a meio. Versão de antes em `production/qa/arte-qc/niveis/n1/antigo/antes-da-dessaturacao/`. Croma Lab do latão médio depois: pilar 25,9 (alvo 26 ±1), moldura 24,7 (alvo 24,5 ±1), quina 25,9, caixote 23,8. Medalhão, arcos e tampo não foram tocados.

**Teto de brilho: `tools/niveis_brilho.py`** (nova). Regra: o marfim do herói (244,234,213) é o ponto mais claro da tela. Comprime só o que passa de 85% de um teto por canal e mantém o tom (proporção entre R, G e B); `--mede` só mede; a versão de antes vai para `--antigo`, e rodar de novo parte dela. Aplicada na lanterna fria do N1 (`env_n1_parede_lanterna_fria_192x242.png`, teto 184,178,166; antes em `production/qa/arte-qc/niveis/n1/antigo/antes-do-limite-de-brilho/`). O brilho somado por cima da lanterna virou dado: `wall.lantern.glow_alpha` no `scenery_kits.json` (padrão 0,42; o N1 usa 0,10). Medido nas fotos dos dois drivers: a lanterna chega a 236,217,188 (antes 255,253,209).

**Trava de fotos** (porque em 30/11 uma rodada sem pasta própria escreveu por cima de duas fotos que não voltaram). Toda rodada com imagem grava numa pasta nova; agora a ferramenta faz isso valer:
- `tools/run_hidden.py` recusa (código 2, antes de abrir a Godot) `--shot` num arquivo que já existe e `--shots=PASTA` numa pasta que já tem `.png` (subpastas como `antigo/` não contam). `--sobrescrever` (antes do `--`) libera e é repassado ao jogo.
- O robô (`tests/playtest/autoplay_bot.gd`) e as seis sondas (`atores_qc`, `engrenagem_normais`, `heroi_luz`, `parapeito`, `relevo_pecas`, `espessura`) conferem a pasta antes da primeira foto com `tests/playtest/shot_guard.gd` (`ShotGuard`): pasta com fotos e sem `--sobrescrever` faz a rodada parar e sair com 2. Isso pega também a pasta padrão, quando falta `--shots=`.
- Testes: `tests/unit/test_shot_guard.gd` (GUT, 6 testes) e `tests/tools/test_run_hidden_fotos.py` (`python -I -m unittest discover -s tests/tools -p "test_*.py"`, 7 testes, um deles roda o `run_hidden.py` de verdade e confere que a recusa vem em menos de 5 s e não toca na foto). Conferido também do jeito do acidente: o robô sem `--shots` foi recusado e as 31 fotos de `arena-maior/` ficaram com a mesma data.
- Fotos novas do robô (modo `fight`): `04b-esquiva-recarregando` e `04c-badalada-recarregando`, com os segundos na tela.

## 17. Console e menu de depuração fora do pacote público (01/12/2026, [2] Programador Líder, pedido do chefe 977e97f0, parte B)

No pacote da web (e em qualquer build de lançamento) o console (LimboConsole, tecla `), os comandos da torre e o Debug Menu (F3, F4, F5) não abrem nem aparecem. No editor, nos testes, no robô e no `.exe` de depuração tudo continua como antes.
- Regra: `src/core/dev_tools_gate.gd` (`DevToolsGate`). Desliga com a feature `web` ou `release` (= `OS.is_debug_build()` falso). Para voltar ao antigo: tirar `web` de `PACKAGE_FEATURES`.
- Quem desliga são os nossos autoloads; o código dos addons de terceiros não mudou. `addons/debug_menu_gate/debug_menu_gate.gd` não cria o menu. `addons/torre_console/torre_console_commands.gd` não registra comandos e apaga o nó `/root/LimboConsole`, depois de desligar a leitura da tecla e as duas opções que gravariam arquivo no navegador (`user://autoexec.lcs` e o histórico).
- Por que o console precisava disso: o `addons/limbo_console.cfg` (que tem `disable_in_release_build=true`) é um `.cfg` e não entra no pacote sem filtro de inclusão; sem ele o console voltaria ao padrão, ligado.
- Para a exportação: `addons/torre_console/` e `addons/debug_menu_gate/` precisam entrar no pacote (são eles que desligam). `addons/limbo_console/` também precisa ficar, porque é um autoload e sem o script o jogo dá erro ao abrir (ele carrega e é apagado no mesmo quadro). `addons/debug_menu/` pode sair: o portão confere se a cena existe.
- Conferir sem exportar: `--simular-pacote` depois do `--` finge a feature `web` (só desliga). `"<godot>" --headless --path . -s res://tests/smoke/pacote_check.gd` (tudo ligado) e o mesmo com `-- --simular-pacote` (tudo desligado); sai com 0 quando bate.
- Testes: `tests/unit/test_dev_tools_gate.gd` (GUT, 8 testes, com os scripts de verdade dos autoloads e um console falso, `tests/unit/console_fake.gd`).

## 18. Avisos de WebGL do Polygon2D: o nó UvQuad (01/12/2026, [2] Diretor Técnico, pedido do chefe 79cb6a1e)

- **Defeito da Godot 4.7:** [godotengine/godot#124726](https://github.com/godotengine/godot/issues/124726).
  - Um `Polygon2D` redesenhado com o mesmo número de pontos atualiza a malha no lugar (`scene/2d/polygon_2d.cpp`). O motor manda então os índices pelo alvo `GL_ARRAY_BUFFER` (`drivers/gles3/storage/mesh_storage.cpp`, `mesh_surface_update_index_region`).
  - O WebGL 2 recusa isso. Cada recusa gera dois avisos: `bindBuffer: element array buffers can not be bound to a different target` e `bufferSubData: no buffer`. Eram de 4 a 8 por quadro, sem parar.
  - Não corrompe nada (o alvo está vazio na hora), mas enche o console e esconde erro de verdade.
  - A correção é o PR #124764, que só entra na 4.8. Em 01/12/2026 ainda não tinha voltado para o ramo 4.7.
- **Nossa saída:** `src/core/uv_quad.gd` (`class_name UvQuad`, ~40 linhas). Tem os mesmos nomes do `Polygon2D` (`polygon`, `uv` em px da textura, `texture`, `color`) e desenha com `draw_polygon`, que monta tudo do zero com o alvo certo. É a saída indicada no próprio relato da Godot.
- **Onde entrou** (só o tipo mudou):
  - `src/gameplay/room_scenery.gd`: a vista de fora da janela, linhas 320 e 706. Aplicado com o OK do [2] Programador Líder.
  - `src/gameplay/tower_backdrop.gd`: as correntes da frente, linhas 158, 239 e 325.
  - `src/gameplay/wall_machine.gd`: as faixas do guincho e do tambor, linhas 47 e 189.
- **Regra:** não mude `polygon` nem `uv` de um `Polygon2D` a cada quadro; use `UvQuad`. Um `Polygon2D` montado uma vez continua valendo.
- **Para desfazer quando a Godot 4.8 estiver no projeto:** troque `UvQuad` de volta por `Polygon2D` nas linhas acima e guarde `uv_quad.gd` em `antigo/`. Antes, confirme no navegador sem janela que os avisos não voltam (contador em `production/release/web-avisos-webgl.md`).
- **Prova (01/12/2026):**
  - Testes sem janela: smoke 151/151, áudio 66/66, controle 26/26 e GUT 22/22.
  - Fotos antes e depois, nas mesmas posições: `production/qa/evidence/uvquad-2026-12-01/`. Com `arte_qc.py --tela` os números ficaram iguais antes e depois. A `casa_pesos_1` passa pela regra do nível 1 (`--nivel 1`), 3 de 3.
  - Navegador (Edge sem janela, cópia exportada fora do projeto): zero recusas no salão e na `casa_pesos_1`, em `production/release/web-teste-td/rodada3-projeto-corrigido/`.
  - Detalhe da investigação: `production/release/web-avisos-webgl.md`.

## 19. Compressão com perda só no cenário: teste e reversão (01/12/2026, [2] Release Manager, pedido do chefe)

- **O que foi testado:** `compress/mode=1` (com perda, WebP, qualidade 0,7) só nos 72 `.png.import` de `assets/art/environment/**` (inclui `n1/`). Personagens, HUD, cartas e normal maps ficaram no modo 0. As 55 texturas em `compress/mode=2` (VRAM) não foram mexidas.
- **Resultado do teste:** o `index.pck` caiu só de 58,1 MB para 55,8 MB (~2,3 MB). Longe da estimativa de 22–23 MB, porque as 55 texturas VRAM (~33 MB importadas) ficam iguais.
- **Controle de qualidade:** `tools/arte_qc.py --tela --nivel 1 --andar 1` nas fotos da Casa dos Pesos. Com perda: 3 reprovadas (tom de pedra, croma e luz fora da faixa). Sem perda (linha de base): 0 reprovadas. Fotos em `production/qa/evidence/casa-pesos-lossy-rodada1/` e `casa-pesos-sem-perda-rodada1/`.
- **Decisão:** reverti. O LEIAME do Diretor de Arte (`production/release/lossy-prova/LEIAME.md`) afirma que a versão com perda passa; o teste desta data contradiz isso. Fica pendente o aceite por escrito do Diretor de Arte, se o chefe quiser a versão com perda.
- **Reversão:** os 99 `.import` de `assets/art/environment/` voltaram ao modo 0, copiados de `production/release/import-antigo/` (backup original). A versão com perda ficou guardada em `production/release/import-lossy-testado/`. Reimportação headless feita, saída 0.
- **Aceite do Salão:** uma foto do Salão caiu para 3,98% de latão com a compressão (piso 4%). Aceita porque o Salão não entra no jam. Só valia para a versão com perda, que foi revertida.
- **Pacote Web após a reversão:** exportado de novo do projeto (`index.pck` 58.046.004 bytes; `index.wasm` 39.514.754 bytes). `build/itch-vibejam/torre-das-horas-navegador.zip` com 55.087.250 bytes. Sem `.import`, `antigo`, `addons/gut`, `tests` ou `build` no zip.

## 20. Versão do jam: título, dia, telas e robô (01/12/2026, [2] Programador Líder, pedido do chefe 7ae390d7, fatia 1)

- **Ordem do jogo:** título → clique → sala 1 → subida → ... → sala 4 → "Continua." → "Jogar de novo". Morrer: tela escura, "Dia {n}." e a fala do Relojoeiro; o herói está de pé e visível em 3,0 s.
- **Onde fica:** `src/core/main.gd` (liga tudo), `src/core/jam_save.gd` (mortes, chegadas ao fim e mudo em `user://timerush.cfg`), `src/ui/title_screen.gd`, `src/ui/run_screens.gd`, números em `assets/data/jam.json`, textos por chave em `locales/*.csv`.
- **Argumentos depois de `--`:**
  - `--torre=salao`: a torre antiga do salão (`tower.variants.salao`). No console: `torre salao`; `torre` sem nome volta à do jam.
  - `--sem-titulo`: começa direto, sem título.
  - `--sem-salvar`: não grava mortes nem o mudo. O robô (`--autoplay`) já liga isso sozinho; `--salvar` desliga.
- **Robô:** clica no título, tira uma foto de cada andar (`20-sala-N`), da morte (`06-derrota-dia`) e da tela final (`30-final-continua`) e clica em "Jogar de novo".
  - `--ate-o-fim`: joga até o "Continua." e para quando a sala 1 recomeça. Escreve o tempo de jogo do clique no título até o fim.
  - Exemplo: `python tools/run_hidden.py --timeout 420 -- --windowed --resolution 1920x1080 -- --autoplay=fight --runs=8 --ate-o-fim --hd --shots=res://production/qa/evidence/<pasta-nova>`.
- **Cuidado:** não dê a função estática de `JamSave` (ou de qualquer `class_name` só com estáticos) o nome `reload()`. `JamSave.reload()` chama o `Script.reload()` da Godot, que zera todas as variáveis estáticas (aconteceu nos testes: passaram a gravar no save de verdade desta máquina). O nome certo é `JamSave.read_again()`.
- **`arte_qc.py` nas telas:** a regra mede a pedra da sala. No título e na tela final (véu escuro) ela reprova por desenho; não vale para essas telas. As 4 salas do jam usam a luz da noite: rode com `--andar 1` em todas (a regra `--andar 2`, "primeiro clarão", reprova porque as salas 2 a 4 copiam a luz da sala 1).


## 21. Áudio para a web: amostra e stream, abaixamento por código (01/12/2026, [2] Programador Líder, núcleo da lista do [2] Diretor de Áudio)

- **Origem:** `design/direcao-de-audio.md`, seção 10, e o bloco `web_audio` de `assets/data/audio_events.json` (dono: Diretor de Áudio). O código só lê o manifesto; não decide nada de som.
- **ATUALIZAÇÃO (§23, mesmo dia):** o padrão do pacote web voltou a ser STREAM para tudo (`sample_by_default = false`); a amostra descrita abaixo só toca com `?audio=sample`, até uma medida ouvi-la com o conserto dos barramentos. **ATUALIZAÇÃO 2 (§24):** depois da medida (luta de 60 s, amostra −3,04 dBFS, 0 estouros) o chefe virou o padrão: `sample_by_default = true`, efeitos curtos em amostra de novo; `?audio=stream` é a saída de emergência.
- **O que mudou em `src/audio/audio_director.gd`:**
  - Na web (`OS.has_feature("web")`), cada player recebe `playback_type`: `sample` ou `stream`, pelo campo `playback` do evento. Em amostra o volume é o `sample_volume_db` (se faltar, a conta `volume_db` + barramento + folga das tabelas de `web_audio`). Fora da web nada muda: o tipo fica no padrão e o volume é o `volume_db`.
  - Música de luta e da subida: `PLAYBACK_TYPE_STREAM` explícito, na web ou não. Laços (`start_loop`) saem do mesmo caminho dos efeitos e são stream pelo manifesto.
  - Pré-registro: os 62 arquivos dos efeitos em amostra passam por `AudioServer.register_stream_as_sample`, um por quadro, a partir da criação do diretor (a Main o cria antes da tela de título). Só na web. A fila fica fora de `_steps`, que `bind_room` esvazia.
  - Teto de vozes de amostra: `web_audio.max_vozes_amostra_total` (16). Ao passar, sai a mais velha, e um aviso de perigo (barramento Warnings) só sai se não houver outra. Voz de amostra liberada (`release`) para na hora com `stop()`, sem fade de volume.
  - Chave `?audio=stream|sample` da página (`JavaScriptBridge`, só na web): força todos os efeitos curtos (não laço; SFX, Warnings, UI) a um dos modos. Serve só para medida e teste com pessoa.
  - `latency_comp_s`: os avisos em amostra começam adiantados por esse valor (0,0 até a medida do Release Manager).
- **Abaixamento por código (no jogo todo, web ou não):** durante cada evento da lista `web_audio.duck_by_code.eventos`, o volume dos barramentos Music e Ambience desce por rampa (ataque 0,02 s, solta em 0,3 s, o evento segura 0,25 s; vale o maior desvio, não a soma). O compressor com sidechain saiu de `src/audio/audio_buses.gd` (cópia antiga em `src/audio/antigo/`); o bloco `ducking` e o campo `duck_by` do manifesto ficaram sem uso. `tools/audio/medir_mixagem.gd` (do Diretor de Áudio) ainda mede o compressor antigo e precisa passar a medir o desvio (`AudioDirector.duck_db()`).
- **Ainda não feito (esperam a Hora Parada do Diretor Técnico, 06/12):** o passa-baixas e o tom em Music e Ambience (`time_effects`) e parar e retomar o som dos avisos (`from = T − R`).
- **Teste:** `tests/smoke/audio_check.gd`, 86 conferências. O bloco "Web" simula a web com `director.web = true` antes de entrar na árvore. Na área de trabalho o motor avisa "driver doesn't support sample playback" a cada voz de amostra e toca como stream: o teste confere o que o jogo PEDE ao motor, não o som no navegador.
- **Não conferido fora do navegador:** se o volume de uma voz de amostra já tocando muda (por isso `release` usa `stop()`); se o som posicional (`AudioStreamPlayer2D`) funciona em amostra; o atraso, a oscilação e o nível de cada modo; o custo do pré-registro em build sem threads; a chave `?audio=` na página.


## 22. Modo de teste do som no navegador: `?audio_teste=1` (01/12/2026, [2] Programador Líder, pedido do chefe 7f9c97df)

- **Para quê:** medir o atraso entre o jogo mandar tocar e o som sair, sem música, sem ambiente e sem inimigos, com o instante do play marcado DENTRO do jogo (método do [2] Diretor de Áudio). Só liga com a chave na página; sem ela o jogo não muda em nada (a Main só cria a sonda se `AudioProbe.wanted()`, que na web lê o endereço e fora dela diz não).
- **Como ligar:** endereço do jogo com `?audio_teste=1`, mais `&audio=stream` ou `&audio=sample` (a chave `?audio=` de §21), ou nenhuma delas para o modo padrão (o manifesto manda: `hero_hit_enemy` é amostra). O modo vai em `modo` ("stream", "sample" ou "padrao") e a forma real de cada voz em `tipo_de_voz`.
- **O que a sonda faz, depois do clique do título** (o clique destrava o som do navegador): a torre NÃO começa (sem sala, sem inimigos, sem HUD, sem música de luta, sem ambiente); desliga o mudo geral; espera 2,0 s (o som de começar do título acaba) e o registro das amostras terminar; toca `hero_hit_enemy` 30 vezes, uma a cada 1,0 s, por relógio fixo do jogo (soma dos deltas; um quadro longo não faz dois golpes juntos, só conta em `atrasos_de_quadro`); fica mais 1,0 s e marca `estado = "pronto"`. Uma legenda no canto mostra `audio_teste <modo> n/30`.
- **Medida limpa:** no modo de teste o diretor de áudio toca sempre o PRIMEIRO arquivo do evento e sem variação de tom (`AudioDirector.measurement`, só a sonda liga). O evento tem 3 arquivos e `pitch_jitter` 0,06: sem isso o início do som mudaria de golpe para golpe.
- **O que a página lê, em `window.timerush_audio_teste`:**
  - `estado`: "esperando", "tocando" ou "pronto". Espere "pronto" antes de ler o resto.
  - `plays`: `performance.now()` em ms de cada golpe, marcado no mesmo quadro e logo antes do play (não é o instante de clique de robô). 30 itens. A janela de cada golpe para o detector é de `plays[i]` até `plays[i+1]` (o último, até +1000 ms).
  - `ctx_tempo_s`: `AudioContext.currentTime` no mesmo instante (null se o contexto não for alcançável). `tempo_zero_ms` é o `performance.timeOrigin`.
  - `tipo_de_voz`: um item por golpe: 1 stream, 2 amostra, 0 padrão, -1 nada tocou (conta em `falhas`).
  - `contexto`: foto do `AudioContext` ao começar e ao fim (`disponivel`, `estado`, `taxa_hz`, `latencia_base_s`, `latencia_saida_s`, `tempo_s`, `saida_contexto_s`, `saida_relogio_ms`). O jogo procura o contexto em `GodotAudio.ctx` (o que a engine usa) e, se não achar, em `window.__audioContexts[0]` (a página pode guardar ali o `AudioContext` que criar, antes de o jogo carregar). Sem nenhum dos dois: `{disponivel: false}`.
  - Também: `modo`, `evento`, `total` (30), `intervalo_s` (1.0), `falhas`, `atrasos_de_quadro`, `estava_mudo`, `latencia_motor_s` e `taxa_motor_hz` (o que a engine diz da saída), `versao` (1).
- **Código:** `src/audio/audio_probe.gd` (a sonda), `src/core/main.gd` (`_start_audio_probe`, no lugar de `_begin`), `src/audio/audio_director.gd` (`measurement`).
- **Diagnóstico de volume (acrescentado depois da medida de amostra):** `window.timerush_audio_teste` ganhou `volume_db_da_voz` (o volume_db que cada voz tinha ao tocar), `ganhos` (por golpe em AMOSTRA, o ganho que o navegador aplica de fato: por barramento da voz `l`, `r`, `l_db`, `r_db`, `barramento_db`, mais `master_db`; null nos golpes em stream) e `volume_pedido_db`. Chave extra `?audio_vol=-16`: todo evento toca com esse volume (dB, de -80 a +6) no lugar do manifesto, nos dois modos (só no modo de medida; `AudioDirector.measurement_volume_db`). Teste que decide se o volume do player chega à voz de amostra: `?audio_teste=1&audio=sample` com e sem `&audio_vol=-16` e o mesmo em `&audio=stream`; com o mesmo volume pedido o pico tem de cair igual nos dois, e `ganhos[i].barramentos[0].l_db` tem de mostrar o volume pedido. Prefira medir o pico só dentro das 30 janelas dos golpes (o pico da corrida inteira inclui o `ui_start` do clique do título).
- **Teste:** `tests/unit/test_audio_probe.gd` (13: chave, relógio de 1,0 s sem acumular erro, quadro longo, espera do registro, mudo, primeiro arquivo e tom fixo; sem a sonda o golpe continua sorteando arquivo e tom) e `tests/smoke/audio_probe_check.gd` (16: a cena principal de verdade com o título, clique, 30 golpes com o tempo a 6x; nenhuma sala, nenhum inimigo, nenhuma música e nenhum ambiente; só dois eventos tocam: `ui_start` e `hero_hit_enemy`; rodar com `-- --sem-salvar`). O JavaScript da página foi rodado no node com um navegador falso (com e sem contexto).
- **Não conferido fora do navegador:** que `GodotAudio.ctx` exista com esse nome na exportação 4.7 (por isso o plano B em `window.__audioContexts`); o custo de `JavaScriptBridge.eval` no quadro do golpe (uma chamada curta por golpe, pequena frente ao atraso que se mede); o atraso real de cada modo, que depende da placa de som e do navegador de quem mede (sem placa de verdade, o valor absoluto vale menos do que a diferença entre stream e amostra, medida na mesma máquina).


## 23. Som da web: padrão em stream e o conserto dos barramentos (01/12/2026, [2] Programador Líder, pedido do chefe d621e992)

- **Padrão do pacote web = stream para tudo** (`AudioDirector.sample_by_default = false`, ordem do chefe). A amostra só toca com `?audio=sample` na página. O abaixamento por código, o teto de vozes, o `?audio_teste=1` e o resto de §21 e §22 continuam. Fora da web nada mudou.
- **Causa do silêncio em amostra (medida do Release Manager, 0 de 30):** defeito nosso, disparado por um defeito do espelho de barramentos da Godot Web 4.7.2. `AudioServer.add_bus()` embaralha a ordem do espelho (`GodotAudio.Bus.addAt/move` do `index.js`); com os envios do manifesto a amostra cai num ciclo e o Master sai do destino. Página completa, com a prova e as suspeitas descartadas: `production/release/audio-amostra-muda-causa-2026-12-01/causa.md`.
- **Conserto:** `src/audio/audio_buses.gd` cria os barramentos num `AudioServer.bus_count` só (cópia antiga em `src/audio/antigo/audio_buses_com_add_bus_2026-12-01.gd.txt`). **Regra: nunca `AudioServer.add_bus()` no jogo.** `tests/unit/test_audio_web.gd` falha se aparecer um em `src/`.
- **Prova sem navegador:** `python -I tools/audio/sim_barramentos_web.py <index.js da exportação> [saida.json]` roda o `GodotAudio.Bus` real do `index.js` no node com um AudioContext falso e mostra, para a criação antiga e a nova, se cada barramento chega ao destino. Refazer com o `index.js` de cada pacote novo.
- **Testes:** `audio_check` 89 conferências (3 novas: padrão stream, nada a registrar, ordem dos barramentos), GUT 51 testes.
- **Não conferido fora do navegador:** que o pacote com o conserto toque em amostra (só a medida `?audio_teste=1&audio=sample` do Release Manager mostra); o atraso real; o volume dos eventos UI em amostra (o espelho aplica o volume do barramento, e o `sample_volume_db` do manifesto soma esse volume de novo: ajuste do Diretor de Áudio antes de ligar a amostra).


## 24. Som da web: padrão em AMOSTRA, chaves novas da sonda e ganchos do herói para os efeitos (01/12/2026, [2] Programador Líder, pedidos do chefe)

- **Padrão do pacote web = o manifesto** (`AudioDirector.sample_by_default = true`, decisão do chefe depois da luta de 60 s do Release Manager com Master −3 dB e tap de 2 canais: amostra pico −3,04 dBFS, 0 estouros, 7 vozes no máximo, 0 erros; atraso uns 8 a 11 ms contra uns 51 a 56 ms do stream). Efeitos curtos (SFX, Warnings, UI) em amostra; música, ambiente e laços em stream. **Saída de emergência sem novo pacote: `?audio=stream` na página.** O interruptor de código é o mesmo campo, em `false`. Fora da web nada muda.
- **Testes:** `audio_check` 90 conferências (o padrão agora confere o modo do manifesto, as amostras na fila de registro e o interruptor de código); GUT 76 testes (`test_audio_web.gd` confere o padrão e que laço, Music e Ambience nunca viram amostra).
- **Chaves novas da sonda `?audio_teste=1`** (pedido do Release Manager, para medir Badalada, `ui_click` e evento posicional com o mesmo analisador):
  - `&audio_evento=ui_click`: toca esse evento do manifesto no lugar de `hero_hit_enemy` (nome só com minúsculas, números e `_`; se não existir, fica o padrão). Vale o volume, o barramento e o modo do manifesto e do `?audio=`.
  - `&audio_em=300,0`: para eventos posicionais, o ponto de som em px a partir do ouvinte. Sem a chave, um evento posicional (ex.: `enemy_cordacurta_telegraph`) toca no ouvinte, num `AudioStreamPlayer2D` do mesmo jeito.
  - `&audio_modo=abaixa` (com `&audio_evento=hero_special`): a medida da Badalada SEM o efeito: liga a música de luta sozinha (espera 5 s para ela entrar) e, a cada golpe, aciona só o abaixamento do evento, sem tocar o som dele. O analisador vê só a música cair e voltar. `tipo_de_voz` 3 = só abaixou (não conta como falha); `falhas` conta um evento que não abaixa nada.
  - A página lê também `modo_de_medida` ("golpe" ou "abaixamento"), `posicional` e `abaixamento_pedido_db`. O volume pedido `&audio_vol=` continua valendo em todos.
- **Não conferido fora do navegador:** os três usos acima (Badalada abaixando a música, `ui_click` e posicional em amostra) só no navegador, pela medida do Release Manager.

### Ganchos do herói para os efeitos fluidos (chefe 3df8787c; efeitos do [2] Artista Técnico)

- `hero.gd`: sinais `stepped(origin, direction)` (um por passo da corrida; desde 01/12/2026 o passo sai do ciclo da corrida do herói: meio ciclo, no quadro de contato do pé, ver §25; `dust.step_seconds` do `vfx_jam.json`, se um dia existir, manda no intervalo) e `dodge_ended(origin, direction)` (`dodged` já existia no começo da esquiva); pulso de opacidade da invencibilidade do dano (seno entre `min_opacity` 0,55 e 1, `hz` 7, bloco `hero_hurt_pulse` do `vfx_jam.json`; `enabled: false` volta ao liga e desliga de 10 Hz). Teste: `tests/unit/test_hero_fx_hooks.gd`.
- Regra combinada com o Artista Técnico (Hora Parada): o `CombatFx` anda em tempo real, nunca lê `time_factor` nem `sim_time`, guarda só posições (nunca o `Enemy`) e fica por baixo do `HoraParadaVfx` (que é filho de `world.fx`).

## 25. Herói 3D fluido (Rodada 5): atlas recortado no `actor_sprite` (01/12/2026, [2] Programador Líder, pedido do chefe a9ffce94)

- **Atlas:** `assets/art/characters/char_heroi_atlas_unico.png` (1020x2884), `_n.png` (relevo, METADE da largura e da altura: 510x1442) e `.json` (`schema trimmed_atlas_v1`, `frame_px 256`, `pivot_px [128,224]`, `normal_scale 0.5`, `animations{anim:{se:[{x,y,w,h,ox,oy}],ne:[...]}}`, 156 retângulos recortados). Só os pixels da figura; o quadro lógico segue 256x256 e o pé fica no pivô.
- **Carregador (`src/gameplay/actor_sprite.gd`):** se o `art` do json de `actor_sprites.json` tem `atlas`, cada quadro vira `region_rect` + `offset` (+ `frame_uv` no shader, o mesmo UV lê a cor e o relevo, por isso o relevo em meia resolução alinha sem mexer no shader). Espelhado (`flip_h`, o lado que o jogo usa para o oeste): `offset.x = frame_px - ox - w - pivot.x` (a fórmula da spec com o pivô em 128). Sem `atlas` o ator lê as tiras, igual antes: os inimigos ficam como estavam. Atlas e tiras podem conviver no mesmo `actor_sprites.json`. `frame_index()` diz o quadro mostrado (o robô usa).
- **Dados do herói (`assets/data/actor_sprites.json`):** idle 12 quadros a 12 qps; corrida 10 a 15; ataque1/2 8 quadros em fases [2,2,4]; ataque3 14 em [4,3,7]; especial usa o ataque3 (não há tira própria no atlas); esquiva 6; morte 20 em 0,8 s. Duração e instante de golpe do combate NÃO mudaram (`combat_hero.json` e `hero.gd` intactos). Luz do herói: ambiente `7c90c2` mistura 0,45, `shade_desat` 0,12, `shade_contrast` 1,05, `shade_gain` 1,06, `light_gain` 1,70, `rim_gain` 2,8, `light_cap` 1,12, `head_shade` 0,38, `map_tint` 0,25; contorno de luz `84b0f0`, 0,36, 2 px.
- **`tools/arte_qc.py`:** o nome `char_*_atlas_unico` não exige tamanho de quadro; o relevo pode ter METADE da largura e da altura da cor (conferido contra o alfa da cor reduzido 2x2); outro tamanho continua reprovado.
- **Testes:** `tests/unit/test_actor_sprite_atlas.gd` (13), `tests/tools/test_arte_qc_atlas.py` (6). As tiras antigas `char_heroi_*_256.png` não são mais lidas (o RESERVA as move para `assets/art/characters/antigo/heroi_3d_r4_2026-12-01/`).
- **`.import` do atlas:** mipmaps desligados (ocupavam VRAM a mais e o atlas é amostrado em escala 1).
- **Não conferido:** o pacote web exportado com o json do atlas dentro do `.pck` (o Release Manager confere na próxima exportação); a sensação das animações na mão (quem jogou foi o robô).

### Corrida a 20 qps e passo preso ao ciclo (chefe f2179adf, 01/12/2026)

- **Por quê:** com o atlas da rodada 5b a 15 qps o herói andava 185,5 px por ciclo de corrida contra uma passada visual das pernas de 109,4 px (razão 1,70: o pé deslizava). A 20 qps o ciclo cai a 0,5 s: 139,1 px por ciclo, **razão 1,27** (medido no jogo pelo robô, 278,3 px/s, igual à medida da RESERVA). `move_speed` não mudou.
- **Dados (`actor_sprites.json`, herói, `corrida`):** `fps` 20 (escolhido; 18 daria 1,41 e 22 daria 1,16) e `contact_frame` 2: o quadro em que o primeiro pé toca o chão (o segundo é `contact_frame` + metade dos quadros = 7). Escolha pelas medidas da RESERVA: nos quadros 1 e 6 os dois pés estão no ar e nos 2 e 7 a sola volta ao chão (-2 px), com a bota da frente apoiada. Se a Direção de Arte preferir o pé sob o corpo, troque o número (0 dá os quadros 0 e 5).
- **Código:** `ActorSprite.frame_count(animacao)` e `cycle_seconds(animacao)` (quadros / fps). `hero.gd` calcula o passo no `_ready`: `_step_seconds` = ciclo / 2 e `_step_phase` = `contact_frame` / fps; o sinal `stepped` cai quando o relógio de corrida cruza `fase + n * passo`, no mesmo quadro em que o desenho mostra o contato. Trocar o fps ou a tira não desalinha mais. Sem arte vale 0,25 s (fase 0); `dust.step_seconds` do `vfx_jam.json`, se existir, manda no intervalo (fase 0).
- **Conferido sem janela:** `autoplay_bot` ganhou o modo `passos` (`godot --headless --path . --quit-after 3000 -- --autoplay=passos --room=casa_pesos_1`): corre 2,4 s de frente e 1,6 s de costas e anota cada sinal de passo: 16 de 16 no quadro 2 ou 7, 16 de 16 com a poeira nascida no mesmo quadro, intervalo médio 0,250 s; e mede o avanço por ciclo. Testes: `test_hero_fx_hooks.gd` (13) e `test_actor_sprite_atlas.gd` (14).
- **Não conferido:** o som do passo (ainda não existe evento de passo no manifesto: quando existir, escuta o mesmo sinal `stepped`); se 20 qps parece frenético na mão (só vi os quadros em folha de contato, `production/qa/evidence/corrida-contato-5b/`); o contato da corrida de costas (`ne`): a medida da RESERVA é só de frente, e o robô confirma só o quadro mostrado.


## 26. Morte à vista: o véu espera a queda do herói (01/12/2026, [2] Programador Líder, pedido do chefe 93b1f86f)

- **Problema:** a queda do herói tem 20 quadros em 0,8 s, mas a tela de morte escurecia em 0,25 s na hora: o jogador via só os 5 primeiros quadros.
- **Números (`assets/data/jam.json`):** `death_screen_delay` **0,55 s** (novo) + `death_screen_fade` 0,25 s = o véu fecha aos 0,80 s, junto com o último quadro da queda. **Recomeço total: 3,5 s** (`restart_after_death_seconds`; era 3,0 s) = `restart_delay` da sala **2,95** (`combat_rooms.json`, `casa_pesos_1`, que as salas 2 a 4 herdam; era 2,45) + `fade_out` 0,25 + `fade_in` 0,3. Por que 3,5 e não 3,0: com 3,0 s a fala do Relojoeiro ficava só 0,65 s inteira na tela (era 1,2 s); com 3,5 s e a fala chegando 0,1 s mais cedo (`RunScreens.LINE_AT` 1,2 → 1,1) ficam **1,25 s** (a fala) e **1,75 s** (o dia novo, depois do giro).
- **Código:** `RunScreens.show_death(velho, novo, chave, fade, delay)`: com `delay` > 0 o véu e os textos esperam, e o sinal `death_shown` (sino de morte do áudio) sai no começo do véu, não na morte; os tempos do `Dia {n}.` (0,3 s o dia, 0,9 s o giro, 1,1 s a fala) contam desde o começo do véu. `delay` 0 volta ao véu imediato de antes. `main.gd` lê `death_screen_delay` (0 se faltar). O dia **salvo** (`JamSave.add_death`) continua subindo na hora da morte.
- **Herói caído:** já não levava golpe (`take_hit` e `strike_hero` recusam quem não está vivo, então sem dano, sem pausa do acerto, sem tremor, sem som de dano; projétil não acerta). Faltava: o inimigo que já estava anunciando o golpe terminava o aviso sobre o corpo. Agora, em `enemy.gd`, o aviso some quando o herói cai (devolve a ficha de ataque e volta a andar parado); quem já estava no clarão do golpe termina o clarão (não causa dano).
- **Robô sem janela:** `python tools/run_hidden.py -- --windowed --resolution 1280x720 --rendering-driver opengl3 -- --autoplay=morte --room=casa_pesos_1 --shots=res://production/qa/evidence/<pasta nova>` (outro driver: `opengl3_angle`; o robô já liga o "sem salvar"). Mata o herói duas vezes (de frente e de costas) e tira 4 fotos por morte: `morte-<frente|costas>-1-inicio`, `-2-meio`, `-3-no-chao` (queda em 0,10, 0,30 e 0,46 s, pelo relógio da queda, todos antes do véu) e `-4-veu` (0,68 s depois da morte, véu pela metade), e imprime o quadro, o véu em cada foto, quando o véu começou, o dia salvo e quantos inimigos anunciavam golpe. Pasta nova a cada rodada (a trava recusa pasta com fotos). Resultado de 01/12: véu começou aos 0,545 s, dia 4381 → 4382 → 4383, 0 inimigos anunciando, fotos em `production/qa/evidence/morte-visivel-r1-opengl3/`.
- **Testes:** `combat_sim_check` 195 (8 novos: soma do recomeço, véu fechando com a queda, 1,2 s de fala e de dia, herói caído); GUT `test_jam.gd` 16 (3 novos: o véu espera, o sino sai com o véu, atraso 0 é o de antes, dados do jam).
- **Não conferido:** no navegador (o pacote precisa ser exportado de novo); o som do sino de morte aos 0,55 s (só o sinal, por teste); a sensação na mão; fotos em ANGLE desta rodada.


## 27. Golpes do herói 3D: impulso do especial e combo emendado (01/12/2026, [2] Programador Líder, pedido do chefe b4cc90b7)

- **Impulso do especial (`assets/data/combat_hero.json`):** `special.lunge_distance` = **0,4** (novo; o do ataque é `attack.lunge_distance` 0,4 e vale para os 3 golpes). A regra do código não mudou (`hero.gd`, `_tick_action`): o avanço é espalhado do começo ao fim do ativo, ou seja, durante preparo + ativo (o especial: 0,18 + 0,10 = 0,28 s, a 1,43 U/s; o ataque3: 0,14 + 0,10 = 0,24 s, a 1,67 U/s). A janela é a mesma regra, medida nas fases de cada golpe: os quadros do especial são os do ataque3 (fases [4, 3, 7]) e o impulso termina no último quadro do ativo nos dois. Dano 40, raio 2,4, empurrão 2,5, tempos 0,18/0,10/0,27 e recarga 4,0 não mudaram. **Efeito de jogo (corrigido no mesmo dia, decisão A6 do Game Designer):** o herói avança 0,4 U durante preparo e ativo, mas o círculo do especial fica parado no ponto onde o ativo começa (o anel desenhado e a área que acerta coincidem); só os golpes em arco seguem o herói. A carta "Badalada Dupla" (eco) vai repetir nesse mesmo centro (`strike.origin`, comentário em `on_strike_started` de `combat_modifier.gd`).
- **Combo emendado (`src/gameplay/hero.gd`):** havia 1 quadro de idle entre um golpe e o seguinte. Causa: o golpe acabava num passo da simulação (estado FREE, desenho "idle") e só no passo seguinte o pedido guardado (ou o botão segurado) começava o próximo. Conserto: quando a ação acaba, o pedido já guardado começa no mesmo passo (`_start_requested_action`, usada também por `_tick_free`). O jogo anda 1 passo mais rápido por emenda: o combo de 3 golpes mede 1,158 s (era 1,175 s; o dado é 1,15 s). Sem pedido, tudo igual a antes.
- **`ActorSprite.animation_name()`** (novo): o nome da animação pedida da última vez; serve às conferências.
- **Testes mudados:** `combat_sim_check` (195 → **202**): `_check_combo` e `audio_check` (90, o mesmo número) contavam o fim de um golpe pela saída de ATTACK, que agora não acontece entre golpes emendados: o primeiro passou a contar o sinal `attack_started`; o segundo solta o botão quando o 3º golpe começa. `_check_combo_chain` (4 novas): botão segurado e cliques guardados dados 0,11 s antes do fim de cada golpe, ambos ataque1 → ataque2 → ataque3 → ataque1 sem nenhum passo de idle entre eles (antes do conserto: 3 passos e 2 passos de idle). `_check_special_lunge` (3 novas): dado do especial = dado do ataque, avança 0,40 U até o fim do ativo e não anda na recuperação. `_check_special` (a de 4 s de recarga e 2,0 / 3,6 U de alcance) não precisou mudar. GUT: nenhum teste mudou (108/108).
- **Não conferido:** o pé de trás do especial no atlas novo (o Artista Técnico ainda trocava o atlas; sem foto nem medida em pixels), a sensação na mão, e o navegador.
- **Corrida no mesmo passo (feito no mesmo dia, pedido do chefe 279e6118):** ao acabar um golpe (ataque ou especial) com a tecla de andar segurada, o desenho mostrava 1 passo de idle antes da corrida (mesma causa). Em `hero.gd`, quando a ação acaba, o herói passa a agir como livre no mesmo passo (`_tick_free(command, 0.0)`, sem andar: delta 0), então o próximo golpe pedido OU a corrida começam já. Parado, o desenho continua voltando ao idle. Teste: `_check_combo_chain` ganhou 3 conferências (205 no total): ataque1 + tecla de andar = ataque1, corrida; especial + tecla de andar = especial, corrida; parado = ataque1, idle. Antes do conserto as duas primeiras falhavam com ataque1, idle, corrida e especial, idle, corrida. Efeito de jogo: nenhum na distância (delta 0); o relógio de corrida começa 1 passo antes. Antigos: `src/gameplay/antigo/hero_antes_da_corrida_no_mesmo_passo_2026-12-01.gd.txt`.


## 28. Troca oficial dos golpes do herói: atlas da etapa 4 (01/12/2026, [2] Programador Líder, pedido do chefe 8b45e0db)

- **Atlas:** os 3 arquivos de `production/qa/tripo-heroi/rodada6-golpes/etapa4/atlas/` (`char_heroi_atlas_unico.png`, `.json`, `_n.png`; o `atlas_leque/` foi reprovado no arte_qc e NÃO entrou) foram copiados para `assets/art/characters/`. O de antes (etapa 3, "e3 mecha") ficou em `assets/art/characters/antigo/heroi_3d_e3_mecha_2026-12-01/` (os 3 arquivos, sem `.import`). 176 quadros em vez de 156: ataque1 e ataque2 com 12, ataque3 com 16 (o especial usa os do ataque3); o resto igual (idle 12, corrida 10, esquiva 6, morte 20). Reimportado sem janela (`godot --headless --path . --import`).
- **Dados (`assets/data/actor_sprites.json`, herói):** fases ataque1 e ataque2 `[2,2,4]` → `[3,4,5]`; ataque3 e especial `[4,3,7]` → `[4,4,8]`. Tempos, `combat_hero.json`, impulso e encadeamento não mudaram. Antigo em `assets/data/antigo/actor_sprites_antes_da_etapa4_golpes_2026-12-01.json`.
- **Testes mudados:** `tests/unit/test_actor_sprite_atlas.gd` (`COUNTS` ataque1 12, ataque2 12, ataque3 16; 156 → 176 nos dois totais; `_rect("ataque3", "se", 7)` → `8`; antigo em `tests/unit/antigo/`). `tests/smoke/combat_sim_check.gd` 205 → **207** (golpe 1 de 12 quadros: o quadro 11 é seguido pelo quadro 0 do golpe 2, sem idle; o especial sozinho passa pelos 16 quadros em ordem; o impulso de 0,4 U do especial já era conferido).
- **No jogo (robô de fotos, janela invisível):** `python tools/run_hidden.py --timeout 300 -- --windowed --resolution 1280x720 --rendering-driver opengl3 -- --autoplay=hero --room=casa_pesos_1 --shots=res://production/qa/evidence/golpes-etapa4-opengl3` (`janelas_na_tela=0 pegou_foco=nao`). Quadros que o jogo mostrou em cada fase (a conta do 1 ao último): ataque1 e ataque2 preparo 1–3, ativo 4–7, recuperação 8–12; ataque3 preparo 1–4, ativo 5–8, recuperação 9–16. Quadro: média 6,16 ms, 0 de 1151 acima de 20 ms.
- **Memória de vídeo do atlas do herói** (a conta do robô: sem compressão, 4 bytes por pixel, mais 1/3 de mipmaps; cor 1532 x 2416 e relevo em meia resolução 766 x 1208): **21,50 MB → 23,53 MB (+2,03 MB)**. O robô mediu o grupo "personagens" (herói e inimigos) em 32,5 MB e a GPU inteira em 121,8 MB nessa rodada (sem uma rodada de antes no mesmo modo para comparar).
- **Não conferido:** a sensação na mão e o navegador (o pacote precisa ser exportado de novo); fotos em ANGLE desta troca; o `arte_qc` desta troca (é do Artista Técnico, que já o rodou na etapa 4).


## 29. Revisão de código de hero.gd: conferência e medida por taxa de quadros (01/12/2026, [2] Programador Líder, pedido do chefe d86cafcc)

- **Revisão:** `production/qa/revisao-codigo/hero-golpes-2026-12-01.md` ([2] Programador de Gameplay). Os achados 3, 4, 1 e 5 foram reproduzidos em `tests/unit/test_hero_combat.gd` (GUT, sala de combate de verdade com comandos falsos, passo de 1/120 s): **9 de 10 testes falham no código de antes do conserto**. O que falha: especial em recarga e esquiva sem carga apagam o ataque guardado (2); herói caído com opacidade 0,84, "invulnerável" e com o pedido guardado (2); esquiva: 1 passo de "corrida" parada, 1 passo de "idle" antes da corrida e antes do golpe guardado (3); recarga da esquiva com o número de uma carta que já saiu (0,875 s contra 0,55 s) e a queda da morte que ignora `morte.seconds` do `actor_sprites.json` (2). O décimo (esquiva sem carga, dada 0,06 s antes de a carga voltar, cortando um ataque novo) **passa já hoje: esse pedaço do achado 3 não se confirma** (o ataque dado em seguida troca o pedido). Os consertos estão com o Programador de Gameplay, um achado por vez (3, 4, 1, 5), e depois o 2.
- **Achado 2 (60 x 144 qps), medido** com `tests/playtest/medida_golpes_por_qps.gd` (`godot --headless --path . -s res://tests/playtest/medida_golpes_por_qps.gd -- --sem-salvar`; já com o conserto do combo emendado de hoje): dado 1,150 s para o combo de 3 golpes; medido **1,233 s (30 qps), 1,183 s (60), 1,150 s (120), 1,167 s (144)**; janela ativa do golpe 1 (dado 0,080 s) **0,100 s (30), 0,100 s (60), 0,092 s (120), 0,083 s (144)**; esquiva (dado 0,22 s) 0,233 / 0,233 / 0,225 / 0,222 s; invencibilidade da esquiva (dado 0,18 s) 0,167 / 0,167 / 0,175 / 0,174 s. **É verdade**, mas menor que na tabela da revisão (60 contra 144 qps: o combo difere 16,7 ms, não 26,4 ms; a janela ativa difere 16,7 ms, como a revisão disse). Causa: cada ação soma o `delta` de cada quadro e joga fora o que passa do fim dela (até 1 quadro por emenda); o `combat_sim_check` anda a 120 por segundo, que divide bem 0,30 e 0,55 s e esconde isso. **Conserto mais barato:** carregar a sobra de tempo (`_action_time - duração`) para a ação seguinte (golpe encadeado, corrida, e o fim da esquiva) e processá-la lá, mais uma folga de 1e-6 nas comparações de fase; fica em `hero.gd`, sem mexer no resto do mundo. A conta certa para o jogo todo (passo fixo com acumulador em `CombatWorld`) mexe em todos os atores, no custo por quadro e na interpolação do desenho, e é decisão do Diretor Técnico.


## 30. Revisão de hero.gd: consertos entregues e conferidos (01/12/2026, [2] Programador Líder; código do [2] Programador de Gameplay, regras de jogo do [2] Game Designer)

- **O que mudou em `src/gameplay/hero.gd`, na ordem em que entrou** (cada um com teste GUT novo em `tests/unit/test_hero_combat.gd`, que hoje tem 24 testes, todos verdes; as versões de antes de cada passo estão em `src/gameplay/antigo/hero_antes_de_*_2026-12-01.gd.txt`):
  1. **Pedido guardado (achado 3):** um clique de especial ou esquiva que não poderá acontecer dentro da janela do pedido (`attack.input_buffer`, 0,15 s) não entra no buffer e não apaga o ataque guardado (`_update_buffer`, `_can_buffer_special`, `_can_buffer_dodge`). Vale o último clique entre os que podem acontecer.
  2. **Morte (achado 4):** `_on_died` zera a invencibilidade do dano (o herói caía a 84% de opacidade), o buffer, o movimento, o combo e o que o golpe já acertou. A pausa e o tremor do golpe que mata continuam.
  3. **Saída da esquiva (achado 1 e B2):** `_continue_from_free` junta o fim de ataque, especial e esquiva: o próximo golpe pedido, a esquiva guardada ou a corrida começam no mesmo passo, sem quadro de idle nem de corrida parada.
  4. **Cartas e dados (achado 5):** a recarga da esquiva zera ao encher as cargas; a queda da morte lê `morte.seconds` do `actor_sprites.json`; `Hero.parse_vfx_numbers()` lê `dust` e `hero_hurt_pulse` na raiz e em `combat_fx_suave` do `vfx_jam.json` (o JSON não mudou); um passo do ataque com `lunge_distance` próprio vale mais que o global.
  5. **A5 (Game Designer):** o combo só avança quando o golpe chega à fase ativa, e só renova a janela de 0,4 s ao cancelar com a esquiva um golpe que já saiu.
  6. **A6 (Game Designer):** o círculo e o anel do especial ficam parados no ponto onde o ativo começa; o herói continua avançando 0,4 U. Os golpes em arco seguem o herói.
  7. **Achado 2, 60 x 144 qps:** a sobra de tempo de uma ação passa para a seguinte (golpe → golpe, golpe → corrida, esquiva → qualquer), com folga `_TIME_EPS = 1e-6`, e `_trail_gap += _TRAIL_SPACING`. `Hero.is_strike_active()` diz se o golpe checou alvos no último passo (a medida usa).
- **Medida por taxa de quadros** (`tests/playtest/medida_golpes_por_qps.gd`; antes do conserto → depois), dados: combo 1,150 s, janela ativa do golpe 1 0,080 s, esquiva 0,22 s, invencível 0,18 s. **Combo de 3 golpes:** 30 qps 1,233 → 1,167 s; 60 qps 1,183 → **1,150 s**; 120 qps 1,150 → 1,150 s; 144 qps 1,167 → 1,153 s. **Janela ativa do golpe 1:** 30 qps 0,100 → 0,100 s; 60 qps 0,100 → **0,083 s**; 120 qps 0,092 → 0,083 s; 144 qps 0,083 → 0,083 s. Esquiva (0,233 / 0,233 / 0,225 / 0,222 s) e invencibilidade (0,167 / 0,167 / 0,175 / 0,174 s): iguais a antes, dentro de 1 passo do dado. Todo número fica a ±1 passo do dado nas quatro taxas. A conta certa para o jogo todo (passo fixo com acumulador no `CombatWorld`) continua sendo decisão do Diretor Técnico.
- **Rede de regressão:** `tests/unit/test_hero_combat_extra.gd` ([2] Programador de Ferramentas e Testes): 9 testes (emenda ataque ↔ especial sem idle, mira entre golpes, esquiva cancelando o especial, impulso na parede, combo de 75 de dano a 144 e a 60 qps com 1 acerto por golpe, mira pelo movimento).
- **Suíte no fim (conferida por mim, sem janela):** GUT 141/141 (12 scripts, 3541 conferências); `combat_sim_check` 207/207; `audio_check` 90/90; `audio_probe_check` 16/16; `controle_xbox_check` 26/26; `pacote_check` ok, também com `--simular-pacote`; Python 13/13.
- **Ficou para depois:** passo fixo no mundo todo (Diretor Técnico); `hero_hurt_pulse` no `vfx_jam.json` e o anel do especial (Artista Técnico); números fixos de `hero.gd` que ainda não estão nos dados (zona morta do movimento, altura do corpo 72 px contra `body_center_px` 96, rastro da esquiva); guarda `world != null` em `take_hit` sem sala (só afeta teste sem cena).
- **Não conferido:** a sensação na mão; o navegador; monitores reais de 60 e 144 Hz (a medida usa passos de simulação, não a tela).


## 31. Fase 2: ordem de trabalho, anel do Vigia e tecla da Hora Parada (01/12/2026, [2] Programador Líder, pedido do chefe b4cb0b45)

- **Ordem de trabalho e contrato das cartas:** `production/fase-2-ordem-de-trabalho.md` (quem faz o quê, quem edita cada arquivo, classes e assinaturas das cartas, plano com tamanho, data e risco). O [2] Programador de Gameplay recebeu a Hora Parada (06/12) e o Vigia (11/12) pela especificação do Diretor Técnico; o [2] Programador de Ferramentas e Testes recebeu as cartas (dados, baralho, oferta, 5 efeitos, simulador de 10 000 ofertas, teste de 1000 sementes, robôs); eu fico com a semente, a tela de oferta, as vagas no HUD, o relógio "Na hora", a Oferta da Porta e os pontos de ligação.
- **Feito hoje por mim:** (1) `Strike.Shape.RING` com `inner_reach` em `src/gameplay/strike.gd` (para a Badalada do Vigia; a faixa entre `inner_reach` e `reach`, contando o raio do corpo nas duas bordas; `duplicate_strike()` copia `inner_reach`; versão anterior em `src/gameplay/antigo/strike_antes_do_anel_2026-12-01.gd.txt`); teste novo `tests/unit/test_strike_ring.gd` (5 testes). (2) A ação `hora_parada` em `project.godot`: tecla Q (`physical_keycode` 81) e LB do controle (botão 9); as duas estavam livres; versão anterior em `antigo/project_antes_da_acao_hora_parada_2026-12-01.godot.txt`. A ação ainda não faz nada: a lógica é do item 1.
- **Nota da sala para o Artista Técnico:** `production/montagem-da-sala-para-prova-3d.md` (como a sala é montada, como pôr uma prova numa cópia, tetos, e que os objetos em pé do cenário não leem normal hoje).
- **Suíte depois destas mudanças:** GUT 146/146 (13 scripts, 3556 conferências); `combat_sim_check` 207/207; `controle_xbox_check` 26/26; `pacote_check` ok.
- **Sem trabalho de código:** `latency_comp_s` (o código e o teste existem; falta a medida do Release Manager no navegador).

