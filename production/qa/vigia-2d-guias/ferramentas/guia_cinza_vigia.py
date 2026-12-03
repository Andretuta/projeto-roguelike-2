# -*- coding: utf-8 -*-
"""guia_cinza_vigia.py <pasta_render> <saida> <cfg.json> [anims=a,b]  -> quadros/<anim>_se_NN.png (512, cinza 2 tons, sem marcas), folha_<anim>_se.png (com marcas), pes_<anim>_se.json
Pe de apoio pelo OSSO (Pe_D/Pe_E do render): contato = tornozelo a <= 5 px do mais baixo do clipe e do outro pe no quadro; recuo = variacao de x do tornozelo entre quadros de contato."""
import sys, os, json
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
RS, S, CFGF = sys.argv[1].split(","), sys.argv[2], sys.argv[3]
kv = dict(a.split("=", 1) for a in sys.argv[4:])
cfg = json.load(open(CFGF, encoding="utf-8"))["anims"]
info = {}
for _r in RS:
    _f = os.path.join(_r, "info_vigia.json")
    if os.path.exists(_f):
        info.update(json.load(open(_f))["anims"])
def pasta(anim):
    return next((r for r in RS if os.path.exists(f"{r}/{anim}_se_00_nor.png") and anim in info), None)
os.makedirs(S + "/quadros", exist_ok=True)
LUZ = np.array([-0.45, 0.60, 0.66]); LUZ /= np.linalg.norm(LUZ)
PIV = (256, 468)
CLARO, ESCURO, TINTA = (176, 176, 172), (96, 96, 100), (34, 34, 40)
fonte = ImageFont.load_default()

def cinza(nor, toon):
    n = np.asarray(Image.open(nor).convert("RGBA")).astype(np.float32)
    a = np.asarray(Image.open(toon).convert("RGBA"))[..., 3].astype(np.float32) / 255.0
    nv = n[..., :3] / 255.0 * 2 - 1
    nv /= np.maximum(np.linalg.norm(nv, axis=2, keepdims=True), 1e-4)
    d = np.clip((nv * LUZ).sum(2), 0, 1)
    rgb = np.where((d >= 0.50)[..., None], np.array(CLARO, np.float32), np.array(ESCURO, np.float32))
    im = Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), "RGBA")
    borda = Image.new("RGBA", im.size, TINTA + (255,)); borda.putalpha(im.split()[3].filter(ImageFilter.MaxFilter(7)))
    borda.alpha_composite(im)
    return borda.resize((512, 512), Image.LANCZOS)

lista = kv["anims"].split(",") if "anims" in kv else list(cfg)
for anim in lista:
    n = len(cfg[anim]["frames"])
    R = pasta(anim)
    if R is None: continue
    ks = [k for k in range(n) if os.path.exists(f"{R}/{anim}_se_{k:02d}_nor.png")]
    if not ks: continue
    pes = {k: info[anim]["se"][f"pes_{k}"] for k in ks}
    ymax_clipe = max(max(pes[k][L]["tornozelo"]["y"] for L in "DE") for k in ks)
    rel = {"anim": anim, "clip": cfg[anim]["clip"], "frames_clipe": cfg[anim]["frames"], "quadros": {}}
    cols = min(4, len(ks)); linhas = (len(ks) + cols - 1) // cols
    folha = Image.new("RGB", (512 * cols, 512 * linhas), (232, 232, 228))
    for i, k in enumerate(ks):
        im = cinza(f"{R}/{anim}_se_{k:02d}_nor.png", f"{R}/{anim}_se_{k:02d}_toon.png")
        im.save(f"{S}/quadros/{anim}_se_{k:02d}.png")
        yD, yE = pes[k]["D"]["tornozelo"]["y"], pes[k]["E"]["tornozelo"]["y"]
        cont = {L: (pes[k][L]["tornozelo"]["y"] >= ymax_clipe - 5.0) for L in "DE"}
        apoio = "D" if yD > yE else "E"
        rel["quadros"][k] = {"quadro_clipe": cfg[anim]["frames"][k], "contato_D": cont["D"], "contato_E": cont["E"], "pe_de_apoio": apoio,
                             "tornozelo_D_px": [pes[k]["D"]["tornozelo"]["x"], yD], "tornozelo_E_px": [pes[k]["E"]["tornozelo"]["x"], yE]}
        cel = Image.new("RGBA", (512, 512), (232, 232, 228, 255)); cel.alpha_composite(im)
        c = ImageDraw.Draw(cel)
        c.line([(0, PIV[1]), (512, PIV[1])], fill=(120, 160, 220, 255), width=1)
        c.line([(PIV[0] - 8, PIV[1]), (PIV[0] + 8, PIV[1])], fill=(0, 90, 255, 255), width=1)
        c.line([(PIV[0], PIV[1] - 8), (PIV[0], PIV[1] + 8)], fill=(0, 90, 255, 255), width=1)
        for L in "DE":
            if cont[L]:
                x, y = pes[k][L]["tornozelo"]["x"], pes[k][L]["tornozelo"]["y"] + 14
                c.ellipse([x - 12, y - 6, x + 12, y + 6], outline=(230, 30, 30, 255) if L == apoio else (240, 150, 30, 255), width=2)
        c.text((6, 4), f"{anim} q{k} (clipe {cfg[anim]['frames'][k]})  apoio={apoio}", fill=(30, 30, 30, 255), font=fonte)
        folha.paste(cel.convert("RGB"), ((i % cols) * 512, (i // cols) * 512))
    # recuo do pe de apoio (px/quadro) entre quadros consecutivos com o mesmo pe em contato
    rec = []
    for a_, b_ in zip(ks[:-1], ks[1:]):
        L = rel["quadros"][a_]["pe_de_apoio"]
        if rel["quadros"][b_]["pe_de_apoio"] == L and rel["quadros"][a_]["contato_" + L] and rel["quadros"][b_]["contato_" + L]:
            rec.append(round(pes[b_][L]["tornozelo"]["x"] - pes[a_][L]["tornozelo"]["x"], 1))
    rel["recuo_pe_apoio_px_por_quadro_amostrado"] = rec
    folha.save(f"{S}/folha_{anim}_se.png")
    json.dump(rel, open(f"{S}/pes_{anim}_se.json", "w"), indent=1)
    print("GUIA_OK", anim, len(ks), "quadros")
