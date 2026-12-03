# -*- coding: utf-8 -*-
"""diag_chave_eixo.py - acha o centro e eixo exatos do pino cilindrico da chave e o angulo do colar."""
import bpy, sys, os
import numpy as np

GLB = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
bpy.ops.import_scene.gltf(filepath=GLB)
m = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
me = m.data
P = np.array([(m.matrix_world @ v.co)[:] for v in me.vertices])
N = len(P)

img = [i for i in bpy.data.images if i.size[0] > 100][0]
Wd, Hd = img.size
px = np.array(img.pixels[:]).reshape(Hd, Wd, 4)
uv = me.uv_layers.active.data
col = np.zeros((N, 3)); cnt = np.zeros(N)
for l in me.loops:
    u = uv[l.index].uv
    col[l.vertex_index] += px[int(u.y * (Hd - 1)) % Hd, int(u.x * (Wd - 1)) % Wd, :3]
    cnt[l.vertex_index] += 1
col /= np.maximum(cnt, 1)[:, None]
r, g, b = col[:, 0], col[:, 1], col[:, 2]

corpo_n = np.linalg.norm((P - np.array((-0.115, 0.09, 0.40))) / np.array((0.205, 0.205, 0.245)), axis=1)
latao = (r > 0.42) & (g > 0.28) & (b < 0.28) & (r - b > 0.22) & (g / np.maximum(r, 1e-3) > 0.56)
K0 = latao & (P[:, 1] < -0.04) & (P[:, 2] > 0.45)

# Flood fill a partir de K0 fora do barril
_ch = {}
gid = np.array([_ch.setdefault(tuple(np.round(p, 4)), len(_ch)) for p in P])
NG = len(_ch)
_adj = [set() for _ in range(NG)]
for e in me.edges:
    a_, b_ = gid[e.vertices[0]], gid[e.vertices[1]]
    if a_ != b_:
        _adj[a_].add(b_); _adj[b_].add(a_)
Kg = np.bincount(gid, weights=K0.astype(float), minlength=NG) > 0
pode = (corpo_n > 1.04) & (P[:, 1] < -0.01) & (P[:, 2] > 0.44)
podeg = np.bincount(gid, weights=pode.astype(float), minlength=NG) > 0
vis = Kg.copy(); fila = list(np.where(Kg)[0])
while fila:
    x_ = fila.pop()
    for y_ in _adj[x_]:
        if not vis[y_] and podeg[y_]:
            vis[y_] = True; fila.append(y_)
K = vis[gid]
PK = P[K]

# Testa varios eixos no plano YZ inclinados para tras (y negativo, z positivo)
# Olhando a foto chave_spin_lado.png, o pino aponta para tras (-Y) e cima (+Z) em ~35-45 graus da vertical!
for ang in range(15, 55, 5):
    rad = np.radians(ang)
    ax = np.array([0.0, -np.sin(rad), np.cos(rad)])
    # origem aproximada no centro da base da chave
    c0 = PK.mean(0)
    t = (PK - c0) @ ax
    # para cada fatia fina de t, mede o diametro (max dist ao centroide da fatia)
    mins = []
    for t0 in np.arange(t.min(), t.max(), 0.012):
        sl = (t >= t0) & (t < t0 + 0.012)
        if sl.sum() < 20: continue
        pts = PK[sl]
        # projeta perpendicular ao eixo
        perp = pts - np.outer((pts - c0) @ ax, ax)
        med = perp.mean(0)
        rad95 = np.percentile(np.linalg.norm(perp - med, axis=1), 95)
        mins.append((rad95, t0, int(sl.sum()), pts.mean(0)))
    # pega a fatia com MENOR raio (o pescoco do pino!)
    # mas exclui as pontas extremas (t muito perto de min ou max)
    meio = [x for x in mins if x[1] > t.min() + 0.04 and x[1] < t.max() - 0.08]
    if meio:
        best = min(meio, key=lambda x: x[0])
        print(f"ang={ang:2d} deg: melhor pescoco r95={best[0]:.4f} em t={best[1]:+.3f} n={best[2]} centro={best[3].round(4)}")

# Imprime perfil detalhado para o melhor angulo (vamos testar 35 e 40)
for ang in (30, 35, 40, 45):
    rad = np.radians(ang)
    ax = np.array([0.0, -np.sin(rad), np.cos(rad)])
    # usa um ponto fixo c0 = (-0.07, -0.17, 0.56)
    c0 = np.array([-0.07, -0.17, 0.56])
    t = (PK - c0) @ ax
    print(f"\n--- PERFIL ang={ang} deg ---")
    for t0 in np.arange(-0.12, 0.26, 0.015):
        sl = (t >= t0) & (t < t0 + 0.015)
        if sl.sum() < 10: continue
        pts = PK[sl]
        perp = pts - np.outer((pts - c0) @ ax, ax)
        med = perp.mean(0)
        r50 = np.percentile(np.linalg.norm(perp - med, axis=1), 50)
        r95 = np.percentile(np.linalg.norm(perp - med, axis=1), 95)
        print(f"  t={t0:+.3f}: n={sl.sum():4d} ctr={pts.mean(0).round(3)} r50={r50:.3f} r95={r95:.3f}")
