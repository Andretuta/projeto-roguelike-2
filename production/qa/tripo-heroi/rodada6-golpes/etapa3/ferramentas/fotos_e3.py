#!/usr/bin/env python3
"""fotos_e3.py - prancha das fotos no jogo do ataque1 de 12 quadros (q2-q8), sem e com rastro, se e ne.
  python -I fotos_e3.py --sem <pasta fotos> --com <pasta fotos> --saida <png>"""
import argparse, json, os
from PIL import Image, ImageDraw
ap = argparse.ArgumentParser(); ap.add_argument("--sem", required=True); ap.add_argument("--com", required=True); ap.add_argument("--saida", required=True)
a = ap.parse_args()
KS = list(range(2, 9)); W, H, S = 330, 360, 0.85  # foto em 1280x720; o pivô gravado está na tela de 1920x1080 (÷1,5)
cw, ch = int(W * S), int(H * S)
linhas = [(p, rot, d) for d in ("se", "ne") for p, rot in ((a.sem, "sem rastro"), (a.com, "com rastro"))]
out = Image.new("RGB", (110 + cw * len(KS), 24 + ch * len(linhas)), (22, 32, 58)); dr = ImageDraw.Draw(out)
dr.text((8, 6), "ataque1 12 quadros no jogo (tamanho do jogo, zoom 2x da câmera de perto, reduzido 0,85x; o corte do jogo aparece no chão); q3-q6 ativos", fill=(244, 234, 213))
for r, (p, rot, d) in enumerate(linhas):
    js = json.load(open(os.path.join(p, "arco_e3.json"), encoding="utf-8"))
    recs = {e["quadro"]: e for e in js["lados"][d] if e["animacao"] == "ataque1" and e.get("foto")}
    y0 = 24 + r * ch
    dr.text((6, y0 + ch // 2 - 10), rot, fill=(244, 234, 213)); dr.text((6, y0 + ch // 2 + 4), "frente se" if d == "se" else "costas ne", fill=(244, 234, 213))
    for c, k in enumerate(KS):
        if k not in recs: continue
        e = recs[k]; px, py = e["pivo_tela_px"][0] / 1.5, e["pivo_tela_px"][1] / 1.5
        im = Image.open(os.path.join(p, e["foto"])).convert("RGB").crop((int(px - W / 2 + 20), int(py - H + 30), int(px + W / 2 + 20), int(py + 30)))
        out.paste(im.resize((cw, ch), Image.LANCZOS), (110 + c * cw, y0))
        dr.text((110 + c * cw + 4, y0 + 4), f"q{k}" + (" ATIVO" if 3 <= k <= 6 else ""), fill=(63, 224, 232) if 3 <= k <= 6 else (244, 234, 213))
out.save(a.saida, optimize=True); print("FOTOS_E3_OK", a.saida)
