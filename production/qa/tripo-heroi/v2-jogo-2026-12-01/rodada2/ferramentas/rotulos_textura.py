# -*- coding: utf-8 -*-
"""rotulos_textura.py - pinta, no espaco UV da textura, o que cada texel e no corpo 3D (para retocar a textura
por regiao sem IA). Para cada triangulo da malha (pose de descanso) grava: regiao (osso dominante), centro 3D e
normal. Saida: <saida>.npz com reg (uint8), cx, cy, cz, nx, ny (float16), em 2048x2048 (origem em baixo, como o UV).

Regioes: 0 nada, 1 cabeca (Head/Neck), 2 mao e dedos, 3 antebraco/braco, 4 tronco/casaco, 5 pernas/botas, 6 cinto.
Uso: blender -b --factory-startup --python rotulos_textura.py -- <glb> <saida.npz>"""
import os, sys
import bpy
import numpy as np

a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(a[0]))
ob = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
me = ob.data
nv = len(me.vertices)
co = np.zeros(nv * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
nomes = [g.name for g in ob.vertex_groups]


def regiao_do_osso(n):
    if n.startswith("Head") or "Neck" in n: return 1
    if any(k in n for k in ("Hand", "Thumb", "Index", "Mid", "Ring", "Pinky")): return 2
    if any(k in n for k in ("Forearm", "Upperarm", "Elbow", "Clavicle")): return 3
    if any(k in n for k in ("Thigh", "Calf", "Foot", "Toe", "Knee")): return 5
    return 4


reg_osso = np.array([regiao_do_osso(n) for n in nomes], np.uint8)
W = np.zeros((nv, len(nomes)), np.float32)
for v in me.vertices:
    for g in v.groups: W[v.index, g.group] = g.weight
# peso por regiao por vertice
RW = np.zeros((nv, 7), np.float32)
for r in range(1, 7):
    cols = np.where(reg_osso == r)[0]
    if len(cols): RW[:, r] = W[:, cols].sum(1)

me.calc_loop_triangles()
nt = len(me.loop_triangles)
tv = np.zeros(nt * 3, np.int32); me.loop_triangles.foreach_get("vertices", tv); tv = tv.reshape(-1, 3)
tl = np.zeros(nt * 3, np.int32); me.loop_triangles.foreach_get("loops", tl); tl = tl.reshape(-1, 3)
uvl = np.zeros(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uvl); uvl = uvl.reshape(-1, 2)
N = 2048
reg = np.zeros((N, N), np.uint8)
C = np.zeros((N, N, 5), np.float16)
tri_uv = uvl[tl]  # nt,3,2
tri_co = co[tv]   # nt,3,3
cen = tri_co.mean(1)
nor = np.cross(tri_co[:, 1] - tri_co[:, 0], tri_co[:, 2] - tri_co[:, 0])
nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-12)
rw_t = RW[tv].mean(1)
reg_t = rw_t.argmax(1).astype(np.uint8)
# cinto: cor e posicao decidem depois; aqui so o osso
for t in range(nt):
    p = tri_uv[t] * N
    x0 = int(max(np.floor(p[:, 0].min()) - 1, 0)); x1 = int(min(np.ceil(p[:, 0].max()) + 1, N - 1))
    y0 = int(max(np.floor(p[:, 1].min()) - 1, 0)); y1 = int(min(np.ceil(p[:, 1].max()) + 1, N - 1))
    if x1 < x0 or y1 < y0: continue
    xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
    d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
    if abs(d) < 1e-9: continue
    l1 = ((p[1, 1] - p[2, 1]) * (xs - p[2, 0]) + (p[2, 0] - p[1, 0]) * (ys - p[2, 1])) / d
    l2 = ((p[2, 1] - p[0, 1]) * (xs - p[2, 0]) + (p[0, 0] - p[2, 0]) * (ys - p[2, 1])) / d
    l3 = 1 - l1 - l2
    m = (l1 >= -0.02) & (l2 >= -0.02) & (l3 >= -0.02)
    if not m.any(): continue
    sl = (slice(y0, y1 + 1), slice(x0, x1 + 1))
    reg[sl][m] = reg_t[t]
    C[sl][m] = np.array([cen[t, 0], cen[t, 1], cen[t, 2], nor[t, 0], nor[t, 1]], np.float16)
cobertos = int((reg > 0).sum())
np.savez_compressed(a[1], reg=reg, cx=C[..., 0], cy=C[..., 1], cz=C[..., 2], nx=C[..., 3], ny=C[..., 4])
print("ROTULOS_OK cobertura", cobertos, "de", N * N, {int(k): int((reg == k).sum()) for k in range(7)})
