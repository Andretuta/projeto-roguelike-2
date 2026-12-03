# -*- coding: utf-8 -*-
"""diag_detalhes.py - mede exatamente a haste da chave, o olho ambar, as garras e os pes no GLB do Tripo."""
import bpy, sys, os, json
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

print("=== BOUNDING BOX ===")
print("X:", P[:,0].min(), P[:,0].max())
print("Y:", P[:,1].min(), P[:,1].max())
print("Z:", P[:,2].min(), P[:,2].max())

# Pes (regiao baixa de pernas)
perna_mask = (P[:, 2] < 0.20) & (P[:, 0] > -0.30) & (P[:, 0] < 0.08)
print("Pes Z min/max:", P[perna_mask, 2].min(), P[perna_mask, 2].max(), "count:", int(perna_mask.sum()))
garra_mask = (P[:, 0] > 0.25) & (P[:, 2] < 0.20)
print("Garra Z min/max:", P[garra_mask, 2].min(), P[garra_mask, 2].max(), "count:", int(garra_mask.sum()))

# Olho: frente do barril (Y > 0.22, X perto de -0.115, Z entre 0.30 e 0.55)
frente = (P[:, 1] > 0.24) & (P[:, 0] > -0.25) & (P[:, 0] < 0.05) & (P[:, 2] > 0.28) & (P[:, 2] < 0.58)
print("=== FRENTE DO BARRIL (onde esta o olho) ===")
print("Vertices frente Y>0.24:", int(frente.sum()))
if frente.any():
    # Ordena por Y mais saliente (o olho e saliente na frente!)
    y_max_f = P[frente, 1].max()
    print("Y max na frente:", y_max_f)
    sal = frente & (P[:, 1] > y_max_f - 0.06)
    print("Salientes (Y > ymax-0.06):", int(sal.sum()),
          "X:", round(P[sal,0].min(),3), round(P[sal,0].max(),3),
          "Z:", round(P[sal,2].min(),3), round(P[sal,2].max(),3))
    print("RGB nos salientes: R", np.percentile(r[sal], [10,50,90]).round(3),
          "G", np.percentile(g[sal], [10,50,90]).round(3),
          "B", np.percentile(b[sal], [10,50,90]).round(3))
    # Procura pixels mais amarelos/ambar na frente
    ambar = frente & (r > 0.45) & (g > 0.22) & (b < 0.18) & (r - b > 0.30)
    print("Ambar (r>0.45, g>0.22, b<0.18, r-b>0.30) na frente:", int(ambar.sum()))
    if ambar.any():
        c_olho = P[ambar].mean(0)
        print("Centro olho ambar:", c_olho.round(4),
              "X:", P[ambar,0].min().round(3), P[ambar,0].max().round(3),
              "Y:", P[ambar,1].min().round(3), P[ambar,1].max().round(3),
              "Z:", P[ambar,2].min().round(3), P[ambar,2].max().round(3))
        print("RGB olho ambar p50:", np.median(col[ambar], axis=0).round(3), "max:", col[ambar].max(0).round(3))

# Chave: analisa o perfil fino da haste entre o colar e a placa
latao = (r > 0.45) & (g > 0.30) & (b < 0.30) & (r - b > 0.25) & (g / np.maximum(r, 1e-3) > 0.58)
K0 = latao & (P[:, 1] < -0.04) & (P[:, 2] > 0.45)
print("=== CHAVE (latao atras) ===")
print("K0 count:", int(K0.sum()), "Z min/max:", P[K0,2].min().round(3), P[K0,2].max().round(3))
# Perfil por fatia de Z na regiao da chave (Y < -0.04, X entre -0.25 e 0.12)
chave_box = (P[:, 1] < -0.04) & (P[:, 2] > 0.44) & (P[:, 0] > -0.30) & (P[:, 0] < 0.15)
# Calcula centro da haste na altura z=0.58..0.64 (onde fica o pino)
for z0 in np.arange(0.46, 0.80, 0.02):
    sl = chave_box & (P[:, 2] >= z0) & (P[:, 2] < z0 + 0.02)
    # exclui vertices dentro do barril
    corpo_n = np.linalg.norm((P - np.array((-0.115, 0.09, 0.40))) / np.array((0.205, 0.205, 0.245)), axis=1)
    sl = sl & (corpo_n > 1.07)
    if sl.sum():
        cx = P[sl, 0].mean(); cy = P[sl, 1].mean()
        dx = P[sl, 0].max() - P[sl, 0].min()
        dy = P[sl, 1].max() - P[sl, 1].min()
        print(f"z={z0:.2f}..{z0+0.02:.2f}: n={sl.sum():4d} mean=({cx:+.3f},{cy:+.3f}) spanX={dx:.3f} spanY={dy:.3f}")
