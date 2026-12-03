# Vigia - guias de pose cinza (prova-1) - SE, 512 px, pivô [256,468], chão y=468
Origem do movimento: clipes CC0 Quaternius (UAL1/UAL2) retargetados no rig v2 do Vigia (Blender, sem janela). 0 créditos. Nada oficial tocado.
- `folha_g_<anim>_se.png`: folha com marcas (linha de chão, cruz do pivô, anel vermelho = pé de apoio, laranja = outro pé em contato, legenda com o quadro do clipe).
- `quadros/<anim>_se_NN.png`: os mesmos quadros 512x512 sem marcas (cinza 2 tons + contorno), para decalcar.
- `pes_<anim>_se.json`: contato/pé de apoio/recuo por quadro. `guia_cfg.json`: quais quadros de qual clipe.
Animações: g_parado(4) g_andar_formal(8) g_andar_zumbi(8) g_aviso_a(4) g_golpe_a(6) g_golpe_b(7) g_golpe_b_rec(4) g_dano(6) g_morte(10).
Limites: retarget só por direção dos ossos (sem IK de mão/arma; pêndulo e lâminas seguem o antebraço); limites do rig não aplicados (braço/pêndulo podem atravessar corpo/chão); parado com inclinação do clipe reduzida a 50%; g_dano é um knockback completo (só q0-q2 servem de "levar golpe", q3-q5 já é no chão).
