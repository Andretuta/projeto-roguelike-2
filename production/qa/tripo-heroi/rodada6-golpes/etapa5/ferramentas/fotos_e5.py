#!/usr/bin/env python3
"""fotos_e5.py - prancha das fotos no jogo dos 3 acertos do combo, etapa 4 (oficial hoje) x etapa 5, frente e costas.
Colunas: para cada golpe, o quadro a 75% do arco e o do fim do arco (o acerto): ataque1 q5/q6, ataque2 q5/q6,
ataque3 q6/q7.
  python -I fotos_e4.py --sem <fotos etapa 4> --com <fotos etapa 5> --saida <png>"""
import argparse, json, os
from PIL import Image, ImageDraw
ap = argparse.ArgumentParser(); ap.add_argument("--sem", required=True); ap.add_argument("--com", required=True); ap.add_argument("--saida", required=True)
a = ap.parse_args()
COLS = [("ataque1", 2), ("ataque1", 6), ("ataque2", 5), ("ataque2", 6), ("ataque3", 6), ("ataque3", 7)]
W, H, S = 330, 360, 0.85  # foto em 1280x720; o pivô gravado está na tela de 1920x1080 (÷1,5)
cw, ch = int(W * S), int(H * S)
linhas = [(p, rot, d) for d in ("se", "ne") for p, rot in ((a.sem, "etapa 4"), (a.com, "etapa 5"))]
out = Image.new("RGB", (110 + cw * len(COLS), 40 + ch * len(linhas)), (22, 32, 58)); dr = ImageDraw.Draw(out)
drv = json.load(open(os.path.join(a.sem, "golpe_e4.json"), encoding="utf-8")).get("driver", "?")
dr.text((8, 6), f"etapa 4 x etapa 5 no jogo ({drv}): os 3 acertos do combo, 75% do arco e fim do arco; câmera de perto (zoom 2x), reduzido 0,85x; o corte do jogo aparece no chão", fill=(244, 234, 213))
for c, (an, k) in enumerate(COLS):
    dr.text((110 + c * cw + 4, 24), f"{an} q{k}" + ("  (acerto)" if (an, k) in (("ataque1", 6), ("ataque2", 6), ("ataque3", 7)) else ("  (armada)" if k == 2 else "  (75%)")), fill=(63, 224, 232))
for r, (p, rot, d) in enumerate(linhas):
    js = json.load(open(os.path.join(p, "golpe_e4.json"), encoding="utf-8"))
    recs = {(e["animacao"], e["quadro"]): e for e in js["lados"][d] if e.get("foto")}
    y0 = 40 + r * ch
    dr.text((6, y0 + ch // 2 - 10), rot, fill=(244, 234, 213)); dr.text((6, y0 + ch // 2 + 4), "frente se" if d == "se" else "costas ne", fill=(244, 234, 213))
    for c, key in enumerate(COLS):
        if key not in recs:
            continue
        e = recs[key]; px, py = e["pivo_tela_px"][0] / 1.5, e["pivo_tela_px"][1] / 1.5
        im = Image.open(os.path.join(p, e["foto"])).convert("RGB").crop((int(px - W / 2 + 20), int(py - H + 30), int(px + W / 2 + 20), int(py + 30)))
        out.paste(im.resize((cw, ch), Image.LANCZOS), (110 + c * cw, y0))
out.save(a.saida, optimize=True); print("FOTOS_E4_OK", a.saida)
