# mede_recuo_corrida.py - recuo do pe de apoio por quadro na guia de corrida (px do quadro de 256, quadril fixo em x como na folha).
# uso: python -I mede_recuo_corrida.py <info_e2.json> <vista_render> [saida.json]
# alvo (design/heroi-2d-mais-movimento.md sec. 6): L 17,6 px em x | SE e NE 12,4 em x e 6,2 em y | S e N 8,8 em y; tolerancia 3 px, sem vai e vem; 3 quadros de apoio por passo.
import sys, json
info = json.load(open(sys.argv[1], encoding="utf-8")); V = sys.argv[2]
ALVO = {"e": (-17.6, 0.0), "se": (-12.4, -6.2), "ne": (-12.4, 6.2), "s": (0.0, -8.8), "norte": (0.0, 8.8)}
frames = {e["k"]: e for e in info["e2"]["diag"]["corrida"] if e["_dir"] == V}
def zmin(e, lado):
    return min(e["osso_%s_Foot" % lado]["head_z"], e["osso_%s_Foot" % lado]["tail_z"], e["osso_%s_ToeBase" % lado]["head_z"], e["osso_%s_ToeBase" % lado]["tail_z"])
def bola(e, lado):
    hx = e["osso_Hip"]["head_px"][0]; p = e["osso_%s_ToeBase" % lado]["head_px"]
    return (p[0] - hx + 128.0, p[1])
N = len(frames); res = {"vista": V, "alvo": ALVO[V], "passos": []}
for lado in ("L", "R"):
    chao = min(zmin(frames[k], l2) for k in range(N) for l2 in ("L", "R"))   # chao da vista = menor altura de pe em todos os quadros
    ap = [k for k in range(N) if zmin(frames[k], lado) < chao + 0.07]
    # corre ciclica: acha a corrida contigua (com volta N-1 -> 0)
    ini = [k for k in ap if (k - 1) % N not in ap]
    for i0 in ini:
        seq = [i0]
        while (seq[-1] + 1) % N in ap and len(seq) < N: seq.append((seq[-1] + 1) % N)
        pts = [bola(frames[k], lado) for k in seq]
        d = [(round(pts[i + 1][0] - pts[i][0], 1), round(pts[i + 1][1] - pts[i][1], 1)) for i in range(len(pts) - 1)]
        res["passos"].append({"pe": lado, "quadros_apoio": [k + 1 for k in seq], "n_apoio": len(seq), "recuo_por_quadro_xy": d})
ok = True
for p in res["passos"]:
    for dx, dy in p["recuo_por_quadro_xy"]:
        ax, ay = ALVO[V]
        if abs(abs(dx) - abs(ax)) > 3 or abs(abs(dy) - abs(ay)) > 3 or (ax and dx * ax < 0) or (ay and dy * ay < 0): ok = False
    if p["n_apoio"] != 3: ok = False
res["dentro_de_3px"] = ok
print(json.dumps(res, ensure_ascii=False))
if len(sys.argv) > 3: json.dump(res, open(sys.argv[3], "w"), ensure_ascii=False, indent=1)
