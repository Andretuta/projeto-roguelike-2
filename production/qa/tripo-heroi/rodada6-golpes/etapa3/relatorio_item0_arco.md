# Rodada 6, etapa 3, item 0: prova "arco visível" do ataque1 ([2] Artista Técnico, 01/12/2026)

Prova fora do oficial. Nenhum arquivo de `assets/` nem de `src/` mudou.

## O que é
- O ataque1 passa a ter **12 quadros**, com fases **[3, 4, 5]**.
- Os tempos continuam os mesmos: 0,07 / 0,08 / 0,15 s. O ativo começa no mesmo instante, 0,07 s.
- Os quadros caem nos tempos 0, 23, 47 | 70, 90, 110, 130 | 150, 180, 210, 240, 270 ms.
- A fonte é o `1H_Melee_Attack_Slice_Diagonal` do KayKit:
  - f0–7: arma;
  - f6–8: segura em cima;
  - f8→11: desce 182° em 3D;
  - f12–24: volta.
- **Cadeia em sucessão:** o quadril lê a fonte até 0,7 quadro à frente, o tronco 0,3, o ombro 0, o cotovelo −0,08 e o punho −0,15. Ou seja, o quadril puxa e o punho chega por último. Todos se encontram em q6.
  - Os quadros por grupo estão em `parametros_ataque1_12.txt`.
  - O código é `ferramentas/render_e3.py` (parâmetros `a1_f_quadril/tronco/antebraco/mao`).

## Medidas
O arco é o giro 3D da lâmina, somado quadro a quadro (`arco_ataque1_12.txt`). Pé de trás: `medida_pe_e3_ataque1.json`.

| | frente (se) | costas (ne) |
|---|---|---|
| Arco de q2 (armada) a q6 | 185° | 185° |
| Lâmina nos 4 ativos (q3, q4, q5, q6) | 18%, 44%, 75%, 100% | 18%, 44%, 75%, 100% |
| Giro por quadro, de q2 a q6 (20 ms cada) | 33°, 49°, **56°**, 47° | 34°, 48°, **56°**, 47° |
| Trecho mais rápido | 44→75% do arco (meio em ~60%) | igual |
| Passa do contato (q5, a lâmina cruzando a frente) | q6 a ~47°; depois freia: q7 +5°, q8 +5° | igual |
| Pé de trás, q0–q8 (px de mundo) | x ±0,6 / y ±0,8 | x ±0,9 / y ±1,1 |

- Lâmina nos ativos: 93 / 99 / 94 / 87 px em se e 84 / 71 / 95 / 94 px em ne. A lâmina mede 99,5 px; abaixo disso é escorço.
- IK dos pés: erro 0 em todos os quadros.

## Rastro assado
- Nos 4 ativos, a lâmina dos 2 quadros anteriores entra por baixo do quadro atual: o anterior a 35%, o de antes a 15%.
- O rastro é puxado 40% para o marfim do corte do jogo (f4ead5) e deslocado pelo impulso, para ficar parado no mundo.
- No relevo, os pixels do rastro ficam planos, virados para a câmera.
- Ferramentas: `ferramentas/arco_e3.py` e `ferramentas/reempacota_e3.py`.

**Como casa com o corte do jogo** (fotos `fotos_e3_jogo_opengl3*.png`):
- **Planos diferentes.** O corte do jogo é um leque no chão (120°, alcance 1,6 U). Ele nasce em 0,07 s e varre por 0,09 s, então em q4 já aparece e em q6–q8 está cheio. O rastro fica no ar, junto da lâmina. Os dois não se cobrem e as cores não brigam (rastro azul-acinzentado, leque marfim).
- **Costas (ne).** A lâmina termina apontando para o mesmo lado do leque e os dois leem como um golpe só.
- **Frente (se).** A lâmina desce para baixo e para a esquerda, para trás da perna da frente, enquanto o leque fica à frente e à direita. Os dois se separam no fim do golpe.
- **Leitura.** Parada, a cópia a 35% lê como uma segunda espada (dá para ver as duas lâminas). Em velocidade real ela some no borrão e ajuda o arco a "viajar".
- **Minha recomendação:** se for ficar, usar um leque preenchido entre as duas posições da lâmina em vez de cópias, ou ficar só com a cópia de 35%. Precisa do olho do [2] Diretor de Arte.

## Custo
Atlas único com relevo em meia resolução:

| | memória de vídeo | atlas |
|---|---|---|
| Hoje (etapa 2, oficial) | 16,13 MB | 1536 × 2148 |
| ataque1 de 12 quadros | 16,79 MB (+0,66) | 1536 × 2292 |
| 12 quadros + rastro | 16,83 MB (+0,70) | 1532 × 2304 |

## O que muda para o [2] Programador Líder (se for aprovado)
1. Em `assets/data/actor_sprites.json`, `heroi.animations.ataque1.phases` passa de [2, 2, 4] para **[3, 4, 5]**. Precisa entrar junto com o atlas novo: a soma das fases tem de bater com os quadros do atlas.
2. Em `tests/unit/test_actor_sprite_atlas.gd`:
   - `COUNTS["ataque1"]` passa de 8 para 12;
   - o total de quadros (linhas 120 e 293) passa de 156 para **164**.
3. O `play_phases` e o `hero.gd` não mudam. O tempo do golpe, o impulso e o encadeamento do combo continuam os mesmos.
4. O `combat_sim_check.gd` não conta quadros. Ainda assim, precisa rodar de novo.
5. O ataque2 continua com 8 quadros e o ataque3 com 14.

## Entregas
- `gifs/ataque1_8_x_12_x_12rastro.gif` (velocidade real) e `gifs/ataque1_8_x_12_x_12rastro_lento4x.gif`: 8 quadros × 12 × 12 com rastro, frente e costas, a 1:1.
- `folha_e3_ataque1.png`.
- `fotos_e3_jogo_opengl3.png` e `fotos_e3_jogo_opengl3_angle.png`: no jogo, q2–q8, sem e com rastro.
- `atlas_a1_12/` e `atlas_a1_12_rastro/`: atlas de prova.
- `medida_pe_e3_ataque1.json`, `arco_ataque1_12.txt`, `parametros_ataque1_12.txt`.
- As fotos completas foram para E:\TIMERUSH-rascunhos-at\r6e3\fotos-completas\.

## O que não conferi
- A suíte com o atlas de prova. Ela vai falhar de propósito com 12 quadros até o PL mudar as fases e o teste. O arte_qc dos dois atlas de prova passou: 4 de 4.
- O GIF arredonda os tempos para 10 ms (mínimo de 20 ms). O erro é carregado para o quadro seguinte, então o total fica certo, mas q1 e q2 de 23 ms aparecem como 20–30 ms.
