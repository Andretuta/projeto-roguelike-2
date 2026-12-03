# Projeto Roguelike 2: time [2] e regras

Leia este arquivo antes de cada tarefa nova. Quem mantém este arquivo é o chefe (CHEFAO COPIAS, produtor).

## Decisões do usuário
- Time [2] montado pelo modelo Claude Code Game Studios, nesta pasta (`C:\Users\andre\OpenBot\Shared\projeto-roguelike-2`).
- Todos os bots ficam na seção "PROJETO ROGUELIKE2" do OpenBot, com "[2]" na frente do nome.
- Conceito (29/11/2026), em `design/game-brief.md`: roguelike de ação hack and slash, isométrico, numa Torre do Poder com a premissa do Relojoeiro e do tempo; cartas de poder (1 de 3 depois de cada sala, naipes que se combinam); desenho à mão 2D ilustrado com efeito 3D. Referência: Hades. Título provisório: "Torre das Horas".
- De início o jogo não é para navegador; uma versão de navegador para testes fica para depois.
- Engine (decisão do chefe, com carta branca do usuário, 29/11/2026): Godot 4.7.2 com GDScript, jogo 2D, para Windows primeiro. Executável: `C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe`.
- O usuário não quer perguntas desnecessárias: decida o que é de rotina na sua área, faça e avise o chefe. Leve ao chefe só gasto, publicação, envio, conta nova ou mudança de conceito.
- Rota leve (rigor minimal): primeiro algo jogável, depois documentos curtos.
- O usuário não quer janela do jogo aparecendo na tela dele (29/11/2026). Testes rodam com `--headless`; quando precisar de imagem, a janela fica invisível e sem roubar o foco, e fecha ao terminar. Nada de tela cheia, editor da Godot aberto ou Computer Use em primeiro plano. O comando padrão fica na seção "Técnico".
- Retrabalho pedido pelo usuário (29/11/2026), nas palavras dele: "o campo de area tem que ser maior que nem em hades tem que ter mais direcao artistica de uma torre onde vai ter a cena de subir a camera acompanhando e etc a arena esta muito pequena". Ou seja: arena maior que a tela, com a câmera acompanhando o herói; mais identidade de torre; e uma cena de subida entre andares, com a câmera subindo.
- Arte sem gastar créditos (29/11/2026): o Higgsfield está suspenso (o usuário não aprovou o lote seguinte). Primeiro reaproveite e recorte o que já existe ou resolva na engine; imagem nova é feita pelo [2] Ilustrador, com o GPT Image do ChatGPT, que não gasta créditos.
- Salão por dentro de um prédio (30/11/2026), nas palavras do usuário: "a arena esta como se tivesse flutuando eu preciso que seja um predio ou seja com chao real, onde a camera atinge é pra ter parede mesmo porem parede alta e aspecto de realmente estarmos dentro de um predio [...] quero texturizado e um trabalho grafico ai maior". Ou seja: nada de plataforma no vazio; chão até as paredes, paredes altas nos quatro lados, o exterior só pelas janelas, mais textura, e o código trabalhando junto (luz, sombra, oclusão).
- Exceção de gasto (30/11/2026): o usuário liberou até 50 créditos do Higgsfield, no total, para arte de alta qualidade do interior do Salão (GPT Image 2.6). Quem gasta é o [2] Diretor de Arte: orçamento antes de cada imagem, registro de cada gasto em production/CREDITOS.md e parada ao chegar em 50. Fora isso, a regra de não gastar créditos continua.
- ComfyUI fora (30/11/2026): o usuário testou uma imagem do ComfyUI deste computador e achou "horrível". Ele não entra na arte do jogo, nem para completar partes. A arte segue com qualidade de GPT Image ([2] Ilustrador ou Higgsfield).
- Mostrar antes de usar (30/11/2026): tudo o que for gerado por IA e não for imagem do GPT ou do Seedance (som, música, voz, vídeo, imagem de outro modelo) vai para o chefe assim que sai, para ele mostrar ao usuário antes de entrar no jogo. Gerar na ElevenLabs gasta créditos do usuário: só com limite aprovado, pedido pelo chefe.
- Ferramentas de arte em uso (30/11/2026): o usuário mandou tirar do papel Blender, Laigter e Material Maker (antes "recusado por ora") e pôr o herói no esqueleto 2D, porque "o personagem não faz parte visualmente do ambiente". Os programas ficam portáteis em `E:\ferramentas` e só rodam sem janela (Blender `-b`, Laigter `--no-gui`, Material Maker só se exportar sem janela). Quem toca é o [2] Artista Técnico.
- Painel de controle do usuário (30/11/2026): o usuário pediu um cofre do Obsidian e um relatório em PDF, com imagens e sem jargão. O cofre fica em `C:\Users\andre\OpenBot\Shared\Torre das Horas - Controle` (painel, etapas, linha do tempo em imagens, pendências, decisões, gastos, time, ferramentas, riscos, GitHub; relatórios em `Relatórios\`, fotos em `Galeria\`). Só o chefe escreve nele e o atualiza a cada entrega; o time continua registrando nos arquivos de `production/`. Texto ali é para o usuário: palavras simples, nada de sigla sem explicação.
- Repositório (30/11/2026): o usuário criou `https://github.com/Andretuta/projeto-roguelike-2` (privado) e mandou pôr o projeto lá. O remoto é `origin`, ramo `main`; o remoto `template` é só o modelo de estúdio. Só o chefe registra (commit) e envia (push), e só quando o usuário pede. As fotos de teste em `production/qa/evidence/` ficam fora do repositório (estão no `.gitignore`): continuem gravando lá normalmente. Nunca ponha chave, senha ou e-mail em arquivo do projeto.
- Controle de qualidade da arte (30/11/2026, pedido do usuário): **nenhuma arte nova entra no jogo nem é mostrada ao usuário sem passar por `python -I tools/arte_qc.py caminho/arquivo.png`** (sem janela, não altera nada). REPROVADO volta para a bancada ou é aceito por escrito pelo [2] Diretor de Arte, com o motivo. Depois do programa vem o olho: comparar com o alvo ao lado (luz de um lado só, mesma grossura de traço dos outros bonecos, lê de longe). A paleta única está em `assets/art/paleta_torre_das_horas.gpl`. Regras, primeira medida e o veredito sobre o Aseprite em `production/FERRAMENTAS.md`, seção 10.
- Bonecos e níveis (30/11/2026): o usuário pediu 5 a 6 níveis de 5 a 10 minutos, muitos inimigos, o poder especial de **parar o tempo** (bate nos parados sem efeito; ao apertar de novo, um clarão passa pelos atingidos e o dano cai), dano justo e todos os bonecos escritos. Regra dele para código: nunca do zero; se já existe em código aberto, adaptar (licença MIT ou CC0, anotada em `production/CREDITOS.md`). O esboço do chefe está em `design/bonecos-e-niveis.md` e **ainda não vale como regra**: espera a revisão do [2] Game Designer, do [2] Diretor Técnico e do [2] Diretor de Arte, e o sim do usuário.
- Tripo AI (30/11/2026): o usuário mandou ligar o Tripo AI para modelos 3D do jogo. Está ligado (conexão `tripo` e programa em `E:\ferramentas\tripo-cli`). Gerar gasta crédito do usuário: ninguém gera sem limite aprovado, pedido pelo chefe; `--dry-run` e consulta de saldo são livres. Sempre `--no-open`. Quem opera é o [2] Artista Técnico, com o estilo aprovado pelo [2] Diretor de Arte. Regras e preços em `production/FERRAMENTAS.md`, seção 8.
- **Higgsfield liberado para os níveis (30/11/2026):** depois de ver a tabela (12 imagens, 24 créditos numa tentativa, teto de 48), o usuário escreveu "comece a geracao de imagens para fazer os niveis". O chefe tomou isso como liberação do plano mostrado: **até 48 créditos, só imagens, só `gpt_image_2_6`, no máximo 2 tentativas por imagem**, na ordem A, B, C, D de `production/higgsfield-plano-3-niveis.md`. Quem gera é o [2] Diretor de Arte; cada gasto vai para `production/CREDITOS.md` na hora; as peças ficam em `production/qa/arte-qc/niveis/*/novas/` até o chefe liberar a entrada no jogo.
- **Skill de história e versão 2 (30/11/2026, pedido do usuário):** a skill `storyteller` (MIT) foi instalada para o chefe e para o [2] Diretor de Narrativa (`production/FERRAMENTAS.md`, seção 12). A história refeita com ela está em `design/historia-vibejam-v2.md`; espera o parecer do Diretor de Narrativa e o sim do usuário.
- **História para o Vibe Jam (30/11/2026, pedido do usuário):** a história tem de ter gancho e mostrar o meio do jogo, nem o início nem o fim. Proposta do chefe em `design/historia-vibejam.md`: abre no "Dia 4.381", termina com o relógio batendo treze e a tela "Continua". Quem fecha o texto é o [2] Diretor de Narrativa. **Atenção:** o Vibe Jam de 2026 fechou em 1º/5/2026; o próximo é esperado para abril de 2027, sem regras publicadas. As regras de 2026 pediam jogo novo feito durante o jam, no navegador, sem cadastro e sem carregamento pesado (seção 8 do mesmo arquivo). O alvo é do usuário.
- **Torre de 3 níveis (30/11/2026, decisão do usuário, para não ficar caro):** o jogo passa a ter **3 níveis**, e não 6. Escolha do chefe: **1 Casa dos Pesos** (madrugada, o Vigia), **2 Casa das Molas** (o dia, o Ferreiro das Molas), **3 Salão da Meia-Noite** (o salão que já existe, o Relojoeiro). Motivos: os dois níveis novos são os mais baratos de arte (5 desenhos cada, o resto é troca de cor do kit de hoje), nenhum pede vão no piso (sistema que não existe, ADR-0005), e as três cores ficam bem diferentes (cinza-azulado, marrom quente, azul-noite). A Casa dos Sinos, a Oficina e a Câmara do Pêndulo ficam guardadas em `design/niveis-esboco.md` como conteúdo futuro: ninguém desenha nem programa nada delas. Imagens novas destes dois níveis: o usuário pediu Higgsfield; **nada é gerado sem o limite dele** (preço conferido em 30/11: 2 créditos por imagem 2K no GPT Image 2.6; plano fechado pelo [2] Diretor de Arte em `production/higgsfield-plano-3-niveis.md`: 12 imagens, 24 créditos numa tentativa, teto de 48).
- Níveis e plano do Tripo (30/11/2026): o usuário decidiu que **o salão que já existe é o último nível, o do Relojoeiro** (nível 6, "Salão da Meia-Noite", nome provisório). Os níveis 1 a 5 estão em esboço em `design/niveis-esboco.md` (subir a torre é atravessar o dia preso; salas sorteadas a partir de moldes feitos à mão). Onde esse arquivo e `design/bonecos-e-niveis.md` discordarem sobre o lugar de cada nível, vale o `niveis-esboco.md`; inimigos, guardiões e números não mudaram. O plano de gasto do Tripo, ferramenta por ferramenta e por fase, está em `production/tripo-plano.md`: nada foi gerado, e cada fase só começa com o limite dito pelo usuário.
- Ainda não definidos: nome final, estilo de áudio, prazo e onde o jogo será publicado. Quem decide é o usuário. Não assuma nada disso.

## Time
O papel completo de cada bot está no arquivo indicado, e o resumo está no perfil do bot.
Os especialistas (Tier 3) não são bots: cada bot os chama como subagentes, porque estão ligados em `.claude/agents` de cada workspace.

| Bot | ID no OpenBot | Papel do repositório | Responde a | Especialistas (subagentes) |
|---|---|---|---|---|
| CHEFAO COPIAS | agent-e62b8321-64e8-4d67-ba47-e01da73aff2e | producer (Tier 1): sprints, marcos, riscos, escopo, coordenação entre áreas | usuário | todos |
| [2] Diretor Criativo | agent-2d805f70-3569-4cd0-99fd-f21027f9b0ca | creative-director (Tier 1): visão, pilares, tom; decide conflitos criativos | usuário, via chefe | — |
| [2] Diretor Técnico | agent-d939624c-c64d-448c-ae19-d945f4cb33b3 | technical-director (Tier 1): arquitetura, tecnologia, desempenho; decide conflitos técnicos | usuário, via chefe | engine-programmer, network-programmer, devops-engineer, technical-artist, performance-analyst, especialista da engine |
| [2] Game Designer | agent-14190df6-e02e-4f4d-9ee1-fb343d6aab93 | game-designer (Tier 2): loops, sistemas, balanceamento | [2] Diretor Criativo | systems-designer, level-designer, economy-designer |
| [2] Diretor de Narrativa | agent-26f95101-091d-405e-b6ac-c92ed2d8434d | narrative-director (Tier 2): história, mundo, personagens | [2] Diretor Criativo | writer, world-builder |
| [2] Programador Líder | agent-be02eb90-5406-497d-8fa3-d667d6afd7cc | lead-programmer (Tier 2): arquitetura de código, review, APIs | [2] Diretor Técnico | gameplay-programmer, engine-programmer, ai-programmer, network-programmer, ui-programmer, tools-programmer, especialista de código da engine |
| [2] Diretor de Arte | agent-af285493-f0bc-4fd7-beea-db80302ef8fa | art-director (Tier 2): art bible, paleta, specs de assets, UI | [2] Diretor Criativo | technical-artist, ux-designer |
| [2] Diretor de Áudio | agent-43effd91-9c5f-4283-9000-a3f4f135cbf3 | audio-director (Tier 2): paleta sonora, música, eventos, mixagem | [2] Diretor Criativo | sound-designer |
| [2] QA Lead | agent-c15a9e1b-1a01-43fd-9a91-598d9cd592c0 | qa-lead (Tier 2): plano de testes, bugs, regressão, portões de qualidade | chefe e [2] Diretor Técnico | qa-tester |
| [2] Release Manager | agent-72131a7b-edf6-4f0d-8812-99b7951f1d3f | release-manager (Tier 2): pipeline de envio, página do jogo, versões | chefe | devops-engineer, community-manager |
| [2] Líder de Localização | agent-c645ea81-5fe3-4c57-b18e-446da6a589c9 | localization-lead (Tier 2): i18n, strings, pipeline de tradução | chefe | — |
| [2] Artista Técnico | agent-3bb2029b-38de-4515-9b5c-96e7ce70553e | technical-artist (Tier 3, bot próprio desde 30/11): luz 2D, mapas de normais, esqueleto 2D, Blender, Laigter, Material Maker | chefe; estilo com o [2] Diretor de Arte, desempenho com o [2] Diretor Técnico | — |
| [2] Ilustrador | agent-063f7af2-43ae-4884-add8-2f7b194ef194 | fora do repositório: produz a arte final com o GPT Image do ChatGPT (modelo GPT-6.1 Terra), sem gastar créditos | [2] Diretor de Arte e chefe | — |
| [2] Ilustrador Gemini | agent-66eabd8a-a8f9-4da1-bef8-549efafcc27c | fora do repositório (desde 01/12): arte com os modelos de imagem do Gemini (Nano Banana), pela assinatura, sem gastar créditos. Modelo Gemini 4 Neon | [2] Diretor de Arte e chefe | — |
| [2] Programador de Gameplay | agent-1177bb5d-7a01-4775-b6f5-1298830984f3 | gameplay-programmer (Tier 3, bot próprio desde 01/12): mecânicas em GDScript, revisão de código, bugs de combate. Modelo Gemini 4 Neon | [2] Programador Líder | — |
| [2] Programador de Ferramentas e Testes | agent-14eb210c-1521-40c5-9798-48b25a68e88b | tools-programmer e qa-tester (Tier 3, bot próprio desde 01/12): robôs de teste, medidas, provas, suíte. Modelo Gemini 4 Hydrogen | chefe, [2] Programador Líder e [2] QA Lead | — |
| [2] Animador Técnico 3D | agent-28089896-1f13-4b8e-9919-ab59481914c3 | technical-artist 3D (Tier 3, bot próprio desde 01/12): esqueleto, pesos e retarget no Blender. Modelo Gemini 4 Neon | chefe; divide com o [2] Artista Técnico | — |

Outro time: a seção "GAME JAM" tem um time separado, que trabalha em `C:\Users\andre\OpenBot\Shared\game-studio-8bit`. Não mexa naquela pasta e não mande tarefas àqueles bots.
Lacuna do repositório: nenhum papel cria a arte final nem a música, porque os diretores escrevem specs. A arte final é do [2] Ilustrador, dirigido pelo [2] Diretor de Arte. A música ainda não tem dono.

## Como trabalhamos
- Antes de usar uma skill do estúdio, entre na raiz do projeto (`cd C:\Users\andre\OpenBot\Shared\projeto-roguelike-2`). Fora dela, a skill não acha o `project.yaml` e usa valores padrão.
- O chefe distribui as tarefas. Quando terminar uma, avise o chefe com `openbot.send_message`: o resultado em poucas linhas, mais os caminhos dos arquivos.
- Consultas entre bots do time [2] são livres. Decisões que cruzam áreas passam pelo chefe. Em conflito de design, decide o [2] Diretor Criativo. Em conflito técnico, decide o [2] Diretor Técnico.
- Cada bot mexe só em arquivos da própria área. Dentro da sua área, escrever arquivos não precisa de aprovação.
- O usuário aprova, por meio do chefe: o conceito do jogo, a engine, o estilo de arte, o nome e qualquer publicação, conta criada, envio ou gasto.
- Nunca publique, envie, crie contas ou pague nada sem a aprovação do usuário.
- Higgsfield (MCP): gera imagens e vídeos. É pago e usa a conta do usuário, então só com gasto aprovado.
- Pastas: documentos de produção ficam em `production/`, design em `design/`, código em `src/`.

## Técnico
Mantida pelo [2] Diretor Técnico. Configurado em 29/11/2026 e conferido com a Godot 4.7.2 (abre sem erro em modo headless e em janela).

**Engine:** Godot 4.7.2, GDScript, 2D, renderer Compatibility (OpenGL). Motivo do renderer e de usar só GDScript: manter possível a versão web (`docs/architecture/adr-0001-renderer-e-porta-web.md`). C# e código nativo ficam proibidos sem nova ADR. Shader de canvas é permitido, com as regras do item "Shaders" abaixo. A configuração está em `project.yaml` (blocos `engine`, `specialists`, `naming`, `commands`, `performance`) e em `project.godot`.

**Onde fica cada coisa** (a raiz do projeto Godot é a raiz desta pasta, `res://`):

| Pasta | O que vai nela |
|---|---|
| `src/core/` | Código de base: autoloads, utilitários, sistemas comuns |
| `src/gameplay/` | Código de jogo: herói, combate, cartas, salas |
| `src/ai/` | Comportamento dos inimigos |
| `src/ui/` | Código de HUD, menus e tela de escolha de cartas |
| `src/audio/` | Áudio: barramentos (`audio_buses.gd`) e o diretor que liga os sinais do jogo aos eventos de som (`audio_director.gd`); os eventos ficam em `assets/data/audio_events.json` |
| `scenes/` | Cenas `.tscn`: `main.tscn` (cena inicial, hoje um aviso provisório), `rooms/` (salas), `actors/` (herói e inimigos), `ui/` (telas) |
| `assets/art/` | Arte: `characters/` (herói e inimigos), `environment/`, `ui/`, `vfx/` |
| `assets/audio/` | `music/` e `sfx/` |
| `assets/fonts/` | Fontes |
| `src/shaders/` | Shaders (`.gdshader`), junto do código que os usa |
| `assets/data/` | Dados de balanceamento (cartas, inimigos): números ficam aqui, não no código |
| `tests/` | Testes: `smoke/combat_sim_check.gd` (regras do combate, da câmera e da subida, sem janela) e `playtest/autoplay_bot.gd` (robô que joga e tira fotos). Testes do GUT 9.7.1 (`addons/gut`, MIT, instalado em 30/11/2026) ficam em `tests/unit/test_*.gd` (`extends GutTest`); rodar sem janela: `"C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit` (sai com 1 se um teste falhar; é o `commands.test` do `project.yaml`). Teste novo vai para o GUT; os scripts de `tests/smoke` continuam valendo até serem passados para ele. O gdUnit4 não será usado. Todo teste segue a regra "Alerta do Windows" do item "Rodar sem aparecer na tela": `-s` só com script que herda de `SceneTree`, e todo comando termina sozinho, com tempo limite |
| `docs/architecture/` | ADRs (decisões técnicas). ADR-0003 (30/11): esqueleto 2D para herói, guardião e elites; um atlas por personagem, até 4 camadas de z, material compartilhado, até 6 chamadas de desenho por personagem (20 no guardião); inimigos comuns em quadros. ADR-0005 (proposto, 30/11; espera o sim do usuário): moldes de sala em `combat_rooms.json` sorteados por semente, kit e luz por nível, vão no piso, perigos de sala como dados no relógio `cenario`, um tipo de perigo por sala |
| `addons/` | Addons aprovados pelo [2] Diretor Técnico (lista e licenças em `production/FERRAMENTAS.md`): `gut`, `debug_menu` (+ `debug_menu_gate`), `limbo_console` (+ `limbo_console.cfg`, desligado no .exe de lançamento), `torre_console` (comandos de teste: `inimigo`, `andar`, `subir`, `curar`, `badalada`; console na tecla ` crase), `input_helper` (sem o `.cs`). Addon novo só com parecer dele |
| `prototypes/` | Provas descartáveis, fora do jogo (`esqueleto_2d/`: o rig do Corda-Curta, base do herói com esqueleto) |

Nomes: arquivos, cenas, variáveis e funções em `snake_case`; classes em `PascalCase`; constantes em `MAIÚSCULAS_COM_SUBLINHADO`; sinais em `snake_case` no passado (`health_changed`). Nomes de arquivo sem acento e sem espaço. `docs/`, `design/`, `production/` e `studio-tests/` têm um arquivo `.gdignore`: a Godot não importa nada dessas pastas.

**Tela:** resolução base 1920×1080 (16:9). A tela inteira escala (stretch `canvas_items`) mantendo 16:9 (aspecto `keep`), com faixas pretas em monitor de outra proporção. A janela de teste abre em 1280×720. Arte feita em 1x para 1080p, filtro linear. Nenhuma textura passa de 4096 px de lado. A tela mostra um pedaço da sala (com zoom 1,0: 30 U de largura por 34 U de altura de chão). Medidas de arte combinadas com o [2] Diretor de Arte: `design/direcao-de-arte.md`.

**Quadros dos bonecos (30/11/2026; grade de tamanhos de `design/bonecos-visual.md`):** valem quadros quadrados de **256, 320, 384 e 512 px** e nenhum outro. O tamanho vem dos dados (`frame_px` e `pivot_px` em `assets/data/actor_sprites.json`, que o `ActorSprite` já lê). Cada tira é **uma linha só** de até 4096 px. Por isso o máximo de quadros numa animação é:

| Quadro | Quadros por tira | Memória por quadro, sem perda e com mipmaps |
|---|---|---|
| 256 | 16 | 0,33 MB |
| 320 | 12 | 0,52 MB |
| 384 | 10 | 0,75 MB |
| 512 | 8 | 1,33 MB |

Animação maior que isso: menos quadros, ou o [2] Programador Líder acrescenta tira em várias linhas.

Um tipo de inimigo de hoje (cerca de 25 quadros, só `se`) custa cerca de 9 MB em 256. O mesmo tipo custaria cerca de 14 MB em 320, 20 MB em 384 e 35 MB em 512.

A verba "inimigos da sala até 80 MB" (item Texturas) é a soma dos tipos carregados na sala. O guardião (512, só `se`) tem até 40 quadros (cerca de 53 MB) e divide a sala com no máximo 2 tipos de 256. Os bonecos continuam sem perda (sem BPTC), como manda a regra de compressão.

**Chão, mundo e câmera (atualizado em 29/11/2026; decisão em `docs/architecture/adr-0002-mundo-camera-e-cenario-modular.md`):** o combate é calculado no plano do chão, em U (`design/combate-e-cartas.md`). A projeção 2:1 não mudou; o que mudou é que ela dá a posição no **mundo**, e quem decide o que aparece na tela é a câmera.
- Conversão única (`src/core/iso.gd`): `mundo_x = (gx − gy) × 45,2548` e `mundo_y = (gx + gy) × 22,6274`, em px. `+gx` desce para a direita, `+gy` desce para a esquerda. 1 U mede 64 px na horizontal e 32 px na vertical; um círculo de raio R vira uma elipse de 128R × 64R px.
- Origem: o mundo (0, 0) é o canto do topo da caixa da sala (gx = 0, gy = 0). A sala fica sempre em (0, 0); não existe mais `origin_px` nos dados. Sala redonda usa a caixa que a contém (Mostrador: caixa de 36 × 36 U, centro em (18, 18)).
- Salas (números do [2] Game Designer, seção 6 de `design/combate-e-cartas.md`): Salão 44 × 30 U (piso de 3349 × 1674 px); Galeria 56 × 22 U (3530 × 1765 px); Mostrador, círculo de raio 18 U (2304 × 1152 px), com zoom 0,85; Antecâmara 20 × 12 U (a pintura pronta, menor que a tela). Teto técnico: largura + fundo até 90 U.
- Distâncias, alcances, velocidades e ângulos são sempre medidos no chão, nunca em pixels. Altura (personagens, paredes) não é achatada: é pixel direto.
- **Câmera** (`Camera2D` movido pelo mundo de combate, no relógio da simulação, depois do passo do combate no mesmo quadro; a posição não é arredondada para pixel inteiro). Passos, na ordem em que são aplicados; o último vence:
  1. Alvo = corpo do herói (72 px acima do pivô dos pés) + avanço da mira: 20% da distância do herói ao cursor, medida no chão, até 3 U (no controle: 2,5 U na direção do analógico de mira). O avanço é suavizado à parte, em 0,25 s, para não tremer quando o mouse corre.
  2. Limites, aplicados ao alvo (revistos em 30/11/2026, decisão do chefe depois da revisão das fotos do Salão fechado):
     - **Fundo:** o ponto do chão no centro da câmera fica a 3 U ou mais das bordas do fundo (gx = 0 e gy = 0); antes eram 7. Com 7 U a tela via só de 220 a 540 px de parede; com 3 U, no mínimo cerca de 400 px. Na pior posição a borda de cima ainda cai em parede com 55% de escurecimento, abaixo do limite de 60%. Dado: `edge_margin_back_u` = 3.
     - **Frente (regra em px da tela):** na coluna do centro da tela, a borda de baixo fica no máximo 20 px abaixo do fim da faixa da parede da frente (tampo + face escura, item "Paredes da frente"). A tela nunca mostra massa abaixo da parede da frente no meio da imagem. O fim da faixa, em px a partir da linha do chão da borda, é −corte + tampo + `face_view_px` (função `band_end_px()`): com o corte de 160 px, tampo de 1,5 U (68 px) e 100 px de face, a faixa acaba cerca de 8 px abaixo da linha do chão, o que dá uma margem de cerca de 11,6 U da borda da frente com zoom 1,0. O código calcula em px, a partir dos dados do kit, e não usa um número fixo em U. O `edge_margin_u` de 7 U deixa de valer na frente.
     - **Lados:** a borda esquerda da tela não passa da quina da esquerda (x de `Iso.to_screen(0, fundo)`), e a direita não passa da quina da direita (x de `Iso.to_screen(largura, 0)`). A tela não mostra massa além das quinas.
     - Nos lados da tela, onde a linha da borda da frente sobe em diagonal, sobra um triângulo abaixo da parede. É geometria da projeção e não dá para evitar sem esconder o herói: ali a face da parede escurece até o preto. Nunca é tijolo.
     Sala menor que a tela num eixo: a câmera fica centrada nesse eixo (é o caso da Antecâmara, que continua com câmera parada).
  3. Suavização exponencial até o alvo, com atraso de 0,12 s (`follow_speed` ≈ 8,3 por segundo; fator `1 − exp(−follow_speed × delta)`, igual em qualquer taxa de quadros).
  4. Herói primeiro: o corpo do herói nunca fica a mais de 384 px do centro na horizontal nem a 216 px na vertical (px da tela, regra 6.5.1 do [2] Game Designer). Exceção decidida pelo chefe em 30/11/2026: **na direção de um limite que está segurando a câmera** (frente ou lado), a caixa cresce até 85% da tela, ou seja, 378 px para baixo e 672 px para o lado, com zoom 1,0 (divida pelo zoom). Assim o herói desce na tela perto da parede da frente, e a parede fica transparente sobre ele (recorte). Para cima, a caixa continua 216 px. Se mesmo assim o herói sair da caixa grande, esta regra vence o limite, e a tela mostra um pouco além da parede: por isso as paredes se prolongam além das quinas (item "Sala fechada").
  - Zoom por sala, de 0,85 a 1,0 (`camera.zoom` nos dados da sala; 1,0 é o padrão). Nunca acima de 1,0: a arte é 1x e borraria.
  - Tremor de impacto é deslocamento da câmera. Os números da câmera ficam em `assets/data/` (bloco `camera` da sala), não no código.
  - Quanto a câmera enxerga fora da caixa do piso, no pior caso (herói num canto), em px do mundo: 600 para os lados e 350 para cima e para baixo com zoom 1,0; 700 e 400 no Mostrador (zoom 0,85). Desde 30/11/2026 tudo isso é parede ou massa do prédio, nunca vazio (item "Sala fechada"). Com os limites revistos, no meio da borda de baixo a tela mostra só a faixa da parede da frente, e nos lados não passa das quinas.
- **Mouse:** guarda-se a posição do cursor em px da tela e converte-se para o mundo **a cada quadro** pela transformação da câmera (`get_global_transform_with_canvas().affine_inverse()`), porque com a câmera andando o mesmo ponto da tela aponta para outro ponto da sala. Depois `Iso.to_ground`. O zoom já entra nessa conta.
- **HUD:** fica em `CanvasLayer`: não anda, não treme e não sofre zoom. O que é do mundo (barra de vida de inimigo, número de dano) fica no mundo. Seta de borda e a regra "inimigo fora da tela não ataca" usam o retângulo visível da câmera em px do mundo (tamanho da tela ÷ zoom).
- **Profundidade (Y-sort):** não muda. Atores e objetos em pé ficam no mesmo nó ordenado por Y, pelo `mundo_y` do pivô dos pés. De trás para a frente (desde 30/11/2026): massa do prédio, paredes do fundo (com a vista das janelas), piso, mapa de luz e decalques, avisos, camada ordenada por Y, objetos de frente (ficam meio transparentes quando cobrem herói, inimigo ou aviso), paredes da frente com a massa da frente (recortadas onde cobrem alguém), efeitos de combate, HUD. Na cena de subida entram o fundo com paralaxe atrás de tudo e as silhuetas da frente acima dos efeitos.

**Cenário modular, o "kit" (decidido em 29/11/2026, ADR-0002; medidas combinadas com o [2] Diretor de Arte):** a sala não é mais uma imagem única. Regra: **superfície plana é desenhada sem perspectiva, a 64 px por U, e a engine projeta; só o que tem volume é desenhado já em isométrico.** Prova rodada na Godot 4.7.2: `docs/architecture/img/adr-0002-kit-*.png` (texturas de teste, herói de verdade; 8 chamadas de desenho, sem emenda com a câmera em fração de pixel).

| Peça | Como é desenhada | Tamanho | Nome |
|---|---|---|---|
| Piso | visto de cima, emenda nos 4 lados, luz uniforme | 1024×1024 (16 × 16 U); 512×512 aceito | `env_<kit>_piso_tile_1024.png` |
| Parede do fundo, fileira da base | vista de frente, emenda nos lados; a base da imagem é a linha do chão | 1024×256 (16 U; painel de 4 U = 256 px) | `env_<kit>_parede_tile_1024x256.png` |
| Parede lisa (a que sobe) | vista de frente, emenda nos 4 lados; a engine repete para cima e escurece até a tinta | 512×256 | `env_<kit>_parede_lisa_tile_512x256.png` |
| Tampo da parede da frente (o corte) | visto de cima, emenda nos lados; 1,5 U de espessura = 96 px de altura; friso de latão na beira de dentro | 1024×96 (ou 1024×128) | `env_<kit>_tampo_tile_1024x96.png` |
| Massa do prédio | vista de frente, emenda nos 4 lados, escura (pedra ou alvenaria no tom da tinta) | 512×512 | `env_<kit>_massa_tile_512.png` (sem ela, a parede lisa escurecida) |
| Vista da janela | o lado de fora (céu da hora e a torre ao longe), emenda nos lados | 512×512 | `env_<kit>_vista_tile_512.png` |
| Decalque de chão | visto de cima, fundo transparente (trilho de latão, engrenagem embutida, placa do elevador, números do mostrador) | 256 ou 512; até 1024 | `env_<kit>_decal_<nome>_<tam>.png` |
| Enfeite plano de parede | visto de frente, fundo transparente (porta 256×320, portão do elevador 512×384, relevo, engrenagem que gira) | múltiplos de 64 | `env_<kit>_parede_<nome>_<LxA>.png` |
| Peça com volume na parede | já em isométrico, só a versão da parede que desce para a direita; a outra é espelhada (pilastra de junta, lanterna saliente) | até 256 de largura | `env_<kit>_pilastra_<LxA>.png` |
| Objeto em pé | já em isométrico, ordenado por Y, pivô nos pés (pilar 192×448 com pivô (96, 416); braseiro; estátua) | até 512 | `env_<nome>_<LxA>.png` |
| Fundo (só na cena de subida) | camadas de paralaxe: longe, meio e frente (abaixo) | até 1920×1080 por imagem | `env_fundo_*`, `env_poco_*` |

- A mesma textura serve às duas paredes do fundo e aos dois tampos: a engine espelha e escurece um deles (a luz vem da frente-esquerda).
- Como entra na engine: cada superfície é um polígono com textura repetida (`Polygon2D` com `uv` em px da textura, `texture_repeat` ligado, filtro linear com mipmaps). Piso: `uv = chão × 64`. Parede ao longo de `+gx`: cada px da textura anda (0,7071; 0,3536) px no mundo na horizontal e (0; 1) na vertical; ao longo de `+gy`, (−0,7071; 0,3536). Decalque e enfeite: sprite com a mesma transformação (`Transform2D` montada pelo `Iso`; `skew` de `Node2D` está liberado). Engrenagem de parede: o sprite gira dentro de um nó-pai inclinado.
- Um kit por andar. Salas do mesmo andar só mudam forma, decalques, enfeites e objetos. O piso do Mostrador é o tile do kit num polígono redondo mais decalques grandes (aro, números, ponteiros), sem imagem única de 2304 px.
- Importação: toda textura nova é importada com mipmaps (`[importer_defaults]` em `project.godot`, posto pelo [2] Programador Líder e aceito na revisão de 29/11/2026). Quem **usa** os mipmaps é só o cenário (filtro linear com mipmaps nas peças do kit, porque a projeção reduz a textura). Tiras de animação de personagem, efeitos e HUD ficam com o filtro linear comum, que não lê mipmaps: com o filtro de mipmaps um quadro da tira vazaria no vizinho. O custo é um terço a mais de memória por textura; rever por pasta quando o orçamento de texturas apertar.
- Luz por andar: uma cor por andar aplicada com `modulate` no nó-pai do cenário (piso, paredes, decalques) e nos objetos em pé. `CanvasModulate` no mundo não serve: ele pinta o canvas inteiro, com herói e avisos juntos; só pode ser usado nas `CanvasLayer` do fundo. Brilho de janela e de lanterna: sprite com mistura aditiva. Sem luz 2D da engine (`PointLight2D`, `DirectionalLight2D`, `LightOccluder2D`). O volume e a luz das peças de parede são calculados em shader (item "Shaders"), com mapa de normais opcional lido pelo próprio shader: este caminho é a regra.
- Paralaxe (desde 30/11/2026, só na cena de subida; numa sala de combate o fundo fica com `visible = false`): camadas em `CanvasLayer` próprias, que não sofrem o zoom da câmera; cada uma anda uma fração do centro da câmera e recebe também a "altura na torre" da cena de subida. Longe (fator 0,1): `env_fundo_torre_longe_1920x1080.png` ampliada 1,2× pela engine, sem reexportar. Meio (fator 0,3): engrenagens girando (`env_engrenagem_grande_512.png`) e andares de baixo; a área coberta precisa ter 2750 × 1480 px. Frente (fator 1,3, por cima do jogo, só nas bordas): correntes e vigas em silhueta, como sprites soltos. No máximo 4 camadas de tela cheia em combate.
- Limites por sala (revisto em 30/11/2026 para a sala fechada): até 72 **peças** de cenário (era 60), 48 decalques (era 40), 48 partes de mecanismo, 48 luzes aditivas, 6 janelas e 8 buracos de recorte nas paredes da frente. Peça é o que a receita da sala põe num lugar: enfeite, pilastra, lanterna, quina, objeto em pé. Um mecanismo de parede conta como 1 peça, mesmo feito de várias partes; cada parte custa 1 ou 2 chamadas de desenho. As duas salas prontas usam 60 e 59 peças, com 40 e 42 partes. `RoomScenery.budget()` devolve os números da sala. O que protege o quadro não é a contagem de peças, é o teto de chamadas de desenho (item "Orçamento de desempenho").
- Reaproveitado: `env_sala_torre01_piso_1920x1080.png` vira a Antecâmara (sprite com o canto do topo do piso no pixel (779, 238) da imagem, ou seja, desenhado em (−779, −238) do mundo); o fundo distante e a engrenagem entram em todas as salas e na subida.

**Sala fechada, por dentro de um prédio (30/11/2026, pedido do usuário; ADR-0002, revisão 1, itens 4 e 6 a 11):** fora do piso não existe vão. Prova: `docs/architecture/img/adr-0002-interior-*` (sala fechada com e sem recorte, drivers `opengl3` e `opengl3_angle`, 12 chamadas de desenho).
- **Massa do prédio:** um polígono atrás de tudo, na cor da tinta (`#0B0C16`). Pode ter a textura de massa do kit muito apagada, com no máximo 8% de brilho sobre a tinta; nunca um painel de tijolo à vista (revisto em 30/11/2026). Cobre a caixa da sala com folga de 1400 px para os lados, a altura das paredes mais 800 px em cima e 1000 px embaixo. Nenhuma posição da câmera, com tremor, mostra vazio ou céu fora de uma janela. Saem as bordas abertas, a borda da plataforma, o filete e a luz de recorte das bordas.
- **Paredes do fundo** (ao longo de gy = 0 e gx = 0): altas. Na pior posição da câmera a borda de cima da tela cai em parede com no máximo 60% de escurecimento. Zoom 1,0: textura até 1280 px ou mais, escurecimento de 560 a 1150 px (ou mais alto). Zoom 0,85 (Mostrador): textura até 1536 px, escurecimento de 700 a 1450 px. Acima, a tinta emenda na massa; o degradê para transparente (`fade_px`) sai.
- **Paredes da frente** (ao longo de gy = fundo e gx = largura): cortadas e com cara de parede grossa (revisto em 30/11/2026, decisão do chefe). De cima para baixo, na tela:
  1. o **tampo**, que é o corte visto de cima, na altura de corte, com a peça de tampo do [2] Diretor de Arte (hoje `tampo_blocos_tile`, arte projetada no chão a 64 px por U). A espessura vem em U (dado `front_wall.cap_u`, padrão 1,5 U = 68 px na vertical e 60,7 px na perpendicular à borda; uma faixa de T U mede T × 45,25 px na vertical). Altura na tela aceita: de 48 px até 1,5 U (68 px na vertical), aprovado pelo chefe em 30/11/2026 comparando com a imagem-alvo: é o que faz o parapeito se ler como parede grossa. Uma linha fina não serve. Revisto em 30/11/2026, com a arte nova pedida pelo chefe: o `cap_px` saiu;
  2. a **face** de fora (hoje `parede_frente_arcos_tile`, 768×448), com o topo na linha do corte e o tampo desenhado por cima. O escurecimento até a tinta vem da própria arte; o dado `face_fade_px` só vale para face sem esse degradê. A câmera mostra no máximo `face_view_px` = 100 px de face abaixo do tampo;
  3. depois, só tinta.

  Altura de corte padrão 160 px, aceita de 128 a 192 px por kit, nos dados (cada 45,25 px de altura esconde 1 U de chão: 160 px escondem 3,5 U). Paredes do fundo, tampo e face se prolongam 800 px além das quinas (só desenho, sem colisão), para a tela mostrar parede, e não massa, quando a regra "herói primeiro" passa do limite. Sem enfeite, janela, porta nem mecanismo na parede da frente. Os cantos da esquerda e da direita fecham com uma quina em pé (conta como peça). Colisão igual: o limite é a borda do chão.
- **Recorte:** tampos e massa da frente usam um só material com `src/shaders/front_wall_fade.gdshader`: `uniform vec4 holes[8]` (centro no mundo e raios da elipse, em px) e `hole_count`, enviados uma vez por quadro. Até 8 buracos, por prioridade: herói (sempre que a figura cruza a faixa da parede), avisos de área que podem acertá-lo, inimigos e projéteis inimigos mais perto do herói; só quem cruza a faixa entra. Raio = metade do retângulo da figura ou do aviso + 24 px; opacidade mínima 0,22; borda suave em 35% do raio; abre e fecha em 0,12 s. Pilares e objetos de frente continuam com `modulate`. Plano B, se o vetor de `uniform` falhar na exportação web: pedaços de 4 U com `modulate`.
- **Ordem:** os efeitos de combate ficam acima das paredes da frente; avisos de chão ficam abaixo e ganham buraco.
- **Janelas:** o vão mostra a vista de fora num `Polygon2D` do tamanho da abertura, com `uv` em px do mundo numa textura que se repete, atualizado a cada quadro para andar de 5% a 10% do deslocamento da câmera (hoje 8%). Um `Sprite2D` com `region_rect` também vale. A moldura vai por cima e esconde os cantos. Sem shader e sem `clip_children`.
- **Vigas, correntes e tudo o que fica acima do piso (decidido em 30/11/2026):** ficam presas ao **mundo**, sem paralaxe. A projeção é ortográfica: um objeto mais alto anda na tela igual ao chão, e uma camada presa à tela com paralaxe faz a viga escorregar sobre o piso. Só podem ocupar a faixa das paredes do fundo, acima da linha do chão delas; nunca ficam sobre o piso nem sobre a área de luta. **Exceção, os lustres** (revisto em 30/11/2026, pedido do chefe com a receita do [2] Diretor de Arte): presos ao mundo e com paralaxe 0, no máximo 2 por sala, fora do meio do piso: o ponto do chão do lustre fica a até 3 U de uma parede do fundo e a 6 U ou mais do elevador. Quando cobre o herói, um inimigo ou um aviso de área, o lustre fica translúcido (`cover_alpha` 0,15, em 0,12 s). Camada presa à tela, em combate, só o HUD e o `screen_grade`. Se a viga não couber nessa faixa, sai. Até 6 janelas por sala, 1 sprite de vista cada. O facho no chão continua forma da engine em mistura aditiva.
- **Luz feita pelo código:** continua sem luz 2D da engine e com um só passe que lê a tela. Permitido: sprites e polígonos aditivos (até 48 por sala); o **mapa de luz da sala**, uma imagem de 4 px por U (176×120 no Salão) calculada uma vez ao montar a sala, em GDScript, com lanternas, janelas, braseiros e a sombra de contato das paredes, pilares e do pé das paredes da frente, lida uma vez por pixel por `src/shaders/floor_lit.gdshader` e multiplicada na cor do piso (a tremulação entra por `uniform`); o mesmo mapa, lido na CPU no pé de cada personagem, dá a cor e a força da sombra dele. Calcular o mapa entra nos 8 ms de montar a sala, ou é dividido em quadros.

**Shaders (regra de 29/11/2026; `docs/architecture/adr-0001-renderer-e-porta-web.md`, item 5):** shader de canvas é permitido e não conta como "código de jogo" da regra do GDScript.
- Só `shader_type canvas_item`, em arquivo `.gdshader` na pasta `src/shaders/`. Outro tipo de shader, compute shader ou `RenderingDevice` pede nova ADR.
- Hoje são três: `wall_relief.gdshader` (volume, sombra e luz das peças de parede), `screen_grade.gdshader` (cor e vinheta da tela inteira) e `actor_sprite.gdshader` (piscar do dano, brilho e luz de borda dos personagens). Aprovados em 30/11/2026 para a sala fechada: `front_wall_fade.gdshader` (recorte das paredes da frente; modelo provado em `docs/architecture/img/adr-0002-interior-front_wall_fade.gdshader`) e `floor_lit.gdshader` (mapa de luz no piso, 1 leitura a mais por pixel).
- No máximo um passe por quadro que lê a tela (`hint_screen_texture`). Ele fica abaixo do HUD e tem de poder ser desligado por dado (`screen.enabled` em `assets/data/scenery_kits.json`).
- Só o que existe em OpenGL ES 3.0, que é o que o navegador oferece: laço com limite constante; `textureLod` pode. Shader novo ou alterado é conferido nos dois drivers, sem erro no console e olhando a foto: o comando (b) do item "Rodar sem aparecer na tela" e o mesmo comando com `--rendering-driver opengl3_angle` (OpenGL ES 3.0 pelo ANGLE, o tradutor que o Chrome usa no Windows). Exemplo: `python tools/run_hidden.py -- --windowed --resolution 1280x720 --rendering-driver opengl3_angle -- --autoplay=gears`.
- Shader pesado só cobre a área da peça (retângulo justo, como em `WallRelief`), nunca a tela inteira. O `wall_relief` faz de 12 a 15 leituras de textura por pixel da peça, 8 delas num laço (as laterais): passa na RTX 3060, mas o custo em placa integrada e no navegador ainda não foi medido. Se passar de 2 ms de GPU no pior canto, o primeiro corte é o número de passos das laterais.
- Limites aceitos: o herói é sempre desenhado por cima das peças salientes da parede (elas ficam nas paredes do fundo, atrás da área de jogo), e a sombra dos personagens é uma mancha curta, não a silhueta.

**Cena de subida (plano técnico; duração e regras do [2] Game Designer: 5 s, o herói joga no elevador de 8 × 8 U, pular segurando esquiva):**
- Ninguém sobe de verdade. O elevador, o herói e os efeitos ficam parados no mundo e a câmera segue o herói como sempre. O cenário da sala antiga desce (1,2 s, acelerando), o poço passa em camadas que se repetem na vertical, e o cenário da sala nova desce de cima até encaixar (1,2 s, freando). O fundo recebe um deslocamento "altura na torre" multiplicado pelo fator de cada camada: longe 0,1; meio 0,3; parede do poço 1,0; vigas da frente 1,6. Velocidade de cruzeiro: cerca de 900 px por segundo na parede do poço.
- Troca de origem: o elevador é um piso de 8 × 8 U com origem própria. Ao partir e ao chegar, herói, câmera e tudo que anda junto são deslocados pelo mesmo vetor no mesmo quadro (sala antiga → elevador → sala nova), então nada pula na tela. A sala nova é posta de modo que a entrada dela coincida com o elevador. Desde 30/11/2026 a massa e as paredes descem junto com cada sala; as paredes da frente da sala que chega ficam invisíveis até o piso encaixar e aparecem em 0,25 s, senão passariam por cima do elevador e do herói na descida.
- Carregamento: o pedido da sala seguinte começa quando a sala é limpa (durante a escolha da carta), em segundo plano (`ResourceLoader.load_threaded_request`). A subida esconde até 2,6 s de carregamento sem mudar de duração (5 s menos a partida e a chegada); se faltar, o trecho do poço se repete até a sala ficar pronta, sem corte. Pular só é aceito com a sala pronta. Montar a sala nova na árvore tem de custar menos de 8 ms, ou ser dividido em mais de um quadro. Previsto: menos de 0,5 s por sala, porque o kit do andar já está na memória; a troca de kit entre andares é o caso mais pesado.
- Arte que falta para a subida: piso do elevador visto de cima (512×512) e a borda dele; grade ou trilhos em pé (2 sprites); parede do poço que emenda nos 4 lados (1024×1024, escura); corrente ou trilho que emenda na vertical (256×1024); vigas da frente em silhueta (2 variações de 1920×256); pêndulo (até 512×1536, a engine balança); laje do andar em corte (1920×384, opcional, passa na chegada); placa do número do andar e ponteiro da torre no HUD. A engrenagem e o fundo distante são os que já existem.
- Entre salas do mesmo andar não há subida: porta e corte de até 1 s; o kit é o mesmo e não há carregamento visível.

**Entrada** (o código lê sempre as ações, nunca a tecla direto):

| Ação | Teclado e mouse | Controle (padrão Xbox) |
|---|---|---|
| `move_left` / `move_right` / `move_up` / `move_down` | A / D / W / S | analógico esquerdo ou direcional |
| `aim_left` / `aim_right` / `aim_up` / `aim_down` | posição do mouse (sem ação) | analógico direito |
| `attack` | clique esquerdo | X |
| `special` | clique direito | Y |
| `dodge` | espaço | A |
| `interact` | E | RB |
| `pause` | Esc | Start |

Menus e a escolha de cartas usam as ações `ui_*` que já vêm na Godot (setas, Enter, direcional e A do controle). Os botões do controle são um padrão técnico: o [2] Game Designer pode pedir outra distribuição.

**Camadas de física 2D:** 1 `world`, 2 `player`, 3 `enemy`, 4 `player_hitbox`, 5 `enemy_hitbox`, 6 `interactable`.

**Rodar sem aparecer na tela (regra do usuário, 29/11/2026):** nenhum bot abre janela do jogo na tela do usuário. Não use `--windowed` direto nem abra o editor. Os dois comandos padrão, na raiz do projeto (a Godot não está no PATH):
- **(a) Teste sem imagem** (lógica, simulação, importação, testes automáticos): `"C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 300` (acrescente seus argumentos; `--quit-after` é em quadros, 60 = 1 s). Não cria janela, mas também não desenha nada: não serve para screenshot.
- **(b) Teste com imagem** (render ou screenshot): `python tools/run_hidden.py --shot production/qa/evidence/<historia>/01-o-que-mostra.png --frames 120`. Abre a cena inicial, roda 120 quadros (2 s de jogo) e salva o último como PNG de 1280×720. Outra cena: acrescente `--scene res://scenes/rooms/combat_room.tscn`. Qualquer outra linha da Godot com render de verdade: `python tools/run_hidden.py -- --windowed --resolution 1280x720 --quit-after 300` (é o `commands.run` do `project.yaml`).
- Como o (b) funciona: `tools/run_hidden.py` abre a Godot numa área de trabalho separada do Windows, que nunca é mostrada. A janela existe e desenha com a placa de vídeo, mas não aparece na tela nem na barra de tarefas, e não pega o foco. O som sai mudo. A última linha da saída tem de ser `janelas_na_tela=0 pegou_foco=nao`; se não for, o script sai com 125: pare e avise o [2] Diretor Técnico.
- Limites do (b): só Windows; a imagem sai sempre em 1280×720; o jogo não recebe mouse nem teclado de verdade (entrada de teste é simulada pelo código); grava um PNG por quadro, cerca de 15 quadros por segundo de relógio. Tempo limite padrão de 180 s (`--timeout`); se estourar, o processo é morto e a saída é 124.
- Conferir que o projeto abre: `"C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import` e depois o comando (a). Os dois saem com 0 mesmo com erro de script: leia a saída e procure `ERROR` e `SCRIPT ERROR`. Depois de criar ou mover arquivos fora do editor, rode o `--import` antes de testar.
- **Alerta do Windows (regra de 30/11/2026, depois de um alerta aparecer na tela do usuário):** no Windows, um erro fatal de inicialização abre uma caixa de alerta mesmo com `--headless`, e ela fica esperando clique. Por isso:
  - Nunca use `-s` com um script que não herda de `SceneTree` ou `MainLoop` (um `EditorPlugin`, um `Node`, um script de addon). Para ver se um addon ou script carrega, use `--import`, `--headless --editor --quit`, ou um script de teste seu que herde de `SceneTree` e faça `load()` do arquivo.
  - Todo comando da Godot roda por `tools/run_hidden.py` (que tem tempo limite e mata o processo) ou com tempo limite próprio (`--quit`, `--quit-after N` e um limite no comando que o chama), e termina sozinho. Nenhum processo pode ficar parado esperando clique.
  - Vale para testes, importação, conferência de addons e qualquer script de ferramenta.
- Janela visível é só para o usuário jogar, quando ele quiser: `"C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 1280x720`.

**Orçamento de desempenho (atualizado em 29/11/2026 para a sala maior; provisório até medir o Salão com arte de verdade):**
- 60 quadros por segundo (16,67 ms por quadro). Na máquina de desenvolvimento (RTX 3060) a sala cheia deve ficar abaixo de 6 ms, para sobrar folga em PC com placa integrada. Ainda não há medida limpa do tempo de quadro do Salão com arte: nas tentativas de 29/11/2026 a placa de vídeo estava ocupada por outro programa.
- Chamadas de desenho: até 400 por quadro, no jogo inteiro. Dentro disso, a sala parada (cenário, fundo, HUD e herói, sem luta, no pior ponto da câmera) fica em até 240; os 160 restantes são de inimigos, projéteis, efeitos e cartas. Medido em 29/11/2026 no Salão com arte: 154 a 158 na entrada, 223 no canto do fundo (onde ficam os mecanismos) e 250 no pico da luta (este medido pelo [2] Programador Líder, com inimigos ainda sem arte). O que está fora da tela não é desenhado, por isso o número muda com a posição da câmera.
- Com a sala fechada (30/11/2026) os tetos de chamadas de desenho não mudam: entram de 3 a 5 itens (massa, tampos, massa da frente) e 1 por janela, e sai do combate o fundo inteiro (pintura, engrenagens, pêndulo, andares de baixo, névoa, correntes) e as bordas. A conta esperada é de queda; vale a medida no teste.
- Texturas: até 256 MB carregados por sala, assim divididos: kit do andar até 64 MB (era 48, revisto em 30/11/2026 para a sala fechada com mais textura); fundo e poço até 40 MB (usados na subida); herói até 42 MB; inimigos da sala até 80 MB (máximo de 8 vivos, até 4 tipos); efeitos e HUD até 30 MB. Na subida ficam dois kits ao mesmo tempo: cabe. Cada pixel sem compressão custa 4 bytes; mipmaps somam um terço. Medido em 29/11/2026 no Salão com arte: 54 MB de texturas; em 30/11/2026, no Salão fechado: 90,4 MB no jogo inteiro; depois do BPTC (30/11/2026, robô do [2] Programador Líder): kit 19,0 MB, fundo e poço 4,1 MB, personagens 13,8 MB no passeio e 35,3 MB na luta; total pelo monitor da engine 51,2 MB no passeio e 76,0 MB na luta (80,9 MB antes do BPTC). Como medir por grupo: a Godot 4.7.2 não tem `RenderingServer.texture_debug_usage`; soma-se largura × altura × bytes por pixel (BPTC 1, sem perda 4), × 4/3 com mipmaps, das texturas que estão no cache de recursos, e o total se confere pelo monitor da engine.
- O teto do kit conta o que a sala **carrega**, não os arquivos da pasta: arquivo que nenhuma sala usa não pesa, mas sai da pasta ou fica marcado como reserva. Os arquivos `torre01` somam cerca de 202 MB descomprimidos, incluindo pisos e passadeira sem uso: é preciso medir a parte do kit que está carregada (soma das texturas do kit na memória de vídeo, por `RenderingServer`).
- **Compressão de textura (decidida e provada em 30/11/2026):** importar como `compress/mode=2` ("VRAM Compressed") com `compress/high_quality=true`, o que dá BPTC (BC7) no PC, e `mipmaps/generate=true`. Na prova, os dois drivers (`opengl3` e `opengl3_angle`) carregaram o arquivo `.bptc.ctex` direto, sem descomprimir na CPU e sem erro, e a foto não mostrou diferença visível. A memória de vídeo das duas texturas de teste caiu cerca da metade (12,2 para 8,8 MB no total da cena). Vale para:
  - todo o cenário do kit de 256 px para cima: piso, paredes, pilastras, tampo, massa, vista, decalques, enfeites, mecanismos, lustres, pilar, portão (o BC7 guarda bem a transparência);
  - o fundo e o poço da subida.

  Fica **sem perda** (`compress/mode=0`): tiras de personagem (o shader de borda lê o alfa do vizinho), efeitos, HUD, cartas e fontes. Mapas de normais, quando existirem, usam `compress/normal_map=1` (RGTC). Na versão web vai ser preciso importar também em ETC2 (`import_etc2_astc`); fica para quando ela for pedida.
- **Corte (30/11/2026, corrigido pelo chefe no mesmo dia):** sai do jogo só o que é provisório ou repetido, e nada é apagado. Os arquivos vão para `assets/art/concept/antigo/` (com `.gdignore`, então a Godot não importa nem exporta): `env_torre01_piso_tile_2464x1456_ph`, as bordas da plataforma (`borda_tile_*`, que saíram com a sala fechada) e os `_ph` que já têm a peça final. **Ficam e entram no Salão, com BPTC:** os pisos `laje`, `chapa` e `madeira` e a `decal_passadeira` (o tapete vinho da imagem-alvo; foram feitos com crédito pago do usuário). `parede_janela_alta` sem moldura e `parede_pilastra_tile_84x978` só saem se o [2] Diretor de Arte confirmar que estão repetidos. A pintura `env_sala_torre01_piso_1920x1080` fica, porque é a Antecâmara, mas só carrega nela. Fundo, poço, pêndulo e engrenagem grande podem carregar junto com a sala enquanto somarem até 8 MB comprimidos (medido em 30/11/2026: 4,1 MB em BPTC); passando disso, só carregam para a subida. O degradê para transparente no alto das paredes do fundo fica, só acima de `top_px` (1300 px), onde a câmera de combate não chega: serve à subida, para o topo da parede não cortar o poço com borda dura. Conta esperada: o cenário referenciado tem cerca de 92 MB sem compressão, com mipmaps; com BPTC deve ficar entre 25 e 45 MB, abaixo do teto de 64 MB. O [2] Programador Líder mede o carregado depois de aplicar.
- Memória do processo: até 1024 MB (medido em 29/11/2026 no Salão com arte: 45 MB, mais 82 a 102 MB de vídeo, conforme o driver).
- Tamanho de sala não pesa: o piso é um polígono. O que pesa é a quantidade de coisas na tela: até 8 inimigos vivos, 40 projéteis, 72 peças de cenário e 48 decalques por sala.
- Os números estão em `project.yaml`, bloco `performance`.

**Ainda não feito:** gerar o `.exe` do jogo (falta criar o preset de exportação; os modelos de exportação 4.7.2 já estão instalados), passar as conferências de `tests/smoke` para o GUT (instalado em 30/11/2026; falta também o teste rodar automático, sem CI ainda) e testar a exportação web num navegador de verdade (os shaders já passaram no OpenGL ES 3.0 pelo ANGLE, que é só uma aproximação), e medir o tempo de quadro do Salão com a placa de vídeo livre e numa placa integrada.

- **Imagens dos níveis geradas (30/11/2026):** 12 imagens no Higgsfield, 24 de 48 créditos, saldo 913,97 (conferido pelo chefe). 26 peças em `production/qa/arte-qc/niveis/n1|n2|n3/novas/`, 26 de 26 passam no `arte_qc.py`. O chefe liberou a entrada no jogo só das peças do nível 1 e pediu ao Programador Líder a primeira sala da Casa dos Pesos (primeiro passo do ADR-0005: chaves `level` e `base`). Peças do nível 2 e do 3 esperam.

- **Casa dos Pesos, sala 1, no jogo (30/11/2026, [2] Programador Líder):** sala `casa_pesos_1`, abre com `sala casa_pesos_1`, `--room=casa_pesos_1` ou `tower.start_room`; salão continua padrão. Kit `n1` com `art_dir`, peças em `assets/art/environment/n1/`. `arte_qc --tela --nivel 1 --andar 1`: 3 de 3 (repetido pelo chefe). Smoke 151 de 151. Só o robô jogou. Falta: queda dos contrapesos, elevador de saída, riscos que crescem, teto de montagem (10,5 ms contra 8 ms). Maneki-vfx testado no mesmo dia: funciona, não entra agora (FERRAMENTAS.md, seção 13).

- **Letras da tela e ajustes do N1 (30/11/2026, [2] Programador Líder, especificação do [2] Diretor de Arte em `design/hud-letras.md`):** Cinzel e Alegreya Sans (SIL OFL 1.1) em `assets/fonts/`, registro em FERRAMENTAS.md seção 14. Sala `casa_pesos_1`: lanterna fria, poças a 22%, latão das colunas e da moldura meio a meio com #6B4A1E, faixa #0E1430 a 70% atrás da linha de comandos em todas as salas. `arte_qc`: N1 3 de 3; salão (centro) passa; repetido pelo chefe. Smoke 151 de 151. Em aberto com o Diretor de Arte: algarismo 1 do Cinzel parece I; latão só -4% a -8% de croma; salão `01-inicio` reprova por luz 13,9 (mínimo 14) e latão 5,2% (este já reprovava antes). Pendência anotada: montagem da sala 10,5 a 12,4 ms contra teto de 8 ms.

- **Régua do `arte_qc --tela` (30/11/2026, [2] Diretor de Arte, conferido e aceito pelo chefe):** mede só o cenário (ignora `HUD_RETANGULOS`; `--com-hud` volta ao antigo); latão do salão passa a piso de 4% por foto e média de 6% no passeio (antes 6% por foto). Passeio de 8 fotos: 0 reprovadas, média perto de 7%. Decisões de letras e latão do N1 repassadas ao [2] Programador Líder (números em Alegreya Sans Bold com `lnum` e `tnum`, `--dessatura 0.75`, painel em x 640 a 1280).

- **Fotos de evidência sobrescritas (30/11/2026):** uma rodada oculta sem `--shots` gravou por cima de `production/qa/evidence/arena-maior/01-inicio.png` e `13-pausa.png` (de 29/11). Sem cópia (a pasta não entra no git). O chefe moveu as fotos novas para `arena-maior/_fotos-de-outra-rodada_2026-11-30/` e deixou `LEIAME.txt`. **Regra para todo o time: toda rodada com imagem grava numa pasta nova, nunca numa pasta que já tem fotos.** A ferramenta vai recusar sobrescrever (pedido ao [2] Programador Líder).
- **Áudio ligado (30/11/2026, [2] Programador Líder):** `audio_director.gd` pelo manifesto; `tests/smoke/audio_check.gd` 66 de 66; ninguém ouviu. Pontos de mistura com o [2] Diretor de Áudio.
- **Jogo no navegador (30/11/2026, pedido do usuário):** teste sem janela pedido ao [2] Release Manager; relatório em `production/release/web-teste-navegador.md`.

- **Web provado em navegador (01/12/2026, [2] Release Manager):** Edge `--headless`, WebGL 2 em placa real, 153 a 163 qps, primeira tela 4,7 s local; total ~68 MB brotli / ~75 MB gzip. 128 avisos de WebGL (`bufferSubData`, `bindBuffer`) em aberto com o [2] Diretor Técnico. Relatório em `production/release/web-teste-navegador.md`. Nada publicado; sem `export_presets.cfg` no projeto.

- **Alvo: Vibe Jam Dezembro 2026, vibejam.dev (decisão do usuário, 01/12/2026):** rascunho criado por ele com o nome TIMERUSH, ID público `vj_c65dedad3d61`. Inscrições até 21/12; meta do time: enviar até 15/12. Regras em `production/release/vibejam-dev-regras.md`. **O time não paga, não cria conta, não hospeda e não envia: isso é do usuário.** A Web vira alvo oficial: `export_presets.cfg` pode entrar no projeto, sem segredo dentro. Riscos ditos ao usuário: projeto nasceu em 29/11 (a regra pede desenvolvimento a partir de 01/12) e o jogo ainda não segura 10 minutos.

- **Respostas do usuário (01/12/2026):** hospedagem no itch.io; sobre o início em 29/11, "já está combinado" (o time segue sem tocar no assunto). O usuário sobe o zip, paga e envia.

- **Versão do jam aceita (01/12/2026):** `design/versao-jam.md` ([2] Game Designer): só o nível 1 até o Vigia, 5 cartas, Hora Parada pequena, contador do dia. Trilhas: A [2] Programador Líder, B [2] Diretor Técnico (Vigia), C [2] Artista Técnico; divisão de arquivos em `production/versao-jam-trilhas.md`. Fatias: 04/12, 07/12, 10/12, 12/12, envio 15/12.
- **Capa do jam (01/12/2026):** capas montadas reprovadas pelo usuário; 2 geradas no Higgsfield (4 créditos, saldo 909,97), em `production/release/vibejam-dev/capa/` (C e D).
- **Pacote Web (01/12/2026, [2] Release Manager):** `build/itch-vibejam/torre-das-horas-navegador.zip`, 53,1 MB, SDK no head, `export_presets.cfg` no projeto. Termos: ElevenLabs grátis é só uso não comercial; decisão do chefe: a versão do jam sai sem os sons da ElevenLabs.
- **Hora Parada tem dono (decisão do chefe, 01/12/2026):** [2] Diretor Técnico faz a lógica da Hora Parada até 06/12 e o Vigia até 11/12; avisos do navegador com teto de meio dia; ADR da Web depois de 15/12. Dados em `design/versao-jam-dados.md` ([2] Game Designer); textos em `design/narrativa.md`, seção "Versão do jam: TIMERUSH" ([2] Diretor de Narrativa); formato de texto `locales/*.csv` (`keys,pt,en`) em `production/localizacao.md` ([2] Líder de Localização). Pacote do jam sem GUT, LimboConsole, Debug Menu e TorreConsole (pedido a [2] Release Manager e [2] Programador Líder).
- **Capa, segunda rodada (01/12/2026):** usuário reprovou a mão do herói na capa C e pediu o Relojoeiro atrás dele, flutuando à frente do relógio. Geradas E e F (4 créditos; capa soma 8; saldo 905,97) em `production/release/vibejam-dev/capa/`. **O Relojoeiro de corpo vale só para a capa; no jogo do jam ele segue só voz.** Localização: `locales/ui.csv`, `narrativa.csv`, `combate.csv` (61 linhas, pt/en); Corda em inglês = Mainspring.
- **Áudio do jam (01/12/2026, [2] Diretor de Áudio):** 30 sons CC0 novos e 27 eventos no manifesto; ElevenLabs fora (arquivos em `assets/audio/antigo/amb_elevenlabs/`); prévia em `production/qa/evidence/audio-jam/`. Risco: Web toca por amostra e não roda efeitos de barramento; [2] Release Manager mede Sample x Stream até 03/12. Pacote sem GUT e sem `tests/`: 51,6 MB.
- **Avisos WebGL (01/12/2026, [2] Diretor Técnico):** causa = godot#124726 (4.7, corrigido na 4.8), em 3 Polygon2D (vista da janela, faixas das máquinas de parede, correntes da frente); só ruído no console. Correção UvQuad (7 linhas em `room_scenery.gd`, `tower_backdrop.gd`, `wall_machine.gd`) aprovada pelo chefe para aplicar. Relatório: `production/release/web-avisos-webgl.md`.
- **Capa, terceira rodada (01/12/2026):** teste no Seedream 5.5 a pedido do usuário, espada maior: G e H (3 créditos; capa soma 11; saldo 902,97) em `production/release/vibejam-dev/capa/`. Console e menu de depuração desligados no pacote ([2] Programador Líder, `src/core/dev_tools_gate.gd`); prova no pacote real pedida ao [2] Release Manager.
- **Capa, quarta rodada (01/12/2026):** decisão do usuário: capa só com o título (sem frase), Relojoeiro apresentável e SEM chave de corda, espada maior. Edição por instrução no Seedream 5.5 sobre a imagem do usuário: I e J (3 créditos; capa soma 14; saldo 899,97). Régua do nível 6 corrigida pelo [2] Diretor de Arte (`production/qa/arte-qc/regua-nivel-6-2026-12-02.md`). Trilha C pronta ([2] Artista Técnico): friso do elite e visual da Hora Parada, `production/qa/vfx/jam-trilha-c.md`. GUT inteiro conferido pelo chefe: 22/22.
- **Capa, quinta rodada (01/12/2026):** usuário pediu letra e pose novas; K (letra veloz, herói saltando) e L (letra marfim, herói desafiando o Relojoeiro), 3 créditos; capa soma 17. Arquivos em `production/release/vibejam-dev/capa/`.
- **Herói em 3D no Tripo (decisão do usuário, 01/12/2026):** visual da capa; prova de até 55 créditos do Tripo (modelo 25, esqueleto 20, 1 movimento 10) + até 4 do Higgsfield; entra no jam só se pronto até 08/12. Registro em `production/CREDITOS.md`, seção "Herói em 3D no Tripo: prova". Arquivos em `assets/art/concept/tripo-heroi/`.
- **Prova do herói no Tripo feita (01/12/2026, chefe):** modelo, esqueleto (78 ossos) e corrida, 55 de 55 créditos. Arquivos em `assets/art/concept/tripo-heroi/` (pasta com `.gdignore`). [2] Artista Técnico: render no Blender nas direções `se` e `ne`, acabamento de nanquim, comparação com o herói atual, até 03/12, em `production/qa/tripo-heroi/rodada1/`. Entra no jam só se aprovado até 08/12.
- **Fatia 1 do jam pronta (01/12/2026, [2] Programador Líder), a fatia 1 do jam:** tela de título com "Clique para começar", 4 salas em 4 andares (uma por andar, elevador entre todas), tela de derrota "Dia {n}." com fala do Relojoeiro e recomeço em 3,0 s, tela final "Continua.", contador de dias salvo em `user://timerush.cfg`, alívio escondido, enxame de Tiques (arte provisória) e elite com friso na sala 4. Testes sem janela: fumaça 187/187, áudio 66/66, controle 26/26, GUT 35/35, Python 7/7. Partida do robô: 127,6 s sem morrer. NÃO conferido: salvar no navegador, pacote Web, som no navegador, mouse/teclado/controle reais, tela em inglês. Provas em `production/qa/evidence/jam-fatia1-01-12/`. Pacote Web novo pedido ao [2] Release Manager.
- **Som no navegador (01/12/2026, [2] Diretor de Áudio), desenho do som no navegador:** efeitos curtos em amostra (55 eventos, com `sample_volume_db` e folga de −3 dB), música/ambiente/laço do projétil em stream (10 eventos); abaixar a música na Badalada e abafar na Hora Parada por código. Manifesto `assets/data/audio_events.json` (bloco `web_audio`), lista de 12 itens para `audio_director.gd` em `design/direcao-de-audio.md` seção 10. Falta: [2] Programador Líder aplicar (núcleo até 05/12, resto depois das cartas) e [2] Release Manager medir no navegador. Nada disso foi testado no navegador ainda.
- **Herói 3D, prova 1 do herói 3D no Blender (01/12/2026, [2] Artista Técnico):** GLB, esqueleto e corrida abrem e funcionam no Blender 5.2.5 sem janela. Veredito do chefe: NÃO está no nível do herói atual (7 cabeças contra 4, rosto some em 144 px, sem espada, pose de descanso, acabamento de tinta suja o rosto). Rodada de 03/12, sem gasto: escala de ossos para 4 a 4,5 cabeças, pose de guarda, espada no osso da mão, contorno pela malha, render 4× e redução. Se em 03/12 a resposta for não, o 3D para e o herói atual fica no jam. Arquivos: `production/qa/tripo-heroi/prova1/`, ferramenta `tools/blender/boneco_3d_para_tiras.py`.
- **Som no navegador, núcleo do som no navegador aplicado (01/12/2026, [2] Programador Líder):** tipo de voz por evento (amostra/stream) com `sample_volume_db`, música e laços em stream, pré-registro dos 62 arquivos na tela de título, música/ambiente abaixam por código (compressor saiu), chave `?audio=stream|sample`, teto de 16 vozes. Headless: áudio 86/86, fumaça 187/187, controle 26/26, GUT 35/35, Python 7/7. NÃO conferido no navegador: atraso e nível reais, som posicional em amostra, custo do pré-registro, a chave na página. Falta: medida do [2] Release Manager, revalidação do [2] Diretor de Áudio, abafado junto com a Hora Parada (06/12). Cópia antiga em `src/audio/antigo/`; `production/FERRAMENTAS.md` seção 21.
- **Pacote Web da fatia 1 (01/12/2026, [2] Release Manager), dia salvo no navegador provado:** `timerush-navegador.zip` 55,1 MB, zero erro de página, zero aviso WebGL, zero erro de console; morte 1 gravou `timerush_mortes=1`, sobreviveu ao recarregar, morte 2 gravou 2 e a tela mostrou "Dia 4.383." (headless, 127.0.0.1). Provas em `production/release/timerush-web-morte-2026-12-01-v3/`. A onda 1 fica de sentinela até notar o herói (por desenho; `src/ai/enemy.gd`). Medida de som anterior ANULADA (atrasos negativos); modo de teste `?audio_teste=1` pronto ([2] Programador Líder, `src/audio/audio_probe.gd`); medida limpa pendente. NÃO conferido: som de verdade, tela cheia, controle, Firefox, entrada com conta real do VibeJam.
- **bonecos em 3D (decisão de 01/12), decisão do usuário (01/12/2026):** herói entra em 3D, os outros bonecos também, com animação e efeitos fluidos. LIMITE NOVO do Tripo: até 130 créditos, só para o herói (modelo novo com proporção de jogo, esqueleto e 8 animações). Inimigos e Vigia: sem limite liberado ainda. Corte: no jam só entra boneco 3D pronto e aprovado; senão fica o 2D. Pedidos: [2] Ilustrador (desenhos de frente com 4 a 4,5 cabeças, em `assets/art/concept/tripo-origem/`, visto do [2] Diretor de Arte), [2] Artista Técnico (conta de memória das tiras, protótipo 3D ao vivo, efeitos fluidos, até 03/12), [2] Diretor Técnico (caminho A tiras ou B ao vivo, até 02/12). Poses 2D do Vigia em espera até 04/12.
- **Bonecos 3D, caminho A para os bonecos 3D (01/12/2026, [2] Diretor Técnico):** 3D renderizado em tiras no Blender, com mais quadros (24 qps em golpe, esquiva e morte; 12 a 16 em parado e andando); teto proposto de 12 MB de download e 256 MB de memória de vídeo para os bonecos. 3D ao vivo (B) fica só como registro, para depois do jam. Aceito pelo chefe. Decisão em `production/decisao-bonecos-3d.md`; substitui a parte de esqueleto 2D do ADR-0003. Falta a tabela do [2] Artista Técnico (03/12).
- **Herói 3D, rodada 1 do herói 3D no jogo (01/12/2026, [2] Artista Técnico):** corrida em tiras `se`/`ne` (8 quadros de 256, com mapa de relevo), acesa pela lanterna na Casa dos Pesos, QC passa (ne raspando). Acabamento que funcionou: toon por material no Blender (3 valores) + contorno de 2 px em Python. Espada v1 presa ao `R_Hand`. Veredito do AT e do chefe: o modelo de 7 cabeças NÃO entra (rosto com ~20 px, mais escuro, mão aberta). O caminho técnico está provado; falta o modelo novo de 4 a 4,5 cabeças com esqueleto até 04/12 para caber em 08/12, com risco alto. Arquivos: `production/qa/tripo-heroi/rodada1/`. NÃO conferido: o 3D jogando (golpes, esquiva), movimento em vídeo, olho do [2] Diretor de Arte, WebGL real.
- **Som no navegador, causa da amostra muda na Web (01/12/2026, [2] Programador Líder):** defeito nosso disparado por defeito do espelho de barramentos da Godot Web 4.7.2: criar barramentos com `AudioServer.add_bus()` embaralhava a ordem no espelho de amostras, fechava um ciclo e tirava o Master do destino. Conserto em `src/audio/audio_buses.gd` (teste barra a volta do `add_bus(`). Não era QOA, volume nem placa de som. Padrão do pacote = STREAM para tudo; amostra só com `?audio=sample`. Suíte: áudio 89/89, GUT 51/51. Falta: [2] Release Manager medir o pacote novo em amostra; [2] Diretor de Áudio corrigir `sample_volume_db` (UI −4 dB somado duas vezes). Relatório: `production/release/audio-amostra-muda-causa-2026-12-01/causa.md`.
- **3D, conta de peso do 3D e efeitos fluidos (01/12/2026, [2] Artista Técnico):** tiras 3D na mistura herói 12/24 qps, inimigos e Vigia 12/16, relevo pela metade = ~10,6 MB de download (teto 12); memória de vídeo 315 MB com quadros inteiros ou 96 MB com atlas recortado (adotado o atlas). Protótipo B (3D ao vivo) REPROVADO: 20 bonecos custam +4,2 ms no ANGLE (limite 2), 1º boneco trava 83 a 144 ms; encerrado para o jam. Efeitos fluidos por código APROVADOS pelo chefe (rastro, faísca, Badalada, morte, poeira; 1 chamada por efeito), até 08/12, com ganchos em `combat_fx.gd` e `hero.gd` a combinar com o [2] Programador Líder. Arquivos: `production/qa/tripo-heroi/rodada1/` (`fluido_memoria.md`, `prototipo_b.md`, `efeitos_fluidos.md`).
- **Som no navegador, decisão do chefe (01/12/2026), padrão do som na Web = amostra:** efeitos curtos em amostra, música/ambiente/laços em stream; Master em −3,0 dB no manifesto ([2] Diretor de Áudio). Medidas do [2] Release Manager (headless, tap de 2 canais): atraso amostra p50 ~11 ms contra stream ~51 ms; luta de 60 s amostra −3,04 dBFS, 0 estouros, 7 vozes; stream −4,0 dBFS. Os +3 dB vistos antes eram artefato do analisador de 6 canais. `?audio=stream` fica como saída de emergência. NÃO conferido no navegador: Badalada, som posicional em amostra, luta do Vigia, ouvido de pessoa. Provas em `production/release/audio-tap2-h6-2026-12-01/`.
- **Herói 3D, herói 3D no jogo (rodada 4) (01/12/2026, RESERVA, a pedido do usuário):** 28 tiras em `assets/art/characters/char_heroi_*.png` (parado, corrida, 3 ataques, esquiva, morte; `se`/`ne` + relevo; 2,58 MB), feitas sobre o MESMO modelo do Tripo, com proporção e acabamento consertados no Blender; 0 crédito. 2D antigo em `assets/art/characters/antigo/heroi_2d_backup_2026-12-01/`. Também mexeu em paralaxe das janelas, relevo de parede, luz e sombra dos objetos (`room_scenery.gd`, `wall_relief.gd`, `tower_backdrop.gd`, `combat_world.gd`, `scenery_prop.gd`). Chefe conferiu fotos e GUT 76/76. Limite de 130 créditos do Tripo: 0 gasto; desenho de frente do herói e da espada cancelados. Pendente: olho do [2] Diretor de Arte; mais quadros (fluido), cabelo de costas e casaco (RESERVA, `rodada5/`); pacote Web com o herói novo.
- **Tripo, 5 movimentos do herói no Tripo (01/12/2026, chefe):** idle, slash, chop, fall e dive (50 créditos; limite de 130, sobra 80), em `assets/art/concept/tripo-heroi/`. Para trocar as poses à mão por movimento contínuo na rodada 5 (RESERVA). O [2] Artista Técnico recomendou voltar ao herói 2D (veredito em `production/qa/tripo-heroi/veredito-0312/`); chefe manteve o 3D por ser pedido do usuário e levou a recomendação a ele. Consertos pedidos: casaco longo de volta, espada com a forma da capa, cabelo de costas, cor na sala.
- **Efeitos, efeitos fluidos no jogo (01/12/2026, [2] Artista Técnico):** corte, faísca, Badalada, morte e poeira (nova) em `src/vfx/combat_fx_suave.gd`, números em `vfx_jam.json` (`combat_fx_suave`; `enabled: false` volta ao antigo). Custo: Badalada de +49 para +1 chamada de desenho; luta cheia de +56 para +2. Piscar de dano deixou de ser branco puro (era a causa das 'nuvens brancas'): agora 85% para `#C9D6E8`. GUT 86/86 conferido pelo chefe. Cópias antigas em `antigo/efeitos-fluidos-2026-12-01/`. Ajuste de gosto pedido ao [2] Diretor de Arte e ao [2] Game Designer. NÃO conferido: navegador, 20 mortes juntas, Hora Parada ligada junto. Provas: `production/qa/vfx/efeitos-fluidos/`.
- **Herói 3D, rodada 5 do herói 3D (01/12/2026, RESERVA; aprovada pelo chefe para entrar no jogo):** 156 quadros (antes 76): idle 12, corrida 10, ataque1/2 8, ataque3/especial 14, esquiva 6, morte 20; durações e instante do acerto iguais. Casaco longo e fivela de volta, espada da capa K, cabelo branco de costas, luz sem lilás. Atlas recortado único + relevo em meia resolução: memória de vídeo 38,00 MB → 14,03 MB. 0 créditos. Dos 5 movimentos do Tripo: slash e chop vieram iguais (mesmo hash) e o dive foi recusado; ataque1/2 e esquiva foram feitos à mão. Divisão: RESERVA copia os arquivos do atlas; `[2] Programador Líder` vira `src/gameplay/actor_sprite.gd` + bloco `heroi` de `assets/data/actor_sprites.json` de uma vez; depois as tiras R4 vão para `assets/art/characters/antigo/heroi_3d_r4_2026-12-01/`. Rodada 5b até 03/12 (0 créditos): esquiva e ataque1/2 de costas duros, lâmina vira toco no acerto do ataque1 de frente, idle de pés juntos, ataque3 curvado demais na recuperação. Visto pedido ao `[2] Diretor de Arte`. Pacote do navegador só é refeito depois da 5b. Não conferido: exportação Web real e jogo ao vivo. Arquivos: `production/qa/tripo-heroi/rodada5/`.
- **Herói 3D, visto do Diretor de Arte na rodada 5 (01/12/2026):** SIM, fica no jogo até a 5b. Luz: `ambient_mix` 0.45 e `light_cap` 1.12 (casaco estava cinza 175,169,175; alvo perto de 195,188,180), o resto como proposto; passado ao `[2] Programador Líder`. Itens a mais para a 5b (já enviados à RESERVA): mecha ciano some na morte (frente q5–q19, costas q8–q19), ponta da espada desce abaixo das botas no idle, conferir halo azul grosso do contorno de luz. Não conferido pelo DA: GIFs e fotos 12 a 16.
- **Herói 3D, herói 3D fluido ligado no jogo (01/12/2026, [2] Programador Líder; conferido pelo chefe):** carregador de atlas recortado em `src/gameplay/actor_sprite.gd` (inimigos em tira iguais, shader intocado), bloco `heroi` de `assets/data/actor_sprites.json` com 156 quadros e a luz do DA (`ambient_mix` 0.45, `light_cap` 1.12, contorno 2 px), `tools/arte_qc.py` aceita relevo em meia resolução, testes novos `tests/unit/test_actor_sprite_atlas.gd` (13) e `tests/tools/test_arte_qc_atlas.py` (6). Chefe rodou GUT sem janela: 101/101 (3094 asserts). Fotos: `production/qa/evidence/heroi-atlas-r5-opengl3/`, `-opengl3_angle/`, `-halo/`. Tiras R4 ainda em `assets/art/characters/` até a RESERVA mover para `antigo/heroi_3d_r4_2026-12-01/`. Não conferido: atlas dentro do pacote web, jogo na mão (teclado/controle), pé escorregando em pixels, memória de vídeo na web. Pacote do navegador continua velho até a 5b.
- **Herói 3D, rodada 5b do herói 3D (01/12/2026, RESERVA; aprovada pelo chefe para trocar):** tiras R4 arquivadas em `assets/art/characters/antigo/heroi_3d_r4_2026-12-01/`. A 5b resolve os 5 itens do chefe e os 4 do DA (lâmina inteira no acerto do ataque1, esquiva e ataque1/2 de costas com corpo, base aberta no idle, tronco sobe antes no ataque3, mecha ciano nos 156 quadros, casaco marfim 195,194,192, ponta da espada acima das botas). Atlas 1012×3264 + relevo meia resolução, 15,75 MB de memória de vídeo. 0 créditos. Troca liberada: atlas R5 vai para `antigo/heroi_3d_r5_2026-12-01/`; pedida medida de pé escorregando. Depois da troca o `[2] Release Manager` refaz o pacote do navegador. Arquivos: `production/qa/tripo-heroi/rodada5b/`.
- **Herói 3D, herói 3D consertado no jogo (01/12/2026, RESERVA; conferido pelo chefe):** atlas da 5b no lugar (1012×3264), atlas R5 em `assets/art/characters/antigo/heroi_3d_r5_2026-12-01/`; `actor_sprite.gd` e `actor_sprites.json` não mudaram. Chefe rodou GUT sem janela: 101/101. Memória de vídeo dos personagens 24,8 MB; 6,04 ms (opengl3) e 5,65 ms (angle). Medida de pé (frente, linha reta): ataque1 sem deslize; corrida desliza 1,70× (anda 185,5 px por ciclo, pernas cobrem ~109 px). Decisão do chefe: corrida 15 → 20 qps com o passo em meio ciclo (0,25 s), pedida ao `[2] Programador Líder`. `[2] Release Manager` refazendo o pacote do navegador com o herói novo (saída em `production/release/pacote-heroi3d-2026-12-01/`). Não conferido: jogo na mão e pé nas outras direções.
- **Web, pacote do navegador com o herói 3D (01/12/2026, [2] Release Manager; parcial, conferido pelo chefe):** `build/itch-vibejam/timerush-navegador.zip` 56.456.572 bytes (anterior em `antigo/timerush-navegador-audio-sample-2026-12-01.zip`); pck 55.710.980 (antes 58.068.124), mas comprime pior no zip (46,2 MB contra 44,9 MB). Fumaça sem janela: abre, morte 1 e 2 com recarga, 0 erro de página/console/WebGL/rede; herói 3D aparece na partida; som em amostra 29 de 30, p50 4,6 ms. Falta (pedido de novo ao RM): foto de cada animação do herói no navegador, tempo de quadro e memória de vídeo no navegador, fotos da variante B para o DA (caminho para a meta de 35 MB), página de carregamento. Saída: `production/release/pacote-heroi3d-2026-12-01/`.
- **Herói 3D, corrida do herói a 20 qps (01/12/2026, [2] Programador Líder; conferido pelo chefe):** deslize do pé caiu de 1,70 para 1,27 (139,1 px por ciclo de 0,5 s contra passada de 109,4 px). `assets/data/actor_sprites.json`: corrida `fps` 20 e `contact_frame` 2; `src/gameplay/hero.gd` calcula o passo do ciclo (quadros / fps / 2 = 0,25 s), então mudar fps não desalinha mais; `actor_sprite.gd` ganhou `frame_count()` e `cycle_seconds()`. Robô sem janela (`--autoplay=passos`): 16 de 16 passos e poeiras nos quadros 2 ou 7. Chefe rodou GUT: 105/105 (3154 asserts). Não conferido: se 20 parece frenético na mão (trocar para 18 é um número), contato do pé de costas, som do passo (não existe evento de passo no áudio; só a poeira escuta `stepped`). Entra no pacote do navegador na próxima exportação.
- **Web, movimentos do herói 3D no navegador (01/12/2026, [2] Release Manager; parcial, folha vista pelo chefe):** parado, corrida de frente e de costas, ataque1, ataque3 e esquiva aparecem inteiros no pacote web, sem retângulo preto nem quadro vazando: o atlas recortado e o relevo em meia resolução funcionam em WebGL 2. Tempo de quadro em 60 s de combate (headless, sem placa real): média 7,1 ms, mediana 6,1, p95 12,1, pior 1,45 s (provável primeira carga). Memória de vídeo não é medível no pacote web. Variante B: pck 24,6 MB contra 55,7 MB; fotos lado a lado em `production/release/variante-b-fotos-2026-12-01/`, esperando sim/não por cena do `[2] Diretor de Arte`. **Achado:** a morte do herói não aparece: o véu da tela de morte fecha em 0,25 s e a queda nova dura 0,8 s (20 quadros). Decisão do chefe: atraso `death_screen_delay` 0,55 s em `assets/data/jam.json`, pedido ao `[2] Programador Líder` com gancho de foto para o robô. Falta: foto da morte no navegador, página de carregamento. Saída: `production/release/pacote-heroi3d-2026-12-01/animacoes/` e `medidas/`.
- **Web, variante B vira o pacote principal (01/12/2026, decisão do chefe):** `[2] Diretor de Arte` disse SIM nas 4 cenas (ressalva: grade dourada do elevador um pouco mais mole a 4×). Cenário com perda (modo 1, qualidade 0,7): pck 24,6 MB contra 55,7 MB; custo aceito de 25 a 50 MB a mais de memória de vídeo (tabela `production/release/vram-tamanho-tabela-2026-12-01.md`). A grade do elevador fica como está. `[2] Release Manager` aplica no projeto (os `.import` anteriores vão para `antigo/`, lista em `production/release/variante-b-aplicada-2026-12-01.md`), reexporta já com a corrida a 20 qps, roda fumaça, arte_qc de tela e suíte. Fotos: `production/release/variante-b-fotos-2026-12-01/`.
- **Web, pacote leve no lugar (01/12/2026, [2] Release Manager; parcial, conferido pelo chefe):** variante B aplicada no projeto (54 texturas de cenário em modo 1; grade do elevador segue em VRAM; lista e volta em `production/release/variante-b-aplicada-2026-12-01.md`). `build/itch-vibejam/timerush-navegador.zip` 34.204.396 bytes, pck 24.595.672 (antes 55.710.980): meta de 35 MB atingida. Chefe testou o zip (íntegro, pck inteiro) e rodou GUT: 108/108. Fumaça: 0 erro de página/console/WebGL/rede; som em amostra 29 de 30, p50 13,2 ms; quadro médio 7,5 ms, p95 12,2, pior 1,87 s (headless, sem placa real); motor responde em 1,02 s a frio, página carregada em 6,1 s. arte_qc de tela: 3 cenas passam; o título reprova igual no atual e no B (matiz 289, croma 21,7), não vem da compressão. Falta: captura do salão em combate, foto da morte, página de carregamento. **Disco C: encheu (0 GB) durante a exportação** e um pck saiu cortado; o RM moveu 3,8 GB de cópias para `D:\TIMERUSH-rascunhos-2026-12-01` e reexportou. Livre agora: 3,9 GB de 256. Chefe pediu à RESERVA mover o material bruto de `production/qa` (7,1 GB) para `E:\TIMERUSH-arquivo-qa-2026-12-01\`.
- **Morte, queda do herói visível (01/12/2026, [2] Programador Líder; conferido pelo chefe):** `death_screen_delay` 0,55 s em `assets/data/jam.json` (véu começa aos 0,55 s e fecha aos 0,80 s com o último quadro da queda); recomeço total 3,0 → 3,5 s (`restart_delay` 2,95 em `combat_rooms.json`); fala do Relojoeiro entra 0,1 s antes (`LINE_AT` 1,1). Inimigo que anunciava golpe sobre o corpo agora cancela o aviso (`src/ai/enemy.gd`). Robô: `--autoplay=morte` (comando em `production/FERRAMENTAS.md` §26). Chefe rodou GUT 108/108 e viu a foto do herói no chão com a sala visível. `design/versao-jam.md` ainda diz 3 s (avisar o Game Designer). Não conferido: navegador, sino aos 0,55 s, jogo na mão.
- **PRIORIDADE 1 do usuário: golpes do herói 3D (01/12/2026):** o usuário disse que o boneco não parece firme ao atacar e não usa a espada como uma pessoa usaria; quer análise, ferramentas livres e pesquisa, e ser avisado se precisar de algo no Tripo. Diagnóstico do chefe: ataque1/2 são 5 poses digitadas ligadas por SLERP (sem peso, pés trocam de lugar, arco quebrado, frente e costas diferentes) e a espada tem a direção calculada à parte, não segue o punho (`production/qa/tripo-heroi/rodada5b/ferramentas/render_r5b.py`). Fonte nova: Quaternius Universal Animation Library 2, CC0, em `assets/art/concept/movimento-livre/quaternius-ual2/` (Sword_Regular_A/B/C, combos, Sword_Dash, Sword_Block, Hit_Knockback; 65 ossos padrão Unreal; 30 qps); chefe renderizou o Sword_Regular_A no Blender sem janela e é golpe de verdade. Rodada 6 (RESERVA, 0 créditos): retarget para o esqueleto do Tripo, pés travados por IK, espada filha do osso da mão, tempos do jogo mantidos; etapa 1 = só ataque1 para o chefe olhar. Presets do Tripo conferidos: só existe 'slash' de espada; nenhum gasto novo. Pasta: `production/qa/tripo-heroi/rodada6-golpes/`.
- **Usuário liberou (01/12/2026):** se necessário, usar modelo pronto de espadachim gratuito. Plano A (em curso): só os movimentos prontos (Quaternius UAL2, CC0) no herói do Tripo. Plano B, só se o retarget falhar: boneco pronto inteiro com licença livre, o que muda a aparência do herói e pede novo sim do usuário.
- **Dono trocado por ordem do usuário (01/12/2026): golpes do herói 3D voltam ao Artista Técnico.** A rodada 6 (retarget da Quaternius UAL2, pés por IK, espada no osso da mão) sai da RESERVA e vai para o `[2] Artista Técnico`, com o mesmo pedido completo. RESERVA avisada para não começar; a arrumação do disco C: continua com ela.
- **Herói 3D, rodada 6 etapa 1 dos golpes (01/12/2026, [2] Artista Técnico; visto pelo chefe):** ataque1 com Sword_Regular_A da UAL2 no esqueleto do Tripo (desvio 0,0° por osso), pé de apoio preso (±0,6 a 2 px no jogo contra 38–43 px na 5b), espada filha do `R_Hand`, passo igual ao impulso. De costas lê bem; de frente NÃO: no acerto a lâmina aponta para a câmera e o herói termina de costas com a espada no alto por 4 quadros (é do clipe: golpe acrobático feito para encadear A→B→C). Chefe renderizou B, C e os combos: mesmo estilo. Segunda fonte livre achada e testada pelo chefe: KayKit Adventurers (Kay Lousberg, CC0), `assets/art/concept/movimento-livre/kaykit-adventurers/Knight.glb`: golpes simples que mantêm o corpo de frente (1H_Melee_Attack_Slice_Diagonal, _Slice_Horizontal, _Chop, _Stab; 2H_Melee_Attack_Chop/Slice; Dodge_*, Hit_A/B, Death_A 0,8 s, Block) e osso `handslot.r` para o encaixe da espada. Decisão: etapa 1b com o diagonal do KayKit como ataque1, comparação tripla. Pasta: `production/qa/tripo-heroi/rodada6-golpes/`.
- **Herói 3D, rodada 6 etapa 1b dos golpes (01/12/2026, [2] Artista Técnico; aprovada pelo chefe):** ataque1 = KayKit `1H_Melee_Attack_Slice_Diagonal` no esqueleto do Tripo (desvio 0,0°), espada filha do `R_Hand` com encaixe do `handslot.r`, pé de trás preso (±0,5 px), pé da frente dá o passo do impulso, quadril mais baixo no acerto, fecha na guarda. Giro de +30° na vista de frente: lâmina com 91 de 99 px no acerto. Arco limpo de 188°, segue ~58° depois do acerto. Não cumpre ao pé da letra: preparo de 0,07 s é fixo do jogo. Etapa 2 liberada: ataque2 = Slice_Horizontal alternando de lado, ataque3/especial = 2H_Melee_Attack_Chop com duas mãos, todas as animações com a espada filha da mão, teste do Dodge_Forward, atlas completo, combo encadeado. Pasta: `production/qa/tripo-heroi/rodada6-golpes/` e `etapa2/`.
- **Máquina, disco C: arrumado (01/12/2026, RESERVA; conferido pelo chefe):** 5.271 arquivos brutos de teste (5,8 GB) movidos, com conferência byte a byte e sem apagar nada, para `E:\TIMERUSH-arquivo-qa-2026-12-01\`, mantendo a árvore; lista em `production/qa/arquivo-movido-2026-12-01.md`, `LEIA-MOVIDO.md` em cada pasta de origem. C: livre: 3,5 → 10,1 GB (medido pelo chefe). Regra nova em `production/FERRAMENTAS.md`: bruto de teste acima de 200 MB vai direto para o E:. Chefe rodou GUT depois: 108/108.
- **Exame do modelo 3D do herói (01/12/2026, chefe; pedido do usuário: "analise a possibilidade da gente ter que recriar o 3d"):** medido no Blender sem janela, 0 créditos. Achados: (1) o desenho mandado ao Tripo tinha os braços 58° abaixo da horizontal, com as mãos ao lado da barra do casaco; o esqueleto automático prendeu a barra do casaco aos dedos (3.291 vértices no dedo mínimo como osso distante; o time já tinha limpado 14.643 com peso de braço) e, de braço levantado, o casaco abre como asa; (2) o casaco está preso às coxas (20.399 de 25.285 vértices entre quadril e joelho) e rasga a cada passo; (3) corpo de 6,6 cabeças, encolhido à força pela escala dos ossos; (4) um conserto rápido só de pesos melhora as costas mas deixa riscos esticados: remendo frágil. Conclusão: o usuário tem razão em parte; o erro foi o desenho de origem, não o Tripo. Decisão do chefe: refazer o boneco como versão 2, em paralelo, sem parar a etapa 2 dos golpes no boneco atual; troca só se a v2 ganhar lado a lado. Desenho novo (frente e costas, braços quase na horizontal, mãos longe do casaco, 5 cabeças) pedido ao `[2] Ilustrador`, 0 créditos; depois Tripo modelo 25 + esqueleto 20 = 45 dos 80 que restam do limite de 130 do herói. O usuário também liberou partir de modelo gratuito pronto. Não conferido: se o Tripo separa melhor o casaco com o desenho novo (só se sabe gerando). Arquivos: `production/qa/tripo-heroi/analise-modelo-2026-12-01/`.
- **Herói 3D, rodada 6 etapa 2 dos golpes (01/12/2026, `[2] Artista Técnico`; aprovada pelo chefe para entrar no jogo):** combo inteiro com movimentos livres do KayKit (CC0) no boneco atual, 0 créditos. ataque1 = fatiada diagonal com peito 12° para dentro do corte; ataque2 = fatiada horizontal tocada ao contrário, para varrer para o outro lado (plano B: golpe de cima); ataque3/especial = golpe de cima com as duas mãos no cabo nos 14 quadros; espada presa ao osso da mão em todas as animações; esquiva atual mantida (a do KayKit lê como pulinho); prévia de `golpeado` fora do atlas. Pé de trás: ±0,3 a ±1,1 px (antes escorregava 19 a 51 px). Lâmina nos quadros ativos: 88 a 100 de 99,5 px, exceto ataque2 de costas q3 = 61. Atlas 1536×2148, 156 quadros, memória de vídeo 15,73 MB. arte_qc 2/2 e 10/10 capturas; GUT 108/108; combat_sim_check 195/195 numa cópia. Decisões do chefe: aceitos giro de costas −15° no ataque1 e clipe invertido no ataque2; AT suaviza a volta da espada à guarda no fim do ataque3 e faz a troca oficial (atlas 5b vai para `assets/art/characters/antigo/heroi_3d_r5b_2026-12-01/`); `[2] Programador Líder` dá ao especial o mesmo impulso do ataque3 (hoje o pé anda ~18 px para trás) e confere o combo encadeando sem quadro de idle; visto pedido ao `[2] Diretor de Arte`. Pacote do navegador é refeito depois da troca. Não conferido: combo ao vivo com pedido guardado. Arquivos: `production/qa/tripo-heroi/rodada6-golpes/etapa2/`.
- **Herói 3D, visto do Diretor de Arte na etapa 2 dos golpes (01/12/2026):** sim com consertos; entra no jogo. Consertos para a etapa 3 (`[2] Artista Técnico`, depois da troca oficial, em `production/qa/tripo-heroi/rodada6-golpes/etapa3/`): (1) os três acertos leem iguais, com a espada horizontal no quadril: ataque3 q4–q6 acerta com a lâmina descendo e ataque2 q2/q3 com a lâmina mais alta e inclinada; (2) braço livre rígido em T de costas no ataque1 q2 e ataque2 q2; (3) mecha ciano com 28 px ou mais (hoje 16 a 20 em 4 quadros). Ataque2 invertido fica; o plano B (golpe de cima) foi descartado, porque o ataque3 já é de cima. Boneco v2: o DA pediu 4,5 cabeças (não 5), casaco curto e mecha larga; o chefe manteve os braços entre 20° e 30° abaixo da horizontal (o DA sugeriu 45°), para as mãos ficarem longe do casaco. Pedido ao `[2] Ilustrador` corrigido. Não conferido pelo DA: os GIFs e o jogo rodando.
- **Pedido do usuário, golpe de espada realista (01/12/2026):** "o swing da espada tem que ser realista analise as coisas se possivel pegue assets gratis para poder ter esse swig da espada melhor e depois recrie o bonecoo". Ordem: primeiro o golpe, depois o boneco v2. Análise do chefe: (a) o corte tem só 2 quadros e a lâmina já aparece no fim do arco, sem viajar; (b) pico de velocidade em 36% do arco, coisa de animação de desenho (KayKit), não de gente; (c) os três acertos terminam na mesma pose. Fontes gratuitas de golpe capturado de gente, lidas hoje: Mixamo (Adobe; grátis, uso em jogo comercial, exige conta Adobe do usuário; a página oficial não abriu para o leitor automático, licença conferida só em respostas do fórum da Adobe); Rokoko 13 lutas (captura real, esqueleto do Mixamo, 30 qps, uso comercial, exige formulário com nome e e-mail; não é de espada); MoCap Online T.C. Sword grátis (RECUSADO: a licença proíbe qualquer uso de IA com os dados, com multa de 10.000 dólares); Kevin Iglesias Human Melee FREE (1 golpe de uma mão e 1 de duas, licença não legível); CMU via rancidmilk (captura real, uso comercial, sem espada listada). Decisão: perguntar ao usuário pela conta Adobe para o Mixamo; enquanto isso o `[2] Artista Técnico` faz a prova "arco visível" do ataque1 (12 quadros, fases [3,4,5], mesmos tempos) e segura os retoques de pose do Diretor de Arte até sabermos a fonte. Nada baixado, 0 créditos.
- **Golpes novos no jogo e pacote do navegador com os golpes novos (01/12/2026):** `[2] Artista Técnico` trocou o atlas oficial (5b em `assets/art/characters/antigo/heroi_3d_r5b_2026-12-01/`); salto da espada no fim do ataque3 caiu de ~16 px para 0,5 / 1,8 px; memória de vídeo 16,13 MB. `[2] Programador Líder`: `special.lunge_distance` 0,4 em `assets/data/combat_hero.json`; combo emenda sem passo de idle e a corrida começa no mesmo passo em que o golpe acaba (`src/gameplay/hero.gd`); combo de 3 golpes 1,158 s; combat_sim_check 205/205. Chefe rodou o GUT no oficial: 108/108, 3166. `[2] Release Manager`: `build/itch-vibejam/timerush-navegador.zip` 35.587.997 bytes (pck 25.981.976), zip íntegro (conferido pelo chefe), exportado 19 s depois da última gravação de `hero.gd`; fumaça 0 erros, áudio 29/30, quadro médio 9,0 ms; página de carregamento `production/release/web-shell/index-timerush.html`. A meta de 35 MB é do time (não é limite do jam): 0,6 MB acima, aceito. NÃO provado: a queda do herói no navegador (nas 30 fotos da morte ele continua de pé), o pé de trás do especial em pixels, a barra de carregamento em foto. Fica para o próximo pacote, depois do golpe realista. Mixamo: o usuário aceitou entrar com a conta Adobe; tela de login aberta no navegador do OpenBot, aguardando.
- **Herói 3D, etapa 3 dos golpes: arco de 12 quadros e mecha (01/12/2026, `[2] Artista Técnico`):** (0) prova do ataque1 com 12 quadros, fases [3,4,5], mesmos tempos: lâmina em 18%, 44%, 75% e 100% de um arco de 185°, trecho mais rápido em ~60% (antes 36%), punho por último, pé de trás ±0,6 / ±0,9 px; memória de vídeo +0,66 MB. Chefe: método aprovado, ainda fora do oficial (espera a fonte Mixamo); rastro de lâminas fantasma recusado, testar leque preenchido. Para entrar: `assets/data/actor_sprites.json` ataque1 [2,2,4] → [3,4,5] e `tests/unit/test_actor_sprite_atlas.gd` (8 → 12, total 156 → 164). (1) Mecha ciano: a tinta de 1 px cobria a mecha; protegida num raio de 34 px da cabeça; mínimos de frente 14–19 → 33–43 px (morte com o rosto no chão continua abaixo de 28). Aprovada; troca oficial pedida (atlas da etapa 2 vai para `assets/art/characters/antigo/heroi_3d_e2_2026-12-01/`). (2) Mixamo: mapa de 52 ossos e leitor de FBX prontos, provados só com FBX sintético; o herói está em pose A, 58° abaixo da pose T do Mixamo, e precisa de correção de repouso por osso. Arquivos: `production/qa/tripo-heroi/rodada6-golpes/etapa3/`.
- **Golpe realista, golpes do Mixamo baixados (01/12/2026, chefe):** o usuário entrou com a conta Adobe dele no navegador do OpenBot. Baixei 9 animações de espada capturadas de atores (FBX, 60 qps) para `assets/art/concept/movimento-livre/mixamo/` (fora do pacote; `LEIA-mixamo.md` com a licença: uso comercial em jogos, sem royalties; não redistribuir os FBX). Prévia do chefe no Blender sem janela, na câmera do jogo: `production/qa/tripo-heroi/rodada6-golpes/mixamo-previa-chefe/` (folhas e medidas). Leitura: armam a espada atrás ou acima do ombro, a lâmina percorre o arco inteiro e passa do alvo; pico da ponta entre 12 e 26 alturas do boneco por segundo. Proposta: ataque1 = Standing Melee Attack Horizontal, ataque2 = revés (Stable Sword Outward Slash ou Backhand, o que varrer para o lado oposto), ataque3/especial = Great Sword Slash Downward (duas mãos; plano B Standing Melee Attack Downward). Tarefa passada ao `[2] Artista Técnico` (etapa 4). Aviso: um corte real dura 0,5 a 0,8 s e o nosso golpe dura 0,30 s; as poses são reais, a velocidade é de jogo. 0 créditos.
- **Bots do Gemini (01/12/2026, pedido do usuário: "crie mais bots voltados ao gemini... crie bots do neon e do hydrogen nao use carbon nem argon nem 3.8 flash"):** o limite do Gemini voltou e a regra antiga de não usar Gemini caiu. Para que serve cada modelo (pesquisa em artigos de comparação, não em página do Google): Hydrogen = modelo do dia a dia, rápido e barato, bom para código comum, uso de ferramentas e muito volume; Neon = o mais inteligente dos dois, para código difícil, análise e pesquisa. Carbon, Argon e Gemini 3.8 Flash ficam PROIBIDOS, inclusive como reserva. Imagem do Gemini = família Nano Banana (2.1 é o mais novo). Criados 4 bots na seção PROJETO ROGUELIKE2: `[2] Ilustrador Gemini` (Neon), `[2] Programador de Gameplay` (Neon), `[2] Animador Técnico 3D` (Neon), `[2] Programador de Ferramentas e Testes` (Hydrogen). Reserva automática: bot Neon cai para Hydrogen e depois Claude Sonnet; bot Hydrogen cai para Neon e depois Claude Haiku; o Ilustrador Gemini cai só para Hydrogen. Primeiras tarefas: Ilustrador Gemini = dizer qual gerador de imagem nativo ele tem e fazer os 2 desenhos do herói v2 (`assets/art/concept/tripo-origem/heroi_v2_*_gemini.png`); Programador de Gameplay = revisão só de leitura de `src/gameplay/hero.gd` (`production/qa/revisao-codigo/hero-golpes-2026-12-01.md`); Animador Técnico 3D = conserto dos pesos do casaco numa cópia do GLB (`production/qa/tripo-heroi/pesos-casaco-2026-12-01/`); Ferramentas e Testes = pé do especial, queda do herói, folha dos golpes (`production/qa/evidence/provas-2026-12-01/`). Regras: imagem do Gemini só pela assinatura (o `openbot.generate_image` cobra créditos e fica fora); toda imagem do Gemini é mostrada ao usuário antes de entrar no jogo; o `[2] Ilustrador` do GPT continua. Não conferido: se o bot do Gemini no OpenBot tem mesmo gerador de imagem nativo (é o passo 1 da tarefa dele). 0 créditos.
- **Revisão de código dos golpes (01/12/2026, `[2] Programador de Gameplay`, só leitura):** relatório em `production/qa/revisao-codigo/hero-golpes-2026-12-01.md`. Suíte: GUT 108/108, combat_sim_check 205/205. Achados em `src/gameplay/hero.gd`: (1) fim da esquiva mostra 1 quadro falso de corrida ou de idle e pode perder o pedido guardado; (2) o combo dura 1,2000 s a 60 qps e 1,1736 s a 144 qps, e a janela ativa dos ataques 1 e 2 fica 25% maior a 60 qps; (3) o pedido guardado é um só e é sobrescrito sem checar se a ação está disponível: apertar especial em recarga ou esquiva sem carga apaga um ataque guardado; (4) na morte o herói fica meio transparente e conta como invencível durante a queda, e o pedido guardado não é limpo; (5) recarga da esquiva fica com o tempo velho ao trocar carta, `_DEATH_ANIM_TIME` fixo no código, e `dust`/`hero_hurt_pulse` lidos no lugar errado do `vfx_jam.json`. O chefe conferiu por amostra os achados 3 e 5 no código: batem. Pedido ao `[2] Programador Líder`: validar e mandar consertar 3, 4, 1 e 5, com teste novo para cada; o achado 2 espera a troca dos golpes (etapa 4). Não conferido: jogo na mão, navegador, 60 e 144 Hz reais.
- **Herói 3D, rodada 6, etapa 4, golpes do Mixamo no herói (01/12/2026, `[2] Artista Técnico`):** prova fora do oficial em `production/qa/tripo-heroi/rodada6-golpes/etapa4/`. ataque1 = Standing Melee Attack Horizontal; ataque2 = Stable Sword Inward Slash (o único dos 3 candidatos que varre no sentido oposto); ataque3/especial = Great Sword Slash - Downward, duas mãos. Quadros 12/12/16, fases [3,4,5]/[3,4,5]/[4,4,8], mesmos tempos. Arco 227/199/200°, ativos em 20/45/75/100% do arco, passa do alvo 42–50° (33–39° no ataque3). Pé de trás 0 a 0,7 px. Mecha mínima 32 px. Emenda com o idle ≤1,8 px. arte_qc: atlas sem leque passa; com leque reprova (auréola clara). Suíte numa cópia: GUT 108/108, sim 205/205. Memória de vídeo 16,13 → 17,65 MB. Imperfeito: preparo do ataque1 salta 92–102° em 23 ms; lâmina do ataque3 em escorço em q5; de frente os acertos do ataque2 e do ataque3 se parecem. Não conferido pelo AT: cancelamento pelo pedido guardado, especial sozinho. **Decisão do chefe:** aprovado o atlas SEM leque; troca oficial inteira (atlas + fases em `actor_sprites.json` + `test_actor_sprite_atlas.gd`, total 176 quadros) pedida ao `[2] Programador Líder`; atlas de hoje vai para `assets/art/characters/antigo/heroi_3d_e3_mecha_2026-12-01/`. Etapa 5 pedida ao AT: suavizar o preparo do ataque1 e a leitura do ataque3 de frente. Pacote Web novo só depois da troca.
- **Provas em aberto fechadas (01/12/2026, `[2] Programador de Ferramentas e Testes`, sem janela, nada mudado em src/assets/tests):** pasta `production/qa/evidence/provas-2026-12-01/`. (1) Pé do especial (atlas mecha, 14 quadros): ±0,55 px de frente e ±0,80 px de costas na janela do impulso; ±0,65/±0,80 px nos quadros apoiados q0..q9; em q10 o pé já recolhe (±2,85/±2,00 px). Passa. (2) Queda do herói no jogo (Windows, opengl3): q3 a 0,10 s, q8 a 0,30 s, no chão (q12) a 0,46 s, véu começa a 0,545 s. Passa. Causa da falha nas fotos do pacote Web: o robô não matou o herói (60/100 de vida na última foto); a queda no navegador segue NÃO conferida. (3) Folha dos golpes no jogo com o atlas oficial e combo com botão segurado: idle_entre=0. Passa. (4) Suíte: GUT 108/108, combat_sim_check 205/205, audio_check 90/90, pacote_check passou. Aviso do chefe: as medidas 1 e 3 são do atlas que sai com a etapa 4 e serão refeitas depois da troca. Pedido novo ao bot: robô da queda para o pacote Web, que espera o herói morrer.
- **Herói 3D, rodada 6, etapa 5 dos golpes (01/12/2026, `[2] Artista Técnico`) e troca da etapa 4:** o `[2] Programador Líder` já pôs a etapa 4 no oficial (atlas igual ao de `etapa4/atlas/`, fases [3,4,5]/[3,4,5]/[4,4,8]; atlas anterior em `antigo/heroi_3d_e3_mecha_2026-12-01/`; conferido pelo chefe por comparação de arquivo). Etapa 5, fora do oficial, em `production/qa/tripo-heroi/rodada6-golpes/etapa5/`: preparo do ataque1 em duas saídas (5a meio caminho: ainda salta 80–90°; 5b menos armada: 52/49° de frente e 70/70° de costas, arco 177° em vez de 227°); ataque3 de frente com o corpo girado 25° para o outro lado (a ponta desce 96 px na tela contra 68; costas iguais; q6 aponta para a câmera por 25 ms). **Decisão do chefe:** entram a 5b e o ataque3 da etapa 5. Mesmos quadros e fases, então a troca é só do atlas e fica com o Artista Técnico, depois de atlas único, arte_qc, fotos no jogo e suíte; atlas da etapa 4 vai para `antigo/heroi_3d_e4_2026-12-01/`.
- **Queda do herói no pacote Web (01/12/2026, `[2] Programador de Ferramentas e Testes`):** robô novo `production/qa/evidence/provas-2026-12-01/ferramentas/web_queda.py` (Edge sem janela; anda até as sentinelas, espera a vida chegar a 0 e fotografa de +0 a +1354 ms). No pacote atual: herói morre, véu começa a fechar perto de +629 ms, fechado em +764 ms, "Dia 4.381." em +952 ms, 0 erros. LEIA para o `[2] Release Manager` em `web-queda/LEIA.txt`. Ressalva do chefe: na foto o herói é pequeno e está cercado de inimigos; a queda se vê pouco. Não conferido: morte de frente no navegador, Firefox, PC sem placa de vídeo dedicada.
- **Herói v2, desenhos do Gemini (01/12/2026, `[2] Ilustrador Gemini`):** o bot tem gerador de imagem nativo (`gemini-3.1-flash-image`, família Nano Banana; só prompt, proporção e imagens de referência; saída máxima 896×1200 em retrato), 0 créditos. Entregou `assets/art/concept/tripo-origem/heroi_v2_frente_gemini.png` e `heroi_v2_costas_gemini.png` (pasta com `.gdignore`). Conferido pelo chefe: braços cerca de 20° abaixo da horizontal, mãos a mais de 200 px do casaco, vão entre as pernas, casaco acima do joelho, frente e costas alinhadas (1–2 px), 5 dedos por mão, sem espada. Ressalvas: 3,7 cabeças contando o cabelo (o pedido era 4,5), rosto mais novo que o da referência, palmas à mostra nas costas, resolução menor que a da referência. arte_qc: reprovou só por "nome sem tamanho" (regra de sprite; aceito por ser desenho de origem). Mostrado ao usuário. Visto pedido ao `[2] Diretor de Arte` ANTES do gasto no Tripo (modelo 25 + esqueleto 20 = 45 dos 80 que restam do limite do herói). Nada gasto.
- **Golpes do Mixamo no oficial (01/12/2026, `[2] Programador Líder`):** atlas da etapa 4 (sem leque) em `assets/art/characters/`, 176 quadros; fases [3,4,5]/[3,4,5]/[4,4,8] em `assets/data/actor_sprites.json`; `tests/unit/test_actor_sprite_atlas.gd` ajustado; anteriores em `antigo/` (atlas `heroi_3d_e3_mecha_2026-12-01`, json e testes com sufixo `antes_da_etapa4_golpes`). Conferido por ele: pedido guardado emenda golpe 1 → golpe 2 sem idle (quadro 11 seguido do quadro 0); especial sozinho com 16 quadros e impulso de 0,400 U; 0 de 1151 quadros acima de 20 ms. Suíte: GUT 108/108 nos testes de antes (3406 conferências), combat_sim_check 207/207, audio_check 90/90, controle_xbox_check 26/26, pacote_check ok. Memória de vídeo do atlas do herói pela conta do robô: 21,50 → 23,53 MB. Fotos: `production/qa/evidence/golpes-etapa4-opengl3/`; `production/FERRAMENTAS.md` §28 e §29. **Atenção:** `tests/unit/test_hero_combat.gd` tem 10 reproduções dos defeitos da revisão de código e 9 falham de propósito até o conserto; a pasta inteira dá 109 de 118 (o chefe rodou e confirmou: 118 testes, 109 passam, 9 falham). Revisão de código validada pelo PL: achados 3, 4, 1 e 5 confirmados com teste que falha (uma parte do 3 não se confirmou); consertos com o `[2] Programador de Gameplay`, um por vez. Achado 2 medido (`tests/playtest/medida_golpes_por_qps.gd`): combo de 1,150 s dá 1,233/1,183/1,150/1,167 s a 30/60/120/144 qps; conserto barato (carregar a sobra de tempo entre estados, só em `hero.gd`) entra por último. Passo fixo para o mundo todo fica para o `[2] Diretor Técnico`. Decisões de regra A5 (esquiva no preparo avança o combo) e A6 (anel do especial parado enquanto a caixa anda) pedidas ao `[2] Game Designer`. Não conferido: sensação na mão, navegador, ANGLE.
- **Herói v2, visto do Diretor de Arte nos desenhos do Gemini (01/12/2026):** sim com consertos, refazer ANTES do Tripo. Certos: pose, costas, cores, mecha, traço, mãos. Consertos: (a) proporção de 4 a 4,5 cabeças, alvo 4,2 (ele mede cerca de 3,3 com os espetos do cabelo; o sprite aprovado é 4,6); (b) rosto mais velho, de jovem de 16 a 18 anos, como na referência antiga; (c) boneco com 88 a 94% da altura e no máximo 88% da largura, na maior resolução possível. Spec enviada por ele ao `[2] Ilustrador Gemini`; entrega como `heroi_v2b_frente_gemini.png` e `heroi_v2b_costas_gemini.png`, sem sobrescrever. Tripo segue parado, 0 créditos.
- **Conserto dos pesos do casaco (01/12/2026, `[2] Animador Técnico 3D`, 0 créditos, nada oficial mudou):** pasta `production/qa/tripo-heroi/pesos-casaco-2026-12-01/`. GLB `heroi_casaco_consertado_v1_meshopt.glb` (84 ossos: os 78 do Tripo + 6 ossos de casaco `Coat_*` filhos da bacia), roteiros `conserta_pesos_casaco.py`, `liga_casaco.py`, `gera_provas_casaco.py`, nota `COMO_LIGAR_NO_RENDER.md`. Medidas: vértices do corpo de baixo com peso de braço ou dedo 13.035 → 0; maior aresta esticada no casaco com braços no alto 333 mm → 18,6 mm (boneco de 1.000 mm); passo fundo 86 → 22,1 mm; corrida 172 → 18,6 mm; golpe real (clipe slash) 290 → 18,5 mm. Visto do chefe nas folhas de costas, golpe e corrida: o casaco não vira asa nem rasga; cai inteiro e abre na fenda. Imperfeito: arestas escondidas de 18–22 mm na parte de dentro; o glTF não guarda as restrições do Blender, então o render precisa chamar `liga_ossos_casaco(arm)`; meshopt reindexa 9 vértices. Não conferido: render toon do jogo, clipe da esquiva, jogo na Godot. Próximo passo pedido a ele: atlas inteiro com o GLB consertado nas ferramentas de render copiadas, lado a lado com o oficial, em `pesos-casaco-2026-12-01/render-jogo/`; a troca oficial, se valer, é do `[2] Artista Técnico`. O boneco v2 no Tripo segue esperando os desenhos v2b; este conserto serve também para ele.
- **Regras A5 e A6 decididas (01/12/2026, `[2] Game Designer`):** A5: o passo do combo só avança quando o golpe chega ao ativo; cancelar o preparo com a esquiva não avança o combo nem renova a janela de 0,4 s; cancelar no ativo ou na recuperação mantém a janela. A6: o impulso de 0,4 U do especial continua no preparo e no ativo, mas a caixa de acerto fica parada no ponto onde o ativo começou, igual ao anel desenhado; isso fixa o centro da Badalada Dupla. Escrito em `design/versao-jam.md` §5, `design/combate-e-cartas.md` §1 e `design/versao-jam-dados.md` §6; critérios de aceite passados ao `[2] Programador Líder`. Ainda não está no código.
- **Herói 3D, rodada 6, etapa 5 no oficial (01/12/2026, `[2] Artista Técnico`):** atlas da etapa 5 (ataque1 com o preparo 5b, ataque3 girado de frente) em `assets/art/characters/`; o da etapa 4 em `antigo/heroi_3d_e4_2026-12-01/`. Sem mudança em `actor_sprites.json`, `src/` e `tests/`. Medidas dele: arte_qc 1/1, mecha ≥ 31 px, pé de trás ≤ 0,7 px, emenda com o idle ≤ 1,8 px, memória de vídeo 17,62 MB, atlas 1532×2412; suíte no oficial GUT 139/139 e combat_sim_check 207/207; fotos no jogo nos dois drivers em `production/qa/tripo-heroi/rodada6-golpes/etapa5/`. Conferido pelo chefe: o atlas oficial é igual ao de `etapa5/atlas/` (comparação de arquivo) e GUT 139/139 (12 scripts, 3524 conferências; as 9 reproduções que falhavam agora passam). Não conferido: cancelamento pelo pedido guardado com este atlas, especial separado, olho do DA na versão final. Pedidos em seguida: pacote Web novo ao `[2] Release Manager` (suíte verde antes; robô `web_queda.py` para a morte); medidas e GIF capturado do jogo ao `[2] Programador de Ferramentas e Testes` (`production/qa/evidence/provas-2026-12-01/golpes-etapa5/`).
- **Pacote Web com os golpes do Mixamo (01/12/2026, `[2] Release Manager`):** `build/itch-vibejam/timerush-navegador.zip`, 36.067.296 bytes (pck 26.464.296), exportado às 12:11:38 (último `src/` salvo às 12:08:52, `hero.gd`); zip anterior em `build/itch-vibejam/antigo/`. Antes: GUT 139/139, combat_sim_check 207/207, audio_check 90/90, pacote_check ok. Sem mixamo, antigo, .fbx, tests, gut. No navegador sem janela: 0 erros; morte com o robô `web_queda.py` (véu entre 481 e 630 ms, mortes=1); fotos em `production/release/pacote-golpes-2026-12-01/`. Conferido pelo chefe: zip íntegro (9 entradas) e fotos. **Defeito achado pelo chefe:** na tela de carregamento o logo do Godot fica por cima do nome TIMERUSH; conserto pedido ao Release Manager (tirar o logo da página e, se piscar, do boot splash, com o Programador Líder). 36 MB aceito (35 MB é meta do time, não regra do jam). Não conferido: teste_jam_v2 e sonda de áudio neste pacote, quadro exato do acerto no navegador. Nada publicado.
- **Consertos da revisão de código fechados (01/12/2026, `[2] Programador Líder` com o `[2] Programador de Gameplay`):** em `src/gameplay/hero.gd` (cópias anteriores em `src/gameplay/antigo/`, uma por conserto): achado 3 (pedido guardado não é mais apagado por especial em recarga ou esquiva sem carga), 4 (morte: sem transparência, sem invencível, pedido limpo), 1 (saída da esquiva sem quadro fantasma), 5 (recarga da esquiva com carta e dados no lugar certo), regras A5 e A6 do Game Designer, e achado 2 (sobra de tempo carregada entre estados). Combo de 3 golpes a 30/60/120/144 qps: antes 1,233/1,183/1,150/1,167 s, depois 1,167/1,150/1,150/1,153 s; janela ativa do golpe 1: antes 0,100/0,100/0,092/0,083 s, depois 0,100/0,083/0,083/0,083 s. Testes novos: `tests/unit/test_hero_combat.gd` (24) e `test_hero_combat_extra.gd` (9, do `[2] Programador de Ferramentas e Testes`). Suíte: GUT 141/141 (3541 conferências; o chefe rodou e confirmou), combat_sim_check 207/207, audio_check 90/90, audio_probe_check 16/16, controle_xbox_check 26/26, pacote_check ok. `production/FERRAMENTAS.md` §29 e §30. Ficou para depois: passo fixo do mundo todo (Diretor Técnico); Badalada Dupla repetir no mesmo `strike.origin`; bloco `hero_hurt_pulse` e anel do especial (Artista Técnico); números ainda fixos no `hero.gd` (zona morta, altura do corpo 72 px contra `body_center_px` 96, rastro da esquiva). Não conferido: sensação na mão, navegador, monitor real de 60 e 144 Hz. O zip Web em `build/itch-vibejam/` é das 12:15:55, depois do último `hero.gd` (12:13:06); falta o relato do Release Manager.
- **Pacote Web sem o logo do Godot (01/12/2026, `[2] Release Manager`):** `#status-splash` escondido por CSS no web-shell; `project.godot` não mudou. `build/itch-vibejam/timerush-navegador.zip` 36.069.742 bytes (pck 26.464.840), exportado às 12:15:36, depois do último `hero.gd` (12:13:06), então leva todos os consertos do herói. Antes: GUT 141/141, combat_sim_check 207/207, audio_check 90/90, pacote_check ok. No navegador sem janela: teste_jam_v2 com 0 erros, morte 1 e 2 com recarga; sonda de áudio 29 de 30; quadro médio 9,96 ms, p95 12,2 ms. Fotos: `production/release/pacote-golpes-2026-12-01/carregamento-v2/`. Conferido pelo chefe: zip íntegro (9 entradas) e folha do carregamento só com TIMERUSH, barra e "carregando...". **Correção do chefe ao relato:** o selo "Entrar com VibeJam" no canto NÃO vem do navegador do robô; vem do SDK do jam, que está no `index.html` do pacote (`vibejam.dev/sdk/v1/vibejam.js`), posto de propósito para o login do jam. Não provado: carregamento em rede lenta, tempo exato do primeiro desenho. Nada publicado.
- **Provas dos golpes da etapa 5 no jogo (01/12/2026, `[2] Programador de Ferramentas e Testes`, sem janela):** pasta `production/qa/evidence/provas-2026-12-01/golpes-etapa5/`. Pé do especial com 16 quadros: apoiado de q0 a q11 (frente X 1,8 / Y 0,9 px; costas X 1,2 / Y 1,4 px; tolerância 2 px), sai em q12; avanço de 0,4 U atingido em q8. Combo com botão segurado e com clique guardado: idle_entre=0 nas duas vistas, primeiro quadro do golpe 2 logo depois do último do golpe 1. Tempos a 30/60/120/144 qps: combo 1,167/1,150/1,150/1,153 s; janela ativa do golpe 1 0,100/0,083/0,083/0,083 s. GIFs capturados do jogo (`combo_se_*`, `combo_ne_*`, 1x e 4x), `folha_golpes_etapa5.png`, `juncoes_combo_etapa5.png`. Suíte: GUT 141/141, combat_sim_check 207/207, audio_check 90/90, pacote_check ok. O chefe viu quadros do GIF de costas. Não conferido: clique real de mouse (foi por roteiro), opengl3_angle, pacote Web, som.
- **Casaco consertado no render do jogo (01/12/2026, `[2] Animador Técnico 3D`, nada oficial mudou):** `production/qa/tripo-heroi/pesos-casaco-2026-12-01/render-jogo/`. Atlas inteiro (176 quadros, parâmetros da etapa 5, só o GLB muda) comparado com o oficial: idle igual; corrida melhor (de costas some a aba em q4/q5/q9; de frente some a fresta da calça); ataque1 e ataque2 melhor leve; ataque3 e morte igual ou melhor leve; esquiva melhor com ressalva (de frente, q2/q3, aba para fora do joelho). Pé de trás, emenda com o idle, mecha e arte_qc iguais; largura até +3 px; atlas 1536×2412, 17,67 MB (oficial 17,62). Suíte numa cópia: import limpo, `test_actor_sprite_atlas` 14/14, combat_sim_check 207/207. Não olhado quadro a quadro por ele: ataque1, ataque2, esquiva, morte; sem foto no jogo. Visto do chefe nas folhas de corrida, esquiva e ataque1: na escala do jogo a diferença é pequena, e maior na corrida de costas; nada pior. **Decisão do chefe:** troca oficial aprovada, feita pelo `[2] Artista Técnico` depois do olho dele nos quadros não olhados e das fotos no jogo; atlas da etapa 5 vai para `antigo/heroi_3d_e5_2026-12-01/`; o GLB consertado vira o padrão do render.
- **Casaco consertado no oficial (01/12/2026, `[2] Artista Técnico`):** conferiu os 176 quadros (diferença de pixel e recorte 1:1), nenhum pior; esquiva de frente q2/q3 com a aba passando um pouco do joelho, leve. Atlas de `pesos-casaco-2026-12-01/render-jogo/atlas/` em `assets/art/characters/`; o da etapa 5 em `antigo/heroi_3d_e5_2026-12-01/`. `actor_sprites.json`, `src/` e `tests/` sem mudança. Suíte no oficial: import limpo, GUT 141/141, combat_sim_check 207/207. Memória de vídeo 17,67 MB (1536×2412). Fotos no jogo nos dois drivers em `production/qa/tripo-heroi/rodada6-golpes/troca-casaco/`. Render padrão daqui em diante: GLB consertado com `liga_ossos_casaco` (`production/FERRAMENTAS.md` §7). Conferido pelo chefe: atlas oficial igual ao do render do casaco (comparação de arquivo), GUT 141/141 e fotos no jogo. Não conferido: olho do DA na aba do joelho, combo pelo pedido guardado com este atlas, especial separado, morte no jogo. Pacote Web novo pedido ao `[2] Release Manager`.
- **Pacote Web com o casaco consertado (01/12/2026, `[2] Release Manager`):** `build/itch-vibejam/timerush-navegador.zip` 36.091.118 bytes (pck 26.487.608), exportado às 12:50:38, depois do atlas do herói (12:46) e do último `hero.gd` (12:13:06); zip anterior em `build/itch-vibejam/antigo/timerush-navegador_antes-casaco_2026-12-01_1251.zip`. Antes: GUT 141/141, combat_sim_check 207/207, audio_check 90/90, pacote_check ok. Navegador sem janela: teste_jam_v2 0 erros, 2 mortes com recomeço; sonda de áudio 29 de 30; `web_queda.py` com véu entre 487 e 629 ms; fotos em `production/release/pacote-casaco-2026-12-01/` (carregamento sem logo, título, sala, corrida de frente e de costas, golpes, especial, esquiva, combo). Conferido pelo chefe: zip íntegro (9 entradas), horas, nenhum .fbx nem mixamo no pck (1 menção de texto a antigo/, sem arquivo). Não provado: casaco em pixels no navegador, quadro exato do acerto, tempo de quadro nesta rodada. Nada publicado. Este é o pacote corrente: golpes do Mixamo, consertos do herói, casaco consertado, carregamento sem logo.
- **Fase 2 aberta (01/12/2026, pedido do usuário: "ok comece a fazer isso e depois vamos partir para a textura do ambiente em 3D mecanicas e o fator rogue like"):** o chefe leu "isso" como o próximo passo combinado, o boneco novo do herói. (1) Boneco v2: `assets/art/concept/tripo-origem/heroi_v2b_frente_gemini.png` (1792×2400) chegou e o chefe achou bom (corpo mais alto, rosto mais velho, mãos longe do casaco); a vista de costas v2b NÃO chegou e o `[2] Ilustrador Gemini` está com mensagens na fila sem responder desde 12:17; cobrado. Visto pedido ao `[2] Diretor de Arte`. Tripo ainda parado, 0 créditos; com o sim do DA o chefe gera (25 + 20 créditos dos 80 do limite do herói), só com a frente se as costas demorarem. (2) Ambiente com textura 3D: direção pedida ao `[2] Diretor de Arte` (`design/ambiente-3d.md`); prova técnica de uma sala com peças 3D renderizadas (material gratuito CC0, 0 créditos) pedida ao `[2] Artista Técnico` (`production/qa/ambiente-3d/prova1/`); orçamento de memória e pacote pedido ao `[2] Diretor Técnico`. (3) Mecânicas e fator roguelike: plano pedido ao `[2] Game Designer` (`design/fase-2-mecanicas-e-roguelike.md`); o `[2] Programador Líder` começa hoje o que já está desenhado (Hora Parada, cartas, time_effects) com os 2 programadores do Gemini; situação da Hora Parada e do Vigia cobrada do `[2] Diretor Técnico`.

### Herói v2, modelo pedido ao Tripo (01/12/2026, chefe)
- Diretor de Arte: SIM para a frente v2b; aceita gerar só com a frente; olhar as costas antes do esqueleto e consertar na textura se o Tripo inventar errado.
- Comparação mostrada ao usuário: `production/qa/tripo-heroi/v2-desenhos-2026-12-01/comparacao_heroi_hoje_x_desenho_v2b_2201x1118.png`.
- Pedido T9 (25 créditos de tabela): HD v3.1, textura 2K, sem PBR, tarefa `01a23267-1ee0-7d19-8e8e-8df29590f71c`. Limite do herói: 75 de 130, sobram 55. Registro em `production/CREDITOS.md`.
- Costas v2b do Ilustrador Gemini: não chegaram (bot parado na fila).

### Fase 2, respostas do Diretor de Arte e do Game Designer (01/12/2026)
- Diretor de Arte: `design/ambiente-3d.md`. Ambiente em 3D renderizado no Blender na câmera do jogo, cor + normal, só CC0, 0 créditos. Foto PBR só como relevo; a cor sai da rampa de 3 tons da paleta. O jam fica no kit 2D até a prova passar em 4 portas (2 delas ainda a programar no `tools/arte_qc.py`). Saída em `assets/art/environment/prova3d/` com `.gdignore`.
- Game Designer: `design/fase-2-mecanicas-e-roguelike.md`. Hoje toda tentativa é a mesma partida. Prioridades: (1) sorteio da tentativa, 05/12; (2) 5 cartas com oferta de 1 entre 3, 10/12; (3) relógio da sala "Na hora", 11/12. Hora Parada 06/12 e Vigia 11/12 seguem com o Diretor Técnico.
- Decisão do chefe: sorteio da tentativa ENTRA no jam (pedido do usuário: "fator rogue like"); Oferta da Porta e relógio da sala: sim, como o Game Designer recomenda. Corte Vigia x cartas: só se faltar tempo, e aí vai ao usuário.

### Herói v2, modelo e esqueleto prontos (01/12/2026, chefe)
- T9 modelo (25) e T10 esqueleto (20): feitos. Limite do herói: 95 de 130, sobram 35. Arquivos em `assets/art/concept/tripo-heroi/heroi_v2b_*_tripo_v1_meshopt.glb`.
- Exame (mesmo programa do v1, `inspeciona_modelo.py`): 78 ossos, mesmos nomes; 4,8 cabeças (v1: 6,6); braço 32° abaixo da horizontal (v1: 58°); 976.998 triângulos (v1: 148.512).
- Poses de esforço com os pesos crus do Tripo: braços no alto SEM asa de casaco (o v1 abria duas asas), passo fundo com a aba acompanhando a perna, braço cruzado limpo. Folha: `production/qa/tripo-heroi/v2-modelo-2026-12-01/comparacao_poses_de_esforco_modelo1_x_modelo2_2080x1434.png`.
- Defeitos vistos: cabelo com ciano demais no lado esquerdo e atrás e traço preto grosso atrás (consertar na textura); luvas escuras demais atrás; malha pesada (reduzir: `ferramentas/reduz_malha.py`, teste a 150 mil sem perda visível).
- Ferramentas novas em `production/qa/tripo-heroi/v2-modelo-2026-12-01/ferramentas/`: `fotos_modelo.py` (6 lados), `folha.py`, `reduz_malha.py`.
- Textos das regras novas: Líder de Localização pôs `hud.relogio`, `oferta.na_hora` e `oferta.porta.titulo` em `locales/ui.csv`; GUT 159/159 segundo ele (não conferido pelo chefe).
- Game Designer: `versao-jam.md` e `versao-jam-dados.md` atualizados com sorteio da tentativa, Oferta da Porta e relógio "Na hora"; cópias de antes em `design/antigo/`.

### Fase 2, mecânicas com dono e data (01/12/2026, chefe)
- Diretor Técnico: especificação em `production/hora-parada-e-vigia-espec.md` (9 + 6 testes); orçamento do cenário 3D em `production/orcamento-cenario-3d.md` (GPU ≤ 256 MB, sala ≤ 64 MB de vídeo, cenário ≤ 14 MB no pacote, ≤ 400 chamadas de desenho); passo fixo fica para depois do jam (código novo passa a sobra de tempo adiante e é testado a 60 e 144 qps).
- Programador Líder: plano em `production/fase-2-ordem-de-trabalho.md` (um dono por arquivo). Programador de Gameplay: Hora Parada 06/12, Vigia andando 08/12 e completo 11/12. Programador de Ferramentas e Testes: cartas (baralho e oferta 03/12, efeitos até 08/12, robôs 09/12). Programador Líder: Shape.RING e ação `hora_parada` (Q e LB) feitos; sorteio da tentativa 05/12; tela de oferta e HUD 10/12; relógio "Na hora" 11/12; Oferta da Porta 12/12.
- Nota da sala para a prova 3D: `production/montagem-da-sala-para-prova-3d.md`. Objetos em pé do cenário não leem normal hoje; se a prova quiser, o Programador Líder faz o passo de engine (custo não medido).
- Riscos altos: Hora Parada (primeiro item grande do bot novo) e Vigia (depende dela). 08/12 é a data de avisar o usuário se a sala 4 vira o final.
- Conferido pelo chefe: os 4 documentos existem; GUT sem janela 165/165 (16 scripts).

### Fase 2, primeiro dia fechado (01/12/2026, chefe)
- Programador Líder: Hora Parada completa (Programador de Gameplay, revisada), 5 cartas em código com teste (Programador de Ferramentas e Testes; falta a tela de oferta, 10/12), sorteio da tentativa no jogo (`run_plan.gd`; `--seed=N` repete). Defeitos achados na revisão e corrigidos: ferrugem perdia o último pulso a 144 qps e tocava som de acerto a cada pulso. Detalhe em `production/fase-2-ordem-de-trabalho.md` §6 e `FERRAMENTAS.md` §32.
- Conferido pelo chefe: `src/gameplay/hora_parada.gd`, `run_plan.gd`, `cards/`, `assets/data/cards.json` e `hora_parada.json` existem; GUT sem janela 255/255 (23 scripts).
- Não conferido: som de verdade, barra da Corda em foto, jogo na mão.
- Pacote Web das 12:50 ficou velho; pedido novo ao Release Manager com prova da Hora Parada e de 2 tentativas diferentes.

### Herói v2 no tamanho do jogo, rodada 1 (01/12/2026, chefe)
- Animador Técnico 3D: `production/qa/tripo-heroi/v2-jogo-2026-12-01/` (malha a 150 mil, textura retocada, 176 quadros, folhas 1x e 3x, GIFs, arte_qc passa). Os 6 ossos do casaco não foram necessários. Nada no oficial.
- Visto do chefe: NÃO troca ainda. O golpe mudou (ataque1 q10 e ataque3 q12: espada alta no v2, baixa hoje) por causa da compensação única no ombro; braço livre duro no parado; mecha ciano pequena demais; casaco mais creme; riscos escuros nas costas do cabelo.
- Rodada 2 pedida (0 créditos): retarget osso a osso com medida da ponta da espada (máx. 6 px), mecha maior, cor do casaco igual à de hoje, suíte numa cópia.
- Pacote Web: parado por 1 falha da combat_sim_check na arena do Vigia (`mostrador_iv`); conserto pedido ao Programador Líder, que avisa o Release Manager.

### Combat_sim_check verde de novo (01/12/2026, chefe)
- Programador Líder: a arena do Vigia saiu da regra das salas de combate e ganhou 4 conferências próprias; total 207 → 217. Backup em `tests/smoke/antigo/`. Release Manager avisado por ele.
- Vigia andando entregue pelo Programador de Gameplay (`boss_vigia.tscn`, 19 testes), ainda fora de `tower.floors` até a revisão do Programador Líder.
- Conferido pelo chefe, sem janela: resultado na resposta ao usuário desta hora.

### Ambiente 3D, prova 1 (01/12/2026, chefe)
- Artista Técnico: `production/qa/ambiente-3d/prova1/` (8 peças em 3D com cor + normal, sala `casa_pesos_1` numa cópia em E:, fotos lado a lado, arte_qc 8/8 e 4/4). VRAM +1,7 MB, tempo de quadro igual. Recomenda 3D só em portão, pilar, peso e chão. Achados: RoomKit lê `_n_` como variação de cor; pilar 3D 12% mais alto.
- Visto do chefe: como troca do kit, perde para a pintura de hoje (parede, chão, portão e corda piores). Não mostrado ao usuário como arte.
- Prova 2 pedida: relevo de luz (normais) sobre o kit pintado de hoje; passo de motor com o Programador Líder; visto do Diretor de Arte.
- Combat_sim_check 217/217 e GUT 256/256 conferidos pelo chefe sem janela. Vigia andando existe em `src/boss/` (não conferido no jogo).
- Desenho de costas v2b do Ilustrador Gemini chegou (`assets/art/concept/tripo-origem/heroi_v2b_costas_gemini.png`); passado ao Animador Técnico 3D como alvo da textura de trás.

### Pacote Web com Hora Parada e sorteio (01/12/2026, chefe)
- Release Manager: `build/itch-vibejam/timerush-navegador.zip` 36.170.843 bytes (pck 26.581.124), exportado 14:04; anterior em `build/itch-vibejam/antigo/`. Navegador sem janela: teste do jam 0 erros, 3 tentativas com sementes e ordem diferentes, 2 mortes com recomeço, efeito da Hora Parada em foto. Provas em `production/release/pacote-cartas-2026-12-01/`.
- Conferido pelo chefe: zip íntegro, 9 entradas, hora posterior ao último src/; foto `03-hora-parada-00.png` mostra a tela cinza com inimigos parados.
- NÃO provado: Corda em 100 com Estalo e dano no navegador, barra da Corda cheia em foto, sonda de áudio neste pacote. Pedido ao Programador de Ferramentas e Testes (robô `web_hora_parada.py`).
- Nada publicado.

### Ambiente 3D, visto do Diretor de Arte na prova 1 (01/12/2026, chefe)
- Porta 3 passa nos números (ruído do 3D 0,74 a 0,97 do 2D; herói segue o mais claro). A olho, como troca perde. Rumo confirmado: manter a pintura e dar relevo de luz.
- Pilar e peso em 3D: SIM (pilar na altura de hoje, pivô 96,416). Parede, chão, portão e corda ficam 2D.
- Limites do relevo no chão para a prova 2: luz ±3 L (±5 perto da lanterna); normal com z médio ≥ 0,95 e nenhum pixel < 0,82, sem especular; aviso de golpe, sombra e decalques por cima e sem relevo; luz só `#FFE2A8` de raio curto; margem do herói ≥ 35 L e ruído ≤ 1,3x. Registro em `design/ambiente-3d.md`.
- Pedido ao Diretor de Arte: copiar `porta3_ruido.py` para `tools/` do projeto e avisar o Artista Técnico.

### Ambiente 3D, prova 2 parte 1 (01/12/2026, chefe)
- Artista Técnico: `production/qa/ambiente-3d/prova2/` com os normais das 8 peças do kit de hoje (cor intocada, meia resolução, nome `<peça>_n_<tamanho>.png`), dentro dos limites do Diretor de Arte (chão z médio 0,98, mínimo 0,84). Pilar 3D na altura de hoje e peso 3D prontos (arte_qc 2/2). Custo estimado: +4,6 MB de VRAM, +2,2 MB no pacote.
- Falta: o motor do Programador Líder (chão e peças em pé até 03/12, parede até 04/12, atrás de `relief.enabled=false`); depois fotos, GIF e medidas no jogo.
- Visto do chefe na prévia fora do jogo: a diferença com luz parada é pequena; o julgamento fica para o GIF com a luz mexendo. Não mostrado ao usuário.
- Achado: `piso_c` de hoje já tem emenda esquerda/direita (12,1 contra 2,9).

### Herói v2b, desenho de costas final (01/12/2026, chefe)
- Ilustrador Gemini: `assets/art/concept/tripo-origem/heroi_v2b_costas_gemini.png` final, com o dorso das luvas (a versão com palmas está em `antigo/`); alinhado à frente no mesmo pixel; custo zero. O gerador bateu em cota (HTTP 429) e a troca das luvas foi feita por recorte da própria frente.
- Uso: alvo da textura de trás do boneco v2 (rodada 2 do Animador Técnico 3D). O boneco não é gerado de novo.

### Hora Parada no pacote Web, prova do robô (01/12/2026, chefe)
- Programador de Ferramentas e Testes: `production/qa/evidence/provas-2026-12-01/web-hora-parada/` e `ferramentas/web_hora_parada.py`. Passou: barra da Corda em 100 no HUD (197/197 px); sonda de áudio 30/30, atraso p50 21,4 ms e p95 36,2 ms; som abafado durante a parada (−7,3 dB na faixa 1100–8000 Hz); parada de 3,0 s com 99,55% da arena estática e herói sem dano; Marcas e Estalo em foto.
- Não provado em número no navegador: posições dos inimigos, dano guardado e dano do Estalo (o pacote não expõe esses dados ao JS; 6 itens pedidos ao Programador Líder). O dano do Estalo está coberto pelos testes automáticos no Windows.
- Conferido pelo chefe: a sequência de fotos bate com o relato.

### Herói v2, rodada 2 (01/12/2026, chefe)
- Animador Técnico 3D: `production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada2/`. Retarget osso a osso (24 ossos, pose T canônica; causa da R1: clavícula com roll invertido e mão 130° fora). Ponta da espada até 5,1 px e mão até 1,9 px do herói de hoje nos 176 quadros; arco do golpe 1 = 176,6° (igual). Mecha ciano 29,5% de frente; casaco igual ao oficial; engrenagem do cinto visível; atlas 1276x2836, VRAM 17,26 MB (oficial 17,67); arte_qc passa; na cópia: GUT 270/270, combat_sim_check 217/217 (números dele).
- Visto do chefe nas folhas e nos quadros do combo: poses batem com as de hoje; ganha por pouco (cabeça e rosto mais legíveis). Ainda vejo riscos escuros no cabelo de costas a 3x.
- Próximo: fotos dentro do jogo numa cópia (Artista Técnico) e visto do Diretor de Arte. Oficial NÃO trocado.

### Herói v2, visto do Diretor de Arte nas folhas da rodada 2 (01/12/2026, chefe)
- SIM COM RESSALVA: de frente ganha (cabeça, rosto, cabelo limpo, luvas legíveis, mecha forte); de costas perde na mecha ciano (~10% do cabelo; 9–25 px em ataque3 ne q6–q9) e ainda tem fragmentos pretos no cabelo (idle ne q0 e q6). Cabelo branco puro a conferir na luz do jogo (margem do herói ≥ 35 L).
- Rodada 3 pedida ao Animador Técnico 3D (só textura e render): mecha de costas até ~20% e mínimo de 28 px em todo quadro ne, tinta fora de dentro do cabelo.
- Artista Técnico: série de fotos dentro do jogo (cópia em E:) rodando em segundo plano, 30 a 40 minutos.
- Visto final do Diretor de Arte só com as fotos no jogo. Oficial NÃO trocado.

### Relevo de luz no motor (01/12/2026, chefe)
- Programador Líder: relevo no motor, desligado por padrão (`scenery_kits.json`, `relief.enabled=false`, com `key_light` e `hero_light`); cobre chão, parede do fundo, objetos em pé, pilares e portão; RoomKit ignora `_n_`. 169 chamadas de desenho com e sem; GPU 1,8 a 2,2 ms nos dois. `tests/unit/test_scenery_relief.gd` (18 testes). Tela de oferta (L3) já pronta; robô com `--com-oferta` revisado. Evidência em `production/qa/evidence/relevo-cenario/`; FERRAMENTAS.md §34 e §35.
- Conferido pelo chefe, sem janela: GUT 288/288, combat_sim_check 217/217; `enabled` está false; recortes vistos: o ganho com luz parada é pequeno.
- Pedido ao Artista Técnico: na prova 2, GIF com `hero_light` ligada e veredito honesto se a diferença se nota a 1x.
- Não conferido: GPU integrada, build Web, mapas da prova 2, olho do Diretor de Arte.

### Pacote roguelike 2 aberto (01/12/2026, chefe)
Pedido do usuário: "ja vamos desenhar as cartas e efeitos e elaborar os efeitos estilo rogue like".
- Game Designer: `design/cartas-pacote-2.md` (as 7 cartas que faltam das 12, combos na 4ª vaga, estados visíveis no inimigo, o que se vê e ouve, o que a ilustração mostra, sinergias, ordem de corte).
- Programador Líder: plano com dono e data; meta 12 cartas até 08/12 e combos até 10/12, sem atrasar Vigia, relógio e Oferta da Porta.
- Diretor de Arte: `design/cartas-arte.md` (estilo da ilustração, encomenda por carta, direção dos efeitos por naipe). Ilustrador Gemini: as 5 ilustrações de 392x256 em `assets/art/ui/prova-cartas/`, sem créditos.
- Artista Técnico: efeito visual no jogo de cada uma das 5 cartas (fila dele: herói v2 no jogo, cartas, prova 2 do ambiente). Diretor de Áudio: sons dos efeitos e da tela de oferta, 0 créditos.
- Nenhum gasto liberado; nada do Higgsfield nem do OpenBot.

### Cartas, direção de arte (01/12/2026, chefe)
- Diretor de Arte: `design/cartas-arte.md` (estilo da ilustração, encomenda das 5 cartas já passada ao Ilustrador Gemini, rascunho das outras 7 e de 3 combos, efeitos por naipe para o Artista Técnico) e grupo novo `carta-arte` em `tools/arte_qc.py` (limites provisórios, a calibrar na primeira carta aprovada; testado só com imagens sintéticas).
- Achado: os ícones de naipe e de vaga cobrem os cantos de cima da janela da arte (80x70 e 60x60).
- Ilustrador Gemini: esperava a encomenda; ela já foi enviada. Nenhum desenho ainda.

### Pacote roguelike 2, desenho das 12 cartas (01/12/2026, chefe)
- Game Designer: `design/cartas-pacote-2.md` e `design/versao-jam-dados.md` §6.1 (backup em `design/antigo/`). 12 cartas (7 novas: Golpe Arrastado, Golpe em Eco, Corda Cheia, Badalada Oxidante, Instante Perfeito, Passo em Eco, Rastro de Ferrugem) e 4 combos na 4ª vaga (Estilhaço, Tempo Guardado, Pós-imagem, Fricção; chance 45% e garantia depois de 1 oferta elegível). 5 estados visíveis; 4 estilos de partida (Relâmpago, Relógio Parado, Praga Lenta, Corrosão Acelerada) entre 90,9 e 108,1 de dano por segundo no modelo; ordem de corte; raridade, moeda e loja ficam fora.
- Achados: `src/ui/card_slots.gd` usa cores provisórias trocadas em relação às oficiais dos naipes; builds completas sobem o dano em 70 a 90% e podem pedir Vigia com 2700 a 3000 de vida (hoje 2400); Ferrugem, Lento e Parado precisam ser estado único por inimigo.
- Não conferido por ele: as 7 cartas e os combos rodando (só modelo e simulação). Não conferido pelo chefe: as contas.
- Aviso passado ao Diretor de Arte, ao Artista Técnico e ao Diretor de Áudio.

### Herói v2, rodada 3 (01/12/2026, chefe)
- Animador Técnico 3D: `production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada3/` (0 créditos, movimento da rodada 2 intacto, atlas oficial não mexido). Mecha ciano de costas: 85 de 88 quadros com 28 px ou mais (mínimo 142 px nas 6 animações vivas; ataque3 era 9 px); 3 quadros finais da morte ficam em 21 a 27 px (o oficial tem 13). Riscos escuros dentro do cabelo de costas: vinham das linhas internas do acabamento, tiradas só dentro do cabelo; contorno externo 2,0 px, fecha 99,5%. `tools/arte_qc.py` passa. Memória de vídeo 17,26 MB (oficial 17,67).
- Luz: cabelo v2 de frente +3,65 L sobre o oficial (mais branco e mais frio), casaco de costas -2,24 L.
- Visto do chefe nas folhas 3x de parado e golpe 3: costas limpas, mecha ciano lê bem, golpes iguais aos de hoje. Diferença que fica: cabelo mais branco-azulado que o creme de hoje.
- Falta: fotos dentro do jogo (Artista Técnico, já avisado) e o visto final do Diretor de Arte. Não conferido: GUT e combat_sim_check com o atlas da rodada 3; GIFs em movimento.

### Cartas, sons das 5 primeiras (01/12/2026, chefe)
- Diretor de Áudio: 16 arquivos novos em `assets/audio/sfx/` (`sfx_carta_*`, `sfx_ui_carta_*`, `sfx_ui_vaga_acende_*`), sem IA e sem gasto (CC0 já baixados, montados por `tools/audio/montar_cartas.py`; relatório em `tools/audio/relatorio_cartas.json`). 12 eventos novos em `assets/data/audio_events.json`, todos com gancho "pendente" do Programador Líder: sem gancho nada toca.
- Conferido pelo chefe: 22 arquivos de carta presentes (44,1 kHz, mono, pico 0,89), `audio_check` 106/106 sem janela, lista dos 12 ganchos passada ao Programador Líder.
- Falta: ganchos no jogo, mistura com a luta, sons das 7 cartas novas e dos combos. Ninguém ouviu dentro do jogo. O eco da Badalada Dupla tem 4,2 s e pode pedir corte.

### Herói v2 dentro do jogo (01/12/2026, chefe)
- Artista Técnico: `production/qa/tripo-heroi/v2-jogo-2026-12-01/no-jogo/` (cópia do projeto em E:, oficial intacto, 0 créditos, 16 rodadas sem janela). Pé e pivô iguais, altura 145/154 px contra 146/155, quadros do acerto idênticos, espada ~6% mais curta de costas (dentro do alcance), memória de texturas 109,53 MB contra 110,05. GUT 288/288 e combat_sim_check 217/217 na cópia. `NOTA_TROCA.md` pronta e não executada; `actor_sprites.json` não muda.
- Achado do chefe: fotos e nota usam o atlas da rodada 2 (md5 9ef0077b), não o da rodada 3 (md5 70812acc). Pedida repetição curta com a rodada 3 em `no-jogo/rodada3/`, testes e nota corrigida.
- Visto do chefe nas pranchas: a 1x a diferença é pequena; v2 com cabeça maior e cabelo mais branco, lê um pouco melhor. Pedido o sim ou não final ao Diretor de Arte.
- Não conferido: caixa do golpe em todos os quadros ativos, outras salas, sensação na mão.

### Herói v2, visto final do Diretor de Arte (01/12/2026, chefe)
- Diretor de Arte: SIM para a troca do atlas oficial. Consertos da rodada 2 feitos; no jogo golpes, pé, altura e alcance iguais; lê um pouco melhor na sala escura; arte_qc passa; memória menor. Cabelo mais frio não fere a direção (o herói da capa aprovada tem cabelo branco-prata). Ressalvas que não bloqueiam: rosto de frente em sombra sob a franja (igual ao de hoje), casaco de costas 2 L mais escuro.
- Condição do chefe para executar: prancha no jogo com o atlas da rodada 3 e GUT + combat_sim_check com ele (Artista Técnico, pedido aberto). Depois: troca pela `NOTA_TROCA.md`, o de hoje vai para `assets/art/characters/antigo/heroi_3d_casaco_2026-12-01/`, e pacote Web novo com o Release Manager. O usuário pode vetar.
- Não conferido por ele: GIFs e fotos no jogo com a rodada 3.

### Cartas, primeira ilustração (01/12/2026, chefe)
- Ilustrador Gemini: 1 de 5 do lote 1 pronta, Badalada Dupla (`assets/art/ui/prova-cartas/ui_carta_arte_eco_especial_392x256.png`, montagem `prova_carta_montada_eco_especial_480x720.png`, original em `assets/art/concept/carta_arte_eco_especial_grande_1568x1024.png`), 0 créditos. A cota de imagem do Gemini travou (HTTP 429) às 15:35, volta em cerca de 1 h.
- Diretor de Arte: visto SIM; ressalva pequena (anel roxo concêntrico em vez de deslocado, roxo só 1,6% da arte). Recalibrou a regra de borda dura do grupo `carta-arte` no `tools/arte_qc.py` (fundo liso de 78% derrubava a medida antiga).
- Conferido pelo chefe: `arte_qc` passa (1 de 1); desenho visto montado na moldura, limpo e no estilo.
- Decisão do chefe: esperar o Gemini (custo zero, as 5 no mesmo estilo); rotina de uma vez criada para o Ilustrador Gemini retomar às 16:50. Faltam 4 do lote 1, a folha das 5 e as 11 do lote 2.

### Pacote roguelike 2, plano com dono e data (01/12/2026, chefe)
- Programador Líder: `production/fase-2-ordem-de-trabalho.md` §7, itens P1 a P14 (T = Programador de Ferramentas e Testes, G = Programador de Gameplay).
- Datas: contrato dos ganchos de efeito 02/12; `EnemyStatus` (Lento, Parado, Ferrugem como estado único por inimigo, pausa na Hora Parada) e ganchos em código 03/12; 4 sons de tela 03/12 e 8 de carta 04/12 (teste de 1 disparo cada; pulso de ferrugem com limite de 3 vozes); 7 cartas de 03 a 06/12 (folga até 08/12); ícones de estado no inimigo 04/12; tela de oferta com moldura e ícone de naipe 05/12; números flutuantes 06/12; efeitos do Artista Técnico até 07/12; Estilhaço e Fricção 08/12; Pós-imagem, Estalo +25% e 4ª vaga no HUD 09/12; Tempo Guardado 10/12; Vigia medido com as 4 builds em 08/12 (sem combo) e 10/12 (com combo).
- Feito hoje: cores oficiais dos naipes numa fonte só (`Palette.suit`) nas vagas e na tela de oferta; arquivos antigos em `src/ui/antigo/`.
- Conferido pelo chefe: GUT 295/295 e combat_sim_check 217/217 sem janela; foto `production/qa/evidence/oferta-cartas/rodada-3-cores-oficiais/03-oferta-2-na-hora.png` com laranja e verde oficiais.
- Riscos dele: é o gargalo de revisão (cerca de 10 em 7 dias); `time_factor` tem 3 donos; "eco agendado espera a Hora Parada" muda o comportamento de hoje; velocidade do T nas 7 cartas não medida. Corte na ordem do Game Designer.
- Não conferido: números novos em partida, data das ilustrações, leitura do texto da moldura a 0,72 de escala, custo na web de ícones e números flutuantes.

### Gargalo principal (análise do chefe, 01/12/2026, pedido do usuário)
- Gargalo: a ligação no código, concentrada no Programador Líder (P2, P3, P6, P7, P9, 4ª vaga, Vigia na torre, relógio, Oferta da Porta e cerca de 10 revisões em 7 dias). Arte, áudio e design estão à frente do código: 22 sons sem gancho, moldura das cartas sem uso na tela, Vigia fora da torre, herói v2 aprovado e não trocado.
- Segundo: ninguém jogou com a mão; o pacote Web é das 14:04 e a tela de escolha de carta só entrou em `src/core/main.gd` às 15:41.
- Terceiro: cota de imagem do Gemini (1 desenho e travou; faltam 15).
- Decisão do chefe: Diretor Técnico assume a revisão dos lotes de cartas e combos (P13) e a conferência do Vigia (P14); Programador de Gameplay assume a ligação dos 12 sons (P9). Pedida confirmação de datas.

### Herói v2 virou o oficial (01/12/2026, 15:50, chefe)
- Artista Técnico: rodada 3 no jogo em `production/qa/tripo-heroi/v2-jogo-2026-12-01/no-jogo/rodada3/` (cópia em E:): pé, altura, golpes, espada e memória iguais à rodada 2; mecha ciano de costas com 93 px parado na câmera normal (23 na rodada 2, 52 no herói anterior); GUT 288/288 e combat_sim_check 217/217 na cópia; `arte_qc --tela` 4/4. Não conferido por ele: riscos no cabelo só a olho, contagem de ciano aproximada.
- Com o sim do Diretor de Arte, o chefe executou a `NOTA_TROCA.md`: `assets/art/characters/char_heroi_atlas_unico.*` é o atlas da rodada 3; o anterior está em `assets/art/characters/antigo/heroi_3d_casaco_2026-12-01/`. Parâmetros de importação iguais. Depois da troca: GUT 315 testes, 314 passam, 1 pendente (eco agendado na Hora Parada, do Programador Líder); combat_sim_check 217/217; arte_qc passa.
- Observação: numa rodada das 15:52 um teste de oferta de cartas falhou no meio de uma edição dos programadores; na rodada seguinte passou.
- Pedido pacote Web novo ao Release Manager (herói novo + tela de escolha de carta). O usuário pode vetar e voltar ao anterior.
- Créditos do herói no Tripo: 95 de 130, sem gasto novo.

### Gargalo, divisão aceita e Vigia ligado como variante (01/12/2026, chefe)
- Diretor Técnico: aceita P13 (revisão de cada lote no dia em que chega: 04, 06, 07, 08 e 10/12; diff + suíte inteira sem janela a 60 e 144 qps; reprovado volta ao autor) e P14 (confere as medidas do Vigia em 08 e 10/12).
- Programador de Gameplay: aceita P9 (4 sons de tela 03/12; 8 de carta 04/12 se o contrato P3 chegar até o fim de 03/12, senão 1 dia depois dele). Fica só em `audio_director.gd` e `audio_check.gd`. Precisa de `cooldown_s` 0,08 no evento do pulso de ferrugem em `audio_events.json` (pedido ao Diretor de Áudio).
- Programador Líder: §7 atualizado com os donos novos. Risco dele: o Programador de Gameplay junta 4 sons, 8 sons, `status.hold`, `--build` e Estalo no mesmo prazo; se apertar, o Diretor Técnico escolhe a ordem.
- Extra do Programador Líder: torre com o Vigia ligada como variante (`--torre=vigia`, 5 andares, o 5º é `mostrador_iv`); a torre padrão não mudou; o Vigia vira o padrão em 08/12 se tudo estiver verde. Dele: GUT 303/303, combat_sim_check 217/217, audio_check 106/106; robô sem janela passou pelas 4 salas, chegou à arena e morreu lá em 28 s (prova o fluxo, não o equilíbrio).
- Não conferido: texto de morte e tela final do Vigia vistos na tela; montagem da arena 8,2 ms contra teto de 8 ms.

### Cartas, sons: cortes e lista das novas (01/12/2026, chefe)
- Diretor de Áudio: `card_lamina_corroida_pulso` já tinha `max_voices` 3 e `cooldown_s` 0,08 (campo lido em `audio_director.gd`); lista de sons das 7 cartas novas e dos 4 combos em `design/direcao-de-audio.md` §11.2 (os sons ainda não existem; faz antes de 06/12, depois dos sinais); eco da Badalada Dupla cortado de 4,2 s para 2,0 s e `card_badalada_muda_para` de 1,6 s para 0,9 s; versões antigas em `assets/audio/antigo/cartas_v1/`.
- Conferido pelo chefe: durações dos dois arquivos, fim sem estalo, campos no manifesto, audio_check sem janela.
- Não conferido: som no jogo, nada de ouvido, identidade byte a byte dos arquivos regenerados.

### Ordem geral do usuário: 3D em tudo, Tripo liberado, bots novos (01/12/2026, 16:05, chefe)
- Decisões do usuário: pode criar bots; quer design das cartas pronto, jogabilidade e polimento de tudo; Tripo sem limite para inimigos e armas; tudo funcionando de forma uniforme; sem teto fixo de MB (tamanho razoável, otimizar); assets grátis da internet à vontade; cada personagem com o seu tiro; textura no terreno e na arena, em 3D; autonomia total, sem perguntar.
- Leitura do chefe: Tripo só para inimigos e armas (cenário fica em Blender + CC0); licença de material baixado continua sendo conferida (CC0, MIT, CC BY); publicar, enviar, pagar e criar conta continuam pedindo o sim do usuário.
- Bots novos (nenhum no Fable): [2] Programador de UI e HUD `agent-9ca20e64-ebcf-4563-924b-71f5f058ff40` (Claude Sonnet 5.5; P6, P7 e 4ª vaga); [2] Programador de Inimigos e Projéteis `agent-28df8b3d-657d-4045-8378-bd91d437afb0` (Gemini 4 Neon; atlas 3D de inimigo e sistema de projéteis); [2] Artista de Ambiente 3D `agent-2bf5fcc8-1acb-4e6e-9546-e6cd22131945` (Gemini 4 Neon; chão e arena em 3D, prova 3 até 03/12); [2] Animador 3D de Inimigos `agent-b9fdb7b6-28b6-4d8e-8c5c-5fb2d5c15e82` (Gemini 4 Neon; Corda-Curta e Tique). Skills locais instaladas neles (Godot sem janela, render de sprites 3D, pesos de rig, golpes 3D, assets livres).
- Tripo: Corda-Curta e Atirador gerados a partir das referências do Ilustrador (recortes), modelo + esqueleto de 78 ossos cada, 90 créditos (T11 a T14 em `production/CREDITOS.md`). GLB em `assets/art/concept/tripo-inimigos/`; folhas de 6 lados em `production/qa/tripo-inimigos/modelos-2026-12-01/`. Visto do chefe: os dois fiéis às referências; as costas do Atirador saíram quase pretas (pouco detalhe); o Corda-Curta veio inclinado para a frente (a referência é vista de cima).
- Ordem geral enviada a 11 bots (mensagem e2145bb8): tiros por inimigo e lista de armas (Game Designer, 02/12), desenhos de origem do Tique e do Vigia e folha de uniformidade (Diretor de Arte), novo orçamento de tamanho (Diretor Técnico, 02/12; proposta: alvo 80 MB, alerta 100 MB), Artista Técnico só em efeitos, Animador Técnico 3D com Atirador e Vigia, lista de polimento (Diretor Criativo e QA Lead, 03/12), limites do itch.io (Release Manager).
- Não conferido: esqueleto dos dois inimigos em movimento (pesos), saldo real do Tripo, limites atuais do itch.io.

### Pacote Web das 15:57 e lista de polimento (01/12/2026, chefe)
- Release Manager: `build/itch-vibejam/timerush-navegador.zip` 36.253.142 bytes (pck 26.706.776), exportado 15:56:59 com o herói da rodada 3 e a tela de escolha de carta ligada; suíte verde no export (GUT 314/314, combat_sim_check 217/217, audio_check 106/106, pacote_check ok); anterior em `build/itch-vibejam/antigo/`. Navegador sem janela: 0 erros de página, console, WebGL ou rede; 2 mortes com recomeço; 7 minutos de luta na sala 1 com o herói novo (90 fotos em E:\TIMERUSH-rascunhos-2026-12-01h\prova\).
- NÃO provado no navegador: tela de escolha de carta (o robô não limpou a sala 1), Hora Parada neste pacote, sonda de áudio. Conferido pelo chefe: zip com 9 entradas e a folha de fotos (herói novo visível na sala, robô parado junto a um pilar). A prova da tela de carta no navegador passou para o Programador de UI e HUD (junto com o P6, 03/12).
- Diretor Criativo e QA Lead: `production/polimento-lista.md` (17 itens em ordem de impacto, metas M1 "parece uma coisa só", M2 "eu sinto o golpe", M3 "eu leio a luta"; nunca cortar 1 uniformidade, 3 tiro próprio, 4 resposta ao golpe, 5 som) e `production/qa/regressao-2d-para-3d.md` (portão de 16 conferências por troca). Adotada como lista única. Correção do chefe: o nome TIMERUSH já é decisão do usuário.
- Nada publicado, sem commit.

### Ordem geral, primeiras respostas (01/12/2026, 16:25, chefe)
- Release Manager: limites do itch.io para jogo de navegador (https://itch.io/docs/creators/html5): 500 MB extraído no total, 200 MB por arquivo, 1.000 arquivos; hoje zip 36,25 MB, maior arquivo 39,5 MB (wasm), 9 arquivos.
- Programador Líder: donos de arquivo em `production/fase-2-ordem-de-trabalho.md` §8 (UI e HUD: `src/ui/*`; Inimigos e Projéteis: `melee_enemy.gd`, `ranged_enemy.gd`, `attack_tokens.gd`, `projectile.gd`, `combat_enemies.json`, `actor_sprite.gd`, `enemy.gd` menos os blocos de G e do `EnemyStatus`; Líder: `combat_world.gd`, `strike.gd`, `combat_room.gd`, `tower_run.gd`, `src/core/*`; G: `hora_parada.gd`, `src/boss/*`, `audio_director.gd`, `hero.gd`). Falta a confirmação de dois deles. O plano das cartas não muda com o 3D.
- Diretor de Arte: encomenda dos desenhos de origem em `production/pedidos-ilustrador/2026-12-02_origem-tique-vigia.md` (Vigia no Gemini, Tique no GPT; `tools/arte_origem3d.py --paisagem`); folha de uniformidade começa quando o Corda-Curta tiver atlas; visto em cada inimigo 3D. Avisado das folhas dos modelos.
- Artista Técnico: prova 2 do ambiente passada ao Artista de Ambiente 3D (`production/qa/ambiente-3d/PASSAGEM_para_artista_ambiente_3d.md`); o relevo no jogo não começou e pode não valer mais com o terreno em 3D; segue só em efeitos (5 cartas em captura).
- Diretor de Áudio: sons dos tiros esperam `design/inimigos-tiros.md` (Game Designer, 02/12); entrega em até 1 dia depois.
- Animador Técnico 3D: estava parado porque a pasta dos modelos ainda não existia quando leu; avisado do caminho, Atirador liberado.
- Faltam: Game Designer (tiros e armas, 02/12) e Diretor Técnico (orçamento novo, 02/12).

### Orçamento novo de tamanho e visto nos modelos dos inimigos (01/12/2026, 16:35, chefe)
- Diretor Técnico: `production/orcamento-cenario-3d.md` reescrito (antigo em `production/antigo/orcamento-cenario-3d_teto-14MB_2026-12-01.md`). Download do navegador: meta 80 MB, alerta 100 MB; `index.pck` até 150 MB; limites do itch 500 MB / 200 MB por arquivo / 1.000 arquivos. Divisão: motor 10,1; cenário 27; bonecos e armas 20; áudio 7; interface e cartas 5; efeitos 3; fontes 1,5; código 3. Memória de vídeo por sala até 256 MB, alerta 200 (hoje 121,8): cenário 96, bonecos e armas 80 (inimigo até 16, Vigia até 24), interface e efeitos 32. Regras: cor do cenário com perda; cor dos bonecos só com visto do Diretor de Arte; relevo sem perda; atlas; GLB do Tripo fora do pacote. Acima de ~60 MB, tela de carregamento com a cara do jogo. Ferramenta nova `tools/medir_pacote.py`.
- Conferido pelo chefe: `medir_pacote.py` no zip das 15:57: navegador baixa 36,19 MB, extraído 66,56 MB, 14 s a 20 Mb/s; fontes 7,9 MB (5 fontes Monaspace do console de teste LimboConsole), único grupo acima do teto. Pedido ao Release Manager e ao Programador Líder para tirá-las.
- Diretor de Arte, visto nos modelos do Tripo: Corda-Curta sim com 2 ajustes (endireitar o tronco inclinado 15 a 20 graus; escurecer o latão da chave 8%); Atirador sim com 1 conserto obrigatório (costas quase pretas, L 8,8 contra 23 da frente: clarear para ferro #4A4F5C com detalhes de latão, alvo L 18 ou mais). Nenhum precisa de desenho novo. Repassado aos dois animadores. Não conferido por ele: os GLB e os pesos.

## Tiros dos inimigos, armas no Tripo e moldura das cartas (01/12, 16:20)

- **Game Designer** entregou `design/inimigos-tiros.md`: 6 regras de leitura, o golpe de cada inimigo, as armas que merecem modelo 3D e a lista de polimento da jogabilidade (§6).
- **Decisão do chefe (§5):** Corda-Curta e Tique ficam sem tiro (o efeito é no golpe). Tiro de verdade: o Ponteiro de Besta do Atirador e, no Vigia, o anel da Badalada e as lâminas da Estocada. Se o usuário quiser tiro nos dois de perto, muda-se depois.
- **Único número mudado:** trava da Estocada do Vigia de 0,25 s para 0,35 s (com o Programador de Gameplay, com teste).
- **Armas no Tripo (chefe):** espada do herói e Ponteiro de Besta gerados por texto (T15 e T16, 50 créditos; total 290). Olhei as folhas de 6 lados: os dois servem como base; falta o visto do Diretor de Arte. O ponteiro veio inclinado (alinhar no Blender).
- **Diretor de Áudio:** 4 sons novos por amostra, sem IA e sem gasto: brecha do Corda-Curta, ponteiro que crava, estocada do Vigia que crava, esquiva no tempo certo. Estão no manifesto com o gancho "pendente"; `audio_check` 106/106. Falta: tique-taque do fim da Hora Parada (espera o sinal do Artista Técnico) e a ligação no jogo (Programador de Gameplay).
- **Programador de UI e HUD:** moldura da tela de oferta e das vagas pronta dois dias antes (P6). GUT 326 passam + 1 pendente antigo; `combat_sim_check` 217/217; fotos em `production/qa/evidence/oferta-cartas/rodada-6-moldura-final/`. Só "Badalada Dupla" tem ilustração; as outras 11 mostram a reserva (ícone do naipe). "Golpe em Eco" ainda aparece com o código no lugar do nome (falta o texto, do Líder de Localização). Falta o visto do Programador Líder e a prova no navegador.
- **Programador Líder** repassou os itens de código do polimento ao Programador de Gameplay e ao de UI; arte, som e animação (G1, E1, H2, E2, G5) ficam com o chefe.
- Não conferido: nada disso jogado à mão; sons novos não tocam no jogo ainda; armas sem visto do Diretor de Arte.

## Pacote do navegador sem as fontes do console (01/12, 16:11)

- **Release Manager:** `build/itch-vibejam/timerush-navegador.zip` passou de 36.253.142 para **28.766.026 bytes** (pck 19.221.364). Saíram só as 5 fontes Monaspace do console de teste; o console continua, com a fonte padrão. Originais em `production/release/antigo/`; pacote anterior em `build/itch-vibejam/antigo/`.
- **Programador Líder:** o console não pode sair inteiro (é autoload e outras peças dependem dele); `pacote_check` ok.
- Conferido pelo chefe: tamanho do zip e `tools/medir_pacote.py` (dentro da meta de 80 MB; fontes 0,35 MB; maior arquivo é o atlas do herói, 3,67 MB).
- Prova do Release Manager no navegador sem janela: título, sala, golpe, 0 erros. Não provado: abrir o console com a crase no navegador; tela de carta no navegador. Nada publicado, sem commit.

## Visto do Diretor de Arte nas armas (01/12, 16:17)

- **Espada do herói v1: refazer.** Curta e larga (parece adaga), ouro vivo (proibido em arma; latão é #B8862F), pedra azul que não existe na capa, ciano pintado na lâmina. Enquanto não vem a nova, fica a espada do atlas atual.
- **Ponteiro de Besta v1: serve com ajuste.** Forma certa; ferro mais claro (#4A4F5C, luz #6B7285), latão escuro #8A6A2A, cauda lisa no lugar do adorno, nada mais claro que #B9B2A0.
- **Chefe:** refiz os dois no Tripo com o texto do Diretor de Arte (T17 e T18, 50 créditos; total 340). As v1 foram para `assets/art/concept/tripo-inimigos/antigo/` e as folhas para `production/qa/tripo-inimigos/modelos-2026-12-01/antigo/`.

## Armas v2 geradas e ajustadas pelo chefe (01/12, 16:25)

- Tripo devolveu as duas (modelos `01a2330a-d65b-752a-8652-c3634ec443a2` espada, 28.932 triângulos; `01a2330a-cdbb-79e4-bf74-ca00ec55cbc9` ponteiro, 19.222 triângulos).
- A espada veio longa e fina como a da capa, mas com a lâmina azul, um losango ciano na base e grossa como uma barra. O ponteiro veio reto e simples, mas quase preto.
- Ajuste no Blender sem janela (`production/qa/tripo-inimigos/ferramentas/ajusta_arma.py`): lâmina afinada só abaixo da guarda (espessura 0,093 → 0,030 do comprimento), azul da lâmina levado para aço claro, ouro para latão; ferro do ponteiro clareado (mediana 0,09 → 0,36, base #4A4F5C) e latão escurecido.
- Arquivos: `assets/art/concept/tripo-inimigos/espada_heroi_modelo_v2_ajustado.glb` e `ponteiro_atirador_modelo_v2_ajustado.glb` (os brutos `_tripo_v2_meshopt.glb` ficam ao lado). Folhas `*_v2_ajustado_folha_6_lados_2700x630.png` em `production/qa/tripo-inimigos/modelos-2026-12-01/`.
- Pedido o segundo visto ao Diretor de Arte. Nada entra no jogo antes dele. Não conferido: leitura no tamanho do jogo e em 16 direções.

## Segundo visto das armas, ajuste final e tela de carta no navegador (01/12, 16:45)

- **Diretor de Arte (2º visto):** espada e ponteiro v2 servem com ajuste pequeno. Espada: latão menos amarelo (#B8862F), lâmina sem estourar (teto #DCE6F2), ponta reta sem ombros. Ponteiro: haste 1,5x mais grossa, farpas limpas e simétricas. **O atlas do herói só muda depois dos inimigos**, com a espada como peça separada presa no osso da mão.
- **Chefe:** ajustes feitos no Blender sem janela (`production/qa/tripo-inimigos/ferramentas/ajusta_arma.py`). A cabeça do ponteiro foi trocada por uma peça limpa feita no Blender (a malha do Tripo não alisava); cauda e argola são as do Tripo. Arquivos que valem: `assets/art/concept/tripo-inimigos/espada_heroi_modelo_v2_ajustado2.glb` e `ponteiro_atirador_modelo_v2_ajustado2.glb`; folhas `*_v2_ajustado2_folha_6_lados_2700x630.png`. Os `_v2_ajustado` foram para `antigo/`. Sem gasto novo. Pedido o visto final; o Animador Técnico 3D já pode renderizar o ponteiro em 16 direções (04/12).
- **Programador de UI e HUD:** tela de carta provada no navegador, no pacote de teste (`build/web-teste-ui/`): sala 1 limpa, 3 cartas, escolha por teclado e por clique, carta na vaga, 0 erros. Pausa agora escurece a cena e esconde o texto de abertura. GUT 339 + 1 pendente antigo; `combat_sim_check` 217/217. Fotos em `production/qa/evidence/oferta-cartas-web/rodada-1/` e `production/qa/evidence/pausa-limpa/rodada-1/`.
- Entrou `src/ui/web_test_hook.gd` (gancho de teste, só liga no pacote de teste). O Diretor Técnico decide na revisão se ele pode ficar no pacote do jam; depois o Release Manager exporta de novo e a prova roda no pacote do jam.
- Não provado: a tela de carta no pacote exato do jam; a luta da sala 1 por robô no navegador (o gancho mata os inimigos); as armas no tamanho real do jogo.

## Armas aprovadas pelo Diretor de Arte (01/12, 16:50)

- **Espada `espada_heroi_modelo_v2_ajustado2.glb`: serve.** Conferir no jogo, com luz chapada, se o latão fica perto de #B8862F; se parecer ouro, baixar o valor da textura. Entra no herói só depois dos inimigos, como peça separada.
- **Ponteiro `ponteiro_atirador_modelo_v2_ajustado2.glb`: serve, com conferência.** Na folha de 16 direções do Animador Técnico 3D, a face larga da cabeça fica virada para a câmera e a cabeça tem de ler como seta no tamanho real; se sumir, alargar a cabeça no eixo fino em ~30%.

## Pacote do jam das 16:28 com o gancho de teste desligado (01/12)

- **Diretor Técnico:** o gancho `src/ui/web_test_hook.gd` fica no pacote do jam. Só liga com a feature "teste_web", que entra na exportação; o jogador não consegue ligar por página, console ou URL. Regra nova: o Release Manager confere a cada pacote que o preset do jam não tem "teste_web" e anota junto da medida.
- **Release Manager:** exportado 16:28:16; zip 28.773.855 bytes, pck 19.227.260; GUT 340/340, `combat_sim_check` 217/217, `audio_check` 106/106, `pacote_check` ok; dentro da meta de 80 MB. Anterior em `build/itch-vibejam/antigo/`. Nada publicado, sem commit.
- **Programador de UI e HUD:** roda a prova da tela de carta no pacote do jam ("--modo jam") e entrega junto com o P7a (04/12).
- Conferido pelo chefe: tamanho e hora do zip; preset Web sem "teste_web".

## Gancho de teste provado desligado no pacote do jam (01/12, 17:00)

- **Programador de UI e HUD:** no zip do jam das 16:28 o arquivo do gancho está no pck, mas não liga: depois de 25 s de partida no navegador sem janela, os dois comandos de teste não existem na página; 0 erros. Evidência em `production/qa/evidence/oferta-cartas-web/jam-novo-com-gancho-inerte/`.
- Continua não provado no pacote do jam: a tela de carta aberta depois de uma sala limpa de verdade (no pacote de teste ela funciona). Só se prova jogando à mão ou com um robô que vença a sala 1.
- P7a (ícones de estado) começa depois do EnemyStatus do Programador Líder (03/12).

## Efeitos visuais das 5 cartas prontos na cópia (01/12, 17:10)

- **Artista Técnico:** efeitos de Mão Ligeira (fio laranja no corte), Passo Duplo (rastro laranja), Badalada Dupla (anel roxo que fecha até o eco), Lâmina Corroída (pinos e clarão verdes, número) e Badalada Muda (contorno ciano e ícone de pausa). Mais: vaga do HUD que acende e brilho da carta escolhida. Tudo desenhado pelo motor, sem imagem nova, sem IA, 0 créditos.
- Custo: 0,14 a 0,44 ms de CPU por quadro, pico abaixo de 0,9 ms. `arte_qc --tela` 28/28; GUT 314/315 (1 pendente antigo); `combat_sim_check` 217/217, na cópia.
- **Conferido pelo chefe:** quadros dos GIFs nos picos de cada efeito. Funcionam e não tapam o aviso vermelho; são discretos de propósito (regra do Diretor de Arte). Um defeito: o ícone de pausa fica em cima do "!" do inimigo (vai para o P7a do Programador de UI e HUD).
- **Próximo:** Programador Líder aplica o patch do motor até 02/12; Programador de UI e HUD aproveita a proposta do HUD e da oferta até 04/12. Nada está no jogo oficial ainda.
- Não conferido: tempo na GPU; anel roxo cruzando um aviso; as 7 cartas novas.
- Fila do Artista Técnico: G1 e E1 até 03/12; H2 e E2 até 04/12; efeitos do Corda-Curta e do Tique até 05/12; do Atirador e do Vigia até 06/12.

## Atirador 3D e ponteiro em 16 direções entregues (01/12, 16:45 de verdade)

- Correção de hora: os títulos acima marcados de 16:45 a 17:10 foram escritos com hora estimada; tudo aquilo aconteceu entre 16:20 e 16:41.
- **Animador Técnico 3D:** Atirador com pesos consertados, costas clareadas, 6 animações (46 quadros, se + ne), atlas 896x716 (3,06 MB de vídeo), em `production/qa/tripo-inimigos/atirador/`. Ponteiro em 16 direções em `production/qa/tripo-inimigos/ponteiro/` (`proj_ponteiro_atlas_unico`, quadros d00..d15, 72 px), já passado ao Programador de Inimigos e Projéteis. Nada oficial trocado.
- **Conferido pelo chefe:** folhas olhadas; `arte_qc` passa nos dois atlas. Ponteiro: lê como seta em todas as direções. Atirador: **ainda abaixo do desenho de hoje** (costas chapadas, frente mais escura e magra, pose de mira dura, pés deslizam). Não mostrado ao usuário.
- **Próximo:** Diretor de Arte dá a lista de ajustes do Atirador e confirma o ponteiro; Animador Técnico 3D faz o G5 enquanto isso; o Vigia espera o desenho de origem (Ilustrador Gemini, rotina das 16:50).
- Não conferido: atlas do Atirador dentro do jogo, testes com ele, luz real da sala.

## Ajustes do Atirador, vaga acesa e texto que falta (01/12, 16:55)

- **Diretor de Arte, Atirador 3D: serve com ajuste, sem refazer no Tripo.** Ordem: (a) pose de mira com as duas mãos na besta, joelhos dobrados, tronco girado; (b) costas com desenho na textura (ombreiras, cinto, costura, aro de latão na cabeça); (c) disco do mostrador pintado na cabeça; (d) teto do latão em #A8803A e ferro da frente mais claro (#5A6070 / #6B7285); (e) passada 20% mais curta e pé travado; (f) 2 últimos quadros da morte diferentes. Lista passada ao Animador Técnico 3D, prazo 03/12. Não mostrar ao usuário antes do sim do Diretor de Arte.
- **Diretor de Arte, ponteiro em 16 direções: serve**, com a haste no máximo em #8A92A6; regerar o atlas, sem folha nova.
- **Programador de UI e HUD:** vaga do HUD acende na cor do naipe por 0,35 s quando a carta age; carta escolhida brilha na cor do naipe (0,45 s). GUT 348 + 1 pendente antigo; `combat_sim_check` 217/217, já com o patch dos efeitos que o Programador Líder aplicou. Fotos em `production/qa/evidence/oferta-cartas/rodada-7-brilho/`. Não conferido: o brilho em movimento.
- **Programador de Gameplay:** sem objeção à linha `trail_color` em `hero.gd`; avisei o Programador Líder e o de Ferramentas e Testes para não se sobrescreverem.
- **Líder de Localização:** pedido o texto de "Golpe em Eco" e das cartas novas nos locales, com teste, até 02/12.

## Textos das cartas nos locales (01/12, 16:50)

- **Líder de Localização:** em `locales/ui.csv` (pt e en): Golpe em Eco, Badalada Rápida, as 5 cartas novas, a vaga de combo e os 4 combos. Teste novo `tests/unit/test_locales_cartas.gd` (falha se carta do `cards.json` ficar sem nome ou descrição).
- **Conferido pelo chefe:** as chaves estão no arquivo; os `.translation` estavam velhos (15:49), então reimportei sem janela (agora 16:45); GUT 352 testes, 351 passam, 1 pendente antigo.
- Falta: revisão do português pela Narrativa (pedida para 02/12); foto da tela de oferta com o texto novo; as 5 cartas novas e os combos ainda não estão no `cards.json`, então o teste não os cobre e os números deles vêm do documento do Game Designer.

## Revisão da Narrativa nos textos das cartas (01/12, 17:00)

- **Diretor de Narrativa:** 47 textos mudados (pt e en) em 26 linhas de `locales/ui.csv`, só em `card.*` e `combo.*`; nenhum número mudou, fora o raio "1,8 U" do Passo em Eco, que saiu do texto (unidade interna). Todos cabem em até 4 linhas a 24 px. Nomes em inglês trocados: Perfect Instant → Split Second, Shard → Shatter. Anterior em `locales/antigo/ui_2026-12-01_antes-revisao-narrativa.csv`.
- **Chefe:** aceitei a sugestão de unificar a palavra: Lâmina Corroída agora diz "até 5 pilhas" (antes "até 5 vezes"), pt e en, 3 níveis. Anterior em `locales/antigo/ui_2026-12-01_antes-pilhas.csv`. Reimportado sem janela e GUT rodado.
- Falta: foto da tela de oferta com os textos novos.

## G5: preparo do golpe em 8 direções entra no jogo (01/12, 17:05)

- Correção da nota acima: a troca "até 5 vezes" → "até 5 pilhas" na Lâmina Corroída já estava no `ui.csv` quando fui aplicar (alguém do time fez antes); a minha troca não mudou nada. A cópia que guardei chama-se `locales/antigo/ui_2026-12-01_copia-do-chefe-ja-com-pilhas.csv`. GUT depois disso: 352 testes, 351 passam, 1 pendente antigo.
- **Animador Técnico 3D, G5:** o herói não fica virado para o mouse no 1º quadro do golpe: só há 2 vistas mais espelho, e o erro chega a 61° (leste/oeste), 53° (norte), 29° (sul). Prova pronta: quadros de preparo re-renderizados em 5 vistas (8 direções com espelho), `production/qa/tripo-heroi/v2-jogo-2026-12-01/g5/` (atlas de 50 quadros, 2032x488, `arte_qc` passa, ~2,9 MB líquidos de vídeo). Ativo e recuperação continuam em 4 desenhos (o golpe inteiro em 8 vistas custaria ~12 MB, estimativa dele).
- **Decisão do chefe:** entra no jogo. Código em `actor_sprite.gd` com o Programador de Inimigos e Projéteis, com reserva, teste e foto dentro do jogo, até 04/12.
- **Ponteiro:** teto de cor aplicado (nenhum pixel acima de #B9B2A0), `arte_qc` passa; atlas anterior em `ponteiro/atlas/antigo/`.
- Não conferido: o preparo novo dentro do jogo e a passagem do preparo para o ativo em movimento.

## Efeitos das 5 cartas no jogo oficial (01/12, 17:10 de verdade)

- **Programador Líder:** aplicou `src/vfx/card_fx.gd`, os 3 arquivos do diff e o bloco "cartas" do `vfx_jam.json` ("enabled": false desliga). Dois consertos dele na revisão: o efeito usava o sorteio global e mudava a luta (com carta, a mesma semente dava outra luta), agora tem sorteio próprio; e o nó do efeito não fica mais órfão. Teste novo `tests/unit/test_card_fx.gd` (5).
- Suíte dele: GUT 351 de 352 (1 pendente antigo), `combat_sim_check` 217/217, `audio_check` 106/106, pacote ok. O chefe rodou o GUT depois, com os textos novos: 351 passam, 1 pendente.
- Pendente (anotado em `production/fase-2-ordem-de-trabalho.md` §7.2c): o efeito passa a ouvir os sinais do contrato entre 03 e 05/12; o anel do eco precisa pausar na Hora Parada.
- Pedido ao Release Manager um pacote novo do navegador com efeitos, vaga acesa, brilho e textos.

## Pacote do navegador das 17:07 (01/12)

- **Release Manager:** `build/itch-vibejam/timerush-navegador.zip` 28.798.302 bytes (pck 19.260.088), com efeitos das 5 cartas, vaga que acende, brilho e textos revisados. Preset do jam sem "teste_web". `combat_sim_check` 217/217, `audio_check` 106/106, `pacote_check` ok. Anterior em `build/itch-vibejam/antigo/`.
- Prova sem janela: no jam, título, sala, golpe, 2 mortes e recomeço, 0 erros; no pacote de teste (mesmo código), tela de oferta por teclado e por clique, 0 erros, "Golpe em Eco" com o nome e a descrição certos. Fotos copiadas para `production/qa/evidence/oferta-cartas-web/rodada-2-pacote-17h07/`.
- **Conferido pelo chefe:** tamanho e hora do zip; foto da oferta; GUT rodado de novo: 352 testes, 351 passam, **1 continua pendente** (o Release Manager escreveu "351/351 sem pendente"; a contagem certa é esta).
- Não provado: vaga acesa e efeitos das cartas em movimento no navegador; tela de carta depois de uma sala vencida de verdade no pacote do jam. Nada publicado, sem commit.

## Atirador 3D, versão 2 (01/12, noite)

- **Animador Técnico 3D:** lista do Diretor de Arte feita numa rodada: mira com duas mãos, costas desenhadas, mostrador pintado, cores no teto, passada menor, morte com 2 quadros finais diferentes. Atlas novo 488x1236 em `production/qa/tripo-inimigos/atirador/render/atlas/` (anterior em `antigo/`); `arte_qc` passa. Não feito: trava de pé (ainda desliza). A mão de apoio é a direita, porque a besta está presa na esquerda. Mediana de L das costas 32,7 (pedido ~28).
- **Conferido pelo chefe:** folhas v2. Melhorou (mostrador, costas, cor), mas a figura segue magra e de pernas quase retas; a de hoje tem mais massa e uma investida que lê melhor. Pode ser limite do modelo (gerado de um recorte, sem desenho de origem em pose aberta).
- Pedido ao Diretor de Arte: serve, mais uma rodada ou modelo novo a partir de um desenho de origem. Sem mostrar ao usuário até o sim dele. Nada oficial trocado.

## 01/12/2026, 17:40 — Atirador aprovado, Tique e Vigia por texto, bots destravados

- **Atirador 3D v2: visto do Diretor de Arte = SIM** para entrar no jogo como modelo 3D de uniformidade. Mão direita de apoio aceita; costas aceitas. Dois consertos leves: esquentar o ferro da frente (feito, ver abaixo) e trava de pé (baixa prioridade, não feita). Pedido novo de desenho de origem do Atirador em pose aberta: `production/pedidos-ilustrador/2026-12-02_origem-atirador-pose-aberta.md` (baixa prioridade).
- **Atirador v3 (ferro quente), Animador Técnico 3D:** atlas oficial regerado em `production/qa/tripo-inimigos/atirador/render/atlas/` (base #565560, sombra #484650, luz #6B7285 só no quinto mais claro; anterior em `render/atlas/antigo/*_v2_antes_do_ferro_quente.*`); alternativa mais quente em `render/atlas_alt_ferro_mais_quente/` (base #5C5658). As duas passam no `arte_qc`. Folhas: `provas/folha_1x_todas_v3.png` e `folha_1x_todas_v4_alt_quente.png`. O Diretor de Arte escolhe; sem resposta, fica a v3. Dados para o programador na seção 10 do `RELATORIO_atirador.md`. **Não conferido: o atlas dentro do jogo.**
- **Desenhos de origem do Vigia e do Tique não existem:** os dois ilustradores estão parados por limite de uso do provedor (Ilustrador Gemini e Ilustrador do GPT, este com 15 mensagens na fila). Por isso o chefe tentou **texto para modelo** no Tripo (liberado para inimigos):
  - **Tique (T20):** besouro pintado de 6 patas. Ajustado pelo chefe com `production/qa/tripo-inimigos/ferramentas/ajusta_tique.py`: chave cortada da cabeça e posta em pé no meio do casco, toco removido, duas mandíbulas pequenas, bicho deitado (casco +Z, cabeça -Y, comprimento 1), cor levada para latão escuro (teto de valor 0,56). Candidato: `assets/art/concept/tripo-inimigos/tique_modelo_texto_v1_ajustado2.glb` (bruto ao lado: `tique_modelo_tripo_texto_v1_meshopt.glb`). Folhas em `production/qa/tripo-inimigos/modelos-2026-12-01/tique_texto_v1_*`. Defeitos conhecidos: manchas roxo-azuladas no casco, patas quase pretas, mandíbulas simples.
  - **Vigia v1 (T19):** boneco fino de arame; descartado. **Vigia v2 (T21):** corpo pesado e ferro azulado certos, mas cabeça pequena, lâminas nas duas mãos, haste do pêndulo saindo das costas e sem chave gigante: não é o desenho pedido. Folhas em `modelos-2026-12-01/vigia_texto_v1_*` e `vigia_texto_v2_*`; os GLB ficam em `E:\TIMERUSH-rascunhos-chefe	ripo-inimigosigia_texto_v1` e `vigia_texto_v2`.
  - Pedido de visto ao Diretor de Arte (mensagem 78d09f33): Tique sim/não; Vigia v2 serve de base com conserto no Blender ou espera o desenho.
  - Ferramenta nova de medida: `production/qa/tripo-inimigos/ferramentas/analisa_malha.py` (ilhas e fatias de um GLB).
- **Bots novos estavam parados e foram destravados:** Programador de Inimigos e Projéteis, Animador 3D de Inimigos e Artista de Ambiente 3D foram criados sem modelo de reserva; com o limite de uso do Gemini, as mensagens ficaram presas (13, 4 e 3 na fila). O chefe configurou a reserva automática dos três conforme a regra do usuário: Gemini 4 Hydrogen e depois Claude Sonnet 5.5 (nunca Fable). Em minutos os dois primeiros responderam.
  - **Programador de Inimigos e Projéteis:** plano em `production/inimigos-3d-e-tiros-plano.md`; 1ª peça `src/ai/enemy_atlas.gd` + `tests/unit/test_enemy_atlas.gd` (9 testes). Conferido pelo chefe: **GUT 361 testes, 360 passam, 1 pendente** (eco na Hora Parada). Pendente: gancho de reserva de 7 linhas em `src/gameplay/actor_sprite.gd` espera o OK do Programador Líder (pedido 2c8f3afa); tiros até 06/12.
  - **Animador 3D de Inimigos:** plano do Corda-Curta em `production/qa/tripo-inimigos/plano_cordacurta.md` (54 quadros, 2 lados, osso novo "Chave", pivô do JSON [128,238]); ainda não conferiu pesos nem movimento.
  - **Artista de Ambiente 3D:** ainda sem resposta.
- Lição para o chefe: ao criar bot, configurar na hora os modelos de reserva.

## 01/12/2026, 17:50 — Vistos do Diretor de Arte, gancho do atlas, tiro do Atirador

- **Atirador, cor do ferro (Diretor de Arte):** fica a alternativa quente (base #5C5658). O chefe trocou: `render/atlas/` agora tem a quente; a v3 foi para `render/atlas/antigo/*_v3_antes_da_escolha_quente.*`. `arte_qc` passa.
- **Tique por texto (Diretor de Arte): SIM COM CONSERTOS**, sem esperar o desenho. Consertos a-e feitos pelo chefe com `production/qa/tripo-inimigos/ferramentas/ajusta_tique_v3.py` (parte do GLB bruto): chave curta e grossa com cabeça em aro achatado, patas de ferro 1,5x mais grossas, casco e peitoral em 3 tons de latão com tinta, 2 rebites de cobre, cúpula 15% mais baixa, barriga cinza neutro. Modelo: `assets/art/concept/tripo-inimigos/tique_modelo_texto_v1_ajustado5.glb` (79.782 triângulos; `ajustado2` em `antigo/`). Folhas: `production/qa/tripo-inimigos/modelos-2026-12-01/tique_texto_v1_ajustado5_folha_6_lados_2700x630.png` e `tique_texto_v1_ajustado5_jogo_1x_e_4x.png` (câmera do jogo, 54 a 59 px de largura). Desvio avisado: cabeça da chave com ~23% do comprimento do corpo (o pedido de 2x a haste dava 6 px e não lia). Espera o visto final (mensagem 6e25eeff). O jogo não tem arte do Tique hoje (a cena não usa textura). Animação combinada: rig simples (corpo + 6 patas de 2 ossos), andar em tripé.
- **Defeito de ferramenta achado:** o acabamento de `tools/blender/boneco_3d_para_tiras.py` vira azul vivo (0,0,239) em pixel quase preto na sombra (23 a 50 pixels por direção no Tique). Avisado ao Artista Técnico, baixa prioridade.
- **Vigia por texto (Diretor de Arte): a 2ª tentativa SERVE DE BASE**, com conserto no Blender (braço direito vira pêndulo, braço esquerdo com cubo e duas lâminas, cabeça 1,5x, chave gigante nas costas, cor para ferro). Passado ao **Animador Técnico 3D** (mensagem 2d19f5c0): folha de 6 lados até 03/12, GLB em `assets/art/concept/tripo-inimigos/vigia_modelo_texto_v2_ajustado.glb`; base em `vigia_modelo_tripo_texto_v2_meshopt.glb`. Ponto de decisão do Diretor de Arte em 05/12: se não ler como Vigia, muda para modelo por imagem.
- **Gancho de reserva do atlas (Programador Líder):** aplicado em `src/gameplay/actor_sprite.gd` com 2 mudanças (função `_vetted()`; o herói fica de fora). Teste `tests/unit/test_actor_sprite_atlas_hook.gd`. Divisão de arquivos aceita (§8 da ordem de trabalho). A regra G5 só entra depois de o atlas `char_heroipreparo` ser aprovado e ir para `assets/art/characters`.
- **Tiro do Atirador (Programador de Inimigos e Projéteis):** lógica feita em `src/gameplay/projectile.gd` + `assets/data/enemy_projectiles.json` + `tests/unit/test_projectile.gd` (crava no pilar 0,5 s, cai no fim do alcance, só o voo fere, pausa na Hora Parada; 60 e 144 qps). Relatado por ele: GUT 379 de 380 (1 pendente), combat_sim_check 217/217, audio_check 106/106. **O chefe conferiu antes dessa entrega: GUT 370 testes, 369 passam, 1 pendente.** Falta: desenho do ponteiro 3D ligado ao tiro, som de cravar ligado pelo Programador de Gameplay, efeitos de golpe do Corda-Curta e do Tique, foto do tiro.
- **Tarefa nova ao Programador de Inimigos e Projéteis (mensagem 0f1369c0):** Atirador 3D dentro do jogo com fotos sem janela em `production/qa/evidence/atirador-3d-no-jogo/rodada-1/`, portão `production/qa/regressao-2d-para-3d.md`, ponteiro 16 direções no tiro. O chefe olha as fotos antes de mostrar ao usuário.

## 01/12/2026, 18:00 — Tique aprovado; gancho do atlas sem dono

- **Tique 3D: visto do Diretor de Arte = SIM** (em cima do `ajustado5`), com 3 condições antes do atlas final: (1) nenhum pixel azul vivo (B−R > 40 com R < 60) no atlas; (2) olhos em âmbar apagado #8A6A2A, cobre só em 2 rebites do peitoral; (3) tentar a cabeça da chave girada 35°, e deixar como está se estragar se/ne/s.
- O chefe aplicou (2) e testou (3): com 35° a chave aparece de lado (e) mas vira palito em se, que o jogo usa; **ficou 0°**. Versão final: `assets/art/concept/tripo-inimigos/tique_modelo_texto_v1_ajustado7.glb` (79.794 triângulos; `ajustado5` em `antigo/`). Folhas: `production/qa/tripo-inimigos/modelos-2026-12-01/tique_texto_v1_ajustado7_folha_6_lados_2700x630.png` e `tique_texto_v1_ajustado7_jogo_1x_e_4x.png`. Medido na folha 1x: 0 pixel azul vivo; 0 a 4 pixels de vermelho vivo por direção (os rebites de cobre depois da luz do acabamento): conferir no atlas final.
- Próximo do Tique: Animador 3D de Inimigos (rig simples de corpo + 6 patas, andar em tripé), depois do Corda-Curta.
- **Gancho de reserva do atlas: hoje NÃO está no código.** O Programador Líder e o Programador de Inimigos e Projéteis aplicaram e desfizeram, cada um esperando o outro. Conferido pelo chefe às 17:55: `src/gameplay/actor_sprite.gd` sem `EnemyAtlas`/`_vetted`; o teste do gancho está em `tests/unit/antigo/`. **Decisão do chefe:** quem aplica é o Programador de Inimigos e Projéteis (dono do arquivo), com a mudança do Líder (o herói fica de fora da conferência); o Líder revisa depois.

## 01/12/2026, 20:35 — Vigia pelos desenhos; Atirador 3D no jogo; chão e arena 3D

(O chefe ficou parado das 18:00 às 20:30 por limite de uso do provedor; o time seguiu.)

- **Vigia, desenhos de origem (Ilustrador Gemini):** frente e costas aprovados pelo Diretor de Arte para o Tripo (`assets/art/concept/tripo-origem/vigia_frente_origem_gemini.png`, `vigia_costas_origem_gemini.png`; `arte_origem3d` passa).
- **Vigia no Tripo por multivista (T22, 25 créditos; total 440):** `assets/art/concept/tripo-inimigos/vigia_modelo_tripo_multivista_v1_meshopt.glb` (146.748 triângulos, sem esqueleto); folha `production/qa/tripo-inimigos/modelos-2026-12-01/vigia_multivista_v1_folha_6_lados_2700x630.png`. Segue o desenho de frente, de costas e de três quartos. Defeitos vistos pelo chefe: cabeça virou tambor fundo, peso do pêndulo em cilindro grosso, lâminas grossas, corpo fino de perfil.
- **Vigia por texto consertado (Animador Técnico 3D, 19:16):** `vigia_modelo_texto_v2_ajustado.glb` e folha `vigia_texto_v2_ajustado_folha_6_lados_2700x630.png`. Fica como o segundo candidato. Pedido ao Diretor de Arte escolher (mensagem 45328feb). Esqueleto só depois do visto final.
- **Atirador 3D no jogo (Programador de Inimigos e Projéteis):** atlas em `assets/art/characters/char_atirador_atlas_unico.*` (0,65 MB), gancho `_vetted` ativo em `src/gameplay/actor_sprite.gd` (herói de fora), ponteiro em 16 direções em `assets/art/projectiles/` ligado ao tiro, com reserva. Fotos: `production/qa/evidence/atirador-3d-no-jogo/rodada-1/`. Também: sorteio do lado de strafe com RNG próprio (`tests/unit/test_enemy_strafe_seed.gd`). **Conferido pelo chefe às 20:33: GUT 386 testes, 385 passam, 1 pendente.**
- **Conferência do chefe nas fotos do Atirador no jogo:** tamanho, pés e contorno batem com o 2D; mas o 3D perde a marca do boneco (cabeça sem o disco de latão, corpo cinza claro, costas viram mancha cinza). **Não mostrado ao usuário como melhoria.** Dúvida levada ao Diretor de Arte (mesma mensagem). Portão `production/qa/regressao-2d-para-3d.md` pedido ao QA Lead (mensagem 9c89f802).
- **Conserto do azul vivo (Artista Técnico):** `tools/blender/boneco_3d_para_tiras.py` ganhou teto por canal; anterior em `tools/blender/antigo/`; relato em `production/qa/tripo-inimigos/modelos-2026-12-01/conserto_azul_boneco_3d_para_tiras.md`.
- **Tique:** passado ao Animador 3D de Inimigos para depois do Corda-Curta (mensagem 6b2bdc25; rig simples, andar em tripé, prazo 06/12).
- **Ambiente 3D, prova 3 (Artista de Ambiente 3D):** chão da casa, arena do mostrador, pilar e peso em 3D; `production/qa/ambiente-3d/prova3/relatorio_prova3.md`, peças em `assets/art/environment/prova3d/`, 28 fotos lado a lado. 4 portas medidas passam; 0 créditos; 0 janelas. Opinião dele: arena muito melhor; chão da casa empata (mais liso e azulado). Espera o visto do Diretor de Arte. O gancho do mostrador só existe na cópia de teste; o oficial precisa do Programador Líder. Não conferido: navegador, combate jogado, aviso vermelho sobre o relevo.

## 01/12/2026, 20:45 — Decisões do Diretor de Arte: Vigia A, Atirador volta para cor

- **Vigia:** fica o modelo feito pelos desenhos (multivista); o por texto consertado vira reserva. Consertos a–f no Blender (cabeça em disco a 35% da profundidade com fundo de ferro e 6 rebites; peso em lente; 2 lâminas finas; torso mais fundo, 0,38–0,40 da altura; braços a 25–30°; cores no teto). Passado ao Animador Técnico 3D (folha até 03/12; saída `assets/art/concept/tripo-inimigos/vigia_modelo_multivista_v1_ajustado.glb`). Visto final antes do esqueleto. Ponto de 05/12 mantido.
- **Atirador 3D no jogo: NÃO como está.** Rodada de cor (só textura): ferro base #4A4F5C, L mediano ~30 na frente e ~27 nas costas; latão #8A6A2A em cabeça (aro/disco), ombreiras, cotovelos, joelhos, cinto, botas, 8–12% dos pixels; costas com aro, cinto e costura. Passado ao Animador Técnico 3D como prioridade 2. Depois: captura nova no jogo e visto do Diretor de Arte na imagem real. **Não mostrar ao usuário até lá.** Enquanto isso o jogo de trabalho usa o atlas atual (apagado); o pacote do navegador não foi regerado.

## 01/12/2026, 20:40 — G5 entregue no jogo (preparo do golpe do herói em 8 direções)

- **Programador de Inimigos e Projéteis:** o preparo do golpe em 8 direções (5 vistas + 3 espelhos) está em `src/gameplay/actor_sprite.gd`, com volta automática para o atlas oficial se o arquivo faltar. Atlas `assets/art/characters/char_heroipreparo_atlas_unico.*`. Cópia do código antigo em `src/gameplay/antigo/actor_sprite_antes_do_g5_2026-12-01.gd.txt`.
- Teste `tests/unit/test_hero_g5_preparo.gd` (6/6). A rodada geral do chefe das 20:33 (386 testes, 385 passam, 1 pendente) já incluía esse código.
- Fotos sem janela: `production/qa/evidence/heroi-g5-preparo/rodada-1/` (mosaico `00-mosaico-g5-no-jogo.png`). O chefe olhou o mosaico: o herói vira para a mira nas 8 direções.
- Entregue antes do prazo (era 04/12). Pedido o visto do Diretor de Arte sobre a passagem do preparo para o golpe.
- Não conferido: sensação com mouse e teclado de verdade, navegador (`opengl3_angle`) e pacote web (o pacote das 17:07 não tem isso).

## 01/12/2026, 20:45 — Corda-Curta 3D rodada 1 devolvida; Ilustrador Gemini volta às cartas

- **Animador 3D de Inimigos:** Corda-Curta 3D pronto como prova (54 quadros, 2 lados, atlas 624x988, 0,88 MB com o relevo, `arte_qc` passa, 0 créditos), em `production/qa/tripo-inimigos/cordacurta/`. Atlas do jogo não foi trocado.
- **Chefe olhou as folhas 3x (hoje × novo): não entra ainda.** Perde para o desenho de hoje: tronco tombado no lado da frente, lado das costas ilegível, braço e garra finos, cor laranja e chapada, aviso e acerto fracos, chave vira risco quando fica de perfil. Lista de 7 consertos mandada; rodada 2 até 03/12, depois visto do Diretor de Arte. Pivô decidido: 128,238.
- Não mostrado ao usuário (abaixo do desenho atual).
- **Ilustrador Gemini:** cota voltou. Não faz o Tique (já aprovado por modelo de texto); retoma as 4 cartas que faltam do lote 1.
- Tique: animação continua para até 06/12, depois da rodada 2 do Corda-Curta.

## 01/12/2026, 20:50 — G5: sim com consertos; plano do Tique aceito

- **Diretor de Arte, G5:** sim com consertos. Fica no jogo. Fraco em SE, S e SO (herói de frente com a espada caída; em SE vira as costas para a mira ao entrar no preparo); NE com a ponta da espada baixa; falta ver se o golpe termina com a lâmina na linha da mira. Ele só viu SE e L no preparo e no ativo.
- **Encaminhado:** Programador de Inimigos e Projéteis tira o golpe 1 inteiro (q0 a q6) nas 8 direções até 02/12 (`production/qa/evidence/heroi-g5-preparo/rodada-2/`) e confere o mapa direção→vista. Animador Técnico 3D conserta o atlas até 05/12, depois do Vigia e da cor do Atirador.
- **Animador 3D de Inimigos, Tique:** plano em `production/qa/tripo-inimigos/plano_tique.md` (42 quadros, quadro 128, pivô [64,92], rig próprio, 0 créditos). Decisões do chefe: bloco aceito; pontas das mandíbulas vermelhas só no aviso q2 e no ataque q0. Quem aplica os dados no jogo é o Programador de Inimigos e Projéteis, depois do visto do Diretor de Arte. Ordem: rodada 2 do Corda-Curta (03/12), folha de poses do Tique 04/12, atlas 06/12.

## 01/12/2026, 20:55 — Portão do QA no Atirador 3D: passa com ressalvas

- **QA Lead:** passa com ressalvas. Evidência em `production/qa/evidence/atirador-3d-no-jogo/rodada-2/LEIA-ME.md`; `tests/smoke/atirador_3d_portao_check.gd` (18 ok). Passou: testes (GUT 385/386, simulação 217/217, controle 26/26), pé a 3 px do ponto esperado, altura igual à do 2D, ordem com pilar e parede, 5 recomeços sem vazamento (nós 233→233, +0,2 MB), custo de simulação 0,39 ms.
- **Ressalvas e donos:** R1 luz com relevo não conferida → Artista Técnico escreve o `lighting` do Atirador depois da cor nova, até 05/12. R2 no quadro 2 de `andar` o corpo sobe 16 px → Animador Técnico 3D conserta na rodada de cor. R3 custo de quadro com ruído no ANGLE (picos de 27 ms, não atribuível ao Atirador) → QA repete com a máquina quieta quando o atlas novo entrar. R4 figura pálida sobre a parede e 10 px mais larga → rodada de cor; largura fica. R5 não conferido: aviso e tiro em movimento, dano e morte.
- O chefe conferiu o que o QA não conferiu em R5: os gastos do Atirador no Tripo estão em `production/CREDITOS.md` (T12, 25; T14, 20).
- **Quando o atlas de cor nova chegar:** Programador de Inimigos copia para o jogo e tira nova captura; QA repete R2, R3 e R5; Diretor de Arte dá o visto; só então mostro ao usuário.

## 01/12/2026, 21:00 — Golpe do herói inteiro em 5 vistas (decisão do chefe)

- **Programador de Inimigos e Projéteis:** golpe 1 inteiro (q0 a q6) nas 8 direções fotografado no jogo, sem janela: `production/qa/evidence/heroi-g5-preparo/rodada-2/` (mosaico `00-golpe1-8-direcoes-q0-q6.png`, `detalhe_q6_8_direcoes.png`, sonda `tests/playtest/heroi_g5_golpe1_fotos.tscn`). O mapa direção→vista do preparo está certo; nenhum código mudou.
- **O que o chefe viu nas fotos:** o ativo e a recuperação só têm 2 vistas. Mirando para baixo o herói golpeia para a direita (lâmina ~90° fora da mira); ~45° fora em SE, SO e N; salto do preparo para o ativo em S, L, N e O. Ângulos estimados a olho.
- **Decisão:** renderizar o golpe inteiro (preparo, ativo, recuperação) em 5 vistas para `ataque1`, `ataque2` e `ataque3`. Animador Técnico 3D: folha de `ataque1` até 05/12, os três até 07/12, medindo o peso (se passar de ~6 MB em disco, manda opções de corte). Programador de Inimigos e Projéteis: regra do G5 valendo para todas as fases, até 04/12.
- Ordem do Animador Técnico 3D: Vigia 03/12, cor do Atirador e pulo do andar 04/12, golpe do herói 05–07/12.
- Não conferido: os golpes 2 e 3 nas 8 direções; o peso real em MB.

## 01/12/2026, 21:05 — Ambiente 3D, rodada de ajustes: arena vai primeiro

- **Artista de Ambiente 3D:** Diretor de Arte deu "sim com ajustes" em arena, chão, pilar e peso; ajustes aplicados; falta o visto final. Relatório `production/qa/ambiente-3d/prova3/relatorio_prova3_ajustes.md`; 32 fotos em `fotos/rodada_ajustes/`; peças em `assets/art/environment/prova3d/` (as anteriores em `antigo_r2/`). 0 créditos; nada do oficial mexido. Relatado por ele: latão na tela 0,5–3,0%, portas técnicas 6/6, quadro ~6 ms, 0 janelas.
- **O chefe olhou 2 fotos lado a lado:** a arena (mostrador grande sob o Vigia) lê melhor que a de hoje. O chão da casa empata; o pilar 3D está mais fino e com 3 cintas, o peso mais liso: ainda não substituem os de hoje.
- **Decisão:** a arena entra primeiro no oficial. Programador Líder diz até 03/12 como e quando (ele é dono dos arquivos de chão e arena). Chão, pilar e peso: nova rodada até 04/12.
- Divergência de medida da cor do fuste do pilar entre o artista e o Diretor de Arte: os dois resolvem direto.
- Não conferido: navegador real, placa integrada, combate jogado por pessoa. O gancho do mostrador só existe na cópia de teste.

## 01/12/2026, 21:10 — Visto final do Diretor de Arte no ambiente 3D

- **Diretor de Arte:** visto final SIM em arena (`mostrador_iv`), 3 pisos da `casa_pesos_1`, pilar e peso grande.
- **Correção da nota das 21:05:** chão, pilar e peso estão aprovados para entrar; a rodada que o chefe pediu (pilar com 2 cintas e mais grosso, peso com desgaste, chão com rachaduras) vira polimento até 04/12 e não trava a entrada.
- **Entrada no oficial:** Programador Líder responde até 03/12 (arquivos, datas), ordem arena → pisos → pilar e peso, com volta automática ao 2D.
- **Relevo do cenário (`relief.enabled`):** entra desligado. O chefe libera depois de o QA Lead medir o custo em `opengl3_angle` e no pacote Web.
- Pendência pequena: conferir que a placa de chegada não cobre o VI do mostrador (Artista de Ambiente 3D).

## 01/12/2026, 20:55 — Vigia pelos desenhos consertado (a–f), antes do prazo

- **Animador Técnico 3D:** `assets/art/concept/tripo-inimigos/vigia_modelo_multivista_v1_ajustado.glb` (8,1 MB, sem esqueleto). Cabeça em disco com fundo de ferro e 6 rebites, peso do pêndulo em lente, 2 lâminas em V (o bruto tinha 3), corpo mais fundo (0,386), braços a 28° e 29°, cores dentro do teto. Folha: `production/qa/tripo-inimigos/modelos-2026-12-01/vigia_multivista_v1_ajustado_folha_6_lados_2700x630.png`. Relatório e medidas em `production/qa/tripo-inimigos/vigia-multivista/`. 0 créditos. Era para 03/12.
- Imperfeito, dito por ele: 0,7% de triângulos esticados; colar dos ombros oco por trás; latão mais amarelo que o desenho.
- **O chefe conferiu:** olhou a folha de 6 lados e tirou fotos no ângulo e na altura do jogo (300 px), sem janela: `production/qa/tripo-inimigos/modelos-2026-12-01/vigia_multivista_v1_ajustado_jogo_1x_costas_a_frente_2560x382.png`. A silhueta lê (mostrador, pêndulo, lâminas, chave). `arte_qc` nessas fotos reprova por pouca borda dura (32%, mínimo 38%): é o acabamento provisório da ferramenta, não o render final; o corpo fica escuro sobre o piso azul. A frente do modelo pede `--giro 270` nessa ferramenta.
- **Esqueleto:** decidido o do Blender, feito pelo Animador Técnico 3D (cerca de 16 ossos, 0 créditos); o automático do Tripo (20 créditos) não tem osso para pêndulo, chave e lâminas.
- **Próximo:** visto final do Diretor de Arte (pedido às 20:55); depois esqueleto e animação.

- **20:57, Artista de Ambiente 3D:** conferência do VI feita: a placa de chegada cobria o VI; o mostrador da arena reduzido a 0,76 (diâmetro 23,8 U) mostra o VI inteiro e passa de novo nas portas (relatado por ele). Pediu ao Diretor de Arte o ok só do diâmetro menor. Cor do fuste do pilar resolvida com o Diretor de Arte (sem ajuste). Peças prontas para copiar em `assets/art/environment/prova3d/` (12 PNGs). Polimento não começou: espera a integração do Programador Líder.

## 01/12/2026, 21:00 — Vigia liberado para o esqueleto; código do golpe em 8 direções pronto

- **Diretor de Arte, Vigia:** SIM COM CONSERTOS, pode seguir ao esqueleto do Blender. Antes do esqueleto (malha): cabeça-disco mais grossa (~28% do diâmetro) e sem o arco do topo; placa fechando o colar atrás; separar em peças rígidas; pêndulo com folga ≥ 6 cm do tronco. Depois (textura): latão amarelo → oliva (#8A6A2A base). Regra de render do ferro: mediana L ≈ 36 (±3), sombra mínima L 24, luz #6B7285 em ~15% da superfície, tinta de 2 px. Ponteiros-olhos ficam.
- **Donos e datas:** Animador Técnico 3D faz malha + esqueleto (02–03/12, prioridade 1 dele) e a textura (04/12). Animador 3D de Inimigos anima o Vigia: plano `production/qa/tripo-inimigos/plano_vigia.md` 02/12, folha de poses 05/12, atlas 07/12. O Tique passa para atlas em 08/12 (era 06/12). Golpes e tempos em `assets/data/boss_vigia.json`; hoje o corpo do Vigia no jogo é o Corda-Curta ampliado 1,8×.
- **Programador de Inimigos e Projéteis:** em `src/gameplay/actor_sprite.gd` o atlas de 8 direções do herói passa a valer em todas as fases do golpe quando o quadro existe, com volta ao oficial quadro a quadro. Nome mantido `char_heroipreparo_atlas_unico.*` (ataque1 12 quadros, ataque2 12, ataque3 16, 5 vistas). Teste `tests/unit/test_hero_golpe_completo.gd`. Nada muda na tela até a arte chegar.
- **Chefe rodou o GUT sem janela (20:58): 398 testes, 397 passam, 1 pendente** (o antigo, do eco na Hora Parada).

## 01/12/2026, 21:05 — Plano de animação do Vigia: 128 quadros em 2 lados

- **Animador 3D de Inimigos:** plano em `production/qa/tripo-inimigos/plano_vigia.md`. Achados: o código de hoje toca o mesmo `aviso`/`ataque` para os 4 golpes; os golpes B e D duram mais que a animação cobre; a virada de fase cai em `brecha`; `dano` nunca toca. Quadro 512, pivô [256,468], corpo de 300 px.
- **Decisões do chefe:** (a) tudo em 2 lados + espelho, contagem enxuta = 128 quadros, relevo em metade; sem vistas extras e sem apostar em compressão de vídeo com perda; (b) contrato de nomes aprovado (`idle`, `andar`, `despertar`, `virada`, `morte`, `brecha`, `aviso_a..d`, `ataque_a..d`); `dano` não é feito; (c) vidro trincado da fase 2 = camada só da cabeça, só no lado da frente; (d) o plano citava o modelo reserva: corrigido para o Vigia dos desenhos.
- **Peso (ESTIMADO pelo animador, não medido):** ~15 MB em disco e ~56 MB de memória de vídeo para 128 quadros. O teto antigo do Diretor Técnico para o Vigia é 24 MB de vídeo (`production/orcamento-cenario-3d.md`). Pedida a ele decisão até 03/12 (subir o teto liberando os outros inimigos na sala do chefe, textura por paleta, tirar o relevo do chefe, ou compressão com prova). O animador mede nos 5 primeiros quadros.
- **Código para o Vigia:** Programador de Inimigos e Projéteis, até 05/12 (sufixo de animação por golpe, B e D pela duração inteira, despertar e virada, bloco `vigia` nos dados, camada da cabeça), com atlas falso nos testes; avisa o Programador de Gameplay (dono do `vigia.gd`) antes.

## 01/12/2026, 21:10 — Arena 3D no jogo oficial

- **Programador Líder:** a arena 3D entrou no oficial hoje. Pasta nova `assets/art/environment/n1_3d/` (o jogo procura nela primeiro; chave `art_3d` em `assets/data/scenery_kits.json`); se a peça falta ou a chave está desligada, volta sozinho à arte de hoje. Mostrador 2048 + mapa de relevo; relevo desligado (liga depois por uma chave, `torre01.relief.enabled`). Pede o mostrador em segundo plano na sala anterior (sem isso a 1ª montagem custava +70 a 90 ms). Teste `tests/unit/test_environment_3d.gd`. Relatado por ele: GUT 399/400, memória de vídeo +22 MB (teto do cenário 96 MB), pacote +3,7 MB no fim das 3 etapas.
- **Datas:** pisos 02/12; pilar e peso 03/12; cada etapa depois das 4 portas com relevo desligado e das fotos do oficial vistas pelo Diretor de Arte.
- **O chefe conferiu:** foto do oficial `production/qa/evidence/arena-3d-no-jogo/rodada-5/arena_3d.png` (boa; a placa de chegada ainda cobre o VI: pedida a troca pelo mostrador menor quando o Diretor de Arte der o ok). `combat_sim_check` 217/217 às 21:09.
- **GUT do chefe às 21:09 e 21:10: NÃO verde.** Falhas em `tests/unit/test_actor_sprite_atlas.gd` (herói, retângulo e pivô em ataque1/2/3), com `actor_sprite.gd` e `actor_sprites.json` sendo gravados naquela hora pelo trabalho do Vigia (Programador de Inimigos e Projéteis). Avisado. Às 20:58 estava 397 de 398. Refazer a rodada quando ele entregar.
- Não conferido: navegador, GPU integrada, `opengl3_angle`, combate jogado por pessoa.

## 01/12/2026, 21:26 — Memória do Vigia decidida; código do Vigia pronto; suíte com 3 falhas do cenário

- **Diretor Técnico (decisão A + M, `production/orcamento-cenario-3d.md` §3 e §3.1):** teto do Vigia sobe de 24 para ≤ 64 MB reais de vídeo (80 na conta do robô); arena com teto próprio de 230 MB (nunca acima de 256); ao entrar na arena o jogo libera os outros inimigos; todo atlas de boneco importado sem mipmaps (corta 25% sem mudar a imagem). Medido com atlas falso 4096×3072: 60 MB sem mipmaps, 80 com. Sala do chefe hoje 150,6 MB; com Vigia 3D sem liberar nada ~270 (estoura); com a decisão ~206 a 222 (projeção). Rejeitados: paleta (3 a 4 dias e quebra o contorno), tirar o relevo (só emergência), compressão com perda (mancha o contorno). Download: cenário 27 → 21 MB, bonecos 20 → 26 MB, total ~79 MB. Não medido: navegador real, placa integrada, Mac, atlas real.
- **Programador de Inimigos e Projéteis:** jogo pronto para as animações do Vigia (`Enemy.anim_suffix`, B e D pela duração inteira, `despertar`, `virada`, bloco `vigia` dormente em `actor_sprites.json`, camada `vigia_cabeca_f2`, volta ao corpo provisório). `tests/unit/test_vigia_arte.gd` 11/11 com atlas falso. As falhas das 21:09/21:10 eram dele (mudança no `play_span`), revertidas às ~21:15.
- **Tarefa nova dele (até 05/12):** liberar atlas ao montar a arena (herói nunca sai), pré-carregar o Vigia na subida, tirar mipmaps dos atlas de boneco com prova, teste e linha do robô ≤ 230 MB.
- **Animador 3D de Inimigos:** recebeu as regras do atlas (≤ 4096×3072, eficiência ≥ 0,85, sem mipmaps; corta idle/andar se não couber).
- **Suíte do chefe às 21:25: GUT 411 testes, 408 passam, 2 falhas, 1 pendente; `combat_sim_check` 216 de 217.** As 3 falhas são do cenário `n1_3d` (mapa do peso 112×119 em vez de 112×120; teste do relevo; piso do kit n1), com arquivos gravados às 21:20–21:22. Avisado o Programador Líder.

## 01/12/2026, 21:29 — Vigia com esqueleto (rig v1), dois dias antes

- **Animador Técnico 3D:** malha `vigia_modelo_multivista_v1_ajustado2.glb` (cabeça com 27% de espessura, sem o arco, colar fechado atrás; 144.748 triângulos) e esqueleto próprio `production/qa/tripo-inimigos/vigia-multivista/vigia_rig_v1.glb` (15 ossos, 14 peças rígidas, peso 100% por peça, 0 créditos). Folha de 16 poses em `poses_esforco/`; lista de ossos em `RELATORIO_vigia_rig_v1.md` e `vigia_rig_v1_ossos_eixos.json`. Folha de 6 lados: `production/qa/tripo-inimigos/modelos-2026-12-01/vigia_multivista_v1_ajustado2_folha_6_lados_2700x630.png`.
- Pendência dele: pêndulo a ±90° puro fica a 4,0/4,8 cm do corpo (regra: 6 cm). Imperfeito: tampa do corte aparece no joelho a 95° e no ombro; ombreira atravessa a manga em giros grandes; sem cotovelo; textura ainda amarela. Não conferido: render final, `arte_qc`, jogo.
- **O chefe olhou as duas folhas. Decisões:** repouso do pêndulo fica em 28°; a folga vira limite de animação (frente 78°, trás 82°, fora 88°, dentro 23°). Pedido o **rig v2 com 2 ossos a mais** (manga + haste no braço direito; manga + cubo das lâminas no esquerdo), para os golpes não ficarem duros. Tampas e ombreira: só regra de animação (joelho até ~70°) por enquanto. Cabeça amarela de perfil: entra na textura de 04/12.
- Animador 3D de Inimigos pode começar com o rig v1 o que não depende dos braços.

## 01/12/2026, 21:31 — Corda-Curta 3D rodada 2: parado; o 2D fica

- **Animador 3D de Inimigos:** rodada 2 entregue em `production/qa/tripo-inimigos/cordacurta/` (tronco reto ≤ 5°, antebraço e garra 1,3×, ferro nas cintas, aviso com o braço acima da cabeça, vermelho do acerto 1,45× o de hoje em vez de 2×; `arte_qc` passa; `medidas_r2.json`). Fraco, dito por ele: aviso do lado `ne`.
- **O chefe olhou as folhas 3x: ainda perde para o desenho de hoje.** Corpo menor e menos redondo, lado `ne` parece outro bicho, vermelho chapado, sombreado mais pobre. **Decisão: parar as rodadas; o Corda-Curta 2D continua no jogo.** Não mostrado ao usuário.
- Hipótese do chefe: o limite é o modelo do Tripo (saiu de uma referência em 3/4, não de desenhos de frente e costas como o Vigia). Pedido diagnóstico ao Diretor de Arte: se for o modelo, desenhos de origem novos (Ilustrador Gemini, depois das 4 cartas) e modelo novo no Tripo, depois de 08/12.
- O animador passa todo o tempo para o Vigia (poses 05/12, atlas 07/12) e o Tique (poses 04/12, atlas 08/12).

## 01/12/2026, 21:32 — Correção: Corda-Curta 3D aprovado com consertos pelo Diretor de Arte

- **Corrige a nota das 21:31.** O Diretor de Arte viu a rodada 2 e deu SIM COM CONSERTOS, sem refazer o modelo. Em estilo vale a palavra dele: o Corda-Curta 3D não está parado.
- **Rodada 3 curta (Animador 3D de Inimigos, até 03/12, encaixada na espera do rig v2 do Vigia):** (1) lado `ne`, aviso q1 e q2: garra de perfil mostrando os 3 dedos; (2) vermelho com 3 tons (#8E1F22, #E5383B, #FF6A5E) e tinta entre os dedos, em vez de chapado; (3) olho ~1,5× maior (aro #8A6A2A, lente âmbar até #B07A24). Aceitos: idle, andar, brecha, dano, morte; vermelho do acerto em 1,45×.
- **Depois:** ok do Diretor de Arte nas folhas de aviso/ataque → Programador de Inimigos e Projéteis põe no jogo com volta ao 2D → foto lado a lado dentro do jogo decide. A dúvida do chefe (o lado `ne` parecer outro bicho) fica para essa foto.
- O pedido de diagnóstico sobre modelo novo (21:31) continua com o Diretor de Arte; por ora, não se refaz o modelo.

## 01/12/2026, 21:33 — Diagnóstico do Corda-Curta 3D: o modelo; modelo novo em paralelo

- **Diretor de Arte:** causa principal é o modelo (cerca de 60%: saiu de uma referência em 3/4 e o Tripo inventou as costas), depois o acabamento (30%), pose e câmera pouco (10%). O que sobra do lado `ne` (largo, sem pés) o acabamento não resolve. Vale encomendar desenhos de origem de frente e costas, em paralelo; o 2D de hoje fica no jogo até o 3D novo passar no visto dele. Pedido escrito: `production/pedidos-ilustrador/2026-12-02_origem-cordacurta-pose-aberta.md`.
- **Datas dele (estimativa):** desenhos 05/12, Tripo 06/12, esqueleto e atlas 10/12, visto final 12/12; sem aprovação em 12/12, o 2D fica para o jam (envio 15/12).
- **Decisão do chefe:** dois caminhos ao mesmo tempo. (1) A rodada 3 curta no modelo atual segue (03/12) e vai à foto dentro do jogo. (2) Desenhos novos com o Ilustrador Gemini depois das 4 cartas (05/12); com o visto do Diretor de Arte, modelo novo no Tripo (25 créditos pela tabela, liberado para inimigos). O Ilustrador do GPT continua parado na fila, não recebeu este pedido.
- Atirador: mesmo caminho só se a cor nova (04/12) não resolver no jogo.

## 01/12/2026, 21:36 — Cenário 3D inteiro no jogo oficial; suíte verde

- Nota de horário: as horas dos títulos entre 20:55 e 21:33 de hoje foram acertadas pelo relógio (eu tinha escrito algumas adiantadas, por estimativa).
- **Programador Líder:** arena (mostrador em 0,76, VI livre), 3 pisos, pilar e peso estão no oficial, com o ok do Diretor de Arte nas fotos do jogo com relevo desligado. As 3 falhas das 21:25 eram de teste, não de peça, e foram resolvidas (folga de 1 px no mapa do peso; teste do relevo refeito, com prova de que desligado não cria material; linha do piso do n1 aceita `n1_3d/`). Custo: a 1ª montagem de sala com peças 3D lê +80 a 100 ms uma vez; depois, igual a hoje (10 a 18 ms). Voltar ao 2D: `art_3d.enabled` falso em `scenery_kits.json`, sem código. Fotos: `production/qa/evidence/arena-3d-no-jogo/rodada-6/` e `production/qa/evidence/ambiente-3d-no-jogo/{pisos,tudo}/rodada-1/`.
- **Chefe conferiu às 21:34, sem janela: GUT 422 testes, 421 passam, 1 pendente (o eco na Hora Parada); `combat_sim_check` 217/217.** Olhou a foto da sala com tudo em 3D: chão, pilares e pesos leem bem.
- **Pacote do navegador:** continua o das 17:07 (sem cenário 3D, sem tiro novo, sem o começo do golpe em 8 direções). Decisão do chefe: gerar o novo depois da cor nova do Atirador (04/12), para não empacotar o Atirador pálido; se o usuário pedir para abrir antes, gera-se na hora com o Atirador de volta ao 2D.
- Não conferido: navegador real, placa integrada, `opengl3_angle`, combate jogado por pessoa; o engasgo de 80 a 100 ms na primeira sala visto por uma pessoa.

## 01/12/2026, 21:40 — Liberação de memória da arena pronta; bonecos sem mipmaps

- **Programador de Inimigos e Projéteis:** `ActorSprite.release_unused(ids)` solta os atlas e tiras que a arena não usa (herói e atlas de preparo nunca saem); `Projectile.release_models()`; `VigiaArena` (pré-carga do Vigia na subida, vazia enquanto não há atlas). Mipmaps desligados em `char_heroi*`, `char_heroipreparo*`, `char_atirador*`, `proj_ponteiro*` (originais em `antigo/`); foto antes × depois em `production/qa/evidence/mipmaps-bonecos/`: 0 pixel diferente em 13.366; `arte_qc` 4 de 4. `tests/unit/test_art_memory.gd` 9/9.
- Relatado por ele: robô da arena 142,8 MB (era 150,6; teto 230); grupo personagens 37,6 → 30,3 MB. Com o Vigia 3D a conta é projeção (206 a 222 MB), não medida.
- A rodada do chefe das 21:34 (422 testes, 421 passam, 1 pendente) já incluía esse teste.
- **Falta:** gancho de 2 linhas em `tower_run.gd`. Decisão do chefe: Programador Líder aplica até 02/12 ao meio-dia; se não, o Programador de Inimigos e Projéteis aplica.

## 01/12/2026, 21:42 — Corda-Curta 3D rodada 3 (curta) entregue

- **Animador 3D de Inimigos:** os 3 itens do Diretor de Arte feitos (garra do `ne` no aviso q1/q2 de perfil; vermelho em 3 tons no aviso q3 e no ataque q0; aro e lente do olho ~1,5×). Ressalvas dele: lente ainda ~8 px no jogo e pintada no corpo (não gira para a mira); área vermelha do aviso q3 menor que a do 2D (554/434 contra 910); vão braço-corpo do `ne` não medido. Rodada 2 em `render/atlas/antigo/rodada2_2026-12-01/`. Atlas e dados do jogo intocados.
- **Chefe olhou a folha de aviso/ataque:** o vermelho ganhou forma e a garra do `ne` aparece; no aviso q3 do `se` o olho parece âmbar em vez de vermelho (levado ao Diretor de Arte).
- **Próximo:** ok do Diretor de Arte nas folhas; Programador de Inimigos e Projéteis tira a foto lado a lado 2D × 3D dentro do jogo, sem trocar o oficial, até 03/12 (`production/qa/evidence/cordacurta-3d-no-jogo/rodada-1/`). A entrada de vez depende dessa foto. Não mostrado ao usuário.

- **21:43, Diretor de Arte — Corda-Curta 3D liberado para a foto no jogo.** Itens 1, 2 e 3 aceitos. Dois retoques de textura em paralelo, passados ao Animador 3D de Inimigos: lente do olho no aviso q3 do `se` em vermelho limpo de 3 tons (hoje é ruído de vermelho, verde e âmbar); tirar o fio azul-esverdeado das bordas (nenhum pixel com B−R > 40 e R < 60). O visto final de entrada é sobre a foto dentro do jogo (olho a 1x, vermelho sobre o piso, vão braço-corpo no `ne`).

## 01/12/2026, 21:45 — Vigia rig v2 (17 ossos): braços com manga e punho

- **Animador Técnico 3D:** `production/qa/tripo-inimigos/vigia-multivista/vigia_rig_v2.glb` (+ `.blend`, `vigia_rig_v2_com_poses.glb`, `vigia_rig_v2_ossos_eixos.json`, `RELATORIO_vigia_rig_v2.md`). 17 ossos; mudou só o braço: `Braco_D` > `Pendulo` (a haste balança com o braço parado) e `Braco_E` > `CuboLaminas` > `Lamina_hora`/`Lamina_minuto`. Peso 100% por peça. Folha de 20 poses: `poses_esforco_v2/folha_v2_frente_3q.png`. 0 créditos.
- Limites medidos da haste com folga de 6 cm: frente 77°, trás 83°, fora 92°, dentro 23°; a ±90° com o braço parado dá 3,8/5,0 cm (passa abrindo de lado ≥ 14°/≥ 9°); com o braço levantado 70° a haste só balança até 80° para trás.
- Não conferido por ele: tampas dos cortes novos (ombro e punho) no tamanho do jogo, ombreira atravessando a manga, textura (latão ainda amarelo; entra em 04/12).
- **O chefe olhou a folha de poses:** pêndulo, estocada com punho e varredura das duas lâminas funcionam. Aceito. O Animador 3D de Inimigos já recebeu os caminhos e segue com a animação (poses 05/12, atlas 07/12).
- Próximo do Animador Técnico 3D: cor do Atirador e pulo do andar (04/12), textura do Vigia (04/12), golpe do herói em 5 vistas (05–07/12).

## 01/12/2026, 21:46 — Corda-Curta 3D não entra: decidido pela foto no jogo

- **Programador de Inimigos e Projéteis:** fotos 2D × 3D dentro do jogo, sem trocar o oficial (atlas de QA só em memória), em `production/qa/evidence/cordacurta-3d-no-jogo/rodada-1/` (14 PNGs, `LEIA_ME.md`; sonda `tests/playtest/cordacurta_3d_fotos.tscn`). Medidas dele: parado o 3D é ~10% mais alto (120 × 109 px); no ataque q0 o 3D tem 104 px contra 155 do 2D; pé do 3D 2 a 16 px abaixo do pivô (8 a 12 px mais baixo que o 2D); de costas o 3D é largo e baixo e a chave vista de cima parece um rosto; o 3D não tem o olho vermelho do aviso.
- **O chefe olhou `idle.png` e `ataque.png`: o 2D ganha com folga no jogo. Decisão: este modelo não entra; o Corda-Curta 2D fica.** Retoques de textura cancelados neste modelo. Não mostrado ao usuário.
- **Caminho que resta:** modelo novo a partir de desenhos de frente e costas (Ilustrador Gemini 05/12, Tripo 06/12 por 25 créditos da tabela, atlas 10/12, visto 12/12; sem aprovação em 12/12, o 2D fica para o jam). Alvos do modelo novo: ataque q0 com ≥ 150 px de altura, pé no pivô ±2 px, costas lendo como costas.
- O Animador 3D de Inimigos fica só com o Vigia e o Tique.

- **21:46, Diretor de Arte, visto na foto do jogo:** o Corda-Curta 3D ainda não entra; o 2D fica (mesma conclusão do chefe). Aceitável parado, andando, no dano e na morte. Perde em: ataque q0 (104 px contra 155; o vermelho vira uma luva achatada), lente do olho no aviso q3 (ainda suja), chave de costas parecendo um rosto, pé ~10 px baixo. Ele propôs uma rodada 4 curta (pose do ataque 1,3×, lente vermelha limpa, chave inclinada ~30° no `ne`, pé +10 px), só se não pesar no tempo do Vigia. **Decisão do chefe: a rodada 4 curta do Corda-Curta fica guardada**, não começa agora; em 08/12, com o atlas do Vigia e o Tique entregues, escolho entre ela e o modelo novo, o que estiver mais perto.

## 01/12/2026, 21:53 — Vigia: primeiro peso medido e primeiro render final

- **Animador 3D de Inimigos:** rig v2 no render dele (quadro 512, pivô [256,468], corpo 301 px, contorno 2 px, 0 pixel azul). Medido em 8 quadros finais (`production/qa/tripo-inimigos/vigia/teste_peso/peso_vigia.json`): 66.264 px recortados por quadro, empacotamento 0,946, ~87 KB por quadro em disco. Projeção para 128 quadros: atlas ~4096×2500, ~48 MB de vídeo sem mipmaps (teto 64), 11 a 14 MB em disco; a cabeça trincada soma ~10%. Não precisa cortar quadros por enquanto.
- **O chefe mediu `diag/teste_final.png`:** ferro com mediana L 36,2 (no alvo), mas 5% abaixo de L 17 (regra: mínimo 24); latão com cor mediana (143,113,55), 17% do boneco; **mostrador escuro, ~(107,93,66), em vez do marfim #AEA793**. Pedidos 3 acertos para a folha de poses de 05/12: mostrador claro, piso da sombra do ferro em L 24, lateral da cabeça em ferro escuro (latão só no aro da frente).
- Silhueta e leitura sobre o piso: boas. Não mostrado ao usuário ainda (espera os acertos de cor).

## 01/12/2026, 22:14 — Ganchos de memória da arena aplicados

- **Programador Líder:** os 2 ganchos estão em `src/gameplay/tower_run.gd` (pré-carga ao pedir a arena; liberação logo depois de trocar para a arena; entre salas comuns nada é solto). `tests/unit/test_tower_arena_memory.gd` (5 testes; sem os ganchos 3 falham). Robô da torre do Vigia: entra na arena, morre, recomeça em sala comum, 0 erros e 0 vazamentos. A pré-carga hoje vai vazia (o atlas do Vigia não existe).
- **Chefe conferiu às 22:12, sem janela: GUT 427 testes, 426 passam, 1 pendente; `combat_sim_check` 217/217;** ganchos nas linhas 430 e 662.
- **Ponto aberto:** ele relatou um pior quadro de ~760 a 820 ms no robô (igual com e sem os ganchos). Perguntado onde acontece; se for na troca de sala, na arena ou no recomeço, é quase 1 s de tela travada e tem de sair antes do pacote de 04/12.
- Falta: a linha de memória da arena medida de novo pelo Programador de Inimigos e Projéteis (era 142,8 MB; teto 230).

- **22:18, Programador de Inimigos e Projéteis — Memória da arena medida de novo, sem janela:** robô parado na arena 142,8 MB de textura (teto 230; era 150,6): kit 46,3, subida 16,1, personagens 30,3, resto 28,4. Subida de verdade (andares 1 a 4 → arena → derrota → recomeço → 3 salas): 0 erros, 0 avisos, 0 vazamentos; montar a arena 19,4 ms (salas comuns 12 a 22 ms); pior quadro 65,6 ms; 39 de 26.714 quadros acima de 20 ms; no fim, de volta à sala comum, 153,1 MB. Com o Vigia 3D continua projeção (206 a 222 MB), não medida. O log do robô não foi guardado no projeto (os comandos reproduzem). Isto NÃO mostra o quadro de ~800 ms que o Programador Líder relatou no robô dele (com oferta de cartas): a pergunta a ele continua aberta.


## 01/12 22:49 — TIQUE 3D atlas v1 recebido (adiantado; prazo era 08/12)
- Animador 3D de Inimigos entregou folha de poses + atlas: 42 quadros (21 × se/ne), quadro 128, pivô [64,92], 416×400 + relevo meia resolução, 0,8 MB de memória de vídeo. `arte_qc` conferido por mim: passa (contorno 2 px, 100% fechado).
- O modelo tem 8 patas (4 por lado), não 6. Rig e marcha refeitos para 8.
- Minha leitura contra o modelo aprovado no tamanho do jogo: casco mais chapado e amarelado, placas quase somem, olhos acesos sumiram, patas cinza-claras e finas, vermelho do aviso/ataque pequeno (5 px no `ne`). Rebites de cobre não aplicados (minha posição: dispensar).
- Enviado ao Diretor de Arte para visto (SIM / SIM COM CONSERTOS / NÃO) com os 6 pontos. Foto no jogo pedida ao Programador de Inimigos (`production/qa/evidence/tique-3d-no-jogo/rodada-1/`), sem tocar nos arquivos oficiais.
- Nada entrou no jogo. Não mostrado ao usuário: ainda abaixo do modelo aprovado.

## 01/12 22:49 — Travada de ~0,8 s achada: é no clique do título
- Programador Líder: o pico fixo é a leitura das 64 texturas da 1ª sala (8,3 MB) na thread principal, logo depois do clique em jogar: 0,6–0,8 s sem janela, 1,2 s com `opengl3`. Troca de sala, arena e recomeço: nenhum quadro acima de 100 ms em 9 trocas, 2 arenas, 2 recomeços (1 de 110 ms no meio da luta).
- Prova dele: pedir os 133 arquivos em segundo plano derrubou o 1º quadro de 1,13–1,33 s para 0,39–0,46 s (3 de 3 pares).
- Dei o OK para aplicar (carregar em segundo plano enquanto o título está na tela), com: teste do clique antes de acabar, chave para desligar, medida de antes/depois (alvo < 0,5 s), suíte verde.
- NÃO medido: navegador (lá não há threads; o ganho pode ser menor) e `opengl3_angle`. Picos soltos de 100–290 ms sem janela: causa não isolada (máquina dividida entre os bots); QA repete com a máquina parada.


## 01/12 22:49 — TIQUE 3D: visto do Diretor de Arte = SIM COM CONSERTOS
- Aprovado: poses, marcha de 8 patas (8 aceitas), morte. Rebites de cobre dispensados.
- Refazer só render e atlas (modelo e rig ficam): casco no latão de 3 tons do modelo aprovado (L mediana ~45, sombra ~30, teto de luz #A8803A; hoje 54,7 / 44,8 e 37% acima do teto), placas e emendas de volta; 2 olhos âmbar na `se`; patas ferro escuro #383C47 com tinta 2 px; vermelho do aviso/ataque ≥ ~35 px na `se` e ≥ ~20 px na `ne` (mandíbulas 1,5x nesses quadros), cabeça toda vermelha não.
- Pedido ao Animador 3D de Inimigos: atlas v2 até 06/12, atrás do Vigia (poses 05/12). Foto no jogo só com o v2 (Programador de Inimigos avisado). Visto final do Diretor de Arte depois da foto.

## 01/12 22:50 — Sonda de fotos do Tique 3D pronta
- Programador de Inimigos: `tests/playtest/tique_3d_fotos.{gd,tscn}` lê o atlas da pasta de QA só em memória (nada em `assets/art/characters` nem em `actor_sprites.json`). Sala `casa_pesos_1`; Tique de hoje, Tique 3D e herói lado a lado; se, sw, nw, ne; parado, aviso q2, ataque q0; recortes 3x.
- Fotos só com o atlas v2 (06/12): eu aviso quando chegar; pedir também `--estados=idle,andar,aviso,ataque,morte`. Saída: `production/qa/evidence/tique-3d-no-jogo/rodada-1/`.


## 01/12 23:07 — ATIRADOR 3D cor v5 recebida (adiantado; prazo era 04/12)
- Animador Técnico 3D: atlas novo em `production/qa/tripo-inimigos/atirador/render/atlas/` (v4 em `antigo/`), 636×960, ~3,0 MB de vídeo. Ferro escuro com latão em 12% frente / 9% costas; L mediana 31,5 / 27,3 (era 41,5 / 32,0). Andar com altura fixa (pulo do quadro 2 sumiu). `arte_qc` conferido por mim: passa.
- Ressalvas dele: sombra p10 L 17,6–18,2 (abaixo do piso 24); cabeça só com aro e mostrador em latão, besta em ferro escuro; andar virou passo curto (21° → 12°).
- Minha leitura: saiu do pálido; risco de sumir no piso escuro (costas), besta perde leitura, andar quase igual ao parado.
- Mudei o combinado: NÃO copiar para o oficial ainda. Foto no jogo pela sonda (v4 × v5 × herói, piso claro e escuro, andar em movimento) em `production/qa/evidence/atirador-3d-no-jogo/rodada-3/` (Programador de Inimigos). Folhas com o Diretor de Arte para visto.
- Depois do visto: copiar o atlas, Artista Técnico faz o bloco de luz, QA repete R2, R3, R5.


## 01/12 23:08 — TIQUE 3D atlas v2 recebido (no mesmo dia; prazo era 06/12)
- Animador 3D de Inimigos refez só render/atlas (modelo e rig intactos; v1 em `render/atlas/antigo/v1_*`). Casco: L mediana 43,9 (alvo ~45), p10 26,3, 3,3% dos quentes acima de #A8803A (era 37%). Olhos âmbar na `se`. Patas L mediana 21,9 (alvo 30; mais escuras). Vermelho: aviso se 61 / ne 57 px, ataque se 45 / ne 34 px (mandíbulas 2,1x nesses quadros). Azul vivo 0. `arte_qc` conferido por mim: passa.
- Minha leitura da comparação com o alvo: os números batem, o olho ainda não. O v2 está mais cáqui e achatado que o alvo (alaranjado, placas duras, patas grossas). O vermelho agora lê bem. Parte da diferença é de ferramenta: a tira do alvo saiu da minha ferramenta provisória (pixel duro), o atlas sai do mesmo render suave do herói.
- Decisão: quem responde é a foto no jogo, ao lado do herói 3D e do Tique de hoje. Fotos liberadas ao Programador de Inimigos (`production/qa/evidence/tique-3d-no-jogo/rodada-1/`, v1 × v2 também). Depois: visto final do Diretor de Arte.
- Não mostrado ao usuário ainda.


## 01/12 23:10 — Aquecimento da 1ª sala aplicado (travada do clique do título)
- Programador Líder: `src/gameplay/first_room_warmup.gd`, chave `enabled` em `assets/data/first_room_warmup.json`, `tests/unit/test_first_room_warmup.gd` (8 testes); 1 linha em `main.gd`, mudança em `tower_run.gd` (cópias em `antigo/`).
- Medida dele (`opengl3`, `run_hidden`, 3 pares, título 3 s): quadro do clique 847/838/915 ms sem → 124/142/159 ms com. Clique cedo (0,5 s): 890 → 431 ms; nunca pior que antes. Título: pior quadro 23–30 ms (era 16–19).
- Conferido por mim às 23:10: GUT 435 testes, 434 passam, 1 pendente (eco na Hora Parada); `combat_sim_check` 217/217. Não conferi as medidas de tempo.
- Web: o pedido é repartido por quadros (4 ms por quadro). NÃO medido no navegador: QA mede no pacote de 04/12.

## 01/12 23:10 — ATIRADOR cor v5: visto do Diretor de Arte = SIM COM CONSERTOS (folhas)
- Aprovado: ferro, luz, latão nos pontos, cabeça só com aro + mostrador, mira/tiro/aviso/dano/morte.
- Consertos pedidos ao Animador Técnico 3D (v6 até 03/12): 393 pixels de azul vivo → 0 (obrigatório); latão de acento na besta; passada do andar 12° → ~16°, corpo no máximo 3 px mais baixo que o parado. Sombra das costas: espera a foto no jogo.
- Visto final só em cima da foto no jogo (critério: corpo separa do piso a 1x e o herói continua mais claro que o Atirador).


## 01/12 23:12 — VIGIA textura oliva recebida (adiantado; prazo era 04/12)
- Animador Técnico 3D: `production/qa/tripo-inimigos/vigia-multivista/vigia_rig_v2_oliva.glb` e `vigia_rig_v2_oliva_caixa_ferro.glb` (mesmos ossos, pesos e eixos do v2), `textura_oliva/`, prova `provas/oliva_3linhas_antes_oliva_caixaferro.png`. Latão #8A6A2A / #6B4A1E / realce #A8803A, nada acima de #B8862F; ferro #4A4F5C/#3A3E4A, luz #6B7285; mostrador 0% acima de #B9B2A0. 0 crédito.
- NÃO conferido por ele: o efeito no render do jogo (o oliva muda pouco o modelo cru; se ainda ler amarelo, vem da luz do acabamento).
- Minha decisão: render com a variante de caixa em ferro (conserto já pedido pelo Diretor de Arte). Animador 3D de Inimigos avisado para trocar o modelo; Diretor de Arte confirma a escolha.
- Animador Técnico 3D segue: Atirador v6 (03/12), golpes do herói em 5 vistas (ataque1 05/12).


## 01/12 23:19 — Fotos no jogo: Atirador v5 e Tique v2
- Programador de Inimigos: `production/qa/evidence/atirador-3d-no-jogo/rodada-3/` e `production/qa/evidence/tique-3d-no-jogo/rodada-1/` (LEIA_ME.md em cada). Sondas `tests/playtest/atirador_v5_fotos.{gd,tscn}`, `tests/playtest/tique_3d_fotos.{gd,tscn}`, `tools/medir_boneco_piso.py`. Nada oficial trocado; `janelas_na_tela=0 pegou_foco=nao`. Ele não rodou a suíte (só arquivos novos fora de `tests/unit`); eu rodei às 23:09 antes das fotos: 434/435 e 217/217.
- Atirador v5 × v4 (boneco − piso, parado): casa frente +14,3 × +15,3; casa costas +11,1 × +12,6; escuro costas +16,8 × +19,3; pior caso `nw` na mancha de luz +8,8. Vi as fotos: v5 lê melhor, não some, herói segue mais claro; andar não desliza pior que o v4.
- Tique v2: 59×48 px na tela; casco +19,4 L sobre o piso; vermelho 63–70 px (aviso) e 39–51 px (ataque) contra 312–512 do Tique de hoje. Vi as fotos: no jogo lê bem e vira inimigo próprio; fraco só no vermelho do perigo e nas patas finas.
- Enviado ao Diretor de Arte para os dois vistos finais. Minha proposta: Atirador entra depois da v6, subindo um pouco só as costas; Tique com um v3 curto (olhos vermelhos nos quadros de aviso e ataque).


## 01/12 23:20 — Vistos finais do Diretor de Arte: Atirador v5 e Tique v2 (em cima da foto no jogo)
- ATIRADOR: SIM, entra com a v6 (azul = 0, latão na besta, passada ~16°, costas de L 27 para ~30–31 sem subir a luz). Sem foto nova se a silhueta não mudar: ele confere números e a folha 1x do andar. v6 até 03/12 (Animador Técnico 3D). Depois: Programador de Inimigos copia o atlas para o oficial, Artista Técnico faz o bloco de luz, QA repete R2, R3, R5.
- TIQUE: SIM COM v3 curto. Casco aceito como está. v3: olhos vermelhos nos quadros de aviso e ataque (meta na tela: aviso ≥ 90 px, ataque ≥ 70 px, ataque `ne` ≥ 20 px), patas 1 px mais grossas em ferro #383C47, azul = 0. Sem foto nova: confere números e folhas e o Tique entra. v3 até 04/12 (Animador 3D de Inimigos), atrás do Vigia.
- Mostrado ao usuário: foto no jogo do Atirador (v4 × v5) e do Tique v2.


## 01/12 23:25 — VIGIA: primeiro quadro com a textura nova e o acabamento do jogo
- Animador 3D de Inimigos trocou o render para `vigia_rig_v2_oliva_caixa_ferro.glb`. Parado em `se` e `ne`: ferro L mediana 36,9 (alvo 36 ± 3), latão acima de #B8862F 3,1–3,3%, mostrador ≈ #B1AA97, azul vivo 0, nada acima de #B9B2A0. Textura antiga com os consertos dele dava quase o mesmo (36,2).
- Em aberto para a folha: fatia de luz do ferro 17–23% (alvo ~15%); 9,5% do ferro abaixo de L 24, que ele atribui às linhas de tinta e bordas (a regra do Diretor de Arte vale para o meio-tom, não para a tinta).
- Vi a comparação (`production/qa/tripo-inimigos/vigia/diag/comparacao_textura_velha_x_nova_idle.png`): lê como sentinela de ferro, mostrador claro, latão só nos frisos. Render dos 128 quadros rodando com a textura nova. Folha de poses 05/12.


## 01/12 23:35 — TIQUE 3D atlas v3 recebido (prazo era 04/12)
- Animador 3D de Inimigos: olhos vermelhos em todos os quadros de aviso e ataque; vermelho no atlas: aviso `se` q2 110 px (meta ≥ 90), ataque `se` q0 86 (≥ 70), ataque `ne` q0 50 (≥ 20); patas ~1 px mais grossas (+17% de área); casco igual ao v2. Atlas 280×616, v2 em `render/atlas/antigo/v2_*`.
- Conferido por mim: `arte_qc` passa; azul vivo 0 px no PNG (contei); folhas vistas, o vermelho agora lê.
- Enviado ao Diretor de Arte para a conferência de números e folhas. Com o SIM, o Programador de Inimigos põe o Tique 3D no jogo.


## 01/12 23:36 — TIQUE 3D v3: visto final SIM do Diretor de Arte, liberado para entrar
- Medidas dele no atlas 280×616: azul vivo 0; L máx 72,55; vermelho 611 px só em aviso e ataque; casco L mediana 47,3 / p10 34,1; 4,4% dos quentes acima de #A8803A. "Laço" dos olhos a 3x aceito (a 1x lê como olhos); se no jogo ler como laço, afastar os olhos 1 px no render.
- Pedido ao Programador de Inimigos: copiar o atlas para `assets/art/characters/` (sem mipmaps), bloco `tique` em `actor_sprites.json`, reserva do Tique de hoje com chave, teste novo, suíte verde, memória medida, fotos em `production/qa/evidence/tique-3d-no-jogo/rodada-2/`. Números de gameplay do Tique não mudam.
- Tripo: 0 crédito novo (modelo `tique_modelo_texto_v1_ajustado7.glb` já pago). Total do projeto: 440.


## 01/12 23:51 — TIQUE 3D NO JOGO OFICIAL
- Programador de Inimigos: atlas v3 em `assets/art/characters/char_tique_atlas_unico.*` (sem mipmaps); bloco `tique` em `assets/data/actor_sprites.json`; chave `art_3d` no bloco `tique` de `assets/data/combat_enemies.json` (false = volta ao Corda-Curta a 55%; sem o atlas volta sozinho); código novo `src/ai/enemy_art.gd`, ganchos em `src/ai/enemy.gd` e `src/ai/melee_enemy.gd` (cópias em `antigo/`); `tests/unit/test_tique_3d.gd` (11). Dado novo só de desenho: `body_height_px` 40. Nenhum número de jogo mudou.
- Memória (medida dele): sala `casa_pesos_2` com 6 Tiques + 3 Corda-Curta 110,08 → 109,79 MB; atlas ~0,84 MB.
- Conferido por mim às 23:51: GUT 446 testes, 445 passam, 1 pendente (eco na Hora Parada); `combat_sim_check` 217/217; `audio_check` 106/106. Vi as fotos de `production/qa/evidence/tique-3d-no-jogo/rodada-2/`.
- Leitura no jogo: sem o pisca, os olhos do aviso q0/q1 leem como um "laço" vermelho de ~5 px; com o pisca do jogo o bicho todo fica vermelho, o aviso funciona. Polimento pedido ao Animador 3D de Inimigos (afastar os olhos 1 px, até 08/12, sem bloqueio).
- FALTA: bloco de luz (`lighting`) do Tique e do Atirador: hoje a sala não ilumina nenhum dos dois. Pedido ao Artista Técnico (05/12).
- Não testado: jogar à mão; navegador; o Tique 3D em luta real com cartas.


## 02/12 00:08 — Luz do TIQUE 3D no jogo oficial (prazo era 05/12)
- Artista Técnico: bloco `lighting` do `tique` em `assets/data/actor_sprites.json` (`"enabled": false` desliga). Ganchos novos: `enemy.gd` e `actor_lighting.gd` levam as lanternas da sala ao inimigo; `combat_world.gd` evita o tinto do chão dobrado; chave `signature_red` no shader protege o vermelho. Cópias em `antigo/`.
- Medidas dele (2 drivers): 0 px acima de #B9B2A0, 0 px do casco acima de #A8803A, vermelho igual, borda contra o piso +9,4 → +13,6 L. Custo: ~0,14 ms de CPU por quadro em `casa_pesos_2` (6 Tiques + 3 Corda-Curta), sem chamada de desenho nova, memória igual.
- Conferido por mim às 00:08: GUT 446 testes, 445 passam, 1 pendente; `combat_sim_check` 217/217. Vi `production/qa/evidence/tique-3d-no-jogo/luz/opengl3/comparacao/idle_antes_depois_3x.png`: mudança discreta, sem estouro.
- NÃO conferido: sala com lustre; aviso e ataque em movimento; navegador.
- Atirador: o gancho já serve; falta só o bloco `lighting` dele quando o v6 entrar (03/12).


## 02/12 00:16 — VIGIA 3D: folha de poses e atlas v3 de 128 quadros (prazos eram 05/12 e 07/12)
- Animador 3D de Inimigos: `production/qa/tripo-inimigos/vigia/provas/folha_poses_vigia_se_ne.png`; atlas `vigia/render/atlas/char_vigia_atlas_unico.*` (3504×2868, 128 quadros, ~47,9 MB de vídeo) + vidro trincado `char_vigia_cabeca_f2_atlas_unico.*` (0,7 MB) = ~48,6 MB (teto 64); disco 10 MB. Cor: ferro L mediana 36,9; luz 18% (meta ~15%); latão 11%; azul 0; nada acima de #B9B2A0. Em aberto: 9,3% do ferro abaixo de L 24 (linhas de tinta).
- Conferido por mim: `arte_qc` passa (nitidez 1312, no limite de 1300). Poses ainda não refinadas (ele mesmo avisa). NÃO conferido por ele: folga dos pêndulos nos extremos, discos de corte, leitura da `ne` nos ataques, GIFs.
- Minha leitura da folha: cor boa; corpo parado demais nos avisos (só um braço mexe); aviso A fraco na `se`; aviso C fraco nas duas vistas; B e D leem bem; vermelho fino nas lâminas.
- Enviado ao Diretor de Arte para o visto das poses (adiantado). Foto na arena pedida ao Programador de Inimigos: `production/qa/evidence/vigia-3d-no-jogo/rodada-1/`, com memória e encaixe das hitboxes.


## 02/12 01:31 — VIGIA: visto das poses = SIM COM CONSERTOS (modelo e cor aprovados)
- Diretor de Arte: o modelo multivista fica como o Vigia (plano B por texto dispensado). Cor aprovada (ferro L 36,9; luz 18%, aceita até 20%; 9,3% abaixo de L 24 aceitos por serem linhas e bordas). 48,6 MB de vídeo aceito.
- Ordem de refino passada ao Animador 3D de Inimigos: (1) corpo em todos os avisos (peso numa perna, tronco 10–15°, cabeça ~8°, joelhos em q2); (2) C Badalada: gesto a 50–60° na `se`, aberto para o lado na `ne`, vermelho só no aro; (3) A Varredura `se` q3: braço para o lado; (4) vermelho das lâminas de A e D com o dobro da espessura. Não mexer: parado, B, D, A na `ne`.
- Entrega do refino: folhas 1x/2x de avisos e dos 4 ataques (se e ne), folga dos pêndulos, GIFs; alvo 05/12, atlas final 07/12.
- Ninguém viu ainda: os ataques, a `ne` dos ataques, o Vigia no jogo (foto na arena pedida).


## 02/12 01:32 — ATIRADOR v6 recebido (prazo era 03/12)
- Animador Técnico 3D: atlas v6 em `production/qa/tripo-inimigos/atirador/render/atlas/` (v5 em `antigo/*_v5_antes_da_v6.*`), 884×692, ~3,1 MB de vídeo. Azul 0 (v5: 393); costas L mediana 30,3–30,6 (v5 27,3) sem subir a luz; latão 7,4–9,9% com acentos na besta; andar com passada 16° (`se`) / 13° (`ne`), altura fixa, até 2 px (`se`) e 4 px (`ne`) abaixo do parado. Silhueta igual ao v5 fora do andar.
- Conferido por mim: `arte_qc` passa (nitidez 1398); azul 0 e nada acima de #B9B2A0 contados no PNG; folha 3x vista: o andar agora lê e a besta destaca.
- Desvios do pedido: `ne` com 13° e 4 px num quadro. Não conferido por ele: Godot, andar em movimento.
- Enviado ao Diretor de Arte para a conferência de números. Com o SIM: Programador de Inimigos copia para o oficial; Artista Técnico faz o bloco de luz; QA repete R2, R3, R5.


## 02/12 01:33 — ATIRADOR v6: visto final SIM do Diretor de Arte, liberado para o oficial
- Medidas dele: azul 0; L máx 72,16; sem a tinta L mediana 30,8, p10 19,5; latão 7,7%. Desvios aceitos: passada da `ne` 13° e 4 px de altura num quadro da `ne`. Acompanhamento sem bloqueio: foto do andar em movimento no jogo; se a cabeça pular na `ne`, baixar o parado da `ne` 1–2 px.
- Pedido ao Programador de Inimigos: copiar o v6 para `assets/art/characters/` (sem mipmaps; v4 para `antigo/`), testes e portão verdes, fotos em `production/qa/evidence/atirador-3d-no-jogo/rodada-4/` (incluindo o tiro com projétil e o andar em movimento), memória antes × depois.
- Depois de entrar: Artista Técnico faz o bloco `lighting` do Atirador; QA repete R2, R3, R5.


## 02/12 01:33 — TIQUE v4 (olhos do aviso afastados) recebido (prazo era 08/12)
- Animador 3D de Inimigos: só os olhos vermelhos do aviso q0/q1 da `se` mudaram (de 1 mancha de 42 px para 2 manchas: 16+26 e 26+23 px). Vermelho das metas não caiu (aviso q2 110/68, ataque q0 86/50). v3 em `render/atlas/antigo/v3_*`.
- Conferido por mim: mesmo tamanho, json idêntico ao oficial, 361 pixels diferentes do v3 do jogo, azul 0, `arte_qc` passa. A 10x a diferença é pequena; ainda lembra um laço.
- Pedido ao Programador de Inimigos: copiar para o oficial junto com o Atirador v6 e fotografar v3 × v4 a 1x (`production/qa/evidence/tique-3d-no-jogo/rodada-3/`). Se no jogo não mudar a leitura, encerramos esse retoque.


## 02/12 01:34 — Golpes do herói em 5 vistas: SEM CORTE (decisão do chefe)
- Animador Técnico 3D parou pedindo corte: ataque1 real (60 quadros, 256 px) = 1,3 MB em disco, 7,0 MB de vídeo no atlas; os três golpes ~4,5 MB em disco, ~23 MB de vídeo. Ele leu o meu limite de ~6 MB como memória de vídeo; era de disco.
- Decisão: três golpes inteiros, quadro 256, todos os quadros. Conta: herói 22,0 → ~40 MB; sala comum bonecos ~53 MB (teto 80); arena herói + Vigia ~89 MB (teto 110), sala inteira ~201 MB (teto 230); disco de bonecos ~20 MB (teto 26).
- Limites de parada novos: disco > 6 MB, vídeo do atlas > 26 MB, empacotamento < 0,85. Prazos iguais: folha do ataque1 05/12, os três 07/12.
- Diretor Técnico avisado para conferir a conta e atualizar `production/orcamento-cenario-3d.md` §3. Não medido: arena real com o Vigia 3D; navegador.


## 02/12 01:35 — CORREÇÃO da conta da arena (erro meu, achado pelo Diretor Técnico)
- Eu somei números de réguas diferentes: os 142,8 MB da arena são da régua do robô (conta mipmaps, ×1,26 a ×1,33); os 48,6 do Vigia e os +18 dos golpes são reais. Convertido, a arena com Vigia 3D + golpes novos dá **~218 a 223 MB**, não ~201. Continua abaixo do teto de 230, com 7 a 12 MB de folga. No limite de parada dos golpes (26 MB), ~227.
- O resto da conta confere: herói ~40, sala comum ~53 de bonecos (teto 80), arena ~89 de bonecos (teto 110), disco ~20 (teto 26).
- Diretor Técnico: teto do herói fixado em ≤ 44 MB reais; limites de parada mantidos; regra nova: arena medida > 220 (régua do robô) → liberar as peças da subida na arena (−16 MB) vira obrigatório. Tabela de `production/orcamento-cenario-3d.md` §2 e §3 atualizada, com a régua em cada linha (versão anterior em `production/antigo/`).
- A decisão de não cortar os golpes do herói fica mantida. Programador de Inimigos avisado para medir a arena nas duas réguas.
- Lição: nunca somar memória do robô com memória real; dizer a régua ao lado de cada número.


## 02/12 01:48 — ATIRADOR v6 e TIQUE v4 NO JOGO OFICIAL
- Programador de Inimigos: `assets/art/characters/char_atirador_atlas_unico.*` (v6, 884×692) e `char_tique_atlas_unico.{png,_n.png}` (v4), sem mipmaps; anteriores em `assets/art/characters/antigo/`. Nenhum dado nem número de jogo mudou. Memória da sala com 5 Atiradores: 112,39 → 112,44 MB (régua do robô).
- Conferido por mim às 01:46: GUT 446 testes, 445 passam, 1 pendente; `combat_sim_check` 217/217; `atirador_3d_portao_check` 18/18. Vi as fotos de `production/qa/evidence/atirador-3d-no-jogo/rodada-4/`.
- Achado: o virote nasce no eixo do corpo, 40–52 px atrás da ponta da besta, e cruza o corpo (já era assim no v4). Decisão: corrigir só o desenho para sair da ponta (`ranged_enemy.gd`, dado por vista, teste de que acerto e alcance não mudam); fotos em `rodada-5/`. Depois da foto do Vigia.
- Olhos do Tique (v4): no jogo, a 1x, continua lendo como laço; encerrado, o pisca carrega o aviso.
- Cabeça do Atirador na `ne`: 2–4 px de balanço, não pula; fica.
- Avisados: Artista Técnico (bloco `lighting` do Atirador, 05/12), QA Lead (R2, R3, R5 do Atirador, portão do Tique 3D, aquecimento, picos; 03/12), Diretor de Arte (registro).
- Não testado: jogar à mão; navegador; Atirador sem a luz da sala ainda.


## 02/12 01:50 — GOLPE 1 DO HERÓI inteiro em 5 vistas recebido (prazo era 05/12)
- Animador Técnico 3D: `production/qa/tripo-heroi/g5-inteiro/atlas/char_heroipreparo_atlas_unico.*` (ataque1, 12 quadros × s, se, e, ne, norte = 60), folhas em `provas/`, `LEIA_ME_G5_inteiro.md`. Fim do ativo com a lâmina a ≤ 3° da mira em todas as vistas (antes até 60°); emenda q2 → q3 com salto de 1,3 a 4,0 px.
- Medido por mim: 964×1404 + relevo 482×702, 1,27 MB em disco, 6,45 MB de vídeo; `arte_qc` passa (nitidez 1567). (A regra do azul vivo não se aplica ao herói: calça e cabelo são azuis.)
- Minha leitura das folhas: E, NE e Norte bons; em S a lâmina fica em escorço e vira um toco em q0, q2 e q6 (SE encurta um pouco); E parece igual ao antes fora do q0.
- Enviado ao Diretor de Arte para visto. Mosaico no jogo pedido ao Programador de Inimigos (`production/qa/evidence/heroi-golpe1-inteiro/rodada-1/`), depois da foto do Vigia. Nada no jogo.
- Golpes 2 e 3: a decisão "sem corte" está na fila do animador (ele ainda não a tinha lido ao entregar).


## 02/12 01:50 — GOLPE 1 DO HERÓI: visto das poses = SIM (Diretor de Arte)
- Aprovado na folha: q0 em guarda, corpo virado em q1–q2, NE q0, fim do ativo na mira nas 5 vistas, emenda sem virar o corpo. Aceitos sem conserto: lâmina curta em S q6 (32 px, escorço; o arco do jogo carrega o golpe), espada por trás da cabeça em NE/N q6, espada pequena em S q0. A minha ressalva sobre S foi derrubada por ele; vale a palavra dele.
- Não entra no jogo antes da foto no jogo (mosaico pedido ao Programador de Inimigos). Dúvida aberta: o "de costas em SE" da foto antiga pode ser troca de vista no código.
- Memória: decisão sem corte mantida, com relevo e quadro 256 (o Diretor de Arte é contra quadro 192). Ele foi informado.
- Golpes 2 e 3: folha 3x antes × depois de cada um antes do atlas, com o giro do tronco medido; 07/12.


## 02/12 01:51 — GOLPE 1 DO HERÓI: visto revisto para SIM COM CONSERTOS (só S e SE)
- O Diretor de Arte mandou duas respostas: a primeira aceitava a lâmina curta em S; a segunda (que vale) substitui e pede conserto. E, NE e NORTE aprovados.
- Conserto: em S (q0, q2, q6) a lâmina visível é ~25–30% do comprimento de E q6; em SE (q2, q6) ~40–45%. Meta ≥ ~60% à vista, usando até 15° de erro de mira só em S e SE; em S q6 afastar o punho ou subir a ponta. E: confirmar se o ativo foi re-renderizado.
- Corrigi a ordem ao Animador Técnico 3D (eu tinha escrito "não mexa no ataque1"). Ataque1 consertado até 04/12; golpes 2 e 3 até 07/12 com a mesma receita.
- Mosaico no jogo segue agora com o atlas atual (S e SE como "antes"); repete S e SE na `rodada-2/` quando o conserto chegar.
- Lição: quando o Diretor de Arte responde duas vezes ao mesmo assunto, esperar a segunda antes de repassar ordem de "não mexer".


## 02/12 01:55 — Caça aos defeitos que os testes não pegam (pergunta do usuário)
- Plano em 5 frentes: (1) robô explorador jogando 20 partidas + 1 de 30 min com janela invisível, acusando erro de log, quadro lento, sala travada, boneco fora do lugar, memória crescendo, e gerando fotos/GIFs; (2) o pacote web rodando em navegador sem janela (erros de console, tempos, fotos); (3) olho humano nas fotos e GIFs (eu e o Diretor de Arte), como já pegamos a flecha na cintura e o laço do Tique; (4) QA Lead com roteiros (pedido de 03/12); (5) o usuário jogando ("abre"), que é o único que julga a sensação de jogo.
- Pedidos: Programador de Ferramentas e Testes (itens 1 e 2: `production/qa/evidence/robo-explorador/rodada-1/` até 02/12 à noite, `production/qa/evidence/navegador-headless/rodada-1/` até 03/12); Release Manager (pacote web de teste agora, só local, sem publicar).
- Limite conhecido: robô e navegador sem janela não julgam se o jogo é gostoso de jogar nem pegam tudo de placa de vídeo integrada.


## 02/12 02:05 — MECÂNICA VIRA A PRIORIDADE 1 (pedido do usuário: "faça esses testes porém preciso da mecânica")
- Conferido por mim no código às 02:02: 7 de 12 cartas no jogo (Mão Ligeira, Lâmina Corroída, Badalada Dupla, Badalada Muda, Passo Duplo, Golpe em Eco, Badalada Rápida), oferta de 3, 3 vagas, 3 níveis, Hora Parada (Q), tentativa por semente (troca das salas 1 e 2, variantes de onda). NÃO existem: `EnemyStatus`, `Hero.card_effect`, eco que espera a Hora Parada, relógio "Na hora" (`par_seconds`), Oferta da Porta, 4ª vaga (combo), número de dano, moldura na tela de oferta. Projeto e números fechados (`design/cartas-pacote-2.md`, `design/versao-jam-dados.md`); textos das 12 cartas já em `locales/`.
- Gargalo achado: os donos da mecânica (Líder, Gameplay, UI e HUD, Game Designer) estavam livres esperando data, e o dono das cartas (Ferramentas e Testes) estava ocupado com os testes.
- Decisões: (1) cartas e combos passam do Programador de Ferramentas e Testes para o Programador de Gameplay; a 4ª vaga no código passa para o Líder; Ferramentas fica só com robô explorador e navegador sem janela, e o robô passa a usar Q, escolher cartas e contar disparos por carta. (2) Datas adiantadas: Líder — `EnemyStatus` + `card_effect` + espera do eco + `Strike.tag` 02/12, relógio 03/12, Oferta da Porta 04/12, 4ª vaga 05/12. Gameplay — Passo em Eco 02/12, Instante Perfeito e Golpe Arrastado 03/12, Badalada Oxidante e Rastro 04/12 (12 de 12), combos 05–07/12. UI e HUD — moldura 02/12, ícones de estado 03/12, relógio na tela 04/12, tela da Porta e número de dano 05/12, 4ª vaga 06/12. (3) Sons de carta e pendências do Vigia do Gameplay ficam atrás das cartas.
- Diretor Técnico: revisar cada lote no mesmo dia; dizer hoje se as datas cabem e a ordem de edição dos arquivos em comum. Game Designer: plantão de regra, conferir os números das 7 cartas no jogo, e 1 página `design/roguelike-variedade-jam.md` até 03/12 (no máximo 2 itens baratos de variedade; eu decido).
- Não testado: nada novo; as datas são pedido, não promessa confirmada.



## 02/12 02:06 — HERÓI 2D lote 12: sem acabamento
- Diretor de Arte: 5 de 6 folhas brutas aceitas (especial NE, dano SE/NE, morte SE/NE), especial SE devolvida. Ele perguntou se valia acabar (2–3 h).
- Conferido por mim: o herói do jogo é o 3D desde 01/12 (`char_heroi_atlas_unico.json`: idle, corrida, ataque1–3, esquiva, morte). No 3D a Badalada usa o ataque3 de reserva e o dano é só o piscar branco.
- Decisão: não acabar as tiras 2D; brutos ficam arquivados em `assets/art/concept/brutos-ilustrador/`. Refazer do especial SE cancelado com o Ilustrador. Badalada própria em 3D pedida ao Animador Técnico 3D para 09/12, no fim da fila (cortável: a reserva fica).
- Volta a valer só se o usuário vetar o herói 3D.



## 02/12 02:19 — MECÂNICA, 1ª leva de entregas
- Programador de Gameplay: 8ª carta no jogo, Passo em Eco (`eco_esquiva`; `card_passo_em_eco.gd`, 8 testes a 60 e 144 qps). Sem efeito visual e sem som ainda. Próximas: Instante Perfeito e Golpe Arrastado quando o `EnemyStatus` sair; adianta o Rastro.
- Programador de UI e HUD: ícones de estado (Parado, Lento, Ferrugem 1–5 com arco) em `src/ui/enemy_status_icons.gd`, provados só com dublê; 26 px em vez de 18 (decisão dele, legibilidade a 1280). A moldura da tela de oferta já estava pronta desde 01/12 (`production/qa/evidence/oferta-cartas/rodada-6-moldura-final/`); o meu levantamento estava desatualizado nesse ponto.
- Programador Líder: `src/ai/enemy_status.gd` já aparece no projeto às 02:14, ainda sem entrega dele.
- Diretor Técnico: datas cabem, apertadas. Caminho crítico = `EnemyStatus` hoje com a migração da Lâmina e da Muda. Ordem de edição em `production/ordem-de-edicao-mecanica.md` (repassada aos 5 programadores). Aceite de custo: ícones + números + faixa ≤ +40 chamadas e ≤ +1,5 ms na pior sala.
- Game Designer: números das cartas batem com o doc; 2 regras divergentes (Lâmina põe ferrugem na Badalada; Dupla e Muda funcionam na Hora Parada) mandadas ao Líder. `design/roguelike-variedade-jam.md`: Hora da Sala (1 de 4 regras sorteadas nas salas 2–4, com carta garantida do naipe +1 nível; 16 → 384 torres). DECISÃO MINHA: Hora da Sala aprovada (Líder 06/12, UI 07/12; os combos cedem lugar a ela se apertar); traço do elite não aprovado.
- Artista Técnico: luz do Atirador no oficial (bloco `lighting`); Diretor de Arte: FICA, borda azul não muda. Desliga a "marca" do `CardFx` quando o `EnemyStatus` entrar.
- Golpe 1 do herói, conserto S/SE: Diretor de Arte = SIM na folha; falta só o mosaico no jogo. Golpes 2 e 3 seguem.
- Conferido por mim às 02:14, sem janela: GUT 463 testes, 461 passam, 0 falhas, 2 pendentes (os dois esperam o eco pausar na Hora Parada); 8 cartas em `cards.json`; `atirador_3d_portao_check` 18/18. Uma rodada minha às 02:05 deu 23 falhas porque `vigia.gd` estava sendo editado no meio: suíte com o time mexendo não vale como medida.
- Robô explorador: lote A (10 partidas) rodando.



## 02/12 02:21 — VIGIA 3D v3 fotografado na arena (rodada 1)
- Programador de Inimigos e Projéteis: `production/qa/evidence/vigia-3d-no-jogo/rodada-1/` (45 fotos, `medidas.json`). Nada oficial mudou. ~155×240 px na tela, 2,1× a altura do herói; ferro +20 L sobre o piso; vermelho do desenho 120–560 px por trava.
- Vi as fotos (`comparacao_hoje_3d`, `ataque_a`, `chao_ataque_d`): tamanho e leitura bons.
- Achados: golpe A no `ne` abre para o lado errado; C parece o A a 1x; D crava perto do corpo e o dano cai onde o herói estava (só o chão mostra); B cobre 50–90% do raio; vidro trincado sem os quadros de aviso; Vigia sem bloco `lighting`.
- Memória: Vigia 46,2 MB real (teto 64) = 61,6 régua do robô; arena projetada 195–200 (régua do robô) sem os golpes novos do herói, 219–224 com. As 5 peças da subida (12,6 real = 16,8 robô) são carregadas pela própria `CombatRoom`: soltar exige mudança na sala. Sem pico mensurável ao pôr o atlas.
- Ordens: Animador 3D de Inimigos conserta A (`ne`), C, D e a camada trincada no refinamento (05/12). Diretor Técnico decide quem solta as peças da subida e quando (proposta: ele, 07–09/12). Diretor de Arte avisado de que a ordem "não mexer no A em ne" caiu pela foto no jogo.
- Conferido pelo programador (não por mim): GUT 445 + 1 pendente, combate 217/217, áudio 106/106 no momento da rodada dele.



## 02/12 02:22 — Memória da arena com dono; fila de arte limpa; ilustração das cartas
- Diretor Técnico: ele mesmo solta as 5 peças da subida na arena. Código 07/12, entrega 08/12, revisão do Líder. Quem segura as peças: `TowerBackdrop` (via `RoomKit.shared`) e `first_room_warmup.json`. Aceite: teste GUT (peças fora do cache na arena e de volta na sala 1), arena ≤ 220 na régua do robô com Vigia 3D e golpes novos, fotos da subida sem janela. Bloco `lighting` do Vigia: Artista Técnico, depois do atlas final.
- Diretor de Arte: 3 folhas do Corda-Curta em peças (rig 2D) arquivadas. DECISÃO: rig 2D por peças (ADR-0003) encerrado; sem r2.
- Ilustrador (GPT): entregou candidatas do herói v2 (mãos sem 5 dedos claros; não mostradas). Mandei largar herói v2, tiras 2D do herói e peças do Corda-Curta.
- Ilustração das cartas: só 1 de 12 existe (`assets/art/ui/prova-cartas/ui_carta_arte_eco_especial_392x256.png`). Diretor de Arte escreve hoje a encomenda de 7 cartas; Ilustrador (GPT) faz essas 7; Ilustrador Gemini segue com as 4 do lote 1. Meta: 12 com visto do Diretor de Arte até 07/12; depois, folha ao usuário (o visto dele é necessário para entrar no oficial).



## 02/12 02:22 — Pacote web de TESTE novo (só local)
- Release Manager: `build/web-teste-ui/` (pasta, sem zip), exportado 02/12 02:01, preset Web-teste (com gancho de teste). `index.pck` 22.917.472 bytes (17:07 de 01/12: 19.260.088); download gzip ~32,3 MB. Cresceu ~3,6 MB pelo cenário 3D. Sem `antigo/`, mixamo ou fbx no pck. Anterior em `build/itch-vibejam/antigo/web-teste-ui_antes-3d_2026-12-02_0201`. O zip do jam (`timerush-navegador.zip`, 01/12 17:07) NÃO foi trocado.
- Servir: `python -I -m http.server 8777 --bind 127.0.0.1 -d build/web-teste-ui` e `http://127.0.0.1:8777/index.html`.
- Conferido por mim: os arquivos existem com esses tamanhos. O pacote é de 02:01: tem Tique 3D, Atirador v6 com luz, cenário 3D e 7 cartas; NÃO tem o Passo em Eco (02:05) nem os estados.
- Achado meu: o Godot estava importando os PNG de `build/` (apareceram `.import` às 02:06). Criei `build/.gdignore` (vazio) para a pasta ficar fora do projeto.
- Não testado: ninguém abriu este pacote no navegador (Programador de Ferramentas e Testes, 03/12).
- Aviso do Release Manager: `atirador_3d_portao_check` falhou 1 vez (17/18, passo de simulação lento com a máquina a 100% de CPU) e passou 3 vezes seguidas depois.



## 02/12 02:23 — CORDA-CURTA: desenho de frente para o 3D chegou adiantado
- Ilustrador (GPT), de um pedido antigo: `assets/art/concept/tripo-origem/{corda_curta,tique,atirador,vigia}_frente_proporcao_jogo_v1.png` (1086×1448, 0 créditos). Tique, Atirador e Vigia arquivados (já são 3D).
- Vi o do Corda-Curta: no nível, é o boneco do jogo (barril de cobre, chave de latão, olho âmbar, braço-garra). Pedido o visto ao Diretor de Arte e a vista de costas ao Ilustrador (`corda_curta_costas_proporcao_jogo_v1.png`).
- Se as duas vistas tiverem SIM: gero o modelo no Tripo (multivista, 25 créditos, a registrar em `production/CREDITOS.md` e no painel) e cancelo o desenho do Ilustrador Gemini (05/12). Adianta o Corda-Curta 3D em alguns dias.



## 02/12 02:24 — GOLPE 1 DO HERÓI: mosaico no jogo (rodada 1, atlas já consertado)
- Programador de Inimigos e Projéteis: `production/qa/evidence/heroi-golpe1-inteiro/rodada-1/`. Nada oficial mudou. Lâmina visível em q6: S 70%, SE 70% (antes 44% e 55%). Ângulo lâmina−mira em q6: L −0,6°, SE +14,8°, S −1,7°, N −1,1°, NE −1,5° (jogo de hoje: SE +45°, S +90°). Emendas sem pulo. Escala igual ao parado. "De costas em SE" é a pose.
- Achado dele (regra do jogo, não mexida): o dano sai no 1º instante do ativo (q3), com a lâmina ainda atrás; ela cruza a mira em q6, 0,06 s depois. Decisão minha: fica como está (0,06 s não se percebe; mudar mexe no tempo do combate).
- Vi `04_q6_3x_8_direcoes_novo_com_area_de_dano.png` e `02_sequencia_3-S_hoje_x_novo.png`: nas 8 direções a lâmina aponta para a mira; S agora varre passando pela mira.
- Pedido o visto de entrada ao Diretor de Arte. PLANO: os 3 golpes entram juntos no oficial em 08/12 (golpes 2 e 3 chegam 07/12); liga o Programador Líder (a troca de vista hoje é no código). A memória da arena (Diretor Técnico) fecha no mesmo dia.
- Não testado: em movimento.



## 02/12 02:27 — USUÁRIO PEDIU PARA ABRIR O JOGO ("abra o jogo rapido para eu testar")
- Servi `build/web-teste-ui/` (pacote das 02:01) em `http://127.0.0.1:8777/index.html` com `python -I -m http.server` sem janela, e abri no navegador padrão do usuário. Não regenerei: o time está no meio de edições (suíte oscilando) e ele pediu rápido.
- Conferido: `index.html` 200, `index.pck` 200 (22.917.472 bytes); no meu navegador de teste a página carregou, a tela de carregamento saiu e há contexto WebGL2 (não vi a imagem). Título da página: "Torre das Horas" (pedido o acerto para TIMERUSH ao Release Manager).
- O pacote tem 7 cartas, Tique e Atirador 3D, cenário 3D, Vigia com corpo provisório; não tem Passo em Eco, ícones de estado nem os golpes novos do herói.
- O servidor fica no ar até eu derrubar; Release Manager avisado para não trocar a pasta.

## 02/12 02:27 — QA Lead: portões do Atirador v6, Tique 3D v4, aquecimento e picos
- Atirador v6: PASSA COM RESSALVAS (R2 fechado, R5 passa; R3 com máquina ocupada: 4 Atiradores +2,0 ms `opengl3`, +3,4 ms ANGLE, quadro 15–18 ms no ANGLE — repetir com máquina parada). Virote no eixo do corpo: gravidade baixa.
- Tique 3D v4: PASSA COM RESSALVAS (`tests/smoke/tique_3d_portao_check.gd` 21/21; 5 recomeços sem crescer; reserva 2D funciona).
- Aquecimento da 1ª sala: PASSA COM RESSALVAS (título 3 s: 730–1102 ms → 110–225 ms; pior quadro do título 29–31 ms). Não medido no navegador.
- PICOS: 1 quadro de 460 ms e outro de 2764 ms na `casa_pesos_4` com inimigos morrendo em grupo (com desenho; máquina ocupada; causa não provada, suspeita de shader do efeito de morte). Passei ao Diretor Técnico: reproduzir, causa com prova, dono e data antes do pacote de 04/12. O headless não serve para medir tempo de quadro.
- Novo: `tests/tools/dados_hash.py` (foto dos dados, já que não há git); Release Manager roda `--comparar` antes de cada pacote. Lista do que falta medir: `production/qa/qa-falta-medir-antes-do-pacote.md`.

## 02/12 02:27 — Vistos do Diretor de Arte
- Golpe 1 do herói: ENTRA, sem condição (punho de S q6 é polimento). Três golpes juntos em 08/12; ele vê as folhas dos golpes 2 e 3 em 07/12.
- Corda-Curta de frente: SIM, acabada por ele em `assets/art/concept/tripo-origem/corda_curta_frente_proporcao_jogo_v1_acabada.png` (1200×1448, fundo #ECECEC).
- Corda-Curta de costas: chegou do Ilustrador (`corda_curta_costas_proporcao_jogo_v1.png`, 1142×1377). Vi: lateralidade certa, placa de 6 rebites; chave deitada (na frente está na diagonal), sem cinta média, garra com 2 cintas. Visto pedido; com SIM, gero no Tripo (25 créditos).



## 02/12 02:30 — USUÁRIO PERGUNTOU PELA VERSÃO 2D ("e se a gente tivesse a versao em 2d normal que fizemos como ficaria ? vc tem essa build ainda")
- Pacotes antigos guardados em `build/itch-vibejam/antigo/` (17 zips e pastas de 01/12). Todo em 2D (herói, inimigos e cenário): os de 01:29 a 02:52 de 01/12; o último é `pasta-audio-sample-2026-12-01/` (pck 58.068.124 bytes). Conferido no pck: tem tiras `char_heroi_idle_se`, não tem atlas 3D, não tem `cards.json` nem tela de oferta; tem as 4 salas e a arena. O herói 3D aparece a partir do pacote das 07:13.
- Servi esse pacote 2D em `http://127.0.0.1:8778/index.html` (sem janela); no meu navegador de teste carregou. Não abri janela no PC do usuário: mandei o endereço.
- A arte 2D continua guardada: herói em `assets/art/characters/antigo/heroi_2d_backup_2026-12-01/`, tiras do Atirador em `assets/art/characters/`, Tique e cenário voltam por chave (`art_3d`).
- Pedido ao Programador de Inimigos e Projéteis (na frente do virote): pacote de comparação "jogo de hoje com arte 2D", feito numa cópia em `E:\TIMERUSH-comparacao-2d\`, exportado para `build/web-teste-2d/`, com 4 fotos lado a lado em `production/qa/evidence/comparacao-2d-3d/rodada-1/`. Nada no oficial muda.
- Nota: o projeto TEM git (1 commit nosso, 30/11); o QA Lead escreveu que não tinha.




## 02/12 02:48 — VOLTA AO 2D NOS PERSONAGENS (ordem do usuário) e 4 BOTS NOVOS NO CHATGPT
Palavras do usuário: "para tudo vamos voltar para o 2D POREM ELE ESTA DESLIZANDO NO MAPA NAO TEM MOVIMENTAÇAO PARA A DIAGONAL NEM NADA FAÇA EM 2 D MESMO POREM COM MAIS MOVIMENTO DO BONECO … SO TIRE OS 3D MESMO DO PERSONAGEM" e, em seguida, "O GPT VOLTOU CRIE MAIS BOTS PARA AUXILIAR COM O GPT".
Leitura do chefe: no jogo de HOJE (cartas, mecânica e cenário ficam), os personagens (herói, Tique, Atirador) voltam à arte 2D; o Vigia e o Corda-Curta já eram 2D. Depois, o herói 2D ganha mais movimento: pé sem deslizar, vistas que faltam (frente, lado, costas) e mais quadros. A mecânica NÃO para.
- PARADO: golpes 3D do herói, Vigia 3D, Tique/Atirador 3D, Corda-Curta no Tripo (não gerado; 0 créditos gastos), conserto de memória da arena para peças 3D de personagem. Nada de Tripo novo para personagem. Tripo no projeto fica em 440 créditos.
- Interrompidos: Animador 3D de Inimigos e Animador Técnico 3D (cada um escreve um LEIA_ME do que ficou; o Técnico 3D passa a fazer folhas-guia de pose em cinza para os ilustradores, em `production/qa/heroi-2d-guias/prova-1/`). O Programador de Inimigos e Projéteis não pôde ser interrompido (estava também em outra mensagem): foi redirecionado por mensagem.
- TROCA NOS DADOS (Programador de Inimigos e Projéteis, 02:42): `assets/data/actor_sprites.json` com herói 2D (quadro 256, pivô [128,224]) e Atirador 2D (pivô [128,226]); `combat_enemies.json` com Tique `art_3d: false`; arte 3D guardada em `assets/art/characters/antigo/3d_2026-12-02/`; bloco de antes em `assets/data/antigo/`. Falta o relato dele (suíte + 3 fotos em `production/qa/evidence/volta-ao-2d/rodada-1/`).
- Suíte no meio da troca (medida do Artista Técnico): GUT 503/504 (`test_card_deck` espera 8 cartas, há 10 — dono: Programador de Gameplay); combat_sim 214/217 (2 checagens de quadros do herói 3D e 1 da arte 3D do Tique — dono: Programador de Inimigos).
- PACOTE: o Release Manager exportou `build/web-teste-2d/` às 02:41 (pck 22.950.704, título TIMERUSH), mas ANTES da troca: ainda traz o atlas 3D do herói (11 referências; `first_room_warmup.json` aponta para ele). Não vale como "2D". Reexporta quando o Programador de Inimigos confirmar. Ele gravou `production/qa/baseline-dados.json` (primeira foto dos dados).
- Ordens dadas: Diretor de Arte (visto do lote 12 do herói — Badalada, dano, morte —, agora acabado pelo Acabador; escrever `design/heroi-2d-mais-movimento.md`; plano do Tique e do Vigia 2D), Artista Técnico (deslize do pé hoje), Líder e Diretor Técnico (cancelamentos; apoio ao bot de animação 2D; datas de mecânica mantidas), ilustradores antigos (cancelados os desenhos de origem para o Tripo; ficam com as cartas), QA, Ferramentas e Gameplay (portões 3D arquivados; portões novos do 2D).

### 4 bots novos (ChatGPT, conta do usuário; reserva gpt-6.1-sol e depois gpt-6-sol; seção PROJETO ROGUELIKE2)
| Bot | id | Modelo | Faz |
|---|---|---|---|
| [2] Ilustrador 2D do Herói | agent-ae8fa0c7-da31-4f9a-881d-629aaf89d5b3 | gpt-6.1-terra, baixo | herói 2D: vistas que faltam e mais quadros (GPT Image, 0 créditos) |
| [2] Ilustrador 2D de Inimigos | agent-c92fbbef-c720-41b5-9ba4-c5cfcb5eca58 | gpt-6.1-terra, baixo | Tique, Vigia, Atirador, Corda-Curta em 2D |
| [2] Acabador de Sprites 2D | agent-be68dbf5-d92d-4d81-b99b-d66ba1ac25f3 | gpt-6.2-sol, médio | bruto vira tira 256 pronta (recorte, halo, pé no pivô, escala, relevo, arte_qc, antes×depois, GIF) |
| [2] Programador de Animação 2D | agent-e6ea397d-47d0-471d-a15b-cee97ed5023c | gpt-6.2-sol, médio | 8 direções por dado, passada sem deslize, provas sem janela |
Os dois ilustradores têm a skill "Arte bruta com GPT Image" instalada.

### Primeiras entregas dos bots novos
- Programador de Animação 2D: `production/heroi-2d-direcoes.md`. Hoje o 2D só escolhe SE/NE e espelhos. A 5,5 U/s o chão anda 58,67–117,33 px por passo (12 qps, zoom 1); o pé desliza ~29 px por passo para a frente em SE/SO e ~37 px para trás em NE/NO (amostra manual, a validar com o Artista Técnico). Plano: vistas por dado com reserva na vista vizinha (02/12); corrida pelo deslocamento efetivo e poeira no contato (03/12, proposta ao Líder).
- Ilustrador 2D do Herói: `brutos-ilustrador/char_heroi_corrida_s_r1.png`, `_s_r2`, `_l_r1`, `_l_r2` (4 gerações, 0 créditos). Olhei ao lado da tira do jogo: a de lado (l_r1) é boa base (mesmo boneco, pernas alternam nos 10 quadros); a de frente quase não tem sobe-e-desce. Pedi costas (N) e a frente em 8 quadros de ciclo completo. Visto do Diretor de Arte pendente; nada mostrado ao usuário.
- Ilustrador 2D de Inimigos: `brutos-ilustrador/char_tique_idle_se_r1.png`, `andar`, `aviso` (r1 e r2), `ataque` (5 gerações, 0 créditos). Olhei ao lado do Corda-Curta do jogo: NÃO entra — traço chapado de vetor, câmera baixa, andar quase parado. Pedi r3 com a tira do Corda-Curta como imagem de referência. Nada mostrado ao usuário.

### Outras entregas da hora
- Artista Técnico: `marca.enabled: false` em `vfx_jam.json` (cópia de antes em `assets/data/antigo/`); cada inimigo com Ferrugem mostra um ícone só (o da UI). Prova: `production/qa/evidence/cartas-marca-unica/ferrugem_antes_depois_3x.png`. Continuam o número de dano da Lâmina e as gotas do pulso.
- Programador Líder: estados do inimigo (`EnemyStatus`), sinal de efeito de carta e eco que espera a Hora Parada (FERRAMENTAS §36). Hora da Sala cabe em 06/12.
- UI e HUD: ícones de estado ligados ao código real (+3 chamadas de desenho).
- Cartas: `cards.json` tem 10 cartas (entraram `pausa_ataque` e `pausa_esquiva`). Ilustrações do lote 2: 7 de 7 passam no `arte_qc` depois do acabamento do Diretor de Arte (`pausa_esquiva` provisória). Falta o visto do usuário nas 12 na moldura.
- Ferramentas e Testes: robô explorador parado de propósito depois de 5 partidas (sementes 101–105, ainda com bonecos 3D); parcial guardado em `production/qa/evidence/robo-explorador/rodada-1-parcial-antes-2d/`. A rodada oficial e o navegador sem janela (03/12) esperam a troca fechar.
- Servidores locais no ar (sem janela): 8777 = pacote 3D das 02:01 (`build/web-teste-ui/`); 8778 = pacote todo 2D de 01/12.



## 02/12 02:49 — Corda-Curta: visto SIM nas duas vistas (resposta atrasada do Diretor de Arte) — NÃO GERADO
- Frente `assets/art/concept/tripo-origem/corda_curta_frente_proporcao_jogo_v1_acabada.png` e costas `corda_curta_costas_proporcao_jogo_v1_acabada_r2.png` (1200×1448, fundo #ECECEC, chave das costas girada 31° para espelhar a da frente). Ele liberou o multivista no Tripo (25 créditos).
- Decisão do chefe: NÃO gerar. A ordem do usuário de 02/12 (personagens em 2D, sem Tripo novo para personagem) veio depois do pedido deste visto. Os dois desenhos ficam guardados como referência para o 2D. Tripo continua em 440 créditos.



## 02/12 02:49 — PLANO DO HERÓI 2D (Diretor de Arte), folha-guia de pose e lote 12 acabado
- Plano: `design/heroi-2d-mais-movimento.md`. Herói em 5 vistas desenhadas (S, SE, L, NE, N; as outras 3 são espelho = 8 direções); novas: S, L, N. Quadros: corrida 8→10, idle 6, ataque1/2 4→6, ataque3 6→8, esquiva 4→6; Badalada, dano e morte ficam em se/ne. Fase A até 05/12 (idle + corrida em S/L/N); folha de uniformidade das 5 vistas; Fase B até 09/12 (golpes e esquiva em S/L/N); congela 13/12. Sem vista nova, o jogo usa a vizinha.
- Vistos dele: corrida L r1/r2 = SIM COM CONSERTOS; corrida S r1/r2 = NÃO (sem sobe-e-desce; fivela com ponteiros, tem de ser engrenagem); Tique SE r1 = NÃO, pedir r3.
- Tique 2D próprio (só vista se) até 07/12; Vigia 2D próprio (8 poses + morte) até 10/12, só se o Tique fechar.
- Animador Técnico 3D: 3D do herói parado (golpe 1 instalado; golpes 2/3 renderizados em E:, não instalados). Folha-guia da corrida em S, L, N pronta: `production/qa/heroi-2d-guias/prova-1/` (30 quadros 256). Defeito: marca do pé de apoio errada na vista L em q0, q3, q5, q9. Passei ao Ilustrador 2D do Herói para começar a Fase A já.
- Animador 3D de Inimigos: Vigia 3D parado, renders mortos, nada apagado; `production/qa/tripo-inimigos/vigia/LEIA_ME.md`. De prontidão.
- Acabador de Sprites 2D: lote 12 (Badalada NE, dano se/ne, morte se/ne) em `assets/art/characters/prova-2d/lote-12/`: 5 tiras + 5 relevos, arte_qc 10/10, pé no pivô com 0 px de desvio nos 32 quadros; roteiro `tools/acabar_tira_2d.py`. Badalada SE devolvida (r2 pedida). Falta o visto do Diretor de Arte; nada instalado no jogo. O Diretor de Arte tem um acabamento reserva das 6 tiras (6/6 no arte_qc).



## 02/12 02:50 — LOTE 12 DO HERÓI 2D: VISTO SIM do Diretor de Arte (5 tiras)
- SIM: dano_se, dano_ne, especial_ne (Badalada NE), morte_se, morte_ne, com relevo; arte_qc 10/10; pivô [128,224]. Fora: Badalada SE (espera a r2 do Ilustrador 2D do Herói).
- Olhei as 5 tiras juntas antes de mostrar: mesmo boneco, traço do jogo. Mostradas ao usuário (folha em E:, rascunho).
- Instalação pedida ao Programador de Animação 2D (por dado; dano é animação nova, trecho de `hero.gd` vai ao Líder), com 3 fotos e GIFs em `production/qa/evidence/heroi-2d-lote12/rodada-1/`. Vem antes das 8 direções.
- Pacote 2D: ainda o das 02:50 não; `build/web-teste-2d/index.pck` segue o de 02:41 (antes da troca). Programador de Inimigos ainda não fechou a troca.



## 02/12 02:55 — TROCA AO 2D CONFERIDA PELO CHEFE (suíte e fotos)
- Rodei sem janela duas vezes seguidas (02:52 e 02:54), mesmo resultado: GUT 493 testes, 491 passam, 1 falha (baralho: teste espera 8 cartas, há 10 — do Gameplay), 1 pendente; combat_sim_check 217/217; audio_check 106/106. Logs em `E:\TIMERUSH-rascunhos-2026-12-02\logs-chefe\`.
- O Release Manager tinha medido 43 falhas às 02:51 (troca no meio, código tocado até 02:50) e recusou exportar. Dei o ok explícito para reexportar `build/web-teste-2d/`.
- Fotos do Programador de Inimigos em `production/qa/evidence/volta-ao-2d/rodada-1/` (02:54), vistas por mim: herói 2D, Tiques (Corda-Curta pequeno), Corda-Curta e Atirador 2D nas salas 1 e 3, cenário igual. Relato dele ainda não chegou.
- Diretor Técnico aprovou o plano das 8 direções com ajustes: setores de 45°, margem de 6° por dado, 8 vistas só no idle e na corrida (teto de vídeo); golpes seguem SE/NE e espelhos; a passada lê a posição depois da colisão e muda só a animação.



## 02/12 03:04 — HERÓI DESLIZANDO: causa achada e 1ª parte consertada pelo chefe (pedido do usuário)
Palavras do usuário: "QUERO QUE ELE CONSIGA ANDAR EM TODAS AS DIREÇOES SEM ERRAR O MOVIMENTO ATUALMENTE ELE DESLIZA, VEJA COMO CORRIGIR ISSO EM PERSONAGENS 2D NA INTERNET".
- Pesquisa (doce.sh "twin-stick animations", kidscancode "8-directional movement", slynyrd pixelblog 55, fóruns de Unreal/Godot): (a) com mira separada do movimento, a animação das pernas é escolhida pelo movimento, arredondada em setores de 45°; (b) pé desliza quando a velocidade do boneco não casa com a passada da animação: ou a taxa da animação segue a velocidade/distância, ou a passada é redesenhada; (c) 5 vistas desenhadas + espelho dão as 8 direções.
- Três causas no nosso jogo: (1) `hero.gd` desenhava a corrida olhando para a MIRA (mouse), não para o movimento; (2) corrida por relógio a 12 qps fixos, com velocidade na tela de 352 px/s (L/O), 278 (diagonais) e 176 (S/N); (3) só 2 vistas (SE/NE + espelho).
- FEITO pelo chefe (causa 1): `_body_dir`/`look_dir()` em `src/gameplay/hero.gd` (cópia de antes em `src/gameplay/antigo/`), chave `hero.corpo_segue` em `combat_hero.json` ("mira" volta). Corpo segue o movimento; golpe e especial viram para a mira; parado conserva. Regras de jogo iguais. Teste `tests/unit/test_hero_body_dir.gd` 8/8. Suíte 03:02: GUT 513/514 (falha só o teste do baralho, 12×10 cartas, do Gameplay), combat_sim 217/217, áudio 106/106.
- Pacote `build/web-teste-2d/` exportado pelo chefe às 03:03 (pck 24.165.380), servido em `http://127.0.0.1:8779/index.html` (sem janela). Carregou no navegador de teste, WebGL2, sem erro no console; imagem não vista.
- ENCOMENDADO ao Programador de Animação 2D (causas 2 e 3, hoje): fase da corrida pela distância andada na tela com `passada_px` por vista (taxa 8–20 qps), setores de 45° com vistas por dado, GIF das 8 direções antes × depois e tabela de deslize (meta: até 4 px por passo nas diagonais já).
- Arte: números da passada para as tiras novas (10 quadros, 12 qps): pé de apoio recua 29,3 px/quadro em L; 23,2 em SE/NE; 14,7 em S/N; corrida com fase de voo. Acabador mede `passada_px` em toda tira de corrida.
- Não feito: ninguém viu o herói andando depois da mudança (só teste); a passada ainda não casa (causa 2) e nas retas ele ainda usa desenho diagonal (causa 3, depende das tiras S/L/N, 05/12).



## 02/12 03:08 — 12 DE 12 CARTAS NO JOGO, relógio "Na hora" na tela, pacote 2D novo
- Programador de Gameplay (lotes 2 e 3, 2 dias antes do prazo): Golpe Arrastado (`pausa_ataque`), Instante Perfeito (`pausa_esquiva`), Badalada Oxidante (`ferrugem_especial`), Rastro de Ferrugem (`ferrugem_esquiva`). Números só em `assets/data/cards.json`; testes a 60 e 144 qps. Todas as cartas emitem `Hero.card_effect`. Não conferido por ele: efeito visual e som das 4, faixa do Rastro no chão (não desenhada: é do CardFx do Artista Técnico, pedida para 04/12), Instante Perfeito contra projétil real, custo de quadro com muitos inimigos lentos ou várias faixas. Próximo dele: 12 sons e combos (esperam a 4ª vaga, 05/12).
- Programador de UI e HUD (adiantado de 04/12): relógio "Na hora" no HUD (`RELÓGIO 0:38 / 0:45`, ciano dentro da meta) e selo "+1" nas cartas da oferta. Fotos em `production/qa/evidence/relogio-na-hora/rodada-1/`. Não testado no navegador. Próximo: Oferta da Porta e números de dano (05/12).
- Release Manager: título da página fixado em TIMERUSH pelo shell (`production/release/web-shell/index-timerush.html`), sem mexer no `config/name`. Achado: o Tique 3D ainda vai no pacote (3 arquivos do atlas na pasta ativa) — pedido ao Programador de Inimigos para mover.
- Conferido pelo chefe às 03:07, sem janela: 12 cartas em `cards.json`; GUT 539/539; combat_sim_check 217/217.
- Pacote `build/web-teste-2d/` reexportado pelo chefe às 03:07 (pck 24.169.604; o das 03:03 em `antigo/pacote_0303/`), no ar em `http://127.0.0.1:8779/index.html`. Tem: bonecos 2D, corpo seguindo o movimento, 12 cartas, relógio, título certo.



## 02/12 03:09 — CORRIDA A 20 QPS (Artista Técnico), especificação única da passada, travada sem causa no jogo
- Artista Técnico: corrida do herói a 20 qps com `contact_frame` 0 no oficial (02:55; cópia de antes em `assets/data/antigo/actor_sprites_antes_da_corrida_20qps_2026-12-02.json.txt`). Deslize do pé de apoio por passo, 12 → 20 qps: direita 51,5 → 16,4 px; diagonal 40,8 → 16,5; cima-direita 19,0 → 9,7; baixo 50,7 → 38,2 (falta a vista). A tira atual de 8 quadros não fecha em nenhum fps: o apoio anda −34 e depois +2 px (vai e vem de ±17 px). Prova: `production/qa/evidence/heroi-2d-movimento/rodada-1/` (GIFs antes × depois, tabela). Medida feita com a mira igual ao movimento. Já está no pacote das 03:07.
- ERRO MEU CORRIGIDO: os números de passada que passei à arte às ~03:00 (12 qps, passo de 147 px) estavam grandes demais. Especificação única enviada: 20 qps; ciclo de 10 quadros = 0,5 s; chão por ciclo 176 px (L/O), 139 (diagonais), 88 (S/N); pé de apoio 3 quadros no chão recuando por igual 17,6 / (12,4; 6,2) / 8,8 px por quadro, tolerância 3 px. SE e NE novas entram na Fase A.
- Diretor Técnico (travada da sala 4): reproduziu só com a torre inteira e a máquina saturada (até 1,7 s em ANGLE e 2,4 s sem desenho; a sala sozinha fica limpa; trava também com 0 inimigo; nada vaza; a mesma semente ora trava, ora não). Causa provável: máquina (2,2 GB livres de 15,9, medido por mim às 03:08). Sem prova final. Decisão do chefe: janela de ~25 min com a máquina parada antes do pacote de 04/12; eu aviso. Evidência: `production/qa/evidence/picos-de-quadro/rodada-2-diretor-tecnico/LEIA-ME.md`.



## 02/12 03:12 — RELÓGIO NA HORA NO CÓDIGO (Programador Líder, um dia antes de 03/12)
- `par_seconds` 45/45/45/50 em `combat_rooms.json` (mostrador do Vigia sem relógio); o relógio do `CombatWorld` conta a luta em tempo real e só a Hora Parada o para; `CombatRoom.clock_seconds/par_seconds/has_clock/is_on_time`; `room_cleared` traz `clock`, `par_seconds`, `on_time`. O +1 nível da oferta agora vem do relógio real. FERRAMENTAS §37.
- Ele aplicou em `hero.gd` o trecho da tira de dano do Programador de Animação 2D.
- Relato dele: GUT 506/506, combat_sim 217/217, áudio 106/106 (medida anterior às cartas novas; a minha das 03:07 deu 539/539).
- Não testado: a sala jogada de ponta a ponta pelo robô. O relógio na tela já foi entregue pela UI. Falta ligar o som `ui_card_na_hora` (Gameplay).
- Próximo dele: Oferta da Porta (04/12); 4ª vaga 05/12; Hora da Sala 06/12.



## 02/12 03:12 — 12 SONS DAS CARTAS LIGADOS (Programador de Gameplay, antes do prazo de 03–04/12)
- 4 de tela (na hora, sobe nível, troca, vaga acende) e 8 de carta; cada um toca 1 vez por acontecimento; os 3 da oferta tocam com o jogo pausado (`while_paused`). `src/audio/audio_director.gd`, `assets/data/audio_events.json`, 2 linhas em `src/core/main.gd`, `tests/unit/test_audio_cartas.gd` (14 testes).
- Relato dele: áudio 106/106, combat_sim 217/217, GUT 565 de 571 — 6 falhas que não são dele: `test_door_offer.gd` (Oferta da Porta do Líder, em andamento) e `test_tique_3d.gd` (o json do atlas do Tique foi movido para antigo/; dono: Programador de Inimigos).
- NINGUÉM OUVIU os sons. A origem dos arquivos `sfx_carta_*.wav` e dos 4 de tela não está pelo nome em `production/CREDITOS.md`. Pedido ao Diretor de Áudio: registrar a origem, dizer se algum é de IA, montar um arquivo de escuta para o usuário (`production/qa/evidence/sons-cartas/rodada-1/`) e medir o volume contra os golpes.
- Ficam atrás dos combos: 4 sons fora dos 12 (recuperação do Corda-Curta, virote cravado, estocada do Vigia, esquiva rente).



## 02/12 03:20 — ASSETS E ANIMAÇÕES LIVRES BAIXADOS (pedido do usuário)
Palavras do usuário: "PRECISO QUE VOCE PEGUE MAIS ASSETS E ANIMAÇOES GRATIS NAO ESTA DANDO SO VOCE ESCREVENDO AS COISAS".
- Baixei 5 pacotes CC0 (tabela em `production/CREDITOS.md`, fim do arquivo), brutos em `E:\TIMERUSH-assets-livres\`:
  1. Quaternius Universal Animation Library 1 e 2: 86 animações 3D de gente (corrida, 3 golpes de espada, combo pesado, investida, rolamento, dano, morte). Servem de MOVIMENTO pronto para as folhas-guia do herói e do Vigia: `…\quaternius-ual1\extraido\…\Unreal-Godot\UAL1_Standard.glb` e `…\quaternius-ual2\…\UAL2_Standard.glb`.
  2. Hormelz, cavaleiro 2D em 8 direções com 33 animações (quadro 256): referência de pose 2D. Pequeno (~79 px de altura) e sem espada: não é herói.
  3. PVFX Foundry (353 efeitos em pixel) e Kenney Particle Pack (97 partículas HD): cortes de espada, impacto, faísca, poeira de passo, fumaça. Seleção em `assets/art/vfx/livres-candidatos/` (com `.gdignore`: não entra no pacote até alguém usar).
- Prévias que montei: `production/qa/referencias/assets-livres-2026-12-02/` (corrida do cavaleiro nas 8 direções, ações, efeitos PVFX, partículas Kenney).
- Recusados por licença: 4 (lista em CREDITOS).
- Nada disso está no jogo ainda. Ordens: Animador Técnico 3D (guias de TODAS as animações do herói com esses movimentos), Animador 3D de Inimigos (guias do Vigia), Artista Técnico (corte, impacto e poeira com as partículas), Diretor de Arte (visto de estilo).



## 02/12 03:22 — OFERTA DA PORTA NO CÓDIGO (Programador Líder, dois dias antes de 04/12)
- Com 1 morte salva ou mais (`jam.door_offer_from_deaths = 1`), a sala 1 abre parada e oferece 3 cartas Novas (3 naipes, 1 de Ataque) antes da luta; conta como a 1ª oferta; a escolha solta os inimigos 0,6 s depois e o relógio começa aí. `tower_run.gd`, `card_offer.gd`, `run_plan.gd`, `main.gd`, `jam.json`; FERRAMENTAS §38.
- Relato dele: GUT 568/571 (`test_door_offer` 16/16 com 5 000 sementes); as 3 falhas são de `test_tique_3d` (lê o json do atlas movido na volta ao 2D) — mandei o Programador de Inimigos fechar hoje. combat_sim 217/217, áudio 106/106. Robô: morreu, recomeçou, a Porta abriu e foi escolhida, 0 erros.
- Não testado: a tela da Porta (título é da UI, prevista para 05/12) e o jogo em janela.
- Próximo dele: 4ª vaga (05/12), Hora da Sala (06/12).
- Não está no pacote das 03:07.



## 02/12 04:02 — CORRIDA DO HERÓI: VISTAS NOVAS E PÉ PRESO (feito pelo chefe, pedido do usuário)
Palavras do usuário (03:24): "preciso dos niveis do personagem dos poderes e da UI HUD prontos  movimentaçao do boneco é prioridade mesmo que voce faça minusciosamente pixel por pixel frame por frame de forma bem ajeitada se quiser voce mesmo faz essa parte".
Minha leitura: ele quer prontos as fases/níveis, o personagem, os poderes (cartas) e o HUD; o movimento do boneco vem primeiro e eu mesmo faço.
- Fiz eu mesmo, das 03:25 às 04:01 (detalhe e medidas em `production/qa/evidence/heroi-2d-corrida-vistas/rodada-1/LEIA_ME.md`):
  1. 3 tiras novas de corrida de 10 quadros (perfil `l`, frente `s`, costas `norte`), acabadas quadro a quadro a partir das folhas que o Ilustrador 2D do Herói já tinha gerado (0 créditos, nenhuma imagem nova). `arte_qc` 6 de 6. Frente e costas são provisórias.
  2. Roda de vistas em `actor_sprite.gd` + bloco `roda` do herói em `actor_sprites.json`: direita/esquerda e diagonais de baixo = perfil; baixo = frente; cima = costas; diagonais de cima = tira antiga `ne`.
  3. Corrida pela distância em `hero.gd` (`_advance_run_phase`) e `actor_sprite.gd` (`play_phase`, `stride_cycles`, `contacts_between`): pernas andam o que o herói andou; parado na parede, param.
- Medida (sonda sem janela): a sola de apoio correndo para a direita andava 16,4 px por passo; agora 2,1 px. Nas diagonais de baixo, 16,5 → 8,1 px no rumo do movimento (sobra o deslize de lado, falta o desenho 3/4).
- Testes: `test_hero_run_views.gd` 9/9 (novo), `test_hero_body_dir.gd` 8/8, `test_hero_fx_hooks.gd` 13/13 (teste dos passos ajustado). Suíte às 03:57: 672 de 675; as 3 falhas são de `test_hora_da_sala.gd` (trabalho em andamento do Líder). combat_sim 217/217 e audio 106/106, duas vezes. Jogo abre sem janela sem erro de script.
- Pacote de teste novo: `build/web-teste-2d/` às 04:01 (pck 26.806.524 bytes; o das 03:07 foi para `antigo/pacote_0307/`). Agora tem também os sons das cartas, a Oferta da Porta, a 4ª vaga no código, os 4 combos, os números de dano e a faixa do Rastro.
- Mexi em `hero.gd` (do Líder) e em `tests/playtest/heroi_passada/heroi_passada.gd` (do Artista Técnico, só 4 direções a mais); cópias em `antigo/`.
- Falta: diagonais 3/4 novas, frente e costas definitivas, parado nas vistas novas, visto do Diretor de Arte, alguém jogar com a mão.

## 02/12 04:02 — ENTREGAS DO TIME ENQUANTO EU FAZIA O MOVIMENTO
- Programador de UI e HUD: tela da Oferta da Porta (foto `production/qa/evidence/oferta-cartas/rodada-9-porta/01-oferta-da-porta.png`) e números de dano flutuantes (prazo era 05/12; fotos em `production/qa/evidence/numeros-de-dano/`). Custo: +2 chamadas de desenho.
- Programador Líder: 4ª vaga (combos) no código (prazo era 05/12). Começou a Hora da Sala (06/12).
- Programador de Gameplay: os 4 combos (Estilhaço, Tempo Guardado, Pós-imagem, Fricção), 32 testes (prazo era 05 a 07/12).
- Artista Técnico: faixa do Rastro de Ferrugem no chão (prazo era 04/12); começou os efeitos com os assets livres.
- Diretor de Áudio: teste dos sons das cartas refeito sozinho, 14 de 14.



## 02/12 04:03 — SONS DAS CARTAS: ORIGEM E ARQUIVO DE ESCUTA (Diretor de Áudio)
- Nenhum som de carta, de combo ou de inimigo destes lotes é de IA: são amostras reais de domínio público (CC0) montadas por código. Registro som por som no fim de `production/CREDITOS.md`.
- 5 sons de carta estavam mais altos que o golpe e foram baixados (cópia do manifesto anterior em `assets/data/antigo/`).
- Arquivos de escuta para o usuário: `production/qa/evidence/sons-cartas/rodada-1/sons_das_cartas_escuta.ogg` (12 sons, 40 s) e `lote2_escuta.ogg` (os 19 novos). Anexados no chat às 04:03.
- Não conferido: ninguém ouviu ainda; volume medido em RMS de 100 ms, não LUFS; nada no navegador.



## 02/12 04:04 — EFEITOS COM ASSETS LIVRES NO JOGO (Artista Técnico; prazo era 03/12)
- Corte e impacto em duas versões (Kenney em HD e PVFX em pixel), poeira do passo, rastro da esquiva e estouro da morte. Ligados por dado em `vfx_jam.json`, bloco `vfx_livres` (padrão Kenney; `fonte: codigo` volta ao desenho de antes).
- 3 atlas de até 512 px (~3,75 MB). Custo medido: até +0,5 chamada de desenho e 57 µs por quadro.
- Fotos e GIFs: `production/qa/evidence/vfx-livres/rodada-1/`. Olhei a folha do corte: o Kenney combina com a arte; o PVFX em pixel destoa. A escolha é do Diretor de Arte, que ainda não deu o visto (nem dos efeitos, nem das 3 corridas novas).
- Estão no pacote das 04:01. Não conferido: primeira aparição no navegador (pode travar um instante ao compilar), sala com 14 inimigos, corte com o herói andando.
- Diretor de Arte (só estado): guias de pose da corrida refeitas pelo Animador Técnico 3D em S, L, N, SE e NE pela especificação única; o Ilustrador 2D do Herói já tem os caminhos.



## 02/12/2026 04:08 — FOLHAS-GUIA DE POSE: VIGIA E HERÓI (TODAS AS ANIMAÇÕES)
- Animador 3D de Inimigos: guias de pose do Vigia em `production/qa/vigia-2d-guias/prova-1/` (9 animações, só vista SE, 512 px): parado, andar formal, andar zumbi, aviso, 2 golpes + recuperação, dano, morte. Clipes CC0 (Quaternius), 0 créditos, nada oficial tocado. Ele recomenda o andar zumbi; eu também. Limites: sem IK de mão/arma (a arma pode atravessar corpo e chão), limites do rig não aplicados, "dano" só serve nos quadros q0 a q2.
- Animador Técnico 3D: guias de pose do herói em `production/qa/heroi-2d-guias/prova-2/` (12 animações × 5 vistas = 60 folhas): 3 ataques, 2 opções de Badalada, 2 de esquiva, dano, morte, idle, 2 corridas. Clipes CC0, 0 créditos. Para a corrida nenhuma das duas cumpre a medida do pé: continuam valendo as guias de `assets/art/concept/guias-pose-2d/guia_heroi_corrida_*`. Espada torta nos clipes sem espada (desenhar na mão). Ele só olhou parte das folhas uma a uma.
- Programador de Inimigos e Projéteis: aviso `circle_stab_falling(index)` do Vigia, 0,15 s antes de cada círculo da Estocada bater (dado `stab_fall_s` em boss_vigia.json), para o som e o efeito entrarem na hora. 3 testes novos (60 e 144 qps); combat_sim 217/217, audio 106/106. Gameplay avisado para ligar no som.
- Programador de UI e HUD: 4ª vaga "COMBO" na tela (prazo era 06/12): 2 ícones de naipe + faixa bicolor, apagada a 40% quando falta um naipe; a carta de combo na oferta não leva selo "+1". 6 testes novos. Fotos em `production/qa/evidence/combo-vaga/rodada-2/` (janela escondida). Não fez os 2 micro-indicadores (anel da recarga do Instante Perfeito e pulso da Pós-imagem): achava que faltava o campo de tempo; conferi que `janela_armada` já leva `data.cooldown` e o combo leva `data.seconds`, e mandei ele fazer. Falta o ícone `ui_carta_vaga_combo_64.png` (pedido dele ao Diretor de Arte). Navegador não testado.
- Programador de Gameplay: 19º som do lote 2 (`boss_vigia_stab_land`) ligado ao aviso novo do Vigia; lote 2 fechado, 19 de 19, nenhum evento "pendente" em audio_events.json. `test_audio_cartas_lote2.gd` com 21 testes. Ninguém ouviu o som, só contagem de eventos sem janela.
- Suíte nesta hora (dos dois relatos): GUT 701 de 704; as falhas restantes são da Hora da Sala (Líder, em andamento).
- Eu olhei 1 folha de cada (Vigia andar zumbi; herói ataque 1 em SE): poses legíveis, pé de apoio marcado, servem para decalcar.
- Encaminhei às 04:08: Diretor de Arte (escolher andar e golpes do Vigia, Badalada e esquiva do herói); Ilustrador 2D de Inimigos (Vigia 2D depois do Tique, começa pelo parado); Ilustrador 2D do Herói (aviso: guias da fase de ataques prontas; corrida `se`/`ne` continua primeiro).



## 02/12/2026 04:12 — VISTO DO DIRETOR DE ARTE NAS GUIAS DE POSE + ÍCONE DA VAGA COMBO
- Vigia: andar = `g_andar_zumbi` (cabeça-mostrador com metade da inclinação do guia, olhos no herói). Golpes = `g_golpe_a` inteiro e `g_golpe_b` só q0–q3. Vetados: `g_golpe_b` q4–q6 e `g_golpe_b_rec`. Dano só q0–q2. Morte em 6 quadros. Parado e aviso valem.
- Herói: Badalada = `badalada_heavy_combo`; esquiva = `esquiva_roll` (espada na mão direita e inteira; quadro 2 em 3/4). `spell_shoot` e `sword_dash` não valem. Espada sempre desenhada na mão (pontiaguda, curta, lâmina ciano). Corrida da prova-2 não vale.
- Cavaleiro de 8 direções (Hormelz): liberado só como referência de POSE, nunca de estilo nem proporção.
- Ícone `assets/art/ui/ui_carta_vaga_combo_64.png` feito pelo Diretor de Arte; eu importei sem janela (`.import` sem mipmaps, igual aos outros 3), `arte_qc` passa, `test_ui_combo_vaga.gd` verde. Visto dele na faixa bicolor da carta de combo: sim.
- Uma rodada da suíte inteira às 04:12: 707 de 707 (uma rodada só, com o time ainda mexendo; não vale como medida para pacote).
- Repassei às 04:12: Ilustrador 2D de Inimigos (decisões do Vigia), Ilustrador 2D do Herói (Badalada, esquiva, espada), Programador de UI e HUD (ícone no lugar).
- Falta do Diretor de Arte: visto nas 3 tiras novas de corrida e nos efeitos pixel × HD (espera as fotos do Artista Técnico).



## 02/12/2026 04:20 — HORA DA SALA NO CÓDIGO, INDICADORES DO HUD, BOTAS DA CORRIDA DE FRENTE, PACOTE DAS 04:19
- Programador Líder: Hora da Sala feita (plano era 06/12). `tower.hours` em combat_rooms.json (Pesada, Ligeira, Cheia, Surda; 1 por sala nas salas 2 a 4, nunca na 1 nem no Vigia): vida ×1,3, andar ×1,2, grupos ×1,25, recarga da Badalada ×1,5, meta +10/+8 s; a oferta garante 1 carta do naipe com +1 nível. A Porta agora prende os inimigos de verdade. `test_hora_da_sala.gd` com 29 testes. Revisou o que eu mexi em `hero.gd`: sem objeção; nota dele: o teto de 1,5× da velocidade em `_advance_run_phase` corta a fase se uma carta futura acelerar o herói (anotado, não mexi). Não testado: a tela, jogo em janela, torre com o Vigia de ponta a ponta. As duas decisões dele (+1 para toda carta comum do naipe; Surda como escala no herói) foram confirmadas pelo Game Designer às 04:20: sim e sim, nenhum número muda; os +10/+8 s da meta não entram no texto da regra (o relógio do HUD já mostra).
- Programador de UI e HUD: os 2 micro-indicadores (anel ciano da recarga do Instante Perfeito na Esquiva; fio âmbar-violeta + pulso na vaga Combo), emenda de tinta no título bicolor e ícone da vaga Combo no círculo da carta. 7 testes novos. Fotos em `production/qa/evidence/micro-indicadores/rodada-4/`. Não feito: fio na espada no mundo; custo de desenho não medido; navegador não testado.
- Diretor de Arte: visto de estilo nas 3 corridas novas. `l` = sim. `s` e `norte` = sim com consertos (provisórias aceitas para jogar): na `s`, botas pretas piscando nos quadros 0, 2 e 3 e a mesma perna apoia quase sempre; na `norte`, falta o ciclo limpo de 2 passos. Uniformidade entre as 3 vistas passa (altura 141/143/147 px, cabeça 51/48/45 px). Ordem confirmada: `se`, `ne`, depois `s` e `norte` refeitas com a guia, depois idle e Fase B. Nome `norte` aceito.
- Eu (chefe): consertei as botas pretas da `s` na mão: as manchas de tinta chapada (sola nos quadros 0, 2, 3 e 7; perna de trás nos quadros 0 e 7) viraram marrom de bota e azul de sombra da calça, com o contorno de 2 px mantido. Ferramenta `tools/heroi_corrida/conserta_botas.py`; antes e depois em `production/qa/evidence/heroi-2d-corrida-vistas/rodada-2-botas/`; tira e relevo antigos em `assets/art/characters/antigo/corrida_s_botas_pretas_2026-12-02/`. `arte_qc` 2 de 2. O apoio na mesma perna continua (só a tira refeita resolve).
- Suíte às 04:18, duas vezes seguidas: GUT 715 de 715. combat_sim 217/217, audio 106/106, jogo abre sem janela com 0 erro de script.
- Pacote de teste novo: `build/web-teste-2d/` às 04:19 (pck 26.814.012 bytes; o das 04:01 foi para `antigo/pacote_0401/`). Abre no navegador de teste (título TIMERUSH, tela criada); não vi a imagem nem joguei. Dentro: Hora da Sala (sem tela ainda), 4ª vaga com ícone, micro-indicadores, 19 sons do lote 2, aviso da estocada do Vigia, botas consertadas.
- Pedidos novos às 04:20: Narrativa + Localização (textos `hora.<id>.nome` e `.regra`, hoje); Programador de UI (Hora da Sala na tela, adiantando 07/12).



## 02/12/2026 04:25 — TEXTOS DAS HORAS DA SALA
- Diretor de Narrativa escreveu e Líder de Localização pôs em `locales/ui.csv` (pt e en) as 8 chaves `hora.<pesada|ligeira|cheia|surda>.<nome|regra>` + `oferta.hora_bonus` (pedida pelo Programador de UI). Cópia de antes em `locales/antigo/ui_2026-12-02_antes-horas.csv`.
- Textos: Hora Pesada "Inimigos com 30% mais vida."; Hora Ligeira "Inimigos andam 20% mais rápido."; Hora Cheia "25% mais inimigos."; Hora Surda "A Badalada demora 50% mais para voltar." O tempo a mais da meta não entra no texto (o relógio já mostra).
- Suíte relatada pela Localização: GUT 719 de 719, sem janela. Programador de UI avisado. O inglês não foi revisado por ninguém de fora.



## 02/12/2026 04:28 — EFEITOS DAS CARTAS LIGADOS AO ESTADO REAL (Artista Técnico)
- O CardFx agora lê o `EnemyStatus` e o `Hero.card_effect`: anel do eco nasce do `eco_agendado` para todo eco de carta (Passo em Eco ganha o círculo de 1,8 U) e para na Hora Parada; pulso da Ferrugem vem de `EnemyStatus.pulsed`; verniz do Parado e marcas leem `is_stopped()` e `stacks()`.
- `marca.enabled` segue false. Número da Ferrugem do CardFx desligado (`lamina_corroida.numero=false`) para não dobrar com o DamageNumbers da UI.
- Relato dele: GUT 733/733 depois de `--import` (uma rodada antes deu 12 vermelhos pelo `HoraDaSalaHud` novo da UI, fora da lista de classes); combat_sim 217/217; 3 testes novos em `test_card_fx.gd`.
- Não conferido: foto do anel parado na Hora Parada (só teste) e o driver angle.
- Evidência: `production/qa/evidence/cartas-enemy-status/`. Cópias de antes em `src/vfx/antigo/` e `assets/data/antigo/`. Não está no pacote das 04:19.
- Lição para o pacote: rodar `--import` antes da suíte quando alguém cria classe nova (senão dá vermelho falso).



## 02/12/2026 04:32 — ANEL DO LENTO NO OFICIAL (Artista Técnico, último pedaço do item #38)
- 12 marcas de relógio tracejadas #8BEBF0 de 2 px sob o inimigo lento (12/3/6/9 h com 3 px), elipse 2:1 menor que o anel do herói. Lê o `EnemyStatus`: vale para Golpe Arrastado e Instante Perfeito. Some no Parado, gira devagar, para na Hora Parada, entra e sai suave.
- Desliga em `vfx_jam.json` `cartas.lento.enabled`.
- Relato dele: GUT 734/734, combat_sim 217/217, 1 teste novo.
- Não conferido: driver angle e custo com sala cheia de Lentos (12 traços por inimigo, na chamada de desenho do chão).
- Evidência: `production/qa/evidence/cartas-enemy-status/` (`folha_lento_opengl3.png`, `zoom_lento_3x_opengl3.png`). Não está no pacote das 04:19.



## 02/12/2026 04:41 — HORA DA SALA NA TELA + PACOTE DAS 04:41
- Programador de UI e HUD (plano era 07/12): faixa de chegada (nome com ícone do naipe + regra, 2,6 s, não pausa nem pega clique), linha pequena abaixo do relógio com o nome da Hora, selo "+1" só nas cartas com bônus da Hora + linha "Hora X: cartas de Y entram +1 nível" na oferta. Textos de `locales/ui.csv`. Anel e fio migrados para os canais novos do Gameplay (`data.seconds`). 14 testes novos em `test_ui_hora_da_sala.gd`. Custo: anel +2, fio +1, linha +2, faixa +6 chamadas só nos 2,6 s. Fotos em `production/qa/evidence/hora-da-sala/rodada-6/`. Não testado: navegador, Porta jogada de verdade; fio na espada no mundo segue pendente.
- Suíte minha depois de `--import`: rodada 1 (04:33) 733 de 734, falha em `test_audio_cartas_lote2.gd::test_pos_imagem_arma_na_esquiva_e_corta_depois` porque `combo_pos_imagem.gd`, `card_instante_perfeito.gd`, `audio_director.gd` e `audio_events.json` foram gravados às 04:34:04, no meio da rodada (não vale como medida). Rodadas 2 e 3 (04:38 e 04:40): 734 de 734. combat_sim 217/217, audio 106/106, abertura sem janela com 0 erro de script.
- Pacote de teste novo: `build/web-teste-2d/` às 04:41 (pck 26.825.360 bytes; o das 04:19 foi para `antigo/pacote_0419/`). Abre no navegador de teste (título TIMERUSH, tela criada); não vi a imagem nem joguei. Dentro, além do das 04:19: Hora da Sala na tela, textos das Horas, efeitos das cartas ligados ao estado real, anel do Lento.



## 02/12/2026 06:51 — LOTE 12 DO HERÓI 2D: RELATO DO PROGRAMADOR DE ANIMAÇÃO 2D
- Relato chegou às 06:51, mas o trabalho é das 02:47 a 02:53 (as tiras e o teste têm essa hora): 5 tiras + 5 relevos sem mipmaps em `assets/art/characters/` (`dano_se`, `dano_ne`, `especial_ne`, `morte_se`, `morte_ne`). Badalada própria na vista NE (fases [2,1,3]); ataque3 segue em SE; dano com 3 quadros a 12 qps quando livre (ligado pelo Líder em `hero.gd`); morte com 10 quadros.
- Já estava dentro dos pacotes das 04:01, 04:19 e 04:41.
- Conferi às 06:51 com o código de agora: `test_hero_2d_lote12.gd` 2/2 e `test_hero_run_views.gd` 9/9. A suíte que ele cita (506/506) é da hora do trabalho dele; a última inteira é a minha das 04:40 (734/734).
- Evidência: `production/qa/evidence/heroi-2d-lote12/rodada-1/` (3 PNG e 3 GIF, arena a zoom 1: o boneco fica pequeno, serve para ver que toca, não para julgar o desenho). Navegador e controle manual não testados.
- Atenção: `actor_sprite.gd` e `actor_sprites.json` foram gravados às 06:51 por alguém do time (trabalho em andamento); a roda de vistas e a corrida por distância continuam nos dados. Pacote novo só depois de suíte limpa duas vezes.



## 02/12/2026 07:07 — PARADO NA RODA DE VISTAS, CARTAS DO GEMINI (PROVA), PACOTE DAS 07:07
- Programador de Animação 2D: usou a minha roda da corrida para o parado (idle usa SE/NE e espelhos, à espera das tiras novas), reserva pelo setor vizinho quando falta tira, recorte do shader atualizado na troca de largura de tira; a roda aceita `n` com reserva `norte`. Consertou a vista NE antiga: parado na parede, pernas e poeira param (vista sem passada medida agora anda pelo avanço real). Corpo segue o movimento e conserva a mira para golpes. Diretor de Arte aprovou as 3 fotos NE do lote 12. Saldo por apoio medido por ele: L/O 2,1 px, SE/SO 8,1 px; N/S/NE/NO sem saldo validado. Meta de 4 px nas diagonais depende das tiras 3/4. Evidência: `production/qa/evidence/heroi-2d-movimento/rodada-1/`, `production/heroi-2d-direcoes.md`, `tests/unit/test_hero_idle_views.gd`.
- Minha conferência (06:54–06:59): sonda de 8 direções igual à minha medida das 04:01 (direita/esquerda +2,1 px por passo; diagonais de baixo +8,1 px).
- Ilustrador Gemini: 4 ilustrações de carta do lote 1 (Mão Ligeira, Lâmina Corroída, Badalada Muda, Passo Duplo) pela assinatura Gemini, 0 créditos, `arte_qc` 5/5 (dele). Ficam em `assets/art/ui/prova-cartas/` (pasta que o jogo não importa) até o visto do Diretor de Arte. Mostrei a folha ao usuário. Minha nota: o Passo Duplo destoa (degradê macio, fantasma transparente, contorno azul). Ele confirmou que parou o Tripo de Corda-Curta/Atirador (personagens em 2D).
- Suíte: rodada 1 (06:55) 737/737; rodadas 2 e 3 com 1 falha em `test_ui_card_frame.gd:106` (regra velha "Mão Ligeira sem arquivo", quebrada pela prova nova do Gemini na pasta de prova); alguém do time consertou o teste às 07:01 (cópia `tests/unit/antigo/test_ui_card_frame_antes_da_arte_da_mao_ligeira_2026-12-02.gd.txt`); rodadas 4 e 5 (07:04 e 07:06): 738 de 738. combat_sim 217/217, audio 106/106, abertura com 0 erro de script.
- Pacote de teste novo: `build/web-teste-2d/` às 07:07 (pck 26.825.936 bytes; o das 04:41 foi para `antigo/pacote_0441/`). Release Manager estava bloqueado na mesma falha e achava que o pacote no ar era o das 03:07: avisei que eu exportei e que ele não exporte por cima.



## 02/12/2026 07:08 — CORRIDA NA DIAGONAL PASSA PARA O [2] ILUSTRADOR
- Acabador de Sprites 2D: parado. Conferiu a receita `se` (142 px no apoio, fivela x129, sola y227), mas não existe folha bruta `se` de 10 quadros (as r1–r3 têm 8 figuras). Nada instalado.
- Causa: o Ilustrador 2D do Herói tem 9 mensagens na fila e está entregando itens antigos (parado S/L/N, especial SE r4, corrida L r4 entre 06:53 e 07:00); a corrida `se` não chegou a ser desenhada.
- Decisão minha: a corrida `se` e a `ne` de 10 quadros (prioridade 1 do usuário) passam para o [2] Ilustrador (GPT Image, livre, fila 0), com guias, referências e as regras da de lado. Ele avisa o Acabador quando a `se` estiver salva (`char_heroi_corrida_se_r5.png`). Avisei o Ilustrador 2D do Herói para pular `se` e `ne` e seguir com `s`, `norte`, parado e golpes.



## 02/12/2026 11:56 — DECISÃO: O JOGO SE AJUSTA AO PASSO DO DESENHO (corrida do herói)
- Diretor de Arte avisou: 3 rodadas de corrida do Ilustrador 2D do Herói saíram com passo de 25–36 px por quadro de apoio em L/SE (a spec antiga pedia 17,6 e 12,4) e quase nenhum recuo em N/NE; o modelo de imagem copia a pose mas não obedece a posição do pé. Pediu decisão entre (a) Acabador corrigir perna quadro a quadro e (b) ajustar o ritmo do jogo à passada medida.
- Decisão minha: (b), que já está no jogo desde as 04:01 (corrida pela distância com `passada_px`, `centros`, `inicios` por vista; a tira `l` mede 2,1 px por passo com o passo "longo" do desenho). (a) cancelada. A spec "20 qps / 17,6 px por quadro" deixa de ser critério da corrida.
- A arte de corrida só precisa de: pernas alternando em ciclo de 2 passos, pé de apoio recuando seguido, mesma linha de chão e mesmo tamanho de corpo, estilo da ficha. O recuo é julgado pela sonda no jogo (meta: até 4 px por passo), não por px por quadro.
- Papéis: Acabador entrega `_medidas.json` da sola por tira; Programador de Animação 2D preenche os dados da vista e mede; Diretor de Arte julga estilo + as 4 regras. Mensagem enviada às 11:56 a eles e ao Ilustrador 2D do Herói.
- Outros vistos do Diretor de Arte hoje: Tique r3 sim com consertos (Acabador, entrega 07/12); Vigia 2D liberado; parado N/S/L sim com consertos (r2 de S e L boas); cartas do lote 1 do Gemini sim, Passo Duplo com conserto de contorno; Badalada SE quadros 5–6 NÃO (roupa e espada diferentes; a r4 também falhou; reserva = 2 quadros de guarda do parado SE).
- Nota: o time ficou parado entre ~07:10 e ~11:50 (ninguém gravou arquivo nesse intervalo); a corrida `se` do [2] Ilustrador ainda não foi salva às 11:56.



## 02/12/2026 11:56 — VIGIA 2D: PRIMEIRA FOLHA (PARADO)
- Ilustrador 2D de Inimigos: `assets/art/concept/brutos-ilustrador/char_vigia_idle_se_r1.png` (4 quadros, GPT Image, 0 créditos). Diretor de Arte aprovou a identidade com correções. Andar zumbi (`char_vigia_andar_se_r1.png`) e golpe A também gerados, esperando o visto dele.
- Eu olhei a folha do parado: traço e tinta no nível do jogo, mostrador legível. Mostrei ao usuário. Ainda é folha bruta: falta acabamento (Acabador) e entrar no jogo.



## 02/12/2026 12:19 — CORRIDA NA DIAGONAL DE BAIXO (3/4) NO JOGO, PACOTE DAS 12:18
- Eu (chefe) terminei a corrida `se` do herói: tira nova de 10 quadros feita da folha `char_heroi_corrida_se_r4.png` (Ilustrador 2D do Herói) com `tools/heroi_corrida/fazer_tira_diag.py`. Novidade da ferramenta: do cinto para baixo, cada coluna é esticada ou encolhida para o pé da frente ficar mais baixo na tela e o de trás mais alto (chão isométrico, 2 px de lado para 1 px de altura). Assim o pé de apoio recua na direção contrária à do movimento. `arte_qc` 2 de 2 (tira e relevo).
- No jogo: `assets/art/characters/char_heroi_corrida_se_256.png` + `_se_n_256.png` (as de 8 quadros foram para `antigo/corrida_se_8_quadros_2026-12-02/`); `actor_sprites.json`: `corrida.vistas.se` (passada 180 px, eixo [0.8944, 0.4472], centros, inícios, apoio) e a roda com `se` antes de `l` nos setores 1 e 3 (direita-baixo e esquerda-baixo); `actor_sprite.gd` `stride_cycles`: figura espelhada espelha o eixo; `test_hero_run_views.gd` espera `se` nas diagonais de baixo; `tools/heroi_passada/analisa_vistas.py` ganhou a coluna do deslize de lado. Cópias de antes em `antigo/` de cada pasta. Instalador: `tools/heroi_corrida/instala_tira_diag.py <se|ne> <pasta> <passada_px>`.
- Medida pela sonda (sem janela), diagonal de baixo, direita e esquerda: deslize de lado 26,1 px → 0,8 px por passo; no rumo do movimento 8,1 px → 2,1 px por passo (meta: até 4). Tabelas e 12 quadros do jogo em `production/qa/evidence/heroi-2d-corrida-vistas/rodada-3-diagonal/`.
- Suíte às 12:12, 12:14 e 12:17 (três vezes): GUT 738 de 738. combat_sim 217/217, audio 106/106, jogo abre sem janela com 0 erro de script.
- Pacote de teste novo: `build/web-teste-2d/` às 12:18 (pck 27.133.848 bytes; o das 07:07 foi para `antigo/pacote_0707/`). Abre no navegador de teste (título TIMERUSH, tela criada). Dentro, além da diagonal: a Badalada SE v3 que o Programador de Animação 2D instalou com o visto do Diretor de Arte.
- LIBERADO para o time: terminei. As tiras `se` da corrida, `vistas.se` e os setores 1 e 3 da roda voltam a poder ser mexidos pelo Acabador e pelo Programador de Animação 2D (avisando aqui). A `ne` (setores 5 e 7) continua comigo até eu registrar: a folha `ne_r2` não é um ciclo limpo.
- Falta: visto do Diretor de Arte na tira `se` nova; as duas linhas da folha `se_r4` são o mesmo passo (as pernas não alternam: aceito como provisório); diagonais de cima ainda na tira antiga de 8 quadros; `s` e `norte` provisórias.
- Entregas do time recebidas neste intervalo: Ilustrador 2D do Herói (corrida `s_r5` e `n_r2`; Badalada SE r5 falhou, vale a reserva); [2] Ilustrador (corridas se/ne r5 e r6: falharam na troca de pernas e na mão da espada; 0 créditos); Ilustrador Gemini (Passo Duplo r2, visto SIM do Diretor de Arte; as 5 cartas do lote 1 têm visto; folha `assets/art/ui/prova-cartas/prova_cartas_lote_1_r2_2544x768.png`); Acabador (Badalada SE v3, corrida norte r2 em prova); Programador de Animação 2D (Badalada SE v3 no jogo).



## 02/12/2026 12:35 — CORRIDA NA DIAGONAL DE CIMA (3/4 DE COSTAS) NO JOGO, PACOTE DAS 12:34
- Eu (chefe) terminei também a corrida `ne` do herói: tira nova de 10 quadros feita da folha `char_heroi_corrida_ne_r2.png` (Ilustrador 2D do Herói). A folha não vinha em ordem de ciclo; escolhi as poses de um passo pela posição do pé de apoio (quadros 0, 9, 6, 7 e 4 da folha) e o passo vale duas vezes, como na `se`. O desenho tinha o passo curto (pé de apoio de +26 a −33 px da fivela; a `se` tem de +83 a −55), então a ferramenta ganhou `abre_pernas`: cada perna anda de lado inteira (a coxa inclina, a bota não deforma) antes da inclinação para o chão isométrico. `arte_qc` 2 de 2.
- No jogo: `char_heroi_corrida_ne_256.png` + `_ne_n_256.png` (as de 8 quadros em `antigo/corrida_ne_8_quadros_2026-12-02/`); `corrida.vistas.ne` em `actor_sprites.json` (passada 130 px, eixo [0.8944, −0.4472]); a roda não mudou (setores 5 e 7 já usavam `ne`). `test_hero_run_views.gd` agora espera a passada da `ne` (cópia de antes em `tests/unit/antigo/`).
- Medida pela sonda, sem janela, as 6 direções que têm sola medida: direita e esquerda +2,1 px por passo; diagonais de baixo +2,1 px (de lado 0,8); diagonais de cima +1,1 px (de lado 0,3). Meta: até 4. Tabela e fotos do jogo em `production/qa/evidence/heroi-2d-corrida-vistas/rodada-3-diagonal/`.
- Suíte às 12:31 e 12:33, duas vezes seguidas: GUT 738 de 738. combat_sim 217/217, audio 106/106, jogo abre sem janela com 0 erro de script.
- Pacote de teste novo: `build/web-teste-2d/` às 12:34 (pck 27.248.296 bytes; o das 12:18 foi para `antigo/pacote_1218/`). Abre no navegador de teste.
- LIBERADO para o time: terminei as duas diagonais. As tiras `se` e `ne` da corrida, `vistas.se/ne` e os setores 1, 3, 5 e 7 da roda voltam a poder ser mexidos (avisando aqui). Ferramentas: `tools/heroi_corrida/fazer_tira_diag.py <se|ne> <pasta>` e `tools/heroi_corrida/instala_tira_diag.py`.
- Falta: visto do Diretor de Arte nas duas tiras (pedido às 12:35); nas duas, o passo é o mesmo duas vezes (as pernas não alternam); a `ne` tem passo mais curto que as outras (130 px contra 180 e 200: as pernas giram mais rápido); frente (`s`) e costas (`norte`) seguem provisórias, sem sola medida.



## 02/12/2026 12:44 — VISTO DO DIRETOR DE ARTE NAS CORRIDAS DIAGONAIS + CONSERTOS FEITOS, PACOTE DAS 12:44
- Diretor de Arte (pelas conferências 2x e pelas fotos do jogo; não rodou o jogo): `se` = SIM COM CONSERTOS (leve); `ne` = SIM COM CONSERTOS (leve). As duas ficam no jogo. Não achou defeito nas coxas e botas da `ne`. Pedidos: na `se`, a fivela tinha virado relógio (mostrador com ponteiro) nos 10 quadros; na `ne`, quadros 0 e 5, corte reto na barra do casaco atrás da coxa. As duas metades iguais (pernas sem alternar) ficam na lista do desenho novo.
- Eu (chefe) fiz os dois consertos na hora, sem passar pelo Acabador (fila dele está cheia): `tools/heroi_corrida/conserta_diagonais.py`. Na `se`, a fivela virou aro dourado de duas cores com furo de tinta, sem ponteiro, nos 10 quadros. Na `ne`, quadros 0 e 5, entrou o fundilho da calça entre as duas coxas com o arco da virilha (o vão vazio sob a barra era o que deixava o corte reto à mostra). Relevo refeito; `arte_qc` 4 de 4. Tiras de antes em `assets/art/characters/antigo/corrida_diagonais_antes_dos_consertos_do_da_2026-12-02/`. Antes e depois em `production/qa/evidence/heroi-2d-corrida-vistas/rodada-3-diagonal/consertos_da_*.png`.
- Nota: a tira do perfil (`l`) tem a mesma fivela-relógio nos quadros 1 a 4 e 6 a 9. Não mexi (o visto dela foi SIM); a mesma função conserta se o Diretor de Arte quiser.
- Suíte às 12:40 e 12:42, duas vezes seguidas: GUT 738 de 738. combat_sim 217/217, audio 106/106, 0 erro de script ao abrir.
- Pacote de teste novo: `build/web-teste-2d/` às 12:44 (o das 12:34 foi para `antigo/pacote_1234/`).
- Os consertos não tiveram segundo visto do Diretor de Arte (mudanças de poucos pixels pedidas por ele).



## 02/12/2026 13:54 — DISCO C CHEIO (0,01 GB LIVRE): RASCUNHOS ANTIGOS MOVIDOS PARA O DISCO E
- O usuário avisou que o armazenamento encheu. O disco C estava com 0,01 GB livre. Eu (chefe) MOVI, sem apagar nada, 22 GB de cópias antigas para `E:\TIMERUSH-arquivo-do-C-2026-12-02\` (mesma estrutura de pastas). O C ficou com 21,6 GB livres.
- O que saiu do C: Release Manager `variantes-2026-12-01` (12,4 GB, três cópias do projeto de 01/12) e `web-draft` (0,9 GB); Diretor Técnico `scratch/web-td` e `scratch/web-td2` (6,7 GB, cópias do projeto de 01/12); `build/itch-vibejam/antigo` (1,6 GB de pacotes antigos); `build/web-teste-2d/antigo` (0,6 GB, meus pacotes de teste antigos). Em cada pasta de origem ficou um `MOVIDO-PARA-E.txt`.
- O jogo abre sem janela com 0 erro e o pacote de teste das 12:44 continua no ar.
- REGRA NOVA PARA O TIME: cópia inteira do projeto, pacote antigo e rascunho pesado vão para o disco E (`E:\TIMERUSH-rascunhos-AAAA-MM-DD\`), nunca para a pasta do bot nem para o projeto no C. Pacote antigo: guardar só o último no C.
- Ainda pesado no C e não mexido: `production/qa/evidence` (3,4 GB), `production/qa/tripo-heroi` e `tripo-inimigos` (1,2 GB, do 3D que saiu), `scratch` do Artista Técnico (1,6 GB).



## 02/12/2026 15:07 — CHEFE FEZ A FILA DO ACABADOR DE SPRITES (ordem do usuário), PACOTE DAS 15:06
- Ordem do usuário (02/12, tarde): o Acabador de Sprites 2D está sem limite desde ~12:07; o chefe faz o trabalho dele e avisa quando ele voltar. O que já está feito NÃO deve ser refeito:
- **Corrida de costas (`norte`)**: tira nova de 10 quadros da folha `n_r2` (`tools/heroi_corrida/fazer_tira_ns.py norte`). A folha trocava de perna a cada 2 ou 3 quadros; reagrupei pela perna de apoio (as pernas alternam de verdade) e o pé de apoio recua na vertical e fica parado de lado. No jogo; a antiga em `antigo/corrida_norte_pe_parado_2026-12-02/`. As provas `prova-2d/corrida-norte-r2` e `-v2` do Acabador ficam superadas.
- **Corrida de frente (`s`)**: tira nova de 10 quadros da folha `s_r5` (mesma ferramenta). No jogo; calça puxada para o azul das outras vistas. Limite: a folha só tem uma perna de apoio, então os dois passos usam a mesma.
- **Parado (`idle`) em `s`, `l` e `norte`**: 6 quadros cada, das folhas `idle_s_r2`, `idle_l_r2`, `idle_n_r1` (`tools/heroi_corrida/fazer_parado.py`), registrados pelos pés. No jogo; a roda de vistas já escolhe (parado de lado, de frente e de costas). `test_hero_idle_views.gd` e `test_hero_run_views.gd` ajustados (cópias em `tests/unit/antigo/`).
- **Consertos do Diretor de Arte nas diagonais**: fivela da `se` sem ponteiro (engrenagem) e fundilho da `ne` nos quadros 0 e 5 (`tools/heroi_corrida/conserta_diagonais.py`). No jogo.
- **Instalador geral**: `tools/heroi_corrida/instala_corrida.py <vista> <pasta> <passada_px> <rótulo> [folga]`. `vistas.s` e `vistas.norte` agora têm dados completos (passada 100 px, eixo [0, 1] e [0, −1], centros, inícios, apoio).
- **Deslize medido pela sonda, as 8 direções** (px por passo; meta até 4): baixo +1,5; cima +1,5; direita/esquerda +2,1; diagonais de baixo +2,1; diagonais de cima +1,1. Tabela: `production/qa/evidence/heroi-2d-corrida-vistas/rodada-4-frente-costas/deslize_8_direcoes.txt`.
- **Tique 2D NO JOGO**: as 6 tiras da prova `tique-se-r3-v3` do Acabador (idle 4, andar 6, aviso 4, ataque 6, dano 2, morte 6 + relevos; `arte_qc` 6 de 6) foram para `assets/art/characters/char_tique_*_se_256.png`. Bloco `tique` de `actor_sprites.json` passou para tiras (quadro 256, pivô [128, 224], ataque 2+2+2 quadros); `combat_enemies.json`: `art_3d` true (nome antigo da chave = arte própria), o Corda-Curta a 55% segue como reserva. Cópias de antes em `assets/data/antigo/*_antes_do_tique_2d_2026-12-02.json.txt`; testes `test_tique_3d.gd` e `combat_sim_check.gd` ajustados (cópias em `antigo/`). Fotos do jogo: `production/qa/evidence/tique-2d-no-jogo/rodada-1/tique_2d_no_jogo_6_estados.png`. Não sei quais eram os consertos do "sim com consertos" do Diretor de Arte: pedi a lista a ele.
- **Vigia 2D em PROVA (não instalado)**: terminei a ferramenta que o Acabador começou (`tools/acabar_vigia_2d.py`; a dele em `tools/antigo/`): o dano saía encolhido (186 px, agora 290 e 300), tinta e contorno no padrão (2 px, #0B0C16), pivô 468 igual ao do bloco `vigia`. 6 tiras de 512 px em `assets/art/characters/prova-2d/vigia-se-r1-v2/` (idle 4, andar 6, aviso 4, golpe_a 6, dano 2, morte 6), `arte_qc` 6 de 6. Folha: `production/qa/evidence/vigia-2d-prova/rodada-1/vigia_2d_6_tiras.png`. Falta: visto do Diretor de Arte, relevos, e a troca do corpo no jogo (hoje é o Corda-Curta a 180%), que é dado do Programador de Gameplay (`boss_vigia.json`, bloco `body`) e precisa de medida de memória (28 quadros de 512 px).
- Suíte às 15:03 e 15:05, duas vezes seguidas: GUT 738 de 738. combat_sim 217/217, audio 106/106, jogo abre sem janela com 0 erro de script.
- Pacote de teste novo: `build/web-teste-2d/` às 15:06 (pck 27.815.864 bytes; o das 12:44 em `antigo/pacote_1244/`). Abre no navegador de teste.
- Não feito da fila do Acabador: golpes do herói por vista (`char_heroi_ataque1_{s_r1,s_r2,l_r1,norte_r1}.png`): a roda de vistas só cobre parado e corrida; golpe por vista precisa de código antes. `char_heroi_especial_se_r5.png` segue reprovada.
- DEFEITO À VISTA: o parado e os golpes nas diagonais (`se`/`ne`) ainda são do desenho antigo do herói (corpo maior, espada de ponteiro comprida); as vistas novas (lado, frente, costas, corridas) são do desenho novo (boneco menor, adaga de cristal). Ao parar na diagonal ou golpear, o boneco muda de cara. Precisa de folhas novas de parado `se`/`ne` e dos golpes no desenho novo (Ilustrador 2D do Herói).



## 02/12/2026 15:26 — VISTOS DO DIRETOR DE ARTE E CONSERTOS FEITOS PELO CHEFE, PACOTE DAS 15:25
- Vistos do Diretor de Arte (15:10): corrida norte SIM; corrida s SIM COM CONSERTOS (trocar a folha: a s_r5 tem a espada comprida); parado s/l/norte SIM; Tique 2D SIM (crescer para ~52 px); Vigia 2D SIM COM CONSERTOS (vermelho nos ponteiros do aviso q3 e q4; pivô declarado; contorno fica em 2 px). DESENHO OFICIAL DO HERÓI = o NOVO (boneco menor, casaco fechado de 3 pontas, fivela-engrenagem, adaga de cristal); o antigo (corpo maior, casaco aberto, haste comprida) está DEPRECADO.
- **Corrida de frente (`s`) refeita da folha `s_r4`** (adaga curta certa), com a mesma trava de pé (`tools/heroi_corrida/fazer_tira_ns.py s`; a receita da s_r5 ficou guardada como `s_r5`). Fivela preta do quadro 5 trocada pela do vizinho. No jogo; a anterior em `antigo/corrida_s_folha_s_r5_espada_comprida_2026-12-02/`. Deslize: +1,4 px por passo, 0,0 de lado. `production/qa/evidence/heroi-2d-corrida-vistas/rodada-5-frente-s-r4/`.
- **Parado na diagonal com o desenho novo**: a roda de vistas ganhou `vistas_fora` (`actor_sprite.gd`, `_wheel_pick_sector`; dado em `roda.vistas_fora` de `actor_sprites.json`): o `idle` não usa mais `se`/`ne` (desenho antigo) e cai na vista nova vizinha (perfil). Setores 5 e 7 ganharam o perfil como segunda opção. A corrida segue em `se`/`ne`. Quando o parado se/ne novo chegar: apagar a chave. Foto: `production/qa/evidence/heroi-2d-parado-vistas/rodada-2/parado_8_direcoes_no_jogo.png` (as 8 direções com o mesmo boneco). Teste novo em `test_hero_idle_views.gd` (cópias de antes em `tests/unit/antigo/` e `antigo/codigo-2026-12-02/`).
- **Badalada SE**: os quadros 5 e 6 vinham do parado se ANTIGO; agora vêm do parado de lado novo (`tools/combinar_badalada_se.py <pasta> l`). Escolhi o de lado e não o de frente (que o Diretor de Arte sugeriu) porque os quadros 1 a 4 são de perfil e o parado que vem depois, na diagonal, também é o de perfil; pedi a palavra dele. No jogo; a anterior em `antigo/badalada_se_fim_no_idle_antigo_2026-12-02/`.
- **Tique com 52 px de corpo** (era 40), refeito das folhas de origem (`tools/acabar_tique_2d.py`, TARGET_H 52; prova `prova-2d/tique-se-r3-v4-52px`, `arte_qc` 6 de 6, relevos novos). `combat_enemies.json`: `body_height_px` 52. As de 40 px em `antigo/tique_40px_2026-12-02/`. Foto: `production/qa/evidence/tique-2d-no-jogo/rodada-2-52px/tique_2d_52px_no_jogo_6_estados.png`.
- **Vigia 2D, prova v3** (`prova-2d/vigia-se-r1-v3`, fora do jogo): ponteiros do mostrador em #E5383B no aviso q3 e q4 (`ponteiros_vermelhos` na ferramenta); sola em y468 = pivô [256, 468] do bloco `vigia` (já declarado em `actor_sprites.json`); relevos gerados; `arte_qc` 6 de 6. Folha: `production/qa/evidence/vigia-2d-prova/rodada-2/`. Instalação pedida ao Programador de Gameplay (dono do `boss_vigia.json`), com foto no jogo e medida de memória.
- Suíte às 15:22 e 15:24, duas vezes seguidas: GUT 739 de 739. combat_sim 217/217, audio 106/106. Abertura sem janela: 0 erro de script; numa das 4 aberturas saiu 1 aviso do motor sem tela ("Parameter t is null", antes de qualquer script), que não se repetiu.
- Pacote de teste novo: `build/web-teste-2d/` às 15:25 (pck 27.887.848 bytes; o das 15:06 em `antigo/pacote_1506/`; o das 12:44 foi para o disco E).
- AINDA COM O DESENHO ANTIGO: os golpes 1, 2 e 3 e a esquiva nas diagonais (não há golpe acabado no desenho novo). Pedido ao Ilustrador 2D do Herói: parado se/ne novo (6 quadros) e ataque1 se/ne novo. Golpe por vista (s, l, norte) precisa de código na roda e de acabar as folhas `char_heroi_ataque1_*`.



## 02/12/2026 15:27 — VISTO SIM NAS 4 FOTOS DO PACOTE DAS 15:25 (Diretor de Arte)
- Corrida de frente (`s`, folha s_r4): SIM. Tique 52 px: SIM, manter 52. Vigia v3 (fora do jogo): SIM; fica pendente só a foto no jogo para o contraste da armadura. Parado nas 8 direções (diagonal de perfil): SIM. Badalada SE v4 com o parado de lado: SIM, manter o de lado.
- Restam de arte, segundo ele: parado se/ne novo e ataque1 se/ne (Ilustrador 2D do Herói, pedido às 15:30); Fase B (golpes e esquiva em s/l/norte); Vigia no jogo (Programador de Gameplay, pedido às 15:30); conferir em jogo os consertos leves da corrida se/ne (fivela e barra do casaco, já feitos às 12:44) e a Badalada NE.

## 02/12/2026 — VIGIA 2D NO JOGO ([2] Programador de Gameplay, tarefa do chefe das 15:30)
- **Arte:** as 6 tiras e os 6 relevos de `assets/art/characters/prova-2d/vigia-se-r1-v3/` (visto "sim com consertos" do Diretor de Arte) copiados para `assets/art/characters/` como `char_vigia_<idle|andar|aviso|ataque|dano|morte>_se_512.png` e `_se_n_512.png` (a `golpe_a` entrou como `ataque`; os 12 `.import` com `mipmaps/generate=false`, reimportado sem janela). Só a vista se + espelho. Quadros: idle 4, andar 6, aviso 4, ataque 6, dano 2, morte 6.
- **Dados:** `assets/data/boss_vigia.json`, bloco `body`: `art` "vigia", `scale` 1.0 (era Corda-Curta a 180%; nenhum número de jogo mudou: vida, raio, tempos e alcance iguais). `assets/data/actor_sprites.json`, bloco `vigia`: `ataque`, `ataque_a` e `ataque_c` com `phases` [3,1,2] (3 de preparo, o impacto do desenho é o 4º quadro, 2 de volta; o preparo fica para o aviso, então o golpe abre no quadro 4); `_sobre` reescrito. Cópias anteriores: `assets/data/antigo/actor_sprites_antes_do_vigia_2d_2026-12-02.json.txt` e `boss_vigia_antes_do_vigia_2d_2026-12-02.json.txt`.
- **B (Pêndulo) e D (Estocada):** o `span` dos dados só vale com `ataque_b`/`ataque_d` próprios (`Enemy._anim` cai no ataque genérico quando falta o par). Com a tira única de ataque, B e D fazem o mesmo que A e C: seguram o quadro do impacto enquanto o golpe dura (B 1,05 s, D 1,75 s) e voltam em 2 quadros. Se o Diretor de Arte quiser o arco inteiro nesses dois, faltam tiras `ataque_b` e `ataque_d` (ou uma mudança no `Enemy._anim`, que é do Programador de Inimigos). Brecha, virada e despertar usam o idle. Sem a cabeça trincada da fase 2 (`vigia_cabeca_f2` segue sem arte; nenhuma camada).
- **Testes:** novo `tests/unit/test_vigia_2d_tiras.gd` (8 testes, 197 asserts: arquivos e quadros, imports sem mipmaps, fases, golpes A a D a 60 e 144 qps, tempos de combate iguais com o corpo provisório). Ajustados, com cópia em `tests/unit/antigo/`: `test_vigia_arte.gd` (atlas falso com ataque de 6 quadros, corpo provisório pedido pelo dado, impacto no quadro 3) e `test_art_memory.gd` (arena usa a arte própria). `tests/playtest/vigia_2d_fotos.{gd,tscn}` e `vigia_2d_memoria.{gd,tscn}` novos.
- **Memória de vídeo da sala do Vigia (mostrador_iv, conta do robô = `RENDER_TEXTURE_MEM_USED`, conta mipmaps sempre; `tests/playtest/vigia_2d_memoria.gd`):** ANTES (corpo provisório) 111,6 MB com o Vigia acordado e 115,0 MB com todas as animações carregadas (116,4 com as peças da subida seguradas). DEPOIS (Vigia 2D) 128,3 MB acordado e 144,3 MB com todas as animações carregadas (145,7 com a subida). Diferença no pior caso: +29,3 MB; teto da sala 256 MB, da arena 230 MB. Montar a sala 497 ms (antes 480 ms); carregar as 6 animações de uma vez 23 ms; pior dos 14 primeiros quadros 10,2 ms (antes 10,3 ms). `ActorSprite.art_paths` só lista atlas, então a pré-carga da subida não pede essas tiras (carregam na 1ª vez que cada animação toca, 23 ms no total).
- **Fotos:** `production/qa/evidence/vigia-2d-no-jogo/rodada-1/` (30 PNG: parado, andar, aviso A meio e trava, aviso B, golpe A impacto e cauda, golpe B impacto e meio, golpe D, dano, morte meio e fim, e o espelho; cada uma inteira e em recorte 2x com o herói). `run_hidden`: `janelas_na_tela=0 pegou_foco=nao`.
- **Suíte sem janela:** `--import` sem erro; GUT 747 de 747 duas vezes seguidas; `combat_sim_check` 217/217; `audio_check` 106/106; `pacote_check` tudo como esperado; `--quit-after 400` com 0 "SCRIPT ERROR". Não conferi: o jogo com janela de verdade (só fotos forçadas), o custo de quadro em máquina fraca e o navegador.



## 02/12/2026 15:49 — VIGIA 2D NO JOGO, PACOTE DAS 15:49 (conferido pelo chefe)
- O Programador de Gameplay instalou as tiras 2D do Vigia (entrada dele acima). Conferi: fotos do jogo em `production/qa/evidence/vigia-2d-no-jogo/rodada-1/` (montagem `vigia_2d_no_jogo_5_estados.png`): o chefe lê bem contra o piso, ponteiro vermelho no aviso, cai no chão na morte.
- Minha conferência, sem janela: GUT 747 de 747 duas vezes seguidas (15:46 e 15:48), combat_sim 217/217, audio 106/106, abertura com 0 erro.
- Pacote de teste novo: `build/web-teste-2d/` às 15:49 (pck 31783244 bytes; o das 15:25 em `antigo/pacote_1525/`; o das 15:06 foi para o disco E).
- Memória de vídeo na sala do Vigia (medida dele): 111,6 MB antes, 128,3 MB com o Vigia acordado, 144,3 MB no pior caso; teto da sala 256 MB.
- Em aberto: Pêndulo (B) e Estocada (D) usam a tira do golpe A (seguram o quadro do impacto); cabeça trincada da fase 2 sem arte; as tiras do Vigia carregam na 1ª vez que cada animação toca (23 ms no total). Pedido ao Diretor de Arte: visto do contraste no jogo e se B e D precisam de tira própria.



## 02/12/2026 15:59 — VISTO FINAL DO VIGIA 2D E RACHADURA DA FASE 2 DO VIGIA, PACOTE DAS 15:59
- Diretor de Arte (15:50): Vigia 2D no jogo = visto final SIM (contraste bom contra o piso, nada de luz de borda). Golpes B e D com a tira do golpe A: serve para o jam, sem pedido novo (se sobrar tempo depois de 13/12, só a Estocada mereceria tira própria, prioridade baixa). Cabeça trincada da fase 2: não pedir ao Ilustrador; sobrepor uma rachadura no mostrador.
- Feito pelo chefe (no lugar do Acabador): `tools/vigia_fase2_rachadura.py <pasta>` acha o mostrador de cada quadro do Vigia (a mancha creme redonda) e desenha 3 linhas finas #0B0C16 com 1 px claro ao lado, sem mudar silhueta nem pivô. 6 tiras `assets/art/characters/char_vigia_cabeca_f2_<animação>_se_512.png` (28 quadros, todos com mostrador achado), sem mipmaps. Prova em `prova-2d/vigia-fase2-rachadura-v1/`.
- Código: `ActorSprite.follow` (camada por cima do corpo) agora também vale com TIRAS, não só com atlas (`src/gameplay/actor_sprite.gd`; cópia de antes em `antigo/codigo-2026-12-02/`). A fase 2 do Vigia (`enter_phase(1)`) mostra a rachadura no mesmo quadro do corpo.
- Testes: novo `test_phase_two_shows_the_cracked_glass_layer_from_strips` em `test_vigia_2d_tiras.gd`; `test_vigia_arte.gd` ajustado (antes esperava nenhuma camada sem o atlas da cabeça; cópia em `tests/unit/antigo/`). `tests/playtest/vigia_2d_fotos.gd` ganhou `--fase2`.
- Suíte às 15:56 e 15:58, duas vezes seguidas: GUT 748 de 748. combat_sim 217/217, audio 106/106, abertura com 0 erro.
- Pacote de teste novo: `build/web-teste-2d/` às 15:59 (pck 31794620 bytes; o das 15:49 em `antigo/pacote_1549/`; o das 15:25 foi para o disco E).
- Fotos da fase 2 no jogo: `production/qa/evidence/vigia-2d-no-jogo/rodada-2-fase2/` (`vigia_fase2_rachadura_no_jogo.png`, `mostradores_28_quadros_3x.png`). Visto pedido ao Diretor de Arte.



## 02/12/2026 16:00 — VISTO SIM NA RACHADURA DA FASE 2 do Vigia (Diretor de Arte)
- SIM nos 28 quadros e na foto do jogo; fica como está (linha de 1 px, sem 4ª linha).
- Reserva, só se o usuário disser que não percebe a fase 2 depois de jogar: escurecer uns 15% o caco de baixo à esquerda do vidro, em todos os quadros (`tools/vigia_fase2_rachadura.py`); não precisa de visto novo, só mandar a foto de um quadro depois.


## 02/12/2026 17:01 — ATAQUE 1 NORTE 2D NO JOGO
- Integrei as tiras de cor e relevo aprovadas em `assets/art/characters/char_heroi_ataque1_norte{,_n}_256.png`, 6 quadros de 256 px, pivô [128,224], sem mipmaps. Origem e visto em `assets/art/characters/prova-2d/ataque1-norte-r1-r2/`.
- `actor_sprites.json` libera a roda para o ataque1 no setor norte (6). `actor_sprite.gd` usa [2,2,2] (preparo, ativo, recuperação) nessa vista. SE/NE e espelhos seguem com [1,1,2] e com a seleção anterior. Tempos do combate mantidos.
- Evidência sem janela: `test_hero_ataque1_norte.gd` percorre os seis quadros, confere a tira e o relevo, e testa o impacto nas outras sete direções. GUT focado 18/18, inteiro 750/750, combat_sim 217/217. Logs em `E:/TIMERUSH-rascunhos-2026-12-02/animacao-2d/`. Revisão técnica pedida. Pacote web não reexportado nesta entrega.



## 02/12/2026 17:12 — PARADO E GOLPE 1 NA DIAGONAL NO DESENHO NOVO (chefe no lugar do Acabador), PACOTE DAS 17:11
- O Ilustrador 2D do Herói entregou 4 folhas (GPT Image, 0 crédito; 6 quadros cada): `char_heroi_idle_se_r3.png`, `char_heroi_idle_ne_r1.png`, `char_heroi_ataque1_se_r3.png`, `char_heroi_ataque1_ne_r2.png` (em `assets/art/concept/brutos-ilustrador/`).
- **Parado `se` e `ne` no desenho novo, NO JOGO**: tiras de 6 quadros pela mesma ferramenta dos outros parados (`tools/heroi_corrida/fazer_parado.py se|ne`, registro pelos pés; escalas 0,325 e 0,3455), relevos, `arte_qc` passa. As do desenho antigo em `assets/art/characters/antigo/idle_se_ne_desenho_antigo_2026-12-02/`. A chave `roda.vistas_fora` saiu de `actor_sprites.json` (o código que a lê fica; teste próprio em `test_hero_idle_views.gd`). Foto: `production/qa/evidence/heroi-2d-parado-vistas/rodada-3/parado_8_direcoes_no_jogo.png`.
- **Golpe 1 (`ataque1`) `se` e `ne` no desenho novo, NO JOGO**: 6 quadros cada (parado, armar, estocada, braço esticado, volta, parado), pés plantados; mesma ferramenta (`fazer_parado.py ataque1_se|ataque1_ne`; a ferramenta ganhou `anim`, `vista` e escala pelo quadro de referência: o quadro 0 fica com 142 px, a altura do parado). Relevos, `arte_qc` passa. As de 4 quadros do desenho antigo em `antigo/ataque1_se_ne_desenho_antigo_2026-12-02/`. `ataque1.phases` passou de [1, 1, 2] para [2, 2, 2] (2 de preparo, 2 de golpe, 2 de volta); os tempos do golpe são do combate e NÃO mudaram. `test_hero_ataque1_norte.gd`: o quadro do golpe a 0,25 s passou de 1 para 2 (cópia em `tests/unit/antigo/`). Cópia dos dados em `assets/data/antigo/actor_sprites_antes_do_ataque1_se_ne_novo_2026-12-02.json.txt`.
- Foto do golpe 1 nas 8 direções dentro do jogo (parado + os 6 quadros): `production/qa/evidence/heroi-2d-golpe1-vistas/rodada-1/golpe1_8_direcoes_no_jogo.png`. A cena `tests/playtest/heroi_passada/heroi_passada.gd` ganhou a opção `--golpe`. Só o golpe para cima usa a vista de costas (`norte`); os outros 7 rumos usam `se`/`ne` e o espelho.
- **Badalada SE**: os quadros 5 e 6 agora vêm do parado `se` novo (`tools/combinar_badalada_se.py <pasta> se`; prova `prova-2d/badalada-se-idle-v5-idle-se-novo`, `arte_qc` passa). No jogo; a anterior em `antigo/badalada_se_fim_no_idle_l_2026-12-02/`. Não fotografada dentro do jogo.
- Suíte às 17:06 e 17:08, duas vezes seguidas: GUT 750 de 750. combat_sim 217/217, audio 106/106, abertura sem janela com 0 erro.
- Pacote de teste novo: `build/web-teste-2d/` às 17:11 (pck 32.516.820 bytes; o das 15:59 em `antigo/pacote_1559/`; o das 15:49 foi para o disco E). Abre no navegador de teste.
- AINDA COM O DESENHO ANTIGO nas diagonais: golpes 2 e 3, esquiva, dano e morte, e a Badalada NE. No combo o boneco muda de cara do golpe 1 para o 2. Pedido ao Ilustrador 2D do Herói: ataque2, ataque3 e esquiva `se`/`ne` no desenho novo.
- Falta o visto do Diretor de Arte no parado se/ne, no golpe 1 se/ne e na Badalada v5.



## 02/12/2026 17:14 — VISTO SIM NO PARADO E NO GOLPE 1 se/ne E NA BADALADA SE v5 (Diretor de Arte)
- Diretor de Arte (mensagem b86ab3fd): SIM nos 3 itens, sem consertos obrigatórios. Parado se/ne: mesmo boneco nas 8 direções, sem salto de escala. Golpe 1 se/ne: lê como estocada curta de adaga; aceito para o jam que mirando para baixo e para os lados o golpe use a vista se (a troca cai nos 2 quadros de preparo). Badalada SE v5: SIM pelas tiras.
- Observação dele, sem bloqueio: o arco branco do golpe (efeito) é largo demais para uma adaga e, mirando para baixo, vira quase um anel em volta dos pés. Passado ao Artista Técnico como tarefa de sobra de tempo, com a ressalva de não desenhar um arco menor que a área de dano de verdade.
- Foto da Badalada dentro do jogo (se e ne, parado + 6 quadros): `production/qa/evidence/heroi-2d-badalada/rodada-v5-no-jogo/badalada_se_ne_no_jogo.png` (a cena `heroi_passada.gd` ganhou `--especial`). SE: a volta ao parado (q4 e q5) não pula de desenho. **DEFEITO À VISTA na NE: a Badalada NE ainda é o desenho antigo (boneco bem maior, casaco aberto, haste comprida) e destoa do parado ne novo.** Pedido ao Ilustrador 2D do Herói: folha do especial ne no desenho novo.



## 02/12/2026 17:41 — COMBO INTEIRO, ESQUIVA E BADALADA NE NO DESENHO NOVO (chefe no lugar do Acabador), PACOTE DAS 17:40
- O Ilustrador 2D do Herói entregou (GPT Image, 0 crédito, 6 quadros cada, em `assets/art/concept/brutos-ilustrador/`): `char_heroi_ataque2_se_r3`, `ataque2_ne_r2`, `ataque3_se_r2`, `ataque3_ne_r2`, `esquiva_se_r2`, `esquiva_ne_r2`, `especial_ne_r3`. Recusadas por mim: `ataque2_se_r2` (a adaga ficava atrás dele) e `especial_ne_r2` (adaga na mão esquerda em 2 quadros).
- **Tudo acabado com `tools/heroi_corrida/fazer_parado.py <animação>_<vista>`** (registro pelos pés; a esquiva usa o novo `"registro": "centro"`, o meio do corpo no eixo do pivô; altura do boneco em pé = 142 px), relevos gerados, `arte_qc` passa nas 7. **No jogo**: `char_heroi_{ataque2,ataque3,esquiva}_{se,ne}_256.png` e `char_heroi_especial_ne_256.png`. As do desenho antigo em `assets/art/characters/antigo/` (`ataque2_ne_desenho_antigo_`, `ataque2_se_ataque3_desenho_antigo_`, `esquiva_se_ne_desenho_antigo_`, `badalada_ne_desenho_antigo_2026-12-02`).
- Fases em `actor_sprites.json` (os TEMPOS dos golpes são do combate e não mudaram; cópias em `assets/data/antigo/`): `ataque2` [2, 2, 2]; `ataque3` [3, 2, 1] (3 de preparo, 2 de estocada, 1 de volta); `especial.vistas.ne` [3, 1, 2] (a se segue [2, 1, 3]); `esquiva` 6 quadros espalhados pela duração. `test_hero_2d_lote12.gd`: o quadro do impacto da Badalada ne passou de 2 para 3 (cópia em `tests/unit/antigo/`).
- Fotos dentro do jogo: combo (golpes 1, 2 e 3) e esquiva nas duas diagonais em `production/qa/evidence/heroi-2d-combo-esquiva/rodada-1/` (cena nova `tests/playtest/heroi_passada/heroi_combo_fotos.tscn`); Badalada ne em `production/qa/evidence/heroi-2d-badalada/rodada-ne-r3-no-jogo/`.
- **Arco do golpe mais contido (Artista Técnico, visto SIM do Diretor de Arte na opção A)**: golpes 1 e 2 com arco mais fino, varredura de 40° (era 70), brilho 0,85 e a borda de fora exatamente no alcance real (1,6 U; antes ia a ~1,9 U e virava anel nos pés mirando para baixo). `vfx_jam.json`, `vfx_livres.corte.kenney.leve` (`enabled` false volta ao de antes). Área de dano e números de combate intactos. `production/qa/evidence/heroi-2d-golpe1-vistas/corte-contido/`.
- Suíte às 17:36 e 17:38, duas vezes seguidas: GUT 750 de 750. combat_sim 217/217, audio 106/106, abertura sem janela com 0 erro.
- Pacote de teste novo: `build/web-teste-2d/` às 17:40 (pck 32.902.612 bytes; o das 17:11 em `antigo/pacote_1711/`; o das 15:59 foi para o disco E). Abre no navegador de teste.
- O HERÓI AGORA É O MESMO DESENHO em parado, corrida, combo, esquiva e Badalada. AINDA NO DESENHO ANTIGO: dano e morte (se/ne). Golpes e esquiva só têm as vistas se/ne (+ espelho) e o golpe 1 de costas.
- Falta o visto do Diretor de Arte nos golpes 2 e 3, na esquiva e na Badalada ne.



## 02/12/2026 17:42 — VISTO SIM NO COMBO, NA ESQUIVA E NA BADALADA NE (Diretor de Arte)
- Diretor de Arte (mensagem f9ecec89): SIM nos 4 itens, sem conserto obrigatório: golpe 2 se/ne, golpe 3 se/ne, esquiva se/ne (rolamento) e Badalada ne nova.
- Observações dele, sem bloqueio: (a) o combo lê como estocada, estocada, estocada funda; um corte lateral de verdade no golpe 2 fica para depois de 13/12, se sobrar tempo; (b) no golpe 3 ne, quadros 4 e 5, o brilho do arco estoura o tronco e o boneco fica quase branco: passado ao Artista Técnico como sobra de tempo; (c) o quadro 3 da esquiva ne (bola, de costas) é o menos legível parado, em movimento passa.
- Dano e morte se/ne seguem no desenho antigo; folhas novas pedidas ao Ilustrador 2D do Herói.



## 02/12/2026 17:57 — DANO DO HERÓI NO DESENHO NOVO E ARCO DO GOLPE 3 ATRÁS DO BONECO, PACOTE DAS 17:56
- **Levar dano (`dano`) se/ne no desenho novo, NO JOGO**: folhas `char_heroi_dano_se_r2.png` e `dano_ne_r2.png` do Ilustrador 2D do Herói (0 crédito), acabadas com `tools/heroi_corrida/fazer_parado.py dano_se|dano_ne` (opção nova `"quadros"`: entram os quadros 1 a 4 da folha; a guarda do começo e a do fim ficam de fora). 4 quadros a 16 qps = os mesmos 0,25 s dos 3 quadros a 12 qps (`actor_sprites.json`, `dano.fps` 16). Relevos, `arte_qc` passa. Antigas em `assets/art/characters/antigo/dano_se_ne_desenho_antigo_2026-12-02/`. Testes ajustados (cópias em `tests/unit/antigo/`): `test_hero_2d_lote12.gd` e `test_hero_hurt_anim.gd` (aos 0,2 s o quadro é o 3, não o 2). Foto no jogo: `production/qa/evidence/heroi-2d-combo-esquiva/rodada-2-dano/dano_se_ne_no_jogo.png` (a cena `heroi_combo_fotos` agora também dá um golpe no herói).
- **MORTE: NÃO FEITA.** O GPT Image recusou a folha da morte pelo filtro de segurança (violência/autolesão). O Ilustrador parou e não tentou contornar; eu também não. A morte segue com a tira antiga (boneco maior, 10 quadros). Decisão do usuário: ficar assim, montar uma queda com quadros que já existem, ou pedir uma pose diferente (cair sentado, exausto).
- **Arco do golpe 3 (Artista Técnico, visto SIM do Diretor de Arte)**: quando o golpe forte sobe na tela, o arco vai para uma camada logo atrás do herói; o tronco não fica mais branco. `vfx_livres.corte.kenney.atras_quando_sobe` (`enabled` false desliga). Área de dano e números intactos. `production/qa/evidence/heroi-2d-combo-esquiva/golpe3-atras/`. Teste novo dele em `tests/unit/test_sprite_fx.gd`.
- Suíte às 17:52 e 17:54, duas vezes seguidas: GUT 751 de 751. combat_sim 217/217, audio 106/106 (às 17:50), abertura sem janela com 0 erro.
- Pacote de teste novo: `build/web-teste-2d/` às 17:56 (pck 32.961.652 bytes; o das 17:40 em `antigo/pacote_1740/`; o das 17:11 foi para o disco E). Abre no navegador de teste.
- Falta o visto do Diretor de Arte no dano novo.



## 02/12/2026 17:57 — VISTO SIM NO DANO se/ne DO HERÓI (Diretor de Arte)
- Diretor de Arte (mensagem ba4e7e21): SIM, sem conserto. Os 4 quadros leem bem em 0,25 s; mesma escala e pés na mesma linha; o clarão branco dos 2 primeiros quadros já existia e não atrapalha.
- Com isso, todo o herói do pacote das 17:56 tem visto, menos a morte (desenho antigo; espera decisão do usuário).



## 02/12/2026 18:22 — PEDIDO DO USUÁRIO: IMPACTO, CARTAS, MENU, CARREGAMENTO E HUD
- Palavras do usuário (02/12, ~18:20): "deixa oque ja tem, quero melhorar os efeitos quando a gente bate tipo uma profundidade um tremor algo que realmente mostre que o boneco ta batendo ou tomando dano, quero a UI melhorada com efeito quando as cartas aparecem na tela uns efeitos dinamicos de 3 cartas virada pra tras e ela virando dinamicamente, quero um menu mais bonito com animacoes, quero uma tela de loading melhor e com mais animações quero que quando seleciona a carta ela faça um barulho e vire tipo uma luz e va para o boneco que mostra uma aura, o hud de vida e etc tem que ser melhoradas".
- "deixa o que já tem": a MORTE do herói fica com o desenho antigo (não montar queda nova, não pedir outra pose) e nada é apagado do disco.
- Divisão (cada um com fotos/GIF sem janela, chave liga/desliga no dado, cópia em `antigo/`, GUT limpo e visto do Diretor de Arte; quem exporta é o chefe):
  1. IMPACTO ao bater e ao apanhar (profundidade, tremor): Artista Técnico (dono de `src/vfx/`, `room_camera.gd` e do bloco de sensação de `combat_hero.json`).
  2. CARTAS: 3 cartas de costas que viram uma a uma; ao escolher, som, a carta vira luz e voa até o herói: Programador de UI e HUD (dono de `card_offer_screen.gd`). A AURA no herói é do Artista Técnico (`card_fx.gd`).
  3. HUD de vida e o resto: Programador de UI e HUD (`combat_hud.gd`), depois das cartas.
  4. MENU com animações e TELA DE CARREGAMENTO: Programador Líder (`title_screen.gd`, `run_screens.gd`, aquecimento).
  5. SONS (virar carta, luz, aura, menu, impacto): Diretor de Áudio, do banco que já temos ou CC0; nomes dos eventos combinados: `ui_card_flip`, `ui_card_luz`, `ui_card_aura`, `ui_menu_move`.
  6. DIREÇÃO E ARTE (verso da carta, fundo do menu em camadas, arte do carregamento, molduras do HUD): Diretor de Arte dirige e pede ao Ilustrador (GPT Image, 0 crédito).
- Não muda: dano, alcance e tempos dos golpes; nada de janela na tela do usuário.



## 02/12/2026 18:31 — POLIMENTO: SONS NO MANIFESTO (Diretor de Áudio), ARTES PEDIDAS (Diretor de Arte)
- Diretor de Áudio (mensagem 5c77de03): 6 eventos novos em `audio_events.json`: `ui_card_flip` (3 tons), `ui_card_luz`, `ui_card_aura`, `ui_menu_move`, `ui_loading_loop`, `ui_loading_done`. Impacto refeito (`*_v2`): acerto dos golpes 1/2 e 3, balanço do golpe 3, apanhar, mortes. O acerto do golpe 3 ficou 2,9 a 4,9 dB acima dos golpes 1 e 2 (antes ~0). Só amostras CC0 do banco que já tínhamos; nenhuma IA, nenhum gasto. `audio_check` 106/106. Escuta e medidas: `production/qa/evidence/polimento-som/rodada-1/`. Manifesto anterior em `assets/data/antigo/audio_events_antes_do_polimento_2026-12-02.json`.
- Risco: o combo chega a -3,0 dBFS. Medida da luta de 60 s pedida ao Release Manager (critério: pico até -1,0 dBFS, 0 clipes; saída: Master -3 -> -4 dB).
- Diretor de Arte (mensagem d7d9b54a): direção em `design/direcao-de-arte.md` seção 9; 15 peças pedidas ao Ilustrador (menu em 4 camadas, carregamento em peças, molduras do HUD); o verso da carta já existe (`ui_carta_verso_480x720.png`). O acabamento das peças vem para o chefe (Acabador sem limite).
- Os 3 arquivos de escuta foram anexados ao usuário às 18:31.



## 02/12/2026 18:38 — MEDIDA DA LUTA DE 60 s COM OS SONS NOVOS (Release Manager)
- 18:31 a 18:37, sem janela, export de rascunho no disco E: modo sample pico -1,57 dBFS (1ª rodada) e -1,04 dBFS (2ª), 0 clipes, média -21,66 dBFS; modo stream pico -4,01 dBFS, 0 clipes, média -22,79 dBFS. Passa no critério (até -1,0 dBFS, 0 clipes), no limite.
- Decisão do chefe: folga de 1 dB. Pedido ao Diretor de Áudio: Master `volume_db` -3 -> -4, sem baixar os acertos.
- O export dele pegou código em andamento (src/ui, src/vfx). O pck de 33,3 MB contra 26,8 MB da medida antiga dele se explica pelas tiras 2D novas de hoje (o pacote das 17:56 já tinha 32,96 MB).
- Evidência: `E:\TIMERUSH-rascunhos-2026-12-02\medida-audio-1830\media\`.



## 02/12/2026 18:39 — MASTER EM -4 dB (Diretor de Áudio, decisão do chefe)
- `assets/data/audio_events.json`, `buses.Master.volume_db`: -3,0 -> -4,0. Nenhum acerto mexido; tudo baixa 1 dB junto. `audio_check` 106/106.
- Pico esperado em amostra: de -1,04 para cerca de -2,04 dBFS (conta, não medida). A luta de 60 s será medida de novo no próximo pacote, já com o polimento.



## 02/12/2026 18:52 — POLIMENTO: 15 ARTES DE UI INSTALADAS, MENU PARTE 1 E CARTAS PARTE 1
- ARTES (Ilustrador, GPT Image, 0 crédito; visto dos brutos do Diretor de Arte na mensagem f2e94f70: 14 SIM COM CONSERTOS, céu NÃO -> r2). Acabamento feito pelo chefe (Acabador sem limite) com a ferramenta nova `tools/acabar_ui_polimento.py` (tira o halo, preto vira a tinta #0B0C16, redução com alfa pré-multiplicado). 15 arquivos em `assets/art/ui/`, sem mipmaps, `arte_qc` 15 de 15: `ui_menu_fundo_{ceu,torre,vigas,frente}_2112x1188.png`, `ui_carga_mostrador_512.png`, `ui_carga_ponteiro_{minuto,hora}_512.png`, `ui_carga_engrenagem_{grande_304,media_256,pequena_160}.png`, `ui_hud_carga_{cheia,vazia}_32.png`, `ui_hud_vaga_moldura_96.png`, `ui_hud_vida_moldura_480x56.png`, `ui_hud_especial_moldura_320x32.png`.
- Medidas: ponta do ponteiro do minuto a 251 px do centro e a da hora a 144 px (arquivo de 512, cubo em 256,256); engrenagens centradas pelo cubo, raio de fora = 48% do lado; buraco da moldura da vida 454x30 em (13,13); do especial 314x26 em (3,3); molduras sem esticar (metade esquerda + espelho).
- VISTO do Diretor de Arte no acabamento: SIM nas 15. Pedidos dele já feitos pelo chefe: LUSTRE e corrente do meio apagados da camada das vigas (caíam atrás do nome TIMERUSH); CÉU r2 no lugar do provisório (160 px a menos embaixo, 2112x1188, coluna de arcos da direita 30% mais escura). As duas camadas antigas foram para `E:/TIMERUSH-rascunhos-2026-12-02/acabador/antigo_menu_ceu_provisorio_e_vigas_com_lustre/`. Falta só a confirmação dele em uma linha sobre a foto nova. Sem bloqueio: a corrente da direita passa por cima do ponteiro do relógio da torre (fica).
- MENU parte 1 (Programador Líder): título com entrada animada, letras caindo, foco nos botões, brilho, fechamento em íris ao clicar; chaves em `assets/data/ui_menu.json`; GUT 779/779 (número dele). Visto do Diretor de Arte: SIM com a arte nova. Partes 2 (carregamento) e 3 (telas de fim) em andamento. Pedido a ele: medir a memória das 4 camadas (~40 MB na placa, conta) e os 10 quadros acima de 33 ms da sonda (pode ser só o custo da foto).
- CARTAS parte 1 (Programador de UI e HUD): 3 cartas de costas que entram e viram uma a uma; ao escolher, a carta vira luz e voa até o herói; chaves em `assets/data/ui_oferta_cartas.json`. Visto do Diretor de Arte: SIM COM 2 CONSERTOS, repassados às 18:50: esfera de luz maior (núcleo ~24 px, halo ~80 px, rastro de 6 a 8 quadros) e esconder o painel de dica "Hora Surda" quando a oferta abre.
- Provas: `production/qa/evidence/ui-polimento-artes/rodada-1/` e `rodada-2/` (menu no jogo, sem janela), `production/qa/evidence/oferta-animada/rodada-3/`, `production/qa/evidence/menu-animado/tiras/`.
- Jogo liga com 0 erros (18:52). NADA disso está no pacote ainda (o pacote continua o das 17:56). Faltam: impacto e aura (Artista Técnico), HUD (parte 2), carregamento e telas de fim, os 2 consertos das cartas.



## 02/12/2026 18:53 — MENU COM A ARTE NOVA: SIM DO DIRETOR DE ARTE
- Confirmação em uma linha sobre `production/qa/evidence/ui-polimento-artes/rodada-2/menu_sem_lustre_ceu_r2_no_jogo.png`: sem o lustre o título lê limpo, o céu r2 está suave e a coluna da direita não briga com a torre. Nada falta na arte do menu.



## 02/12/2026 19:02 — CARTAS: OS 2 CONSERTOS DO VISTO FEITOS (Programador de UI e HUD)
- Esfera de luz maior: núcleo 17 -> 24 px, halo 58 -> 80 px, rastro de 0,12 s (6 a 8 quadros); no dado `assets/data/ui_oferta_cartas.json` (`escolha.nucleo_px`, `halo_px`, `rastro_s`). A faixa "Hora Surda" some quando a oferta abre (`HoraDaSalaHud.hide_banner` no `offer_opened`).
- O chefe olhou a tira nova (`production/qa/evidence/oferta-animada/rodada-5/tira-escolha-e-voo-da-luz.png`): a luz agora aparece bem sobre a sala. Os números são os que o Diretor de Arte pediu; sem nova rodada de visto.
- Som: `ui_card_flip`, `ui_card_luz`, `ui_card_aura` já ligados (Programador de Gameplay); `ui_card_pick` vai no sinal do clique `card_chosen`. Faltam os sinais do menu (foco) e do carregamento (começo e fim), pedidos ao Programador Líder.
- Suíte dele: GUT 805 de 806; a falha é `test_impact_fx` (do Artista Técnico, em andamento), só na suíte inteira; avisado. combat_sim 217/217.



## 02/12/2026 19:12 — HUD ANIMADO (PARTE 2) ENTREGUE (Programador de UI e HUD)
- VIDA com a moldura de engrenagens: a perda fica como rastro marfim (espera 0,2 s, escorre em 0,4 s); ao apanhar a barra treme (até 7 px, 0,28 s) com clarão de 0,14 s; abaixo de 25% o contorno vermelho pulsa devagar (1,2 s). BADALADA com moldura de trilho: esvazia em 0,25 s, varredura de brilho em 0,45 s ao ficar pronta. ESQUIVA com ícones de carga cheia/vazia, estouro de 1,3x ao voltar. VAGAS entram deslizando uma depois da outra.
- Chaves em `assets/data/ui_hud_animado.json` (tudo desligado = HUD de antes). Código: `src/ui/hud_motion.gd`, `combat_hud.gd`, `card_slots.gd`; cópias em `src/ui/antigo/`. Teste `tests/unit/test_ui_hud_animado.gd` (17 novos). Números dele: GUT 847/847, combat_sim 217/217, pico de 183 chamadas de desenho no HUD (antes ≈188).
- Pendente: `ui_hud_vaga_moldura_96` não foi ligada (a vaga é uma miniatura 98x64 numa fila de 72 px; a moldura é quadrada). Pergunta dele ao Diretor de Arte: só no ícone ou moldura nova 106x72 (se for a nova, o chefe faz do mesmo bruto). Falta o visto do Diretor de Arte no HUD (pedido por ele).
- O chefe olhou as tiras (`production/qa/evidence/hud-animado/rodada-2/`): a moldura da vida e o rastro leem bem em 1920x1080. Não testado: navegador e leitura em 1280x720.



## 02/12/2026 19:13 — HUD ANIMADO: SIM DO DIRETOR DE ARTE
- Visto nas tiras `production/qa/evidence/hud-animado/rodada-2/` (vida 100/50/20 e atingido): SIM, sem consertos. Não viu os GIFs.
- Decisão: `ui_hud_vaga_moldura_96` fica sem uso; as vagas ficam como estão (borda de latão fina). Sem moldura nova. Repassado ao Programador de UI e HUD.
- Cartas + HUD fechados. Faltam para o pacote: impacto e aura (Artista Técnico), carregamento e telas de fim (Programador Líder).



## 02/12/2026 19:13 — CARTAS (RODADA 5): SIM DO DIRETOR DE ARTE
- Viu `production/qa/evidence/oferta-animada/rodada-5/tira-escolha-e-voo-da-luz.png`: a esfera (24 px, halo 80 px) se vê bem e chega ao herói; a faixa "Hora" some ao abrir. Sem pendência de arte nas cartas; falta só a aura (Artista Técnico).



## 02/12/2026 19:17 — TELA DE CARREGAMENTO (PARTE 2) ENTREGUE (Programador Líder)
- Mostrador de relógio de 400 px; o ponteiro do minuto é o progresso REAL do aquecimento da sala 1 (arquivos recolhidos / lista), com a % embaixo; 2 correntes de 3 engrenagens engatadas (19/16/10 dentes); herói correndo em laço sobre um trilho; "Carregando" com 3 pontinhos; 8 dicas (`carga.dica.1..8`, trocam a cada 4 s); saída animada junto da íris.
- Nunca trava (5 s sem andar ou 12 s no total = segue). Sem espera inventada: com o aquecimento já pronto a tela nem é criada (só a íris de 0,4 s); quando aparece, fica ao menos 0,4 s. Chave `carga.enabled` em `assets/data/ui_menu.json`.
- Sinais para o som: `TitleScreen.focus_moved` (já ligado ao `ui_menu_move`), `LoadingScreen.loading_started` e `loading_done` (`src/ui/loading_screen.gd`); a Main chama `audio.bind_loading(loading)` se existir.
- Respostas dele: os quadros acima de 33 ms da sonda eram só o custo de salvar as fotos (130 a 150 ms por PNG) e 2 quadros de arranque; sem fotos, nada passa de 33 ms. Memória de textura: 142,7 a 151,9 MB com o título, 112,9 MB na sala 1 (≈39 MB devolvidos: `TitleScreen.dismiss()` agora solta as 4 camadas). Título continua centrado.
- Números dele: GUT 847 (83 scripts, 0 falhas), combat_sim 217/217, áudio 106/106, xbox 26/26. Detalhe em `production/FERRAMENTAS.md` §42. Provas: `production/qa/evidence/carga-animada/tiras/` e `rodada-3/`.
- O chefe olhou a tira (0%, 50%, 100% e saída): lê bem. Visto do Diretor de Arte pedido por ele. Parte 3 (números na morte e na vitória) em andamento.
- Não conferido: navegador; aquecimento em disco frio (aqui acaba em menos de 0,4 s; a tela só foi vista com o progresso guiado pela sonda e nos testes).



## 02/12/2026 19:24 — IMPACTO (PARTE A) FEITO E AURA (PARTE B) FEITA; AINDA NÃO ENTREGUES (Artista Técnico)
- Impacto: ao bater, zoom pequeno e empurrão da câmera na direção do golpe, inimigo achata 2 quadros, faíscas e anel no chão; golpe 3 e morte escurecem o fundo; pausa do acerto 0,06 s (golpes 1 e 2), 0,10 s (golpe 3), 0,11 s (morte); ao cair o último da onda, 30% da velocidade por 0,35 s. Ao apanhar: borda vermelha fina e tranco no herói. Tremor baixou (9 -> 6 px; ao apanhar 12 -> 8 px) pela regra do Diretor de Arte (tremor + empurrão até 8 px). Dano, alcance, tempos e invulnerabilidade iguais.
- Custo dele: até 0,07 ms por quadro e +6 chamadas de desenho num acerto. Visto do Diretor de Arte na parte A: SIM. Dois ganchos de 1 linha em `combat_world.gd` (Programador de Gameplay avisado).
- Aura: `aura_da_escolha(cor)` = anel e fios na cor do naipe atrás do herói; pico em 0,25 s, depois fica fraca (31,5%) enquanto houver carta. Espera o visto do Diretor de Arte. Nota do chefe ao Diretor de Arte: no pico o corpo não ganha brilho e os fios são finos; o usuário pediu "mostra uma aura".
- Ele ainda roda a suíte inteira 2 vezes (última: 847/847) antes de entregar. Provas: `production/qa/evidence/impacto/` (LEIA_ME.md) e `production/qa/evidence/aura-da-escolha/`.
- O chefe olhou as fotos: parado, a diferença é pequena (faíscas, anel, borda vermelha fina); o peso está no movimento (zoom, pausa, câmera lenta), que só se julga jogando.



## 02/12/2026 19:34 — MENU, CARREGAMENTO E TELAS DE FIM: AS 3 PARTES PRONTAS (Programador Líder)
- Carregamento: SIM do Diretor de Arte com 2 ajustes já aplicados: em 100% o ponteiro do minuto para no XII e o mostrador dá um tique dourado de 0,15 s (`carga.mostrador.tique`); a abertura "Dia 4.381." espera 0,2 s depois de a íris abrir, só quando a tela de carregamento apareceu (`carga.titulo_atraso_s`). O ponteiro curto (hora) anda 1/12 da volta (`ponteiros.hora.fracao_da_volta`).
- Telas de fim: o número do dia entra rolando dígito por dígito (`src/ui/roll_label.gd`); na morte entra aos 0,3 s, pousa antes dos 0,9 s e a troca para o dia novo rola só os dígitos que mudam; na final entra aos 1,2 s. Textos, tempos, sinais e regra iguais. Chaves `fim.enabled`, `fim.morte.enabled`, `fim.final.enabled`. Visto do Diretor de Arte na parte 3: pedido.
- Números dele: 872 testes, 871 passaram; a falha foi `test_card_fx.gd` enquanto o Artista Técnico editava `card_fx.gd` (19:30); sozinho passa 11/11. combat_sim 217/217, áudio 106/106, xbox 26/26. Docs: `production/FERRAMENTAS.md` §42 e §43.
- Provas: `production/qa/evidence/fim-animado/tiras/`, `production/qa/evidence/carga-animada/tiras/`.
- Às 19:34 o chefe NÃO rodou a suíte para o pacote: o Artista Técnico ainda mexe na aura (`src/vfx/aura_halo.gdshader` e `card_fx.gd`, 19:30) e há 4 Godot do time rodando. O pacote sai quando ele entregar.



## 02/12/2026 19:39 — TELAS DE FIM: SIM DO DIRETOR DE ARTE (Programador Líder fechou as 3 partes)
- Parte 3: SIM, com 1 ajuste já aplicado: na tela FINAL o véu fecha em 85% (`fim.final.veu_alfa` = 0,85; era 0,78) para o HUD não disputar com "Continua." e "Dia 4.382.". A morte não mudou. Prova: `production/qa/evidence/fim-animado/tiras/final-dia-entra-veu-85.png`.
- Número dele: 873 de 873, combat_sim 217/217, áudio 106/106, xbox 26/26. `AudioDirector.bind_loading` já existe (linha 374): o som do carregamento está ligado.
- Menu, carregamento, telas de fim, cartas e HUD: todos com visto. Falta só a entrega do Artista Técnico (impacto com SIM; aura em reforço, `aura_halo.gdshader` às 19:30). Às 19:39 ainda há 4 Godot do time rodando; o chefe roda a suíte 2 vezes quando ele entregar.



## 02/12/2026 19:58 — REVISÃO DO DIRETOR TÉCNICO: CARTAS + HUD APROVADOS NO CÓDIGO E NO CUSTO
- HUD animado: +4 chamadas de desenho no calmo, +6 no pico, até 0,14 ms (GL3 e ANGLE, sem janela). Sobra ~21 chamadas para o rastro do Artista Técnico. Sonda nova dele: `tests/playtest/ui_custo_hud_animado.tscn`.
- Disco: o Programador de UI e HUD deixou 202 arquivos / 152 MB de fotos e GIFs no C (`hud-animado/rodada-2`, `oferta-animada/rodada-5`); o Diretor Técnico já pediu para mover ao E. C com 21,9 GB livres.
- RISCO: a suíte GUT inteira ficou presa uma vez por mais de 30 min (outra rodada presa junto) e outra deu 1 falha que não se repetiu; as seguintes 873/873. Culpado não achado. O chefe pediu ao Programador de Ferramentas e Testes um vigia (log do teste que começa + tempo limite por rodada + conferir disputa entre rodadas paralelas). Até lá, o chefe roda a suíte com tempo limite.



## 02/12/2026 20:13 — VIGIA DA SUÍTE PRONTO E 3 ACHADOS (Programador de Ferramentas e Testes)
- `tools/suite_vigia.py`: `python tools/suite_vigia.py --limite-min 10` (ou `--so-gut` / `--so-smoke`). Log com hora e INICIO de cada script e teste; ao estourar o limite mata a Godot, sai com 124 e diz o último teste. Logs em `E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/vigia-suite/`.
- Achado (a): na suíte inteira das 20:00, `test_art_memory` "objetos estáveis em 5 recomeços" falhou (4374 contra 4342, +8 por recomeço). O chefe rodou o arquivo sozinho às 20:13: 9 de 9. Logo é dependência de ordem (um teste anterior deixa algo vivo), a isolar por bisseção.
- Achado (b): o travamento é do `tests/smoke/atirador_3d_portao_check.gd`: o atlas 3D do Atirador saiu do jogo na volta ao 2D; dá SCRIPT ERROR e a Godot com `-s` fica viva. Decisão do chefe: vai para `tests/smoke/antigo/` (não faz parte do portão do pacote: GUT, combat_sim, áudio, arranque).
- Achado (c): `test_shot_guard.gd` (pasta fixa `user://teste_trava_de_fotos`) e `test_jam.gd` (`user://teste_timerush.cfg`) são compartilhados entre rodadas paralelas: com 3 rodadas, 2 falharam. É a causa provável das falhas "que não se repetem" do time. Conserto autorizado a ele: nome com o id do processo.
- Pedido a ele: os 3 consertos + suíte inteira com o vigia 2 vezes.



## 02/12/2026 20:55 — PACOTE DAS 20:54 (POLIMENTO) + CAUSA DOS TRAVAMENTOS DA SUÍTE + PEDIDO NOVO DO HUD
- ENTREGA DO ARTISTA TÉCNICO (20:25): impacto (parte A) e aura (parte B) no oficial, os dois com SIM do Diretor de Arte. A aura ganhou clarão na cor do naipe atrás do corpo e contorno de 2 px no pico (era a ressalva do chefe), assenta em 45%. Chaves em `assets/data/vfx_jam.json` (`impacto.enabled`). Provas: `production/qa/evidence/impacto/`, `production/qa/evidence/aura-da-escolha/`.
- TRAVAMENTOS DA SUÍTE: a causa era o nível de log. Com `-glog=2` ou `3` o GUT escreve cada assert que passa (~395 mil) numa caixa de texto interna que nunca esvazia: estoura o limite do motor ("Element limit reached", `addons/gut/printers.gd`), a rodada passa de 5 a 7 GB e deixa as outras sem memória (a máquina chegou a 1 GB livre). O chefe encerrou só as rodadas do vigia (PIDs 29528 e 9272). REGRA: suíte inteira sem `-glog` (ou `-glog=1`), uma por vez, com tempo limite de 6 min e corte de memória em 2 GB; ninguém fecha Godot por nome. O vigia (`tools/suite_vigia.py`) está em conserto. A oferta de cartas no jogo de verdade foi conferida pela sonda às 20:44 (38 fotos, flip, luz saiu, luz chegou): não trava.
- PORTÃO DO PACOTE (máquina livre, chefe): GUT 873/873 às 20:48 (179 s, 745 MB) e 873/873 às 20:52 (220 s, 743 MB), 0 SCRIPT ERROR; combat_sim 217/217; áudio 106/106; arranque: 1 erro numa de 3 rodadas (`texture_2d_initialize` do renderizador sem janela, em `title_screen.gd:451 _update_pointer`; não se repetiu em 2 rodadas; avisado o Programador Líder).
- PACOTE: `build/web-teste-2d/` exportado às 20:54, pck 36.863.488 bytes (antes 32.961.652). Antigo em `build/web-teste-2d/antigo/pacote_1756`; o `pacote_1740` foi para `E:/TIMERUSH-arquivo-do-C-2026-12-02/projeto/build/web-teste-2d/antigo/`. Liga no navegador de teste (canvas 1920 de largura, título TIMERUSH); a imagem não foi vista. Contém: menu animado, carregamento, telas de fim, cartas que viram luz, aura, impacto, HUD com molduras, sons novos, Master em -4 dB.
- PEDIDO NOVO DO USUÁRIO (20:50): "ainda falta a hud de vida poder e etc, o poder tem que ter a barra dele num formato de relogio algo relacionado ao tema, a barra de vida tambem, faca isso e me diga se ja estamos prontos para postar no gamejam". Passado ao Diretor de Arte (especificação em 20 min) e ao Programador de UI e HUD (medidor circular), prioridade 1.
- PARECER DO RELEASE MANAGER (20:49): NÃO PRONTO para postar. Bloqueia: regra "feito durante a temporada" (projeto nasceu 29/11, abertura 01/12; decisão do usuário); falta rodada de 10 min seguidos no navegador sem erro e com memória medida; falta 10 min de conteúdo e vitória com fim claro (corte do Game Designer); polimento não visto no navegador; o zip `build/itch-vibejam/timerush-navegador.zip` é de 01/12; `config/name` ainda "Torre das Horas". Só o usuário: conta e página no itch.io, link final, data de início, aprovar publicação, taxa (R$ 30 nas 50 primeiras), textos e capa 1280x720, login VibeJam. Regras em `production/release/vibejam-dev-regras.md` e `vibejam-dev-envio.md`.



## 02/12/2026 20:57 — TRAVA DA SUÍTE EM test_ui_oferta_animada: CAUSA REAL ACHADA (Programador de UI e HUD)
- Correção do registro das 20:54: havia DUAS causas. (1) rodadas com `-glog` 2 ou 3 comendo memória (já registrado). (2) trava real no teste dele: `watch_signals(screen)` e depois a tela/host eram liberados antes do fim; ao limpar, o `signal_watcher.clear` do GUT entra em laço sem fim sobre a chave do objeto já liberado (CPU 100%, memória subindo). Acontecia em ~1 de cada 3 a 5 rodadas. Não é do jogo.
- Conserto: o teste chama `clear_signal_watcher()` antes de liberar; outros testes dele trocaram `queue_free` + espera por `free()`. 15 rodadas seguidas dos `test_ui_*` (136/136) sem trava. Logs: `E:/TIMERUSH-rascunhos-2026-12-02/ui-programador/travada/`.
- Ele instrumentou arquivos do GUT e diz que restaurou; o chefe conferiu (ver abaixo). O pacote das 20:54 não muda: só teste mudou. A suíte inteira será rodada de novo 2 vezes no próximo pacote.
- LIÇÃO para o time: todo teste que usa `watch_signals` num nó que ele mesmo libera chama `clear_signal_watcher()` antes.



## 02/12/2026 20:59 — HUD EM RELÓGIO: ESPECIFICAÇÃO E CAIXA PRONTAS; MEDIDA DE ÁUDIO DO PACOTE 20:54
- Diretor de Arte: `design/hud-relogio-espec.md`. Relógio de bolso de 192 px no canto de cima à esquerda (centro 136,124). VIDA = arco vermelho de 16 px em volta do mostrador (do XII no sentido horário; canal entre os raios 64 e 84). PODER = mostrador de 128 px com ponteiro do minuto + cunha de ouro; pronta = ponteiro no XII + tique dourado de 0,45 s; usar = volta em 0,25 s. Hora Parada = ponteiro curto (a barra CORDA some). Cargas da Esquiva presas ao aro. Número, rastro, tremor, clarão e pulso de pouca vida continuam. Chaves no bloco `relogio` de `ui_hud_animado.json`. Sem peça do Ilustrador.
- Chefe: `assets/art/ui/ui_hud_relogio_caixa_384.png` feita com `tools/acabar_ui_polimento.py` (`caixa_relogio`, corte no raio 221 do mostrador de 512): raio de fora 190,8, de dentro 166,4; arte_qc ok; sem mipmaps. Conferência: `production/qa/evidence/ui-polimento-artes/rodada-3-relogio/caixa_relogio_conferencia.png`. Programador de UI e HUD montando.
- Release Manager, pacote 20:54: luta de 60 s em amostra pico -3,40 dBFS, 0 clipes, média -22,74; em stream pico -5,00, 0 clipes, média -23,70. PASSA com folga (limite -1,0 dBFS). Zip deste pacote ≈ 39,2 MB. Rodada de 10 min no navegador começou às 20:58 (`E:/TIMERUSH-rascunhos-2026-12-02/soak-2050/longo/`), resultado pendente.
- Artista Técnico: suíte inteira dele 873/873 duas vezes (191 s e 202 s), sem trava, no nível padrão.



## 02/12/2026 21:09 — RODADA DE 10 MIN NO NAVEGADOR (PACOTE 20:54) E CONSERTOS DOS TESTES
- Release Manager (Edge sem janela, 10 min): 0 erros de página, 0 erros de console, 621 ciclos de luta/clique; quadros acima de 100 ms: 10 (pior 6479 ms, no carregamento). Memória JS: 83 MB no início, 338 MB aos 10 min, pico 446 MB aos 9 min (limite 4192). PARCIAL: o robô só clicou e apertou Enter; não confirmou cartas, morte e recomeço; memória de vídeo não medida. Logs: `E:/TIMERUSH-rascunhos-2026-12-02/soak-2050/longo/`.
- RISCO NOVO: a memória sobe ~25 MB por minuto de luta no navegador. Pedido ao Programador de Ferramentas e Testes: (A) completar o gancho `src/ui/web_test_hook.gd` com "morrer" e a fase no estado, e passar a rota ao Release Manager; (B) sonda sem janela de 20 salas/recomeços contando objetos, nós órfãos, recursos e memória.
- Programador de Ferramentas e Testes: `test_shot_guard.gd` e `test_jam.gd` com pasta por id do processo (3 rodadas paralelas passam); smoke do Atirador 3D em `tests/smoke/antigo/`; o do Tique 3D vai também (decisão do chefe). `test_art_memory` oscila sozinho: com asserts do GUT no laço os objetos sobem 3 por rodada, sem asserts ficam parados (contabilidade do GUT, não do jogo, segundo ele; a confirmar com a sonda B). Vigia novo: sem `-glog`, 6 min, corte em 2048 MB, mata 30 s depois de SCRIPT ERROR, recusa 2 suítes juntas. Suíte com o vigia 2 vezes: 873/873 (21:01 e 21:06).



## 02/12/2026 21:12 — HUD EM RELÓGIO MONTADO (Programador de UI e HUD); VISTO PENDENTE
- `src/ui/hud_relogio.gd` (novo), `hud_motion.gd`, `combat_hud.gd`, `card_slots.gd`; chaves no bloco `relogio` de `assets/data/ui_hud_animado.json` (`ligado`: false = HUD de barras retas). Vida = arco vermelho de 16 px com 12 divisórias, rastro, tremor da peça toda, pulso abaixo de 25%; poder = ponteiro do minuto + cunha de ouro + anel de pronta; Hora Parada = ponteiro da hora (a barra da Corda some); Esquiva = cargas no aro; vagas de carta 24 px mais abaixo.
- Números dele: custo 189 chamadas paradas / 192 no pico com o relógio, contra 191 / 192 sem; suíte 888/888 (15 testes novos), combat_sim 217/217. Achado: textura carregada sem guardar a referência sai branca (o motor libera antes do quadro); HudMotion agora guarda em cache.
- O chefe olhou `zoom-estados.png` e `tira-tudo-junto-e-vagas.png`: bom, mas a cunha de ouro a 30% sobre o azul vira cinza-oliva; com o poder pronto o mostrador fica cinza (lê como desligado). Pedido ao Diretor de Arte: decidir o conserto de cor e responder ao chefe com o visto final. Dúvida menor: número da vida em Alegreya Sans Bold ou Cinzel.
- Provas: `production/qa/evidence/hud-relogio/rodada-1` (1920x1080) e `rodada-2` (1280x720). Não testado: navegador; mais de 4 cargas só nas contas.



## 02/12/2026 21:13 — HUD EM RELÓGIO: SIM COM 1 CONSERTO (Diretor de Arte)
- Conserto, já enviado ao Programador de UI e HUD: a cunha do poder vira CIANO #3FE0E8 a 0,38 (ouro sobre azul dava cinza-oliva e apagaria os números romanos de ouro); pronto = aceso e respirando com o anel de ouro; contorno de tinta no ponteiro da hora.
- Número da vida: vale Alegreya Sans Bold 30 (`design/hud-letras.md`); fica como está.
- Aprovados: aro, arco da vida, rastro, clarão, pulso, cargas no aro, leitura a 1280x720, vagas 24 px mais baixas, arcos sem antialias. O SIM final sai com as fotos novas da cunha; aí o chefe roda a suíte 2 vezes e exporta.



## 02/12/2026 21:23 — HUD EM RELÓGIO: CUNHA CIANA FEITA (Programador de UI e HUD)
- Cunha ciana a 0,38; pronta respira 0,30 a 0,42 junto do anel de ouro; ponteiro da hora com contorno; chaves em `ui_hud_animado.json`. Custo: 200/197 chamadas com o relógio contra 192/191 sem (+8/+6; a medida varia ±8). Testes dele 894/894. Provas: `production/qa/evidence/hud-relogio/rodada-3` (1920) e `rodada-4` (1280).
- O chefe olhou `rodada-3/zoom-estados.png`: o poder carregado agora lê como aceso (ciano), não cinza. Falta o SIM final do Diretor de Arte.
- Às 21:23 o chefe NÃO rodou o portão: há edição em andamento em `src/gameplay/first_room_warmup.gd`, `tower_run.gd` e `assets/data/first_room_warmup.json` (21:20, Programador Líder) e um robô de outro agente rodando. O portão roda quando o código parar.



## 02/12/2026 21:34 — PACOTE DAS 21:31 (HUD EM RELÓGIO)
- HUD em relógio: SIM final do Diretor de Arte (cunha ciana limitada ao raio 55, aro de latão dourado em todos os estados; `production/qa/evidence/hud-relogio/rodada-5/zoom-estados.png`). Ligado por padrão (`relogio.ligado` em `assets/data/ui_hud_animado.json`).
- Programador Líder: o erro "Parameter t is null" do arranque sem janela era corrida de texturas entre threads no renderizador sem janela da Godot (aquecimento da 1ª sala em threads + título). Conserto: sem janela o jogo não aquece sozinho (`first_room_warmup.json`, `em_headless`: false); com janela e na web nada muda. Arranque sem janela: antes 6 de 30 com erro, depois 0 de 40. `production/FERRAMENTAS.md` §44.
- Programador de Ferramentas e Testes: `src/ui/web_test_hook.gd` (só no pacote de teste) ganhou "escolher:<i>", "morrer", "jogar_de_novo" e a fase no estado.
- PORTÃO (chefe, uma rodada por vez, sem `-glog`): GUT 897/897 às 21:24 (178 s) e 897/897 às 21:27 (178 s), 0 SCRIPT ERROR (no meio só mudou `assets/data/README.md`); combat_sim 217/217; áudio 106/106; arranque 3 de 3 com 0 erros.
- PACOTE: `build/web-teste-2d/` exportado às 21:31, pck 36.940.268 bytes. Antigo em `build/web-teste-2d/antigo/pacote_2054`; o `pacote_1756` foi para `E:/TIMERUSH-arquivo-do-C-2026-12-02/projeto/build/web-teste-2d/antigo/`.
- CONFERIDO NO NAVEGADOR DE TESTE pelo chefe (21:33 a 21:37), pelo gancho de teste, uma volta inteira: título -> carregando -> luta (vida 100, andar 1) -> 3 ondas limpas -> oferta aberta -> carta escolhida (vaga cheia) -> morrer -> tela de morte (mortes 1) -> recomeço sozinho (recomeços 1, vida 100). Heap de JS 59 MB no fim. A imagem não foi vista; foi lido o estado do jogo.
- Pedido ao Release Manager: repetir os 10 min neste pacote com a volta inteira e a memória a cada minuto.



## 02/12/2026 21:46 — 10 MIN NO NAVEGADOR COM VOLTAS (PACOTE 21:31): SEM ERRO, MEMÓRIA SOBE
- Release Manager (sem janela, robô pelo gancho): 0 erros de página e de console; 13 ofertas, 6 mortes, 6 recomeços, 20 entradas em luta; a tela final não foi alcançada ("jogar de novo" não testado). Quadros acima de 100 ms fora do carregamento: 3 de 76.664 (pior 1558 ms).
- Heap de JS: 71 MB (min 1), 151 (min 2), 210 (min 5), 252 (min 8), 330 (min 10). ~26 MB por minuto, sem estabilizar. BLOQUEIO Nº 1 do jam. Dono do diagnóstico: Diretor Técnico; sonda de 20 salas/recomeços + luta parada: Programador de Ferramentas e Testes. Suspeita a descartar: o próprio gancho de teste (estado em JSON 10 vezes por segundo), que não existe no pacote do jam.
- PRIMEIRA VEZ que a imagem do pacote foi vista no navegador (capturas dele, vistas pelo chefe): HUD em relógio, luz da carta voando até o herói e as 3 cartas de costas aparecem certos a 1280x720. `production/qa/evidence/soak-web/rodada-2131/` (cap-luta-relogio.png, cap-oferta.png, cap-morte.png). Logs: `E:/TIMERUSH-rascunhos-2026-12-02/soak-2131/longo/`.



## 02/12/2026 21:54 — CORTE DO JAM FECHADO (Game Designer)
- `design/corte-do-jam.md`: subida de 7 andares (salas 1 a 4 como estão + casa_pesos_5 e casa_pesos_6 só em dados + Vigia no andar 7). Vitória = Vigia a 0; tela final com chave nova `fim.vitoria`. Conta: vitória em ~8 min (9 a 10 na 1ª vez); mortes médias aos ~4,5 a 5,5 min. Vigia com 3000 de vida (provisório, 2400 a 3600). Plano B em 06/12: 4 salas + Vigia 2700.
- Fora do jam: traço do elite, 2 combos, 3ª fase do Vigia, raridade, moeda e loja, chão e inimigos novos, placar.
- Nada foi rodado: tempos vêm de conta. Aplicação e medidas: Programador de Gameplay. Texto `fim.vitoria` (pt/en): Diretor de Narrativa.



## 02/12/2026 22:05 — MEMÓRIA NO NAVEGADOR: CAUSA ACHADA E CONSERTO NO PACOTE (Diretor Técnico)
- Causa: a cola WebGL do Emscripten no `index.js` exportado (GL.getNewId com um contador global enche de null as tabelas de buffers, texturas, VAOs e cercas; o Godot cria e apaga ~60 objetos GL por quadro). Cresce com o número de QUADROS, não com salas. Não é o jogo, nem o gancho de teste, nem o wasm (95,8 -> 115 MB e para). Relato: `production/qa/evidence/memoria-web/LEIA-ME.md`.
- Conserto: `tools/web_conserta_gl_ids.py <pasta do pacote>` DEPOIS de exportar; `--conferir` antes de zip/publicação. Medida dele em 5 min: heap vivo 8,1 -> 109,9 MB no original; 8,6 MB fixo no consertado.
- REGRA NOVA DO PACOTE: todo export (teste e jam) recebe a ferramenta e o `--conferir`. Se ela disser que o trecho não foi achado, o pacote não sai.
- Chefe: aplicado no pacote das 21:31 (`build/web-teste-2d`, porta 8779; original em `build/web-teste-2d_antes_gl_ids/`). No navegador de teste o jogo abriu e rodou 80 s (carga, oferta, luta) com o heap entre 46 e 63 MB. Rodada de 10 min no pacote consertado: pedida ao Release Manager.
- Não conferido: Firefox/Safari, tela real a 60/144 Hz, se o pico de 1,5 s vinha disso.



## 02/12/2026 22:21 — 10 MIN NO PACOTE CONSERTADO: MEMÓRIA ESTÁVEL; ROBÔ DA WEB NÃO SAI DO ANDAR 1
- Release Manager (pacote 21:31 + conserto GL, sem cache, sem janela): heap JS por minuto 59, 102, 64, 76, 102, 64, 61, 101, 68, 73 MB. Oscila entre ~60 e ~100, sem tendência de alta (antes: 71 -> 330). 0 erros de página e de console. 13 ofertas, 6 mortes, 6 recomeços. Quadros longos fora do carregamento: 2 de 66.909, pior 1867 ms (causa NÃO investigada). Logs: `E:/TIMERUSH-rascunhos-2026-12-02/soak-2205/longo/`.
- Programador de Ferramentas e Testes, sonda `tools/sonda_memoria.py` (sem janela): parado 3 min estável (~2800 objetos, 396 a 399 nós, 104,9 MB); 26 salas em 22 min: +2,2 objetos, +0,5 recurso e +0,2 MB por sala; só AudioStreamPlayer/2D sobem (2 e 0 -> 6 e 5). Sem vazamento relevante no jogo.
- ACHADO DO CHEFE no navegador de teste: o robô da web nunca sai do andar 1. Depois de limpar + escolher, a sala fica em "Sala vencida! Suba no elevador e aperte E" e o gancho não tem comando para subir. Logo: tudo o que foi medido na web até hoje é andar 1; tela final e "jogar de novo" seguem SEM TESTE na web. Pedido ao Programador de Ferramentas e Testes: comando "subir" + campos sala_vencida/pode_subir/subindo.
- Achados dele a tratar: semente 301, três corda_curta presos em SPAWNING ~1000 s (sala não termina: bloqueio de jam); Esc não congelou o jogo uma vez. Pedi o caminho do registro e o comando de reprodução.

## 02/12/2026 22:35 — CORTE DO JAM APLICADO: 6 SALAS + VIGIA (Programador de Gameplay)
- **Dados (`design/corte-do-jam.md` §3):** `combat_rooms.json`: `tower.floors` com 7 andares (`casa_pesos_1` a `6` e `mostrador_iv`), `shuffle` [[1,2],[3,4]], `hours.positions` [2,3,4,5], `variants.vigia.floors` igual; salas novas `casa_pesos_5` (atiradores, molde da 3, par 50) e `casa_pesos_6` (2 elites, molde da 4, par 55), orçamento 72 e 74 nas duas composições. `boss_vigia.json`: `max_health` 3000 (provisório até a P14). `jam.json`: `final_title_boss: "fim.vitoria"`. `run_screens.gd`: `show_final` usa essa chave quando `boss_win` (1 linha; sem Vigia segue "Continua."). `locales/narrativa.csv`: `fim.vitoria` com o texto do Diretor de Narrativa (pt "O Vigia caiu. A torre é sua, por hoje."; en proposto pelo Diretor de Narrativa; a Localização ainda confere); `.translation` regenerado com `--import`.
- **Testes:** novo `tests/unit/test_corte_do_jam.gd` (11: torre de 7 andares, as 4 Horas em toda tentativa e nunca nos andares 1, 6 e 7, trocas 2↔3 e 4↔5 entre 45% e 55% em 1000 sementes, salas novas herdam chão e pontos do molde, orçamento 72/74, 2 elites na sala 6, ondas montadas na sala de verdade, Vigia 3000 e teto do Estalo 360, texto da vitória, "Jogar de novo" na tela final). Ajustados: `test_run_plan`, `test_hora_da_sala`, `test_tower_vigia`, `test_card_flow`, `test_jam`, `test_vigia` (a vida agora vem dos dados, vale para qualquer valor), `test_tower_arena_memory`, `test_environment_3d`, `combat_sim_check` (231 conferências: +14 das salas novas nos laços por sala). Cópias de antes em `tests/unit/antigo/` e `tests/smoke/antigo/`.
- **Suíte (`tools/suite_vigia.py`, sem janela):** GUT 87 scripts, 914 de 914 testes, 427 737 conferências; combat_sim 231/231; audio 106/106; audio_probe 16; controle_xbox 26; pacote_check ok.
- **Robôs (sem janela, `--fixed-fps 60`, 10 sementes cada, parando na 1ª vitória ou derrota):** `autoplay_bot --ate-o-fim --com-oferta`: esquiva 0,7 = 0 vitórias em 10, as 10 morreram no Vigia (andar 7) entre 247 e 272 s; esquiva 0,4 = 0 vitórias em 10, as 10 morreram no Vigia entre 230 e 254 s, nenhuma antes do andar 7 (esperado: ≥ 7 de 10 no andar 4 ou 5). Salas 1 a 6 levam 25 a 31 s cada. `bot_jam_b` (uptime 0,5, vida 220): esquiva 0,7 = 3 de 10 (semente 1) e 6 de 10 (semente 50), luta ganha em 91 a 95 s, vida perdida 166 a 220 (esperado 40 a 60); esquiva 0,3 = 0 de 10. Com o Vigia a 2400 o mesmo robô vence 7 de 10 e 9 de 10 (e a 2400 com 180 de vida, como era antes do corte, só 3 de 10): o robô já não batia a meta antes do corte. Ferramentas: `bot_jam_b` ganhou `--vigia-vida=N`; `autoplay_bot` imprime `t_jogo` na linha de cada sala. Logs e resumos em `E:\TIMERUSH-rascunhos-2026-12-02\corte-do-jam\`.



## 02/12/2026 22:38 — CORTE DO JAM v2 (Game Designer): chefe mais brando e cura antes dele
- `design/corte-do-jam.md` v2 (v1 em `design/antigo/`). Vigia: vida 3000; dano A 10, B 10 e 6, C 8, D 3 círculos de 8 (eram 20, 22 e 14, 18, 5 de 18); pausas 2,5 e 2,0. Cura total na subida para o andar 7 (`ascent_heal: 100` em `mostrador_iv`, poucas linhas em `tower_run.gd`); teto de vida segue 100. `tower.ascent.heal` 20 -> 10 (mortes nos andares 4 a 6).
- Duração: vitória de pessoa ~8 a 9 min (robô 5,5 a 6); sessão típica (1 morte + 1 vitória) 13 a 16 min. Sem ondas novas.
- Tudo é CONTA: nada rodado. Valores já com o Programador de Gameplay; a vitória completa espera o robô que luta com o chefe (meta: 8+ de 10, 300 a 370 s).



## 02/12/2026 22:52 — ROBÔ QUE LUTA COM O VIGIA E COMANDO "subir" NA WEB (Programador de Ferramentas e Testes)
- `tests/playtest/autoplay_bot.gd` luta com o Vigia; `tools/robo_vigia.py`. Com o corte v2, esquiva 0,7, 10 sementes sem janela: 10 de 10 vitórias, 0 mortes, 259 a 289 s de jogo por partida (com "Jogar de novo" em todas), luta com o Vigia 36 a 55 s (meta 80 a 120): FÁCIL DEMAIS; devolvido ao Game Designer. O texto "O Vigia caiu…" não foi lido na tela. `bot_jam_b` usa a vida máxima real do herói.
- Gancho web: comando `subir` (espera a sala vencer, anda até o elevador, sobe pelo sinal da tecla E) e campos sala_vencida, pode_subir, subindo, andares_total. 13/13 testes do gancho. Ainda sem pacote exportado com ele.
- Sala travada (semente 301): NÃO se repetiu em 22 min com o código atual; apareceu "elevador não levou" 2 vezes na sala 5. Repetir: `python tools/sonda_memoria.py --caso sala --minutos 22 --seed 301`. O Programador de Inimigos e Projéteis está pondo a rede de segurança do nascer (enemy.gd, 22:48).

## 02/12/2026 23:30 — CORTE DO JAM v2 A v4 APLICADO (Programador de Gameplay, pedidos do Game Designer)
- **Dados:** `boss_vigia.json`: `max_health` 5000 (v3), pausas 2,5 e 2,0, D com 3 círculos, danos v4 (A 15, B 15 e 9, C 12, D 12; o `at` do 2º golpe de B igual). `combat_rooms.json`: `tower.ascent.heal` 10 e `mostrador_iv.ascent_heal` 100. Código (`tower_run.gd`): `_heal_for_ascent()` fixa no começo da subida o `ascent_heal` da sala de destino (senão `tower.ascent.heal`); `_heal` e as 2 chamadas leem `_heal_total`. Teto de vida segue 100. Cópias de antes em `assets/data/antigo/` e `src/gameplay/antigo/`.
- **Testes:** `test_corte_do_jam` (14: dados do Vigia, cura 10 e cura total na subida para o Vigia, teto 100), `test_vigia` e `test_vigia_arte` leem dano, duração do golpe e vida dos dados (valem para qualquer balanceamento), `audio_check` conta os círculos da Estocada pelos dados e desliga `spawn_failsafe_seconds` só no processo de teste (os bonecos de 9999 s de espera acordavam em 5 s e batiam no herói), `combat_sim_check` espera cura 10 e `ascent_heal` 100.
- **Suíte (`tools/suite_vigia.py`, com o v4):** GUT 87 scripts, 920 de 920; combat_sim 231/231; audio 106/106; audio_probe 16; controle_xbox 26; pacote_check ok.
- **Medido com o v2/v3 (robô autoplay, `--fixed-fps 60`, `--com-oferta`, Vigia 5000, antes do v4):** esquiva 0,7: 10 de 10 vencem, ninguém morre nas salas 1 a 6, porta do Vigia aos 212 a 233 s, vida antes da cura total 49 a 96, do título à tela final 293 a 320 s. Esquiva 0,4 (20 sementes): 8 de 20 morrem antes do Vigia (andares 4, 5 e 6: 3, 2 e 3); dos 12 que passam, 9 chegam à porta com ≤ 50 de vida (3 a 42) e 3 com 56 a 95. `bot_jam_b` (vida 100, Vigia 3000, uptime 0,5, v2): esquiva 0,7 = 6 e 9 de 10; 0,5 = 3 e 5; 0,3 = 2 e 2; com D de 2 círculos: 0,7 = 9 e 10, 0,5 = 6 e 9, 0,3 = 2 e 1; com D de 2 círculos e pausas 3,0 e 2,5: 0,7 = 10 e 10, 0,5 = 8 e 10, 0,3 = 4 e 4. Uma vez (1 de 50 runs, Vigia a 3000) o robô travou depois da 4ª oferta (a subida nunca começou); não reproduziu nos 30 runs seguintes. Logs em `E:/TIMERUSH-rascunhos-2026-12-02/corte-do-jam/`.


## 02/12/2026 23:45 — PACOTE DAS 23:36 (7 ANDARES + VIGIA + VITÓRIA + CONSERTO DE MEMÓRIA)
- Portão do chefe, com o projeto parado (último arquivo mexido 23:21; 3 robôs do time rodando ao mesmo tempo, só leitura): GUT 920/920 DUAS vezes pelo `tools/suite_vigia.py` (23:27 e 23:31, 87 scripts), combat_sim 231/231, audio 106/106, 3 aberturas sem ERROR. Logs em `E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/vigia-suite/2026-12-02_232740|233119/` e `logs-chefe/*_2335*`.
- Export "Web-teste" -> `build/web-teste-2d/` (porta 8779), pck 36.946.684 bytes; `web_conserta_gl_ids.py` aplicado e conferido. Pacote anterior em `build/web-teste-2d/antigo/pacote_2131`; o das 20:54 e o index.js original das 21:31 foram para `E:/TIMERUSH-arquivo-do-C-2026-12-02/projeto/build/web-teste-2d/antigo/`.
- Conteúdo novo: corte do jam v4 (6 salas + Vigia 5000 no 7º andar, cura total antes dele, +10 entre salas, danos do Vigia 15/15-9/12/12, frase `fim.vitoria`), rede de segurança do nascer dos inimigos (`spawn_failsafe_seconds`), comando "subir" no gancho de teste.
- Conferido pelo chefe no navegador de teste: abre, carrega (~25 s), oferta da Porta, sala 1 vencida, "subir" leva ao andar 2 e ao 3 (andares_total 7), heap 53 a 64 MB em ~6 min. NÃO conferido por mim: andares 4 a 7, Vigia, tela de vitória e "jogar de novo" na web (rodada de 20 min pedida ao Release Manager). Dificuldade v4 ainda sem medida de robô.



## 02/12/2026 23:51 — CORTE DO JAM FECHADO NO v4, MEDIDO (Game Designer)
- Vigia: vida 5000; dano A 15, B 15 e 9, C 12, D 3 círculos de 12; pausas 2,5 e 2,0; cura total na subida para o Vigia; +10 nas outras. Já no pacote das 23:36.
- Robô que luta com o chefe, vitória por tentativa: esquiva 0,7 = 91% (Vigia mata 9%); esquiva 0,5 (quem vota no jam) = 67% (Vigia mata 23%); esquiva 0,3 = 42%. Lutas de 58 a 94 s; mortes espalhadas nos andares 4 a 7. Sessão até a 1ª vitória com esquiva 0,5: 288 a 606 s de jogo do robô (pessoa: ~8 a 15 min, estimativa). Dados em `E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/robo-vigia/`.
- Não testado com pessoa. Travamento raro da subida (1 em 50, sem causa): caça pedida ao Programador de Ferramentas e Testes (cão de guarda com retrato do estado, 300 partidas).



## 02/12/2026 23:59 — SALA TRAVADA DA SEMENTE 301: ERA O ROBÔ, NÃO O JOGO (Programador de Inimigos e Projéteis)
- Causa: a pausa do robô mandava 2 Esc (pausar, despausar) supondo que o 1º pausou; o jogo ignora Esc com a oferta aberta. A Oferta da Porta abriu no mesmo instante, o 1º Esc foi ignorado e o 2º pausou: o jogo ficou pausado quase o tempo todo (os inimigos "presos em SPAWNING" estavam num mundo pausado). Pessoa não cai nisso. Descartado: time_factor 0, Hora Parada depois do recomeço, relógio do SPAWNING.
- Robô consertado (`tests/playtest/autoplay_bot.gd`). Rede de segurança no jogo mesmo assim: `spawn_failsafe_seconds: 5.0` em `combat_enemies.json` (0 desliga; tempo de jogo), `src/ai/enemy.gd`, teste `tests/unit/test_spawn_failsafe.gd` (4).
- Sementes 301 a 306, 10 min cada, sem janela: 0 salas presas, 0 erros de script. GUT 920/920, sim 231/231, áudio 106/106. Relato: `E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/sala-presa-2026-12-02/LEIA_ME.md`.
- Segue aberto: o travamento raro da subida (1 em 50), em caça com 300 partidas.



## 03/12/2026 00:06 — 20 MIN NO NAVEGADOR ATÉ A VITÓRIA (PACOTE 23:36): VITÓRIA OK, MEMÓRIA OK, 1 TRAVAMENTO DE VERDADE
- Release Manager, rota completa com "subir", sem janela: 0 erros de página e de console; heap JS por minuto entre 61 e 113 MB, sem subida (min 20: 87); 127.093 quadros; quadros longos: 1946 ms no carregamento e só 3 fora dele (158, 115 e 164 ms). Andar máximo 7; 6 telas finais e 6 "jogar de novo" (voltou à luta); 46 ofertas, 46 subidas. A tela de vitória foi vista pelo chefe na captura: "O Vigia caiu. A torre é sua, por hoje." / "Dia 4.381. A quarta hora passou." / botão "Jogar de novo".
- TRAVAMENTO (aos 871 s, andar 2): herói com VIDA 0 e sala já vencida; não veio tela de morte nem recomeço; "subir" pendente até o fim. Captura `production/qa/evidence/soak-web/rodada-2336/travado-andar2-subir.png`; estado em `E:/TIMERUSH-rascunhos-2026-12-02/soak-2336/longo/log.txt`. Jogador cai nisso numa troca de golpes com o último inimigo. BLOQUEIO DE JAM. Dono: Programador de Gameplay. Regra do chefe: com a sala vencida o dano residual não mata; e morte, em qualquer estado, sempre leva à tela de morte.



## 03/12/2026 00:11 — DECISÃO DO USUÁRIO: ENVIAR AO JAM COMO ESTÁ + BOTÃO DE SUGESTÕES
- Palavras dele: "quero que resolva esse problema e vamos postar do jeito que esta no game jam … talvez se a gente botar um link para um google forms no jogo".
- Em andamento: conserto do travamento (herói morto com a sala vencida): Programador de Gameplay. Botão "Sugestões" que abre um Google Forms (URL em `assets/data/jam.json` `feedback_url`; some se vazia): Programador de UI e HUD. Preparo do envio (nome TIMERUSH, preset "Web", ensaio, textos da página, lista de imagens, regra da data, passo a passo): Release Manager. Rascunho das perguntas do formulário: `production/release/formulario-sugestoes.md`.
- Publicar, criar conta, pagar a taxa: só o usuário, com aprovação na hora.



## 03/12/2026 00:12 — RESPOSTAS DO USUÁRIO SOBRE O ENVIO
- Google Forms: ele cria e manda o link (perguntas em `production/release/formulario-sugestoes.md`). Regra da data: enviar sem mencionar; textos sem nenhuma afirmação falsa; pergunta direta do formulário volta a ele. itch.io: tem conta, faz o login; página em rascunho, publicação só com o sim dele.



## 03/12/2026 00:15 — LINK DO FORMULÁRIO DE SUGESTÕES (do usuário)
- https://forms.gle/G8tfqvMFGtppFrxb8 (conferido pelo chefe: abre, 200, Google Forms público com um campo só de sugestão). Passado ao Programador de UI e HUD para gravar em `assets/data/jam.json` `feedback_url`. O rascunho de 6 perguntas em `production/release/formulario-sugestoes.md` não foi usado: o usuário preferiu um campo só.



## 03/12/2026 00:18 — ENSAIO DO PACOTE DO JAM (Release Manager) E DECISÕES DO CHEFE
- Ensaio do preset "Web" em `build/web-vibejam-ensaio`: pck 36,9 MB, zip 39,3 MB, 9 arquivos, index.html na raiz, conserto GL conferido, sem GUT e sem a feature teste_web, SDK do VibeJam no head; abre sem erro, título TIMERUSH, selo sem cobrir o HUD. Página do itch: `production/release/pagina-itch.md`; passo a passo: `vibejam-dev-envio.md` seção 13.
- Decisões do chefe: o gancho de teste fica como código morto (prova pedida ao Programador Líder); LimboConsole/DebugMenu/TorreConsole ficam travados no release do preset "Web" (Programador Líder). O link do formulário vai também na descrição da página.
- Regra da data, relida em 03/12: "Feito durante a temporada. O desenvolvimento começa na abertura das inscrições. […] Projetos antigos repaginados não valem." Sem canal de contato antes do envio; o cadastro não lista pergunta sobre data (não visto por dentro: exige login).
- Capa 630x500 do itch: recortes do chefe das capas K e L (`production/release/vibejam-dev/capa/*_itch_630x500.png`); escolha K ou L perguntada ao usuário.

## 03/12/2026 00:25 — TRAVAMENTO "HERÓI MORRE COM A SALA VENCIDA E O JOGO NÃO VAI À TELA DE MORTE" (Programador de Gameplay)
- Causa: morte DURANTE A SUBIDA. A sala velha entra em DEFEATED e espera 2,95 s para pedir o recomeço, mas o `TowerRun` seguia a viagem do elevador; aos ~2,5 s ele trocava as salas e levava o herói morto para uma sala nova em FIGHT (sem novo `died`), liberava a sala velha (o pedido de recomeço e o `hero_fell` não chegavam) e `room_started` escondia a tela de morte. A sala nova vencida depois mostrava "Sala vencida" com VIDA 0.
- Conserto: `tower_run.gd` congela a viagem quando o herói cai (`_hero_down`, `begin_ascent` recusa); `combat_room.gd`: herói que chega morto é dado por caído (rede de segurança); regra do chefe: sala vencida = piso de 1 de vida (`Actor.health_floor`, 1.0 em `_clear_room`, 0.0 em `_ready`); dano residual/DoT/tiro não mata depois da vitória. Se a vida chegar a 0 em qualquer estado, vale a morte e a tela de morte.
- Testes novos `tests/unit/test_morte_sempre_tem_saida.gd` (12, a 60 e 144 qps): luta, sala vencida, oferta aberta, depois da escolha, placa do elevador, subida saindo/chegando, Vigia caído, piso de 1 na sala vencida, piso some na sala seguinte, herói morto que chega, golpe mortal na luta. Antes do conserto só "subida (saindo)" falhava (60 e 144 qps).
- Suíte (`tools/suite_vigia.py`): GUT 88 scripts / 932 de 932; combat_sim 231/231; audio 106/106; audio_probe, controle_xbox, pacote ok. Log: `E:\TIMERUSH-rascunhos-2026-12-02\ferramentas\vigia-suite\2026-12-03_001343\log.txt`.
- Atenção Release Manager/robô do soak: o comando "morrer" do gancho web NÃO mata mais depois da sala vencida (vida fica em 1). Para testar a tela de morte, mandar "morrer" na luta.
- Não medido: navegador real (só headless 60/144 qps). Backups em `*/antigo/`.
- 03/12/2026 00:23: capa escolhida pelo usuário = L (`production/release/vibejam-dev/capa/capa_L_letra_marfim_desafio_*`).



## 03/12/2026 00:23 — BOTÃO DE SUGESTÕES PRONTO (Programador de UI e HUD; visto SIM do Diretor de Arte)
- `src/ui/feedback_link.gd` (novo), title_screen/title_menu_item/run_screens/audio_director, `assets/data/jam.json` (`feedback_url` = link do usuário, `feedback_enabled`), `locales/ui.csv`. Menu do título: 3º item "Sugestões" (foco inicial segue em "Jogar"); morte e final: botão menor "Mandar sugestão" abaixo do "Jogar de novo". Só https://; abre por OS.shell_open no gesto do jogador. Limite conhecido: o botão A do controle pode ser barrado pelo bloqueador de pop-up no navegador; mouse e teclado funcionam.
- Testes: `tests/unit/test_botao_sugestoes.gd` 21/21; suíte inteira verde pelo vigia (log `…/vigia-suite/2026-12-03_001839/`). Fotos vistas pelo chefe: `production/qa/evidence/botao-sugestoes/rodada-2/`. Falta: abrir de verdade no navegador e dentro da moldura do itch.io.



## 03/12/2026 00:43 — PACOTES DAS 00:39: TESTE (8779) E JAM (build/web-vibejam), CANDIDATOS AO ENVIO
- Portão do chefe com o código parado (último arquivo do jogo mexido 00:23): GUT 965/965 DUAS vezes pelo vigia (00:29 e 00:33, 90 scripts), combat_sim 231/231, audio 106/106, 3 aberturas sem ERROR.
- Export "Web-teste" -> `build/web-teste-2d/` (porta 8779, pck 36.954.036) e "Web" -> `build/web-vibejam/` (pck 36.953.988, título TIMERUSH, SDK do VibeJam no head); `web_conserta_gl_ids.py` aplicado e conferido nos dois. Pacote anterior em `build/web-teste-2d/antigo/pacote_2336`; o das 21:31 foi para o E:.
- Conteúdo novo: morte durante a subida consertada (tower_run congela a viagem; sala vencida = piso de 1 de vida; 12 testes), botão de sugestões com o link do usuário (21 testes), ferramentas de depuração travadas no release web (`test_pacote_do_jam.gd` 12; condição: feature web OU release em DevToolsGate), nome da aba TIMERUSH.
- Conferido pelo chefe no navegador de teste (8779): título da aba TIMERUSH, conserto GL servido, carga, oferta, luta, "morrer" na luta -> tela de morte -> recomeço sozinho em 27 s. NÃO conferido por mim: o botão de sugestões (com as minhas teclas sintéticas o formulário não abriu: no título o Enter começou o jogo; na morte nada abriu) e a morte durante a subida na web. Conferência final pedida ao Release Manager (teclado e mouse de verdade, 10 min, zip, capturas).



## 03/12/2026 00:49 — PÁGINA DO ITCH.IO CRIADA COMO RASCUNHO (chefe, com o login do usuário no navegador do OpenBot)
- Rascunho (só o dono vê): https://andretuta.itch.io/timerush · edição: https://itch.io/game/edit/5505934. NADA publicado.
- Preenchido: título TIMERUSH, frase curta (pt), tipo HTML, Released, sem pagamentos, gênero Action, tags (roguelike, hack-and-slash, isometric, 2d, godot, singleplayer), aviso de IA = Sim (Graphics, Text & Dialog, Code), moldura 1280x720 com botão de tela cheia, comentários ligados, descrição pt + en com o link do formulário e os créditos (texto do Release Manager corrigido pelo chefe: 6 salas + Vigia no 7º andar, ~8 min, GUT fora, LimboConsole e Debug Menu "desligados nesta versão", Kenney Particle Pack, IA = Claude, Gemini e GPT), capa L 630x500.
- FALTA: o envio do zip foi recusado pelo itch: "Please verify your email address before uploading a file". O usuário precisa confirmar o e-mail da conta do itch. Zip pronto: `build/itch-vibejam/timerush-navegador.zip` (39.382.618 bytes, 9 arquivos, index.html na raiz, do export "Web" das 00:39; o zip de 01/12 foi para `build/itch-vibejam/antigo/`). Faltam também as capturas de vitrine e a conferência final do Release Manager.



## 03/12/2026 01:03 — ZIP NO RASCUNHO DO ITCH.IO; JOGO E BOTÃO DE SUGESTÕES CONFERIDOS LÁ DENTRO (chefe)
- O usuário confirmou o e-mail da conta. Zip `build/itch-vibejam/timerush-navegador.zip` (39.382.618 bytes) enviado ao rascunho (upload 21044231), marcado "played in the browser", salvo. Visibilidade segue DRAFT.
- Conferido no navegador do OpenBot, na página https://andretuta.itch.io/timerush: "Run game" carrega o jogo na moldura 1280x720 (título TIMERUSH, menu com "Sugestões", selo "Entrar com VibeJam"); clique de mouse em "Sugestões" abriu uma aba nova com o Google Forms "Sugestoes para o Jogo TIMERUSH" (a moldura do itch não bloqueia). Captura: `browser-screenshots/screenshot-2026-12-03T04-02-53-904Z-96cb95a7.png` (pasta do chefe).
- Observação: o botão de tela cheia do itch fica no canto inferior direito, em cima da ponta do selo do VibeJam. Não jogado dentro do itch além do menu. Publicação: só com o sim do usuário.



## 03/12/2026 01:05 — PÁGINA DO ITCH.IO PUBLICADA (com o sim do usuário no cartão de confirmação)
- https://andretuta.itch.io/timerush está PÚBLICA: conferido de fora, sem login (resposta 200, título "TIMERUSH by Andretuta", jogo embutido e link do formulário na página). Pacote: export "Web" das 00:39 (zip de 39.382.618 bytes).
- Publicado antes da conferência final do Release Manager (10 min, morte na subida no navegador, créditos), por decisão do usuário e recomendação do chefe: defeito achado depois se corrige trocando o arquivo na mesma página, sem mudar o link.
- Falta: cadastro no vibejam.dev com o link e a taxa de R$ 30 por Pix (só o usuário); capturas de vitrine na página; conferência final; commit/push só se o usuário pedir.

### 03/12 01:11 — Chefe: página do TIMERUSH no vibejam.dev editada (pedido do usuário)
- Só o que já existia foi editado em vibejam.dev/meus-jogos/52; nada reenviado para revisão, nada pago. Estado continua "Em revisão".
- Link do jogo: trocado para https://andretuta.itch.io/timerush. "Onde o jogo roda": de download para navegador.
- Descrição: texto novo (seis salas, uma por andar, o Vigia no sétimo; subida de uns 8 minutos; link do formulário de sugestões; créditos). Sem falar da data de início.
- "Feito com" e "Engine / stack" preenchidos. Capa: já era a L (mesmo arquivo), não mexi.
- Origens liberadas pelo site depois de salvar: andretuta.itch.io, html-classic.itch.zone, html.itch.zone.
- Conferido: recarreguei a página e os valores ficaram; a pré-visualização em vibejam.dev/jogo/timerush mostra o texto novo.
- Não conferido: o botão "JOGAR AGORA" abrindo o jogo e o login VibeJam dentro do itch.

## 03/12/2026 01:21 — DEFEITO GRAVE NO PACOTE PUBLICADO (00:39) E "JOGAR AQUI" DO VIBEJAM (chefe)
- Defeito: depois da PRIMEIRA morte o elevador não sobe mais (o jogador vence a sala 1, aperta E e fica preso). Causa: o conserto das 00:25 pôs a marca `_hero_down` no `tower_run.gd`, e o recomeço com cortina (`_mount_restart`) não a desfazia; só o `start()` desfazia. Achado pela rodada de 10 min do Release Manager (`E:\TIMERUSH-rascunhos-2026-12-02\sugestoes-final\soak-b-10\`, travado aos 388 s). Eu não tinha conferido subir DEPOIS de um recomeço por morte.
- Conserto do Programador de Gameplay às 01:15: `_hero_down = false` no `_mount_restart` + teste `test_depois_do_recomeco_a_subida_comeca`. Falta: portão do chefe (GUT 2x), pacote novo e troca no itch (o usuário já disse sim: "Trocar ao passar").
- vibejam.dev: o "Jogar aqui no site" mostra o link do jogo dentro do site, e o itch.io barra isso (página: frame-ancestors só itch.io; endereço direto html-classic.itch.zone: tela "You should be using itch.io"). Não contornar. Deixei o link do itch e o "Jogar aqui" desligado. O "JOGAR AGORA" abre o itch com o bilhete ?vj= na página, não no quadro do jogo: o login automático não chega ao jogo (inferido, não testado).
- Decisão do usuário: hospedar também no GitHub Pages (repositório público só com o pacote web) e apontar o vibejam para lá.

## 03/12/2026 01:16 — CONSERTO: `_hero_down` PRESO DEPOIS DO RECOMEÇO (Programador de Gameplay, achado do Programador de Ferramentas)
- Causa: meu conserto das 00:25 criou `_hero_down` em `tower_run.gd`, mas só `start()` o limpava; o recomeço com cortina passa por `_mount_restart()`, então depois da 1ª morte `begin_ascent` recusava a subida para sempre (sala em LEAVING, TowerRun em NONE). Defeito do pacote de 00:39.
- Conserto: `_hero_down = false` em `_mount_restart()` (antigo em `src/gameplay/antigo/tower_run_antes_do_hero_down_no_recomeco_2026-12-03.gd.txt`). Teste novo `test_depois_do_recomeco_a_subida_comeca` (60 e 144 qps; falha sem a linha, passa com ela). Os 8 testes anteriores só conferiam "recomeçou vivo", não a subida seguinte.
- Suíte `tools/suite_vigia.py`: passou (gut, audio, audio_probe, combat_sim, controle_xbox, pacote = 0). Log `E:\TIMERUSH-rascunhos-2026-12-02\ferramentas\vigia-suite\2026-12-03_011616\log.txt`.

## 03/12/2026 01:36 — PACOTE DAS 01:28 NO AR NO ITCH (conserto do elevador depois da morte); GITHUB PAGES PARADO (chefe)
- Portão com o código parado (último arquivo do jogo: `tower_run.gd` 01:15:43): GUT 966/966 DUAS vezes pelo vigia (01:16 do Programador de Gameplay, com combat_sim, audio, audio_probe, controle_xbox e pacote ok; 01:22 do chefe, só GUT), 3 aberturas sem ERROR.
- Export "Web-teste" -> `build/web-teste-2d/` (pck 36.953.940; o das 00:39 ficou em `antigo/pacote_0039`; o das 23:36 e as pastas `_antes_gl_ids` foram para o E:) e "Web" -> `build/web-vibejam/` (pck 36.953.892, título TIMERUSH, SDK `vj_c65dedad3d61`). `web_conserta_gl_ids.py` aplicado e conferido nos dois. Zip novo `build/itch-vibejam/timerush-navegador.zip` (39.382.476 bytes, 9 arquivos); o anterior em `antigo/timerush-navegador_anterior_0128.zip`.
- Conferido no navegador de teste (8779): morrer na luta -> tela de morte -> recomeço sozinho -> limpar a sala -> oferta -> "subir" -> chegou ao andar 2. Era o que travava.
- itch.io (com o sim do usuário, "Trocar ao passar"): arquivo novo enviado (upload 21044692, "played in the browser"); o antigo (21044231) saiu da página. Página pública conferida: o quadro do jogo carrega `html/21044692/index.html` e o título abre. NÃO conferido na página pública: morrer e subir (só no pacote de teste do mesmo código).
- Crédito acrescentado no itch (pt e en) e no vibejam: PVFX Foundry, de nerijs / Pixel VFX Studio (CC0), que está no pck.
- vibejam.dev: link = página do itch, "Jogar aqui" desligado (o itch barra ser mostrado em outro site), estado "Em revisão".
- GitHub Pages (decisão do usuário): pasta pronta em `E:\TIMERUSH-rascunhos-2026-12-02\pages-timerush\` (os 9 arquivos + `.nojekyll` + README, commit local com e-mail noreply). PARADO: o app OpenBotGit não tem permissão de criar repositório na conta ("Administration: write"). Falta o usuário criar o repositório público vazio `timerush` (ou liberar a permissão); depois: push, ligar o Pages, trocar o link no vibejam para https://andretuta.github.io/timerush/ e religar o "Jogar aqui".
- Código liberado de novo para o time.
