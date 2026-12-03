# Teste do maneki-vfx 0.2.0 em gl_compatibility (Windows)

[2] Artista Técnico, 30/11/2026. Pedido do chefe (mensagem 0b882454).

## Como foi feito

- Baixei a v0.2.0 (commit 38e2a71) numa pasta própria, fora do projeto, e auditei.
  - O que roda no jogo (`maneki_vfx.gd` e `runtime/`) não usa rede, não chama programas e não grava fora do projeto.
  - O que chama programas fica só no editor e nas ferramentas, e não foi ligado:
    - `plugin.gd` abre uma segunda Godot com janela para a prévia;
    - `tools/clip_reader.gd` chama ffmpeg;
    - `tools/install.gd` grava no `project.godot`;
    - `tests/render_smoke.sh` abre janela.
- Usei uma cópia de rascunho do jogo, fora do projeto, com o complemento e o autoload `ManekiVfx` só nela.
  - **Nada mudou em `projeto-roguelike-2`** além desta pasta `production/qa/vfx/`.
- A sonda está em `sonda/maneki_probe.gd.txt` (é código Godot; o `.txt` evita que o projeto o importe).
  - Ela segura os inimigos, põe o herói no meio do salão e solta os 3 efeitos de exemplo no estilo `ink` ao lado dele.
  - Fotos: a sala fica congelada e o efeito é posto em 20, 50, 80, 120, 180, 260, 400 e 600 ms. O placeholder do `combat_fx.gd` (spark, slash, ring) vai no mesmo lugar.
  - Medidas: vsync desligado, a 1280x720, com a sala do jogo inteira desenhando.
- Tudo rodou escondido por `tools/run_hidden.py`, em 17 rodadas: sempre `janelas_na_tela=0` e nenhum erro de script.
- Sem HDR 2D primeiro. Depois um `override.cfg` com `viewport/hdr_2d=true` só na cópia, já apagado.

## Funciona?

**Sim, nos dois drivers (opengl3 e opengl3_angle), sem erro.**
- Os três efeitos aparecem iguais a olho nos dois drivers.
- O estilo `ink` funciona: contorno, poucos passos de tom e paleta creme, vermelhão e preto.
- Fotos: `maneki-folha-opengl3.png` e `maneki-folha-opengl3_angle.png` (por efeito, linha de cima é o maneki, linha de baixo é o placeholder).

O que se vê nas fotos:
- **Tamanho:** os efeitos são 3 a 4 vezes maiores que os do jogo.
  - A faísca cobre o herói inteiro (cerca de 300 px, contra uns 30 do placeholder).
  - O arco do corte tem cerca de 260 px de raio, contra uns 100 do alcance do golpe (1,6 U).
- **Perspectiva:** o anel do shockwave é um círculo de frente para a tela, não uma elipse deitada no chão como o anel da Badalada.
- **Tela cheia:**
  - O `hit_spark` começa com 2 quadros de "foto invertida" preto e creme na tela toda (`maneki-hit_spark-020ms-cobre-o-hud-opengl3.png`).
  - O `shockwave` pinta a tela toda de vermelho por um instante e depois escurece a sala (`maneki-shockwave-050ms-flash-vermelho-opengl3.png`).
  - Em um jogo com muitos acertos por segundo, isso pisca demais. A decisão é do Diretor de Arte.
- **Cor:** a paleta do `ink` (creme, vermelhão, preto) não é a do jogo (marfim com borda ciano). Seria preciso uma versão dos efeitos nas cores do jogo.

## Números (item 5)

Números de uma máquina só (esta), sem vsync. A 60 Hz o quadro tem 16,7 ms.

**Primeira aparição, sem warm_up.** É o tempo dentro do `spawn` e depois o pior quadro em seguida.

| efeito | opengl3 | opengl3_angle |
|---|---|---|
| hit_spark_2d | 105 ms, quadro de 117 ms | 113 ms, quadro de 173 ms |
| slash_smear_2d | 53 ms, quadro de 68 ms | 52 ms, quadro de 115 ms |
| shockwave_2d | 58 ms, quadro de 68 ms | 51 ms, quadro de 102 ms |

Em outras rodadas a primeira aparição ficou entre 46 e 121 ms. É uma travada bem visível.

**Aparições seguintes:**
- O `spawn` custa de 3,3 a 6,7 ms de CPU cada (quase sempre 3,5 a 4 ms).
- O pior quadro logo depois fica entre 7 e 13 ms no opengl3 e entre 9 e 25 ms no angle.
- A documentação deles fala em 0,55 ms (macOS); aqui deu de 6 a 7 vezes mais.
- Três acertos no mesmo quadro somam cerca de 11 ms só para criar os efeitos.

**`ManekiVfx.warm_up` tira a travada?** Em parte.
- O próprio warm_up custa o mesmo tempo, só que na carga:
  - opengl3: de 89 a 203 ms por efeito;
  - angle: de 62 a 108 ms.
- Depois dele, a primeira aparição cai para 4 a 5 ms de CPU.
- Mas o primeiro quadro desenhado ainda dura de 25 a 42 ms nos dois drivers (antes eram 68 a 173). Isso dá umas 2 quadros perdidos a 60 Hz.
- Provável causa: o warm_up monta o efeito numa SubViewport de 64x64 que some no quadro seguinte, e o shader de verdade só compila no primeiro desenho na tela. É hipótese, não confirmei.

**Custo por quadro com N efeitos vivos, "parado".** Os efeitos ficam no auge e são recalculados a cada quadro. Mediana do quadro inteiro do jogo, entre parênteses o tempo de CPU da lógica.

| efeito | driver | 0 | 1 | 10 | 30 |
|---|---|---|---|---|---|
| hit_spark | opengl3 | 2,7 (0,6) | 3,4 (0,9) | 4,5 (1,7) | 9,3 (4,4) |
| slash_smear | opengl3 | 2,8 (0,6) | 3,3 (0,9) | 5,5 (2,6) | 10,1 (6,3) |
| shockwave | opengl3 | 3,8 (0,9) | 4,4 (1,3) | 7,6 (3,4) | 14,1 (7,7) |
| hit_spark | angle | 5,5 | 5,9 | 7,5 | 10,9 |
| slash_smear | angle | 5,7 | 5,9 | 8,3 | 13,1 |
| shockwave | angle | 4,6 | 5,8 | 12,3 | 21,0 |

- Cada efeito vivo custa cerca de 0,15 a 0,25 ms de CPU.
- Cada efeito soma de 3 a 8 chamadas de desenho. Com 30 shockwaves elas passam de 152 para 392.
- No opengl3, 30 shockwaves custam 11 ms de GPU. O angle não informa o tempo de GPU (dá 0).

**Custo com N efeitos "girando".** Cada um renasce quando acaba, como numa luta contínua, então o custo do spawn entra na conta.
- Com 30 vivos dá de 30 a 90 aparições por segundo.
- O pior quadro em cada 20 (p95) fica entre 20 e 68 ms: engasgo visível.
- Com 10 vivos, o p95 fica entre 9 e 18 ms.

**Memória de vídeo.**
- Subiu cerca de 110 MB (de 75 para 181 MB) na primeira vez em que 30 `hit_spark` ficaram vivos.
- Não voltou depois de soltar todos e esperar 120 quadros.
- Não sei se é reserva da Godot ou vazamento. Não investiguei.

Os números completos estão em `medidas/*.json` (frio, aquecido e HDR, por driver).

## O que o HDR 2D muda

Fotos: `maneki-hdr-lado-a-lado-opengl3_angle.png`, `maneki-folha-hdr-opengl3.png` e `maneki-folha-hdr-opengl3_angle.png`.

- **A sala e os placeholders não mudam.** A mesma foto sem efeito difere 0,5 de 765 em média no angle.
- **Os efeitos do maneki ficam mais escuros e barrentos.**
  - O creme vira castanho, o vermelhão vira vinho e a fumaça vira preto puro.
  - A foto invertida perde o miolo da faísca e fica quase toda preta (L* mediano de 5,4 para 0,4).
  - O flash vermelho e o escurecimento do shockwave ficam mais fortes (L* de 24,5 para 17,7 e de 12 para 9).
- **Brilho não aparece**, porque o estilo `ink` tem brilho 0 de propósito. Para ter brilho seria preciso outro estilo e ainda um `WorldEnvironment` com fundo de canvas. Isso não foi testado.
- **Custo:** igual, dentro do ruído. Com 30 parados: faísca 8,8 com HDR contra 9,3 sem; shockwave 13,0 contra 14,1.
- **Conclusão:** no `ink`, o HDR 2D só piora a cor. Não vale ligar.

## Item 6: hit_stop, shake e HUD

**Os sinais chegam no tempo do arquivo.** Medido em tempo real, depois de quadros calmos:

| efeito | sinal | quando | valor |
|---|---|---|---|
| hit_spark | hit_stop | 0,062 a 0,065 s | 0,08 s |
| hit_spark | shake | 0,062 a 0,065 s | 15,4 por 0,3 s (14 × 1,1 do ink) |
| shockwave | shake | 0,04 s | 13,2 |
| shockwave | hit_stop | 0,07 s | 0,05 s |
| slash_smear | — | — | nenhum sinal, o que está certo para um golpe que ainda não acertou |

**Não batem com o combate:**
- O jogo pausa no instante do acerto: 0,04 s no golpe leve, 0,07 s no pesado (`combat_hero.json`).
- O maneki pede 0,08 s, e 66 ms depois do acerto. Ligado direto, a pausa chegaria atrasada e mais longa que a do golpe pesado.
- O tremor do maneki (14 a 15) é maior que o do golpe pesado do jogo (9 px) e que o de levar dano (12 px).
- **Sugestão:** não ligar os sinais e deixar o jogo com o próprio `request_hitstop` e `shake`.
  - O maneki já não mexe na câmera sozinho (`drive_camera` desligado por padrão).

**HUD:**
- O `CombatHud` está na camada de canvas **20**.
- O flash de tela do maneki fica na camada 100 e as camadas de tela na 99, então **ficam por cima do HUD**. Na foto de 20 ms a barra de vida vermelha fica creme.
- Outras camadas do jogo:
  - ScreenGrade 8, Fade 40;
  - fundo da torre -10, poço -5 e 5;
  - DebugMenu 128 e LimboConsole 9999 (ferramentas).

## O que o jogo teria de mudar para adotar

1. **Arquivos e projeto:**
   - copiar só `addons/maneki_vfx/` (2,8 MB) sem ligar o plugin do editor;
   - tirar `examples/`, `tools/` e `tests/` da exportação;
   - o autoload é opcional, porque um `preload` do script funciona (a sonda usou assim). Mexe no `project.godot`, que é área do Diretor Técnico.
2. **Pontos de chamada (arquivos do Programador Líder):**
   - trocar `fx.spark`, `fx.slash` e `fx.ring` em `combat_world.gd` e `hero.gd` por `ManekiVfx.spawn(..., world.fx, Iso.to_screen(chão) - altura, {"style": ...})`;
   - aplicar escala de 0,3 a 0,4, girar pela direção do golpe e achatar pela metade no eixo y o que vai no chão.
3. **Efeitos próprios nas cores e no tamanho do jogo** (Diretor de Arte), sem `screen_flash`. Outra opção é `ManekiVfx.Settings.flash_scale = 0`. Não testei essa opção.
4. **Aquecer na carga da sala** todos os efeitos usados, aceitando a travada que sobra (25 a 42 ms) na primeira aparição. Outra opção é soltar cada efeito uma vez fora da tela durante a carga. Não testei essa opção.
5. **Limitar o uso:** com cerca de 3,5 ms por spawn, um efeito maneki em cada acerto com vários inimigos estoura o quadro. Usar só em momentos grandes (Badalada, golpe pesado, morte de inimigo) e manter o placeholder ou uma tira simples nos acertos comuns.
6. **Não ligar `hit_stop` e `shake`** (veja o item 6).
7. **Ver a memória de vídeo** (os 110 MB que não voltaram) antes de usar em muitas salas.

## Recomendação

**Adotar só sem brilho.** Ou seja: HDR 2D desligado, nada de flash de tela, e só em momentos grandes, depois dos itens 3, 4 e 5.
- Ele funciona no nosso renderer e nos dois drivers.
- O estilo `ink` combina com o contorno do jogo.
- Como vem de exemplo, não serve para trocar direto os placeholders:
  - tamanho fora de escala, cores fora da paleta e flash de tela por cima do HUD;
  - travada de 50 a 170 ms na primeira aparição, e o warm_up só tira parte dela;
  - spawn caro para acertos frequentes.

## O que não foi verificado

- Luta de verdade com o robô usando o complemento. A sonda solta os efeitos parados, sem combate.
- Se os efeitos param ou não durante a pausa de acerto do jogo.
- `flash_scale = 0`, efeitos com escala e cor do jogo, estilos com brilho e `WorldEnvironment`.
- Build exportada e outras máquinas ou placas de vídeo mais fracas. Aqui foi uma só, com tela de 165 Hz.
- Tempo de GPU no angle (a Godot devolve 0).
- Por que a memória de vídeo não volta.
- Efeitos 3D e os outros exemplos.
