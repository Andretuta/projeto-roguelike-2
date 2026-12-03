# TIMERUSH: página do itch.io (rascunho para colar, 03/12/2026)

Autor: [2] Release Manager, pedido do chefe. **Nada foi publicado, criado nem enviado.** A página é montada como rascunho depois do login do usuário no navegador do OpenBot e publicada só com o "sim" dele.
Base dos textos: `design/cadastro-vibejam.md` (Diretor de Narrativa, versão 3). Decisão do usuário (03/12): **sem a data de início** nos textos; nada de "feito inteiro durante a temporada" nem "começado em dezembro".
Revisão do inglês: pendente com a [2] Líder de Localização. Marcas **[A CONFERIR]** continuam no texto de origem.

## 1. Campos na ordem do itch (cole nesta ordem)

| Campo do itch | Valor | Caracteres | Observação |
|---|---|---|---|
| Title | TIMERUSH | 7 | |
| URL (slug) | a escolher pelo usuário (sugestão: `timerush`) | | a URL é fixa depois de publicar |
| Short description (tagline) | ver seção 2 (pt) e seção 3 (en) | 84 | até 200 no itch |
| Kind of project | HTML | | jogo de navegador |
| Release status | Released (ou In development, se o usuário preferir) | | decisão do usuário |
| Pricing | Free (sem pagamento; "No payments" no jam) | | regra do jam: grátis e limpo |
| Genres | Action, Roguelike | | |
| Tags | a escolher pelo usuário | | |
| Made with | Godot | | |
| Description | seção 4 (pt) e seção 5 (en) | | cole o bloco inteiro |
| Cover image | `production/release/vibejam-dev/capa/` (ver seção 6) | 630x500 | |
| Screenshots | 3 a 5 (seção 6) | | |
| Embed: viewport | 1280 x 720, fullscreen e mobile desligados por ora | | confirmar no formulário |
| Uploads (ZIP) | `build/web-vibejam/` compactado, com `index.html` na raiz | | ver `production/release/vibejam-dev-envio.md` |

## 2. Frase curta em português (opção A do cadastro)

Dia 4.381. Suba a torre do Relojoeiro e faça a quarta hora passar. Ela nunca passou.

## 3. Short description in English

Day 4,381. Climb the Clockmaker's tower and make the fourth hour pass. It never has.

## 4. Descrição em português (colar)

É o dia 4.381. Você acorda no pé da torre do Relojoeiro, diante de uma parede coberta de riscos. Quem fez os riscos foi você.
Suba. Faça a quarta hora passar. Ela nunca passou.

**O que você faz**
- Hack and slash em visão isométrica, desenhado à mão, dentro de uma torre que é um relógio gigante.
- Combo de espada, esquiva e a Badalada, o golpe especial do herói.
- Hora Parada: encha a Corda derrotando inimigos, pare o tempo por 3 segundos, marque quem estiver perto e solte tudo de uma vez no Estalo.
- Autômatos de corda no caminho: o Corda-Curta, que avança e golpeia de perto, o Atirador de Ponteiros, que atira de longe, e o Tique, que ataca em bando.
- Quatro salas em dois andares, a subida de elevador pelo poço da torre e, no fim, o guardião: o Vigia da Quarta Hora.
- Depois de cada sala, escolha 1 de 3 cartas de tempo e monte a sua combinação.
- Morreu? O dia recomeça, e o contador ganha mais um.

**Duração:** uma subida leva uns 6 minutos. A maioria das pessoas precisa de 2 a 4 tentativas para vencer o Vigia.

**Controles**
- WASD: mover
- Mouse: mirar
- Clique esquerdo: atacar
- Clique direito: Badalada
- Espaço: esquiva
- Q: Hora Parada (de novo: Estalo)
- E: usar o elevador
- Esc: pausa
- [A CONFERIR no navegador] Controle (padrão Xbox): analógico esquerdo move, direito mira, X ataca, Y Badalada, A esquiva, LB Hora Parada, RB elevador, Start pausa.

**Créditos**
Feito pela equipe de TIMERUSH.
- Engine: Godot Engine 4.7.2 (licença MIT).
- Código: GDScript, escrito com IA (Claude, da Anthropic). O tremor de tela foi adaptado do Whumpkit Lite, de PN Scripts (MIT).
- Addon no jogo: Input Helper, de Nathan Hoad (MIT).
- [SAI SE O CHEFE TIRAR DO PACOTE] Ferramentas de teste que vão no pacote: GUT, de Tom "Butch" Wesley (MIT), com as fontes Anonymous Pro, de Mark Simonson, Courier Prime, de Alan Dague-Greene (Quote-Unquote Apps), e Lobster Two, de Pablo Impallari, sob a SIL Open Font License 1.1; LimboConsole, de Serhii Snitsaruk (MIT); e Debug Menu, de Hugo Locurcio e colaboradores, na versão da Antz (MIT).
- Organização do time: o modelo de estúdio Claude Code Game Studios, de Donchitos (MIT).
- Letras: Cinzel, de Natanael Gama, e Alegreya Sans, de Juan Pablo del Peral (Huerta Tipográfica), sob a SIL Open Font License 1.1.
- Arte: imagens geradas com IA (GPT Image 2.6, pelo Higgsfield, e GPT Image, no ChatGPT), depois recortadas, limpas e montadas pela equipe. Mapas de relevo feitos com Laigter e Blender.
- Sons: gravações em domínio público (CC0) de Kenney (Impact Sounds, RPG Audio, Interface Sounds) e, no OpenGameArt, de artisticdude, StarNinjas, rubberduck, BMacZero, bart, AntumDeluge, PagDev e n4. Música sintetizada pela equipe.
- Outras ferramentas: Python (numpy, SciPy, Pillow) e ffmpeg.

## 5. Description in English (paste)

It is day 4,381. You wake at the foot of the Clockmaker's tower, facing a wall covered in tally marks. You made every one of them.
Climb. Make the fourth hour pass. It never has.

**What you do**
- Isometric, hand-drawn hack and slash inside a tower that is a giant clock.
- Sword combo, dodge, and the Toll, the hero's special strike.
- Still Hour: charge your Mainspring by defeating enemies, stop time for 3 seconds, mark everyone nearby and release it all at once with the Snap.
- Wind-up automatons in your way: the Short-Spring, which rushes in and strikes up close, the Hand-Gunner, which shoots from afar, and the Tick, which attacks in swarms.
- Four rooms on two floors, a lift ride up the tower's shaft and, at the end, the guardian: the Watcher of the Fourth Hour.
- After each room, pick 1 of 3 time cards and build your combo.
- Died? The day starts over, and the counter goes up by one.

**Length:** one climb takes about 6 minutes. Most players need 2 to 4 tries to beat the Watcher.

**Controls**
- WASD: move
- Mouse: aim
- Left click: attack
- Right click: Toll
- Space: dodge
- Q: Still Hour (again: Snap)
- E: use the lift
- Esc: pause
- [A CONFERIR no navegador] Gamepad (Xbox layout): left stick moves, right stick aims, X attacks, Y Toll, A dodges, LB Still Hour, RB lift, Start pauses.

**Credits**
Made by the TIMERUSH team.
- Engine: Godot Engine 4.7.2 (MIT license).
- Code: GDScript, written with AI (Claude, by Anthropic). Screen shake adapted from Whumpkit Lite by PN Scripts (MIT).
- In-game addon: Input Helper by Nathan Hoad (MIT).
- [SAI SE O CHEFE TIRAR DO PACOTE] Test tools included in the build: GUT by Tom "Butch" Wesley (MIT), with the fonts Anonymous Pro by Mark Simonson, Courier Prime by Alan Dague-Greene (Quote-Unquote Apps) and Lobster Two by Pablo Impallari, under the SIL Open Font License 1.1; LimboConsole by Serhii Snitsaruk (MIT); and Debug Menu by Hugo Locurcio and contributors, Antz fork (MIT).
- Team organization: the Claude Code Game Studios template by Donchitos (MIT).
- Fonts: Cinzel by Natanael Gama and Alegreya Sans by Juan Pablo del Peral (Huerta Tipográfica), under the SIL Open Font License 1.1.
- Art: images generated with AI (GPT Image 2.6 via Higgsfield, and GPT Image in ChatGPT), then cut out, cleaned up and assembled by the team. Relief maps made with Laigter and Blender.
- Sound: public domain (CC0) recordings by Kenney (Impact Sounds, RPG Audio, Interface Sounds) and, on OpenGameArt, by artisticdude, StarNinjas, rubberduck, BMacZero, bart, AntumDeluge, PagDev and n4. Music synthesized by the team.
- Other tools: Python (numpy, SciPy, Pillow) and ffmpeg.

## 6. Imagens

| Imagem | Tamanho | Situação |
|---|---|---|
| Capa do itch | 630x500 | **falta**: as capas existentes são 1280x720 (jam). Pedir capa 630x500 ao [2] Ilustrador depois da lista |
| Capa do jam | 1280x720, até 3 MB | existe: `production/release/vibejam-dev/capa/` (capas A, B, C e as novas I e J do cadastro); a escolha final é do usuário |
| Capturas (3 a 5) | 1280x720 | **sem captura de vitrine ainda**. Já existe no ensaio: `production/qa/evidence/soak-web/rodada-2336/` (andar alto, oferta, vitória) e o ensaio de 03/12 em `E:\TIMERUSH-rascunhos-2026-12-02\ensaio-web\shots\` (tela de carregamento e luta com o selo) |

As capturas saem do jogo sem janela (navegador headless). Antes de usar uma, conferir que não mostra a Casa do Salão da Meia-Noite, o Relojoeiro de corpo dentro do jogo, o XIII nem a porta (regra da seção 6 do cadastro).

## 7. Antes de publicar (só com o sim do usuário)

- Login no navegador do OpenBot (o usuário faz, quando o chefe pedir).
- O link do formulário de sugestões: falta a URL do Google Forms (o usuário cria; ver `production/release/formulario-sugestoes.md`).
- A linha "[SAI SE O CHEFE TIRAR DO PACOTE]" dos créditos sai ou fica, conforme o pacote (ver seção 8).

## 8. O que ainda está no pacote e não deveria (decisão do chefe/Programador Líder)

Conferido no ensaio de 03/12 (`build/web-vibejam-ensaio`, `index.pck` com os nomes dos arquivos):

| Item | No pacote do jam? | Observação |
|---|---|---|
| GUT (`addons/gut/`) | não | excluído pelo preset Web |
| `web_test_hook.gd` (gancho de teste) | **sim, inerte** | o arquivo vai no pacote porque `card_offer_screen.gd`, `audio_director.gd` e `main.gd` declaram a classe `WebTestHook`. Tirar do preset **quebra o jogo** (testado: o jogo não carrega). Sem a feature `teste_web` ele não faz nada. Para tirar de verdade, é preciso mudar o código (Programador de UI e HUD + Programador Líder). |
| LimboConsole (`addons/limbo_console/`) | **sim** | o plano do jam pedia fora do pacote |
| Debug Menu (`addons/debug_menu`) | **sim** | o plano do jam pedia fora do pacote |
| TorreConsole (`torre_console`) | **sim** | o plano do jam pedia fora do pacote |
| Input Helper | sim | aparece nos créditos; fica |

Enquanto isso não for decidido, a linha de créditos "[SAI SE O CHEFE TIRAR DO PACOTE]" fica no texto (as duas línguas) e não se apaga.

## 9. Link do formulário de sugestões (03/12, mandado pelo usuário)

https://forms.gle/G8tfqvMFGtppFrxb8

- Vai em `assets/data/jam.json` (`feedback_url`), gravado pelo Programador de UI e HUD: o botão no jogo abre esse link.
- Vai também na **descrição da página do itch** como alternativa segura, em pt e en, por exemplo: "Sugestões / Feedback: https://forms.gle/G8tfqvMFGtppFrxb8" e "Suggestions / Feedback: https://forms.gle/G8tfqvMFGtppFrxb8".
- O teste do botão dentro do iframe do itch fica para o rascunho real, com o login do usuário.

## 10. Capa escolhida pelo usuário (03/12): L, "letra marfim"

- **itch.io (630x500):** `production/release/vibejam-dev/capa/capa_L_letra_marfim_desafio_itch_630x500.png` (630x500, 0,57 MB).
- **vibejam.dev (1280x720, até 3 MB):** `production/release/vibejam-dev/capa/capa_L_letra_marfim_desafio_1280x720.png` (1,59 MB, ok). Se o cadastro recusar o tamanho, usar `capa_L_letra_marfim_desafio_1280x720.jpg` (0,33 MB).
- Confirmei as dimensões dos três arquivos. A capa continua sujeita à conferência da seção 6 do cadastro (nada proibido na imagem).

## 11. Conferência de créditos contra o pacote final (03/12, 01:00)

Conferido no `index.pck` de `build/web-vibejam` (export "Web" das 00:39) e em `production/CREDITOS.md`.

| Item no pck | Crédito na página | Resultado |
|---|---|---|
| `assets/art/vfx/livres/kenney_*.png` (Kenney Particle Pack, CC0) | "Efeitos: Kenney Particle Pack (CC0)" | ok |
| `assets/art/vfx/livres/pvfx_atlas.png` (PVFX Foundry, CC0) | **faltava** | **acrescentar**: "Efeitos: PVFX Foundry, de nerijs (Pixel VFX Studio), CC0." |
| `addons/input_helper` (MIT, Nathan Hoad) | "Input Helper, de Nathan Hoad (MIT)" | ok |
| `addons/limbo_console` (MIT, Serhii Snitsaruk) | "desligado nesta versão" | **manter o aviso de copyright**: o código vai no pacote, e a licença MIT exige o aviso junto com o código |
| `addons/debug_menu` (MIT, Hugo Locurcio e colaboradores, fork Antz) | "desligado nesta versão" | **manter o aviso de copyright**, pelo mesmo motivo |
| `torre_console`, `debug_menu_gate` | código do próprio time | sem crédito externo |
| Fontes: `Alegreya Sans` (no pck), `Cinzel` (no pck por importação) | Cinzel e Alegreya Sans (OFL 1.1) | ok |
| GUT e fontes do GUT (Anonymous Pro, Courier Prime, Lobster Two) | não estão no pck | ok: sair do texto |
| Whumpkit Lite (adaptado em `room_camera.gd`, com aviso MIT no cabeçalho) | "tremor de tela… Whumpkit Lite (MIT)" | ok |
| ElevenLabs, Beehave, Maaack, Quaternius, Hormelz | não estão no pck | ok: não creditar |
| Sons CC0 (Kenney, artisticdude, rubberduck, BMacZero, bart, StarNinjas, AntumDeluge, PagDev, n4) | créditos de som | ok (lista do `production/CREDITOS.md`; os nomes não foram conferidos um a um contra os arquivos) |
| Stylized 2D VFX Lite (REEBOO, MIT) | não está no pck | ok |

Decisão para o chefe: o texto do itch diz "desligados", mas o aviso MIT do LimboConsole e do Debug Menu precisa continuar na página, ou o pacote fica sem o aviso exigido pela licença.

## 12. Conferência na página pública (03/12, 01:12)

Endereço: https://andretuta.itch.io/timerush (publicada pelo chefe com o sim do usuário).

- **Jogar 2 min com teclas (headless):** 156 ciclos de teclas e cliques; 0 erros de página e 0 de console; o herói anda e luta, e a barra de vida muda (94/100). OK.
- **SDK do VibeJam:** o jogo carrega `https://vibejam.dev/sdk/v1/vibejam.js` com `data-game="vj_c65dedad3d61"`, e o SDK faz a chamada `https://vibejam.dev/api/sdk/hello`. O ID vem do preset Web (`export_presets.cfg`) e é o ID do rascunho que o usuário criou no vibejam.dev (`vj_c65dedad3d61`, registrado em `production/release/vibejam-dev-regras.md`). **Não consegui ver se o site aceitou a integração**: o selo continua "Entrar com VibeJam" (é o esperado sem login, e o usuário faz login no navegador dele). O teste de "integração detectada" depende do login do usuário.
- **Botão de tela cheia do itch:** funciona (o clique no canto inferior direito entrou em tela cheia).
- **Selo do VibeJam x botão de tela cheia:** o botão do itch encosta na ponta direita do selo, no canto inferior direito. O clique no selo não foi testado com o botão sobreposto; só dá para afirmar que a sobreposição existe.
- **Posição do selo:** a documentação do SDK (`https://vibejam.dev/sdk`, lida em 03/12) diz só que o selo fica "no canto". **Não há opção de posição documentada**, então não dá para mudar pelo `data-position` sem confirmar com o organizador. Alternativa dentro do nosso controle: desligar o botão de tela cheia do itch nas opções de incorporação da página (é do usuário). Se o usuário desligar o botão do itch, o jogo fica sem controle de tela cheia próprio (não conferido se o jogo tem um).
- **Teclado em "Sugestões" no título (página pública):** **não confirmado.** Três tentativas (seta para baixo e S, com foco no quadro e no canvas) não abriram aba nova; no mesmo build servido localmente, a seta para baixo funcionou. Causa não identificada: o foco do teclado não chega ao menu dentro do iframe do itch, em headless. Com mouse, o botão abre o formulário (verificado pelo chefe e por mim no título e na morte).
- **Descrição:** o texto da página mostra "Sugestões / Feedback: https://forms.gle/G8tfqvMFGtppFrxb8" (capturado em `E:\TIMERUSH-rascunhos-2026-12-02\itch-publico\05-teclado-sugestao.png`).

Capturas: `E:\TIMERUSH-rascunhos-2026-12-02\itch-publico\` (01 página, 02 jogo, 03 após 2 min, 04 tela cheia, 05 descrição com o título).
