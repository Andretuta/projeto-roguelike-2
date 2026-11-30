# Ferramentas e materiais gratuitos: análise de 30/11/2026

Feita pelo chefe a pedido do usuário. Regras que filtram tudo aqui:
- ADR-0001: código do jogo só em GDScript; C# e GDExtension (código nativo) só com ADR nova. Shader só `canvas_item`, nos dois drivers.
- Engine 4.7.2: addon só entra se a versão dele declarar 4.7, ou se o [2] Diretor Técnico testar.
- Licença: CC0 e MIT entram direto. CC BY entra com crédito na tela de créditos e em `production/CREDITOS.md`. Sem licença clara, não entra.
- Personagens e cenário de fora não entram como arte final: brigam com o desenho à mão do jogo. Servem só de provisório.
- Download fica numa pasta nova e própria (`tools/externos/<nome>/` para programas, `addons/<nome>/` para addons). Programa portátil, sem instalador com administrador.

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
| LimboConsole | 0.8.0 (a última) | **MIT** (confirmada, Serhii Snitsaruk, 2024) | importa, abre no editor e roda sem erro; os 5 comandos do jogo foram executados sem janela (30/11) | **Instalado em 30/11** em `addons/limbo_console`, com `addons/limbo_console.cfg` (`disable_in_release_build=true`). Abre com a tecla ` (crase). Comandos nossos em `addons/torre_console/torre_console_commands.gd` (autoload `TorreConsole`, só em build de teste): `inimigo [id] [quantos]`, `andar <n>`, `subir`, `curar [vida]`, `badalada` | já |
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
