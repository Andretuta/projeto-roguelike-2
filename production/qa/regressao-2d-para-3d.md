# Regressão de cada troca de 2D para 3D

Dono: [2] QA Lead · 01/12/2026 (ordem geral). Vale para herói, cada inimigo, arma, tiro, chão e arena.
Regra: nada de janela na tela (`--headless` ou `tools/run_hidden.py`), fotos sempre em pasta nova, com tempo limite.

## Portão de entrada (uma troca só entra se passar tudo)

| # | Conferência | Quem | Como |
|---|---|---|---|
| 1 | Jogo e smoke antigos seguem verdes | R | `tests/smoke/combat_sim_check.gd` (151 conferências, contador `EXPECTED_CHECKS` certo) e `controle_xbox_check.gd` (26). Troca de arte não pode mudar número de combate. |
| 2 | **Mesmos números, nova arte**: vida, dano, alcance, tempos de aviso/golpe/esquiva, velocidade vêm dos JSON, não do modelo | R | Diferença de dados entre antes e depois = zero (git diff dos JSON vazio, salvo pedido do Game Designer). |
| 3 | **Caixa de acerto e de dano não mudam com o visual** | R | Sonda: mesmo cenário, mesmos pontos de acerto antes e depois. Modelo maior não pode acertar mais longe. |
| 4 | **Ponto de apoio nos pés** no mesmo lugar do chão do boneco 2D (sem flutuar, sem afundar) | R+P | Foto 120 quadros em 3 posições (centro, canto, rente à parede) + conferência do Diretor de Arte. |
| 5 | **Escala igual** (herói, cada inimigo, porta, elevador) | R+P | Foto lado a lado com a régua da folha de uniformidade. |
| 6 | **Ordem de desenho/profundidade** com herói, inimigo, parede da frente (recorte), pilar e tiro | R+P | Fotos atrás/na frente de pilar e parede; o recorte da parede abre para o 3D como abria para o 2D. |
| 7 | **Luz e sombra** iguais às do cenário (mesma luz) e sem borda branca ou recorte duro | P (Diretor de Arte) | `tools/arte_qc.py` para arte nova + vistos dele. |
| 8 | **Todos os estados** existem e tocam: parado, andar, aviso, golpe/tiro, dano, morte (e esquiva/Badalada no herói), dois lados | R | Sonda que força cada estado e confere que a animação troca e **termina** (sem ficar presa). |
| 9 | **Aviso de ataque legível**: o aviso no chão e a pose de aviso começam e travam nos mesmos tempos do JSON (`aim_lock`) | R+P | Fotos do início, meio e trava do aviso; tempo medido por sonda. |
| 10 | **Cada personagem com tiro/efeito próprio visível** (ordem do usuário) | R+P | Foto do tiro de cada um, em quadro certo; conferir cor/forma diferente entre os inimigos e cor de perigo igual (aviso vermelho, travado branco). |
| 11 | **Esquiva ainda salva** do golpe e do tiro (janela de invulnerabilidade igual) | R | Smoke de esquiva com o inimigo novo. |
| 12 | Morte e recomeço: nada do 3D fica na sala nova (memória, nós, luzes) | R | 5 recomeços seguidos; contar nós e memória antes/depois. |
| 13 | **Custo**: tempo de quadro com sala cheia (3 inimigos de perto + 1 de longe + herói) | R | Sonda de medida em `tests/playtest/` com a mesma sala antes/depois; não pode cair abaixo de 60 qps na placa de testes nem piorar mais de 15% sem aviso ao Diretor Técnico. |
| 14 | **Navegador (WebGL 2)**: a troca aparece igual, sem erro novo no console, sem pacote acima do alvo (80 MB, alerta 100 MB, proposta do chefe) | R | Edge/Chrome `--headless` na exportação Web; comparar com `production/release/web-teste-navegador.md`. Shader/material novo também com `--rendering-driver opengl3_angle`. |
| 15 | Licença: asset externo registrado em `production/CREDITOS.md` (só CC0, MIT ou CC BY) | R | Procurar o nome do asset no arquivo. |
| 16 | Nada apagado: a versão 2D antiga vai para `antigo/` | R | Conferir que a pasta e os arquivos antigos existem. |

## Pelo que trocar, o que mais costuma quebrar

- **Herói 3D**: mira (a seta e o cursor) e a direção do corpo no golpe; esquiva (rastro); Badalada (área); luz do herói; recorte da parede da frente.
- **Corda-Curta**: aviso de golpe em arco no chão alinhado ao braço; fichas de ataque (`attack_tokens`) e o descanso de ficha não mudam.
- **Atirador de Ponteiros**: origem do tiro na besta (não nos pés), faixa de perigo no chão no mesmo alinhamento do tiro, projétil novo.
- **Tique e Vigia**: Vigia é chefe: conferir barra de vida, fases e a arena nova (parede/saída) sem prender o herói em canto.
- **Chão e arena 3D**: colisão e paredes iguais aos dados da sala (`size_u`); pilares com buraco; elevador na posição certa; sombra; chão não tapa o herói.
- **Armas 3D**: ponta da arma no ponto do golpe; arma não atravessa o herói na pose de golpe.
- **Tiros/efeitos**: tempo de vida, limite de quantidade (sem vazamento de nó), não ficam presos ao trocar de sala.

## Quando roda

- Cada troca: portão acima antes de entrar no jogo (dono: o autor da troca; eu confiro e assino).
- A cada 3 trocas, e antes do congelamento de 13/12: smoke completo + autoplay 10 min no navegador oculto (item 8 de `production/qa/plano-jam.md`).

## Pedido de testabilidade (ao Programador Líder e aos dois programadores novos)

Cada visual 3D precisa de: um estado forçável por código (para as fotos e a sonda), o mesmo `Enemy`/`Hero` por baixo (a arte não pode guardar regra), e um modo `--headless` que não carregue o modelo pesado (para o smoke seguir rápido).

## Lista de polimento (contribuição do QA)

Ordem de impacto sobre o que o jogador sente; confirmar com o Diretor Criativo. Itens abaixo são o que o teste consegue provar que está pendente, não gosto.
1. Troca 2D→3D uniforme (herói, inimigos, chão): hoje convivem estilos (dono: Diretor de Arte).
2. Resposta ao golpe: tremor, parada de quadro, som e efeito no acerto, em todo inimigo (Programador de Gameplay + Diretor de Áudio).
3. Recomeço e morte: tela de fim e retorno claros (UI e HUD).
4. Telas: início, pausa, vitória, créditos; hoje só há texto de pausa (UI e HUD).
5. Transições: entrada de sala, elevador, recomeço com fade (UI e HUD + Gameplay).
6. Leitura do combate: aviso, trava e cor de perigo iguais em todos (Game Designer + Artista Técnico).
7. Som depois do clique e sem corte ao pausar/perder foco (Diretor de Áudio + Release Manager).
8. Controle: Q/LB para a Hora Parada, dica na tela de qual botão (UI e HUD).
9. Console do navegador limpo (128 avisos de WebGL em aberto, Diretor Técnico).

## Estado das trocas (atualizado com o aviso do Programador de Inimigos e Projéteis, 01/12)

| Troca | Ligada no jogo | Evidência de QA | Falta no portão |
|---|---|---|---|
| Atirador de Ponteiros (3D, atlas único; tiras 2D mantidas como reserva) | Sim: `assets/art/characters/char_atirador_atlas_unico.{json,png,_n.png}` | Smoke verde (`combat_sim_check` 217/217); fotos 2D×3D de 6 estados, frente/costas, em `production/qa/evidence/atirador-3d-no-jogo/rodada-1/` | Fotos atrás/na frente de pilar e parede; 5 recomeços e memória; custo de quadro; WebGL 2 (`opengl3_angle`) |
| Ponteiro (projétil 3D, 16 direções) | Sim: `assets/art/projectiles/proj_ponteiro_atlas_unico.{json,png,_n.png}` | `test_projectile.gd` 13/13 (60 e 144 qps, aceite 3); fotos em `production/qa/evidence/projetil-ponteiro/rodada-2/` e `rodada-3/` | Mesmos itens acima |

Outras conferências relatadas pelo autor, em headless: GUT 377/378 (1 pendente do Líder); `controle_xbox_check` 26/26; `audio_check` 106/106; `test_enemy_atlas.gd` 13/13. Nenhum número de combate alterado.

Ainda não verificado por mim: abri só a existência dos arquivos e das pastas de fotos. Não reli as imagens nem rodei os testes desta rodada.

## Mudança de direção do usuário (02/12/2026, ~02:35): personagens voltam ao 2D
Os portões de personagem 3D (Atirador v6, Tique 3D v4, golpes 3D do herói, Vigia 3D) ficam **ARQUIVADOS, não reprovados**; as evidências e sondas seguem em `evidence/` e `tests/`. Cenário não muda. Portões novos, depois que o [2] Programador de Inimigos e Projéteis fechar a troca:
1. Jogo inteiro com bonecos 2D, do título ao fim, sem erro (autoplay sem janela, console limpo).
2. Deslize do pé do herói medido em pixels por passo, antes × depois do conserto (hoje cerca de 29 px em SE/SO e 37 px em NE/NO, segundo `production/heroi-2d-direcoes.md`).
3. Cada vista nova do herói que entrar.
O projeto tem git (1 commit de 30/11, nada commitado desde então): `tests/tools/dados_hash.py` continua sendo a foto dos dados.
