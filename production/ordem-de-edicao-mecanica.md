# Ordem de edição da mecânica (02 a 07/12)

[2] Diretor Técnico, 02/12/2026. Pedido do chefe ab02a1ce: a mecânica virou a prioridade 1. O projeto não tem git: dois agentes no mesmo arquivo ao mesmo tempo = escrita perdida. Esta lista diz **quem edita cada arquivo e em que ordem**.

## Regras para todos

1. **Nunca reescreva um arquivo inteiro** que outro também edita (`cards.json`, `hero.gd`, `enemy.gd`, `combat_world.gd`, `tower_run.gd`):
   - leia o arquivo na hora;
   - troque só o seu trecho;
   - leia de novo e rode o GUT.
2. **Cópia em `antigo/` antes de cada edição**, como sempre.
3. **Cada lote vai a mim no dia** com a lista de arquivos tocados, o comando de teste e o resultado. Eu reviso no mesmo dia: diff, o GUT inteiro, `combat_sim_check`, `audio_check`, `pacote_check` e `controle_xbox_check`, tudo sem janela.
4. **Faltou um gancho** num arquivo de outro dono? Peça ao dono; não edite.

## Donos e ordem

| Arquivo | Dono | Quem mais toca, e quando |
|---|---|---|
| `src/ai/enemy.gd` | **Programador Líder** (hoje) | O Prog. de Inimigos e Projéteis (Tique 3D) para de editar até o lote do `EnemyStatus` sair revisado (hoje). Os ícones de estado (UI) **não** editam `enemy.gd`: ficam num nó próprio, que lê o sinal do `EnemyStatus`. |
| `EnemyStatus` (arquivo novo, `src/gameplay/enemy_status.gd`) | **Programador Líder** | No mesmo lote: o Lento, o Parado e as pilhas de Ferrugem. Também migram a **Lâmina Corroída** (hoje guarda a ferrugem em `_rust`, na própria carta) e a **Badalada Muda** para a API. Sem isso, o Estilhaço não lê as pilhas. |
| `src/gameplay/combat_world.gd`, `hora_parada.gd`, `strike.gd` | **Programador Líder** | O Prog. de Gameplay **não** edita esses três. A faixa do **Rastro de Ferrugem** fica dentro da própria carta: ela guarda as faixas e confere os inimigos no tick do modificador, como a Lâmina já faz. O desenho é um nó próprio na camada de efeitos. Não há API de perigo de sala no código. Se faltar um gancho no mundo, o Líder o abre. |
| `src/gameplay/hero.gd` | **Programador Líder** (`card_effect` hoje, 4ª vaga 05/12) | Passo em Eco, Instante Perfeito e Rastro usam os ganchos que já existem (`on_dodge_started`, `on_hit_avoided`). O Prog. de Gameplay não edita `hero.gd`. |
| `assets/data/cards.json` | **Programador de Gameplay** (um bloco por carta) | O Líder põe o bloco "Na hora" (03/12), o da Oferta da Porta (04/12) e o `combo` (05/12), **de manhã, antes** do Prog. de Gameplay, e o avisa quando terminar. |
| `src/gameplay/cards/card_deck.gd`, `card_offer.gd` | **Programador Líder** (4ª vaga) | — |
| `src/gameplay/cards/mods/*.gd` | **Programador de Gameplay** | Herda os testes do lote 1 do Prog. de Ferramentas e as pendências dele: `card_effect` nas 2 cartas e a conferência à mão do ×1,5 no `test_card_offer`. |
| `src/gameplay/tower_run.gd` | **Programador Líder** (relógio 03/12, Oferta da Porta 04/12) | A tela da Oferta da Porta (UI, 05/12) só **escuta um sinal** da `TowerRun`; ela fica em `src/ui/`. |
| `src/ui/*`, número de dano, ícones | **Programador de UI e HUD** | O número de dano escuta um sinal de dano do inimigo, com valor e tipo. O Líder abre esse sinal até 04/12. |

## Caminho crítico

`EnemyStatus` (02/12) → Golpe Arrastado e Instante Perfeito (03/12) → Badalada Oxidante e Rastro (04/12) → 4ª vaga (05/12) → combos (05 a 07/12).

- Um dia de atraso no `EnemyStatus` empurra tudo.
- Se a data apertar, corte pela ordem de `design/cartas-pacote-2.md` §6: **combos primeiro**.
- **O trabalho do Vigia (08 a 11/12) não cede lugar às cartas.**

## Custo no quadro (ícones de estado, números de dano, faixa do Rastro)

Orçamento: 60 qps (16,67 ms; ADR-0001), no máximo 400 chamadas de desenho (alerta 300; ADR-0003). Hoje, no executável: 105 a 175 chamadas e 5 a 11 ms em média.

**Como fazer:**
- **Ícones de estado:**
  - uma textura só (atlas dos ícones) e o mesmo material para todos, para o Compatibility desenhar tudo junto;
  - nada de material ou shader próprio por ícone.
- **Números de dano:**
  - um nó só desenha todos (`_draw` com `draw_string`), ou um conjunto fixo de `Label` reaproveitados (no máximo 24 na tela);
  - uma fonte só;
  - os ticks de Ferrugem se juntam num número por inimigo a cada 0,5 s;
  - nunca criar um nó por acerto.
- **Faixa do Rastro** (no máximo 3):
  - uma malha ou um polígono por faixa, com o mesmo material;
  - o vapor com `CPUParticles2D`, poucas partículas (≤ 24 por faixa);
  - a conta de quem pisa é simples (14 inimigos × 3 faixas).
- **Web:** o shader de cada efeito novo é compilado na 1ª vez em que aparece, e isso trava o quadro. Cada material novo precisa ser **aquecido** ao montar a sala (desenhado uma vez fora da tela), como os outros.

**Aceite**, na pior sala, com 14 vivos, todos com 3 ícones, 3 faixas, números caindo e a Hora Parada terminando, medido sem janela pelo `tools/run_hidden.py`, em `opengl3` e `opengl3_angle`, a 1920 × 1080:
- os três efeitos juntos somam **no máximo +40 chamadas de desenho e +1,5 ms** na média, contra a mesma cena com eles desligados;
- o total fica **≤ 300 chamadas**;
- a média fica **≤ 8 ms** no executável; a Web é ~2× mais lenta, então 8 ms deixam folga para os 16,67 ms;
- depois do aquecimento, **nenhum quadro passa de 33 ms**.

**Quem mede:**
- O **Programador de Ferramentas e Testes** põe no robô um modo de carga das cartas: deck de Praga Lenta + Fricção forçado, 14 vivos, `--autoplay=fps`. Ele roda a cena ligada e desligada nos 2 drivers.
- Ele também mede a 1ª aparição de cada efeito no navegador sem janela (travada e avisos do WebGL). O número de ms do navegador sem janela não vale como medida: ele desenha sem placa.
- Cada dono manda a linha do robô com o seu lote:
  - ícones e números: Programador de UI e HUD (05/12);
  - faixa: Programador de Gameplay (04/12).
- Eu confiro.
