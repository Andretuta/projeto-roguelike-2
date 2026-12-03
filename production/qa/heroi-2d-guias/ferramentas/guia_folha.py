# guia_folha.py - folha-guia de POSE do heroi 3D (cinza liso, 2 tons, contorno fino), para os ilustradores 2D desenharem por cima.
# uso: python -I guia_folha.py <render4x_dir> <anim> <vista_render: s|e|norte> <saida_png> <colunas> <linhas> <ordem_k: ex 0,1,2,...> [escala=1.3] [ground_y=350] [info=<info_e2.json>]
# Entrada: passes nor (normais no espaco da camera), toon (so alfa e cor da espada) e prof do render_g5i.py (4x = 1024 px por quadro de 256).
# Saida: folha 1536x1024, celulas iguais (1536/colunas x 1024/linhas), SEM texto; linha fina de chao e marca de pivo (x = centro da celula).
# Quadril recentrado no x do pivo em todos os quadros (boneco no lugar); mesma escala em todas as folhas (escala=1.3 vezes o quadro de 256 do jogo).
import sys, os, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R, ANIM, VISTA, OUT = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
COLS, ROWS = int(sys.argv[5]), int(sys.argv[6])
ORDEM = [int(x) for x in sys.argv[7].split(",")]
kv = dict(a.split("=", 1) for a in sys.argv[8:])
ESC = float(kv.get("escala", "1.3")); GY = int(kv.get("ground_y", "350"))
MARCA = [int(x) for x in kv.get("marca", "").split(",") if x != ""]     # posicoes (0..n-1 na folha) com marca de impacto
ANEL = kv.get("anel", "0") == "1"                                       # anel vermelho no pe de apoio (por OSSO: altura do pe no 3D)
LIMPOS = kv.get("limpos", ""); JSON_OUT = kv.get("json", ""); CICLO = kv.get("ciclo", "0") == "1"
BASE_NOME = kv.get("nome", ANIM) + "_" + kv.get("vista_nome", VISTA)
INFO = json.load(open(kv.get("info", os.path.join(R, "info_e2.json")), encoding="utf-8"))["e2"]["diag"][ANIM]
DIAG = {e["k"]: e for e in INFO if e["_dir"] == VISTA}
W, H = 1536, 1024
CW, CH = W // COLS, H // ROWS
LUZ = np.array([-0.45, 0.60, 0.66]); LUZ /= np.linalg.norm(LUZ)
BG = (216, 216, 216)
C_LUZ, C_SOMBRA = (154, 154, 154), (124, 124, 124)           # corpo: #9A9A9A (luz) e sombra
E_LUZ, E_SOMBRA = (206, 206, 206), (178, 178, 178)           # espada mais clara
TINTA = (40, 40, 46)

def quadro(k):
    base = f"{R}/{ANIM}_{VISTA}_{k:02d}"
    n = np.asarray(Image.open(base + "_nor.png").convert("RGBA")).astype(np.float32)
    t = np.asarray(Image.open(base + "_toon.png").convert("RGBA")).astype(np.float32)
    a = t[..., 3] > 128
    nv = n[..., :3] / 255.0 * 2 - 1
    nv /= np.maximum(np.linalg.norm(nv, axis=2, keepdims=True), 1e-4)
    d = (nv * LUZ).sum(2)
    # espada: pixels perto do segmento punho->ponta (px de 256) E de cor de lamina (ciano/branco azulado) ou cabo (dourado)
    e = DIAG[k]; p0 = np.array(e["punho_px"]); p1 = np.array(e["ponta_px"])
    yy, xx = np.mgrid[0:1024, 0:1024]; X = xx / 4.0; Y = yy / 4.0
    v = p1 - p0; L2 = max((v ** 2).sum(), 1e-6)
    u = np.clip(((X - p0[0]) * v[0] + (Y - p0[1]) * v[1]) / L2, -0.12, 1.02)
    dist = np.hypot(X - (p0[0] + u * v[0]), Y - (p0[1] + u * v[1]))
    r, g, b = t[..., 0], t[..., 1], t[..., 2]
    cor_esp = ((b - r) > 35) | (((r - b) > 70) & (g > 140))
    esp = a & (dist < 5.5) & cor_esp
    esp = np.asarray(Image.fromarray((esp * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 128
    esp &= a
    luz = d > 0.30
    img = np.zeros((1024, 1024, 3), np.float32)
    for m_esp in (False, True):
        for m_luz in (False, True):
            m = (esp == m_esp) & (luz == m_luz) & a
            img[m] = (E_LUZ if m_luz else E_SOMBRA) if m_esp else (C_LUZ if m_luz else C_SOMBRA)
    # linhas internas: descontinuidade das normais (separa braco/tronco/espada), finas
    gx = np.abs(np.diff(nv, axis=1, prepend=nv[:, :1])).sum(2); gy = np.abs(np.diff(nv, axis=0, prepend=nv[:1])).sum(2)
    borda_int = ((gx + gy) > 0.75) & a
    borda_int = np.asarray(Image.fromarray((borda_int * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 128
    img[borda_int & a] = (img[borda_int & a] * 0.45 + np.array(TINTA) * 0.55)
    rgba = np.dstack([img, a * 255]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    grow = im.split()[3].filter(ImageFilter.MaxFilter(11))
    tinta = Image.new("RGBA", im.size, TINTA + (255,)); tinta.putalpha(grow); tinta.alpha_composite(im)
    return tinta, e

def _zpe(e, l):
    return min(e["osso_%s_Foot" % l]["head_z"], e["osso_%s_Foot" % l]["tail_z"], e["osso_%s_ToeBase" % l]["head_z"], e["osso_%s_ToeBase" % l]["tail_z"])
def _bola(e, l):
    hx = e["osso_Hip"]["head_px"][0]; p = e["osso_%s_ToeBase" % l]["head_px"]
    return (p[0] - hx + 128.0, p[1])
CHAO = min(_zpe(DIAG[k], l) for k in ORDEM for l in ("L", "R"))
LIM_APOIO = 0.07
def apoio_de(k):
    a = [l for l in ("L", "R") if _zpe(DIAG[k], l) < CHAO + LIM_APOIO]
    if len(a) == 2:
        return "LR"
    return a[0] if a else "ar"
folha = Image.new("RGB", (W, H), BG)
rel = []
if LIMPOS:
    os.makedirs(LIMPOS, exist_ok=True)
for i, k in enumerate(ORDEM):
    im, e = quadro(k)
    hx = e["osso_Hip"]["head_px"][0]
    f = ESC / 4.0
    big = im.resize((int(round(1024 * f)), int(round(1024 * f))), Image.LANCZOS)
    # pivo do quadro de 256 = (128,224) -> (CW/2, GY); quadril deslocado para o x do pivo (no lugar)
    ox = int(round(CW / 2 - hx * ESC)); oy = int(round(GY - 224 * ESC))
    cel = Image.new("RGBA", (CW, CH), BG + (255,))
    c = ImageDraw.Draw(cel)
    c.line([(0, GY), (CW, GY)], fill=(150, 165, 200, 255), width=1)               # linha de chao
    cel.alpha_composite(big, (ox, oy)) if (ox >= 0 and oy >= 0) else cel.paste(big, (ox, oy), big)
    c = ImageDraw.Draw(cel)
    c.line([(CW // 2 - 7, GY), (CW // 2 + 7, GY)], fill=(30, 90, 255, 255), width=1)   # marca de pivo
    c.line([(CW // 2, GY - 7), (CW // 2, GY + 7)], fill=(30, 90, 255, 255), width=1)
    if ANEL:
        for l in ("L", "R"):
            if _zpe(e, l) < CHAO + LIM_APOIO:
                bx, by = _bola(e, l)
                cx, cy = CW / 2 + (bx - 128.0) * ESC, GY + (by - 224.0) * ESC
                c.ellipse([cx - 9, cy - 5, cx + 9, cy + 5], outline=(230, 30, 30, 255), width=2)
    if i in MARCA:
        c.rectangle([5, 5, 19, 19], fill=(255, 140, 0, 255), outline=(60, 30, 0, 255))      # quadro do impacto
    if LIMPOS:
        lim = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        peq = im.resize((256, 256), Image.LANCZOS)
        lim.alpha_composite(peq, (int(round(128 - hx)), 0)) if int(round(128 - hx)) >= 0 else lim.paste(peq, (int(round(128 - hx)), 0), peq)
        lim.save(os.path.join(LIMPOS, "%s_%02d.png" % (BASE_NOME, i + 1)))
    folha.paste(cel.convert("RGB"), ((i % COLS) * CW, (i // COLS) * CH))
    def zmin(nm):
        o = e.get("osso_" + nm)
        return min(o["head_z"], o["tail_z"]) if o else 9
    rel.append((i + 1, k, round(min(zmin("L_Foot"), zmin("L_ToeBase")), 3), round(min(zmin("R_Foot"), zmin("R_ToeBase")), 3)))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
folha.save(OUT)
if JSON_OUT:
    qs = []
    for i, k in enumerate(ORDEM):
        e = DIAG[k]
        qs.append({"quadro": i + 1, "k_render": k, "altura_pe_m": {"L": round(_zpe(e, "L") - CHAO, 3), "R": round(_zpe(e, "R") - CHAO, 3)},
                   "apoio": apoio_de(k), "bola_px": {"L": [round(v, 1) for v in _bola(e, "L")], "R": [round(v, 1) for v in _bola(e, "R")]},
                   "impacto": i in MARCA})
    recuo = []
    n = len(ORDEM)
    for i in range(n if CICLO else n - 1):
        j = (i + 1) % n
        for l in ("L", "R"):
            if l in qs[i]["apoio"] and l in qs[j]["apoio"]:
                a, b = qs[i]["bola_px"][l], qs[j]["bola_px"][l]
                recuo.append({"de": i + 1, "para": j + 1, "pe": l, "dx": round(b[0] - a[0], 1), "dy": round(b[1] - a[1], 1)})
    passos = []
    for l in ("L", "R"):
        seq = [q["quadro"] for q in qs if l in q["apoio"]]
        if seq:
            passos.append({"pe": l, "quadros_apoio": seq})
    json.dump({"anim": ANIM, "vista": VISTA, "ciclo": CICLO, "quadros": qs, "recuo_pe_apoio_px_por_quadro": recuo, "passos_apoio": passos,
               "nota": "apoio por altura do osso do pe (<7 cm do chao da vista); recuo = bola do pe, quadril fixo em x, px do quadro de 256"},
              open(JSON_OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("FOLHA_OK", OUT, folha.size, "celula", CW, CH, "escala", ESC)
for q, k, zl, zr in rel:
    print(f"  quadro {q} (k{k}) altura do pe L={zl} R={zr}  {'apoio L' if zl < 0.05 and zl <= zr else ('apoio R' if zr < 0.05 else 'no ar')}")
