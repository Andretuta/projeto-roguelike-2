# Prova-1 da folha-guia de pose (heroi 3D em cinza, para o 2D desenhar por cima) - 02/12
- `folha_corrida.png`: corrida em S, L (e) e N, 10 quadros cada; cinza liso (luz de cima-esquerda), linha azul = chao, cruz azul = pivo [128,224], anel vermelho = pe de apoio.
- `quadros/corrida_<vista>_NN.png`: os 30 quadros 256x256 RGBA, so cinza (sem marcas), mesmo enquadramento do jogo, prontos para por como camada de baixo.
- Refazer: `render_guia.ps1` (render 4x no E: + `guia_cinza.py`). Outras vistas/quadros: `-Dirs se,ne,s,e,norte`, `-Anims`, `-N`. Sem Tripo, sem Mixamo no projeto (a corrida e o clipe do proprio heroi).
- Imperfeito: o pe de apoio e achado pela imagem (ponto mais baixo da silhueta sem a lamina), nao pelo osso; na vista L marca a espada/guarda em q0, q3, q5, q9. Pivo e chao assumem o mesmo enquadramento do render do jogo (sem o ajuste vertical do pos_r3).
- Nao conferido: esquiva e golpes em cinza (so a corrida foi renderizada); contagem de quadros da corrida e 10, como no jogo.
