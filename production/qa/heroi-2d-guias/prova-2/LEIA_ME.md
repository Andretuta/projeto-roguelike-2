# Prova-2: guias de pose do herói com clipes Quaternius UAL1/UAL2 (CC0) — 02/12/2026
Boneco 3D do herói em cinza, mesma câmera de jogo (olhar de cima 30°), quadro 256, pivô [128,224], linha do chão azul, cruz = pivô.
Anel vermelho = pé de apoio **medido pelo OSSO** (altura do pé < 7 cm do chão da vista), não pela imagem. Quadrado laranja = quadro do golpe (impacto).
Cada animação tem uma pasta, e dentro: `folha_<anim>_<s|se|l|ne|n>.png` (marcada, escala 1,3), `quadros/` (256×256 limpos, sem marcas) e `<anim>_<vista>.json` (quadro de contato de cada pé, pé de apoio por quadro, recuo do pé de apoio em px/quadro).
Vistas: s, se, l (L; O = espelho), ne, n. Tudo no lugar (sem andar). Rascunhos pesados no E: (`E:\TIMERUSH-rascunhos-anim3d\guias\prova2\`).

| Pasta | Clipe UAL | Quadros | Observação |
|---|---|---|---|
| `corrida_jog` | Jog_Fwd_Loop | 10, ciclo fechado | |
| `corrida_sprint` | Sprint_Loop | 10, ciclo fechado | |
| `idle_sword_idle` | Sword_Idle | 6, ciclo | quase parado (só respiração), postura de guarda agachada |
| `ataque1_regular_a` | Sword_Regular_A + _Rec | 6 | impacto = quadro 4; recuperação do _Rec |
| `ataque2_regular_b` | Sword_Regular_B + _Rec | 6 | impacto = quadro 4 |
| `ataque3_regular_c` | Sword_Regular_C | 8 | impacto = quadro 5 |
| `badalada_heavy_combo` | Sword_Heavy_Combo (último golpe) | 6 | impacto = quadro 4 |
| `badalada_spell_shoot` | Spell_Simple_Shoot | 6 | sem espada na pose; espada fica relaxada |
| `esquiva_roll` | Roll | 6 | |
| `esquiva_sword_dash` | Sword_Dash | 6 | |
| `dano_hit_chest` | Hit_Chest | 3 (folha 3×2) | |
| `morte_death01` | Death01 | 10 | quadros 6–10 = corpo deitado parado (o clipe termina ali) |

## Corrida: qual está mais perto da passada pedida?
Recuo do pé de apoio por quadro (px), alvo da spec: L 17,6; SE e NE (12,4; 6,2); S e N 8,8.
| Vista | Alvo | Jog | Sprint |
|---|---|---|---|
| L | 17,6 | −45 | −49 |
| SE | (12,4; 6,2) | (−31,5; −22) | (−35; −18) |
| NE | (12,4; 6,2) | (−32; +9,5) | (−35; +17) |
| S | 8,8 | −29 | −25 |
| N | 8,8 | +16 | +24 |
**O Jog está mais perto** em L, SE, NE e N; o Sprint só em S. **Nenhum cumpre a spec**: os dois têm só 2 quadros de apoio por pé (padrão `.LL...RR..`, não 3) e o recuo por quadro é 2 a 3× maior que o alvo (passada longa demais para 10 quadros). Servem para pose e ritmo; para o recuo do pé valem as guias do método anterior (`assets/art/concept/guias-pose-2d/guia_heroi_corrida_*_1536x1024.png`, dentro de ±0,1 px do alvo).

## O que ficou imperfeito
- **Espada nos clipes sem espada** (Roll, Sword_Dash em parte, Death01, Hit_Chest, Spell_Simple_Shoot): o UAL não tem pegada de espada; a espada fica presa na mão direita numa direção relaxada fixa (ponta para baixo). Na rolada e na morte a ponta passa do chão e é cortada pela borda do quadro 256. Para o desenho, ignorar a espada nesses quadros e desenhá-la na mão.
- **Tudo no lugar**: o deslocamento do chão (rolada, dash, queda) foi perdido de propósito. Quem for animar no jogo move o corpo.
- Pé esquerdo e direito ficam ~12 px de altura de tela diferentes por causa do olhar de 30° (normal, não é erro de apoio).
- Proporção do boneco 3D (Tripo) ≠ proporção 2D nova: o guia dá só pose e ritmo.
- Idle do Sword_Idle é quase estático e de guarda agachada; difere do idle de pé do herói. Se quiserem mais vida, a guia anterior de idle (`guia_heroi_idle_*`) continua válida.

## O que não foi conferido
Retarget olhado só nas folhas de L (ataque1, ataque3, Badalada Heavy, rolada, morte, corrida) e S (idle); as demais vistas e folhas saíram pelo mesmo processo sem erro, mas não foram vistas uma a uma. Impacto dos golpes escolhido por tempo do clipe, não por teste de acerto. Nada foi testado no jogo.
Licença: clipes CC0 (Quaternius); nenhuma pasta oficial (`assets/art/characters`) foi tocada; sem créditos gastos.
