# Conserto: azul vivo na sombra quase preta ([2] Artista Técnico, 01/12/2026)

Defeito achado pelo chefe: no Tique 3D, os pixels quase pretos do cru (cor 11,12,22) saíam azul vivo (0,0,239) na tira a 1x.

- **Causa:** o reforço de nitidez (1,4 a 1,8) zerava o vermelho e o verde desses pixels e deixava um resto de azul. Depois, o piso de luz (L ≥ 30, `CLARO_MIN`) multiplicava o pixel inteiro até o brilho do piso, e esse resto virava azul cheio. A cor de ambiente não entrava nisso.
- **Conserto, em `tools/blender/boneco_3d_para_tiras.py`, função `acaba_quadro`:**
  - novo teto por canal, `TETO_CANAL = 4`;
  - a cor comum sobe ao piso igual a antes;
  - a cor que passaria de 4× o piso em um canal só (azul, vermelho ou magenta saturados) vira a cor da sombra do salão (`SOMBRA_COR`) na luz do piso, que dá (54,69,116).
  - A versão anterior está em `tools/blender/antigo/boneco_3d_para_tiras_antes_do_piso_sem_azul_2026-12-01.py.txt`.
- **Conferido no cru do Tique** (`E:\TIMERUSH-rascunhos-chefe\tripo-inimigos\tique_texto_v1\ajustado5\cru`), 5 direções × reforço 1,4 / 1,6 / 1,8:
  - pixels azuis vivos: de 180 para 0;
  - só mudam os pixels com defeito: 22 a 53 por direção, de cerca de 1.000 a 1.300;
  - o resto da tira sai idêntico;
  - `arte_qc`: 5 de 5 passam.
  - Antes e depois a 3x: `conserto_azul_tique_ne_antes_depois_3x.png`.
  - Tiras refeitas: `E:\TIMERUSH-rascunhos-at\conserto-azul\tiras_novas\`.
- **O herói não muda:** os renders do herói (`render_e4.py`, `render_casaco_e5.py`) não usam `acaba_quadro`.
- **Não conferido:** os outros inimigos, que não foram refeitos. Para refazer só o acabamento do Tique: `--cru <pasta cru> --so-acabamento 1`.
