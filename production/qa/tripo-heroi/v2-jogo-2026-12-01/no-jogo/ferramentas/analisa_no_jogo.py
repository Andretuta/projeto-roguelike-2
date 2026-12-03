#!/usr/bin/env python3
"""analisa_no_jogo.py - pranchas hoje x v2 das fotos no jogo e as medidas ([2] Artista Técnico, 01/12/2026).

Medidas (as mesmas da etapa 5, agora hoje x v2):
- pé: linha mais baixa com pixel opaco perto da coluna do pivô, em px do quadro (pivô em y 224), por animação;
- altura: topo da cabeça acima do pivô no parado, em px da tela a zoom 1 (escala do sprite no jogo);
- quadro do acerto: quadros com o golpe ativo no jogo, por golpe;
- espada x golpe: no 1o quadro ativo de cada golpe, a ponta (pixel opaco mais longe do pivô na direção do golpe,
  na tela, com o espelho do sprite) contra o alcance do golpe nessa direção (alcance x 50,6 px por U na diagonal);
- memória de texturas na sala (monitor do Godot).

  python -I analisa_no_jogo.py --fotos <pasta com hoje_* e v2_*> --hoje-atlas <dir> --v2-atlas <dir> --saida <dir>
"""
import argparse
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("--fotos", required=True)
ap.add_argument("--hoje-atlas", required=True)
ap.add_argument("--v2-atlas", required=True)
ap.add_argument("--v3-atlas")  # opcional: rodada 3 (pastas v3_*); gera pranchas hoje/v2/v3 com sufixo _r3
ap.add_argument("--saida", required=True)
a = ap.parse_args()
os.makedirs(a.saida, exist_ok=True)
U_DIAG = math.hypot(45.2548, 22.6274)  # px de tela por U na direção do golpe (gx ou gy)


def carrega_atlas(d):
    meta = json.load(open(os.path.join(d, "char_heroi_atlas_unico.json"), encoding="utf-8"))
    img = np.asarray(Image.open(os.path.join(d, "char_heroi_atlas_unico.png")).convert("RGBA"))
    return meta, img


def quadro(meta, img, anim, lado, k):
    """Quadro de 256 x 256 com o recorte no lugar (pivô em 128, 224)."""
    r = meta["animations"][anim][lado][k]
    f = np.zeros((256, 256), bool)
    al = img[r["y"]:r["y"] + r["h"], r["x"]:r["x"] + r["w"], 3] > 128
    f[r["oy"]:r["oy"] + r["h"], r["ox"]:r["ox"] + r["w"]] = al
    return f


def pe(f):
    cols = f[:, 128 - 40:128 + 40]
    ys = np.nonzero(cols.any(1))[0]
    return int(ys.max()) - 224 if len(ys) else None


def topo(f):
    ys = np.nonzero(f.any(1))[0]
    return 224 - int(ys.min()) if len(ys) else None


def ponta(f, d_tela, flip):
    ys, xs = np.nonzero(f)
    x = xs - 128.0
    if flip:
        x = -x
    y = ys - 224.0
    p = x * d_tela[0] + y * d_tela[1]
    i = int(np.argmax(p))
    return float(p[i]), (float(x[i]), float(y[i]))


atlas = {"hoje": carrega_atlas(a.hoje_atlas), "v2": carrega_atlas(a.v2_atlas)}
VERS = ["hoje", "v2"]
SUF = ""
if a.v3_atlas:
    atlas["v3"] = carrega_atlas(a.v3_atlas)
    VERS.append("v3")
    SUF = "_r3"
med = {"pe_px": {}, "altura_tela_px": {}, "acerto": {}, "espada_x_golpe": {}, "memoria": {}}
for ver, (meta, img) in atlas.items():
    for lado in ("se", "ne"):
        for anim in ("idle", "corrida", "ataque1", "ataque2", "ataque3", "esquiva", "morte"):
            vals = [pe(quadro(meta, img, anim, lado, k)) for k in range(len(meta["animations"][anim][lado]))]
            vals = [v for v in vals if v is not None]
            med["pe_px"].setdefault(f"{anim}_{lado}", {})[ver] = [min(vals), max(vals)]
for pasta in sorted(os.listdir(a.fotos)):
    js = os.path.join(a.fotos, pasta, "heroi_jogo.json")
    if not os.path.exists(js):
        continue
    ver, drv_cam_lado = pasta.split("_", 1)
    d = json.load(open(js, encoding="utf-8"))
    lado = d["lado"]
    meta, img = atlas[ver]
    med["memoria"][pasta] = {"texturas_mb": d["memoria_texturas_mb"], "video_mb": d["memoria_video_mb"],
                             "textura_heroi": d.get("textura_heroi")}
    fotos = d["fotos"]
    parado = [e for e in fotos if e["fase"] == "parado"]
    if parado and not d["perto"]:
        e = parado[0]
        f = quadro(meta, img, "idle", lado, max(e["quadro"], 0))
        esc = e["escala_tela"] * abs(e["sprite_escala"][1])
        med["altura_tela_px"][pasta] = round(topo(f) * esc, 1)
    if d["perto"] or "opengl3_angle" in pasta:
        continue
    for fase in ("combo", "especial"):
        for anim in ("ataque1", "ataque2", "ataque3"):
            at = [e for e in fotos if e["fase"] == fase and e["animacao"] == anim and e["golpe_ativo"]]
            if not at:
                continue
            nome = f"{fase}:{anim}_{lado}"
            med["acerto"].setdefault(nome, {})[ver] = [e["quadro"] for e in at]
            e = at[0]
            g = e.get("golpe", {})
            dg = g.get("direcao", [1, 0])
            dt = np.array([(dg[0] - dg[1]) * 45.2548, (dg[0] + dg[1]) * 22.6274])
            dt = dt / np.linalg.norm(dt)
            p, q = ponta(quadro(meta, img, anim, lado, e["quadro"]), dt, e["flip_h"])
            esc = e["escala_tela"] * abs(e["sprite_escala"][1])
            alc = g.get("alcance_u", 0) * U_DIAG
            med["espada_x_golpe"].setdefault(nome, {})[ver] = {
                "quadro": e["quadro"], "ponta_px": round(p * esc, 1), "alcance_px": round(alc, 1),
                "ponta_sobre_alcance": round(p * esc / max(alc, 1e-6), 3) if alc else None}
json.dump(med, open(os.path.join(a.saida, f"medidas_no_jogo{SUF}.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)

# pranchas: por driver e câmera, linhas hoje/v2 x frente/costas, colunas das ações
COLS = [("parado", "idle", None), ("corrida", "corrida", 2), ("combo", "ataque1", "acerto"), ("combo", "ataque2", "acerto"),
        ("combo", "ataque3", "acerto"), ("especial", "ataque3", "acerto"), ("esquiva", "esquiva", 2),
        ("hora_parada", "idle", None), ("queda", "morte", 5), ("queda", "morte", 10), ("queda", "morte", 14)]
for drv in ("opengl3", "opengl3_angle"):
    for cam in ("normal", "perto"):
        W, H = (300, 330) if cam == "normal" else (560, 620)
        S = 1.0 if cam == "normal" else 0.55
        cw, ch = int(W * S), int(H * S)
        out = Image.new("RGB", (120 + cw * len(COLS), 44 + ch * 2 * len(VERS)), (22, 32, 58))
        dr = ImageDraw.Draw(out)
        dr.text((8, 6), f"herói hoje x v2 no jogo, sala casa_pesos_1, {drv}, câmera {cam}"
                + (" (zoom 2, reduzido 0,55x)" if cam == "perto" else " (zoom 1, 1:1)"), fill=(244, 234, 213))
        for c, (fase, anim, k) in enumerate(COLS):
            dr.text((120 + c * cw + 4, 26), f"{fase}" + ("" if k is None else f" {anim} {k if k != 'acerto' else 'acerto'}"),
                    fill=(63, 224, 232))
        for r, (ver, lado) in enumerate([(v, l) for l in ("se", "ne") for v in VERS]):
            pasta = os.path.join(a.fotos, f"{ver}_{drv}_{cam}_{lado}")
            js = os.path.join(pasta, "heroi_jogo.json")
            y0 = 44 + r * ch
            dr.text((6, y0 + ch // 2 - 10), ver, fill=(244, 234, 213))
            dr.text((6, y0 + ch // 2 + 6), "frente se" if lado == "se" else "costas ne", fill=(244, 234, 213))
            if not os.path.exists(js):
                continue
            fotos = json.load(open(js, encoding="utf-8"))["fotos"]
            for c, (fase, anim, k) in enumerate(COLS):
                cand = [e for e in fotos if e["fase"] == fase and (e["animacao"] == anim or fase in ("parado", "hora_parada"))]
                if k == "acerto":
                    cand = [e for e in cand if e["golpe_ativo"]][:1]
                elif k is not None:
                    cand = [e for e in cand if e["quadro"] == k]
                if not cand:
                    continue
                e = cand[0]
                px, py = e["pivo_tela_px"]
                im = Image.open(os.path.join(pasta, e["foto"])).convert("RGB")
                f = im.width / 1920.0  # pivo_tela_px vem na tela-base 1920x1080; a foto e 1280x720
                px, py = px * f, py * f
                box = (int(px - W * f / 2 + 20 * f), int(py - H * f * 0.78), int(px + W * f / 2 + 20 * f), int(py + H * f * 0.22))
                out.paste(im.crop(box).resize((cw, ch), Image.LANCZOS), (120 + c * cw, y0))
        out.save(os.path.join(a.saida, f"lado_a_lado{SUF}_{drv}_{cam}.png"), optimize=True)
print(json.dumps(med, ensure_ascii=False)[:3000])
