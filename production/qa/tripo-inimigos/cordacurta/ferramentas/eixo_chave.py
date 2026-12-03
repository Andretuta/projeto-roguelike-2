# -*- coding: utf-8 -*-
"""eixo_chave.py - Blender -b: mede placa, haste e colar da chave (latao) para achar o eixo de giro. blender -b --python este.py -- <glb_tripo>"""
import bpy, sys
import numpy as np
glb = sys.argv[sys.argv.index("--")+1]
bpy.ops.import_scene.gltf(filepath=glb)
m = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices)); me = m.data
P = np.array([(m.matrix_world @ v.co)[:] for v in me.vertices]); N = len(P)
img = [i for i in bpy.data.images if i.size[0] > 100][0]; W, H = img.size
px = np.array(img.pixels[:]).reshape(H, W, 4); uv = me.uv_layers.active.data
col = np.zeros((N, 3)); cnt = np.zeros(N)
for l in me.loops:
    u = uv[l.index].uv; col[l.vertex_index] += px[int(u.y*(H-1)) % H, int(u.x*(W-1)) % W, :3]; cnt[l.vertex_index] += 1
col /= np.maximum(cnt, 1)[:, None]
r, g, b = col[:, 0], col[:, 1], col[:, 2]
lat = (r > 0.5) & (g > 0.35) & (b < 0.35) & (r-b > 0.3) & (g/np.maximum(r, 1e-3) > 0.62) & (P[:, 1] < -0.04) & (P[:, 2] > 0.45)
def pca(X):
    c = X.mean(0); u, s, vt = np.linalg.svd(X-c, full_matrices=False); return c, vt, s/np.sqrt(len(X))
for nome, sel in {"todo": lat, "z>0.62": lat & (P[:, 2] > 0.62), "z>0.66": lat & (P[:, 2] > 0.66), "z<0.58": lat & (P[:, 2] < 0.58), "0.56-0.64": lat & (P[:, 2] > 0.56) & (P[:, 2] < 0.64)}.items():
    c, vt, s = pca(P[sel]); print(nome, sel.sum(), "c", c.round(3), "eixo_fino", vt[2].round(3), "mid", vt[1].round(3), "maior", vt[0].round(3), "s", s.round(3))
# histograma por z do latao
for z0 in np.arange(0.45, 0.80, 0.03):
    s = lat & (P[:, 2] >= z0) & (P[:, 2] < z0+0.03)
    if s.sum(): print("z %.2f n %d  y [%.3f %.3f] x [%.3f %.3f]" % (z0, s.sum(), P[s, 1].min(), P[s, 1].max(), P[s, 0].min(), P[s, 0].max()))
