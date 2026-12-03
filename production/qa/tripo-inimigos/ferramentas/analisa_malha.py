# -*- coding: utf-8 -*-
"""Mede um GLB sem janela: ilhas da malha, fatias ao longo de Z (caixa, cor media).
Uso: blender -b --factory-startup --python analisa_malha.py -- <glb> [fatias]"""
import sys, json
import bpy, bmesh
import numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
n_f = int(a[1]) if len(a) > 1 else 25
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
obs = [o for o in bpy.data.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]
if len(obs) > 1: bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
bm.verts.ensure_lookup_table()
# ilhas
visto = set(); ilhas = []
for v in bm.verts:
    if v.index in visto: continue
    pilha = [v]; visto.add(v.index); comp = []
    while pilha:
        u = pilha.pop(); comp.append(u.co.copy())
        for e in u.link_edges:
            w = e.other_vert(u)
            if w.index not in visto: visto.add(w.index); pilha.append(w)
    P = np.array(comp)
    ilhas.append((len(comp), P.min(0).round(3).tolist(), P.max(0).round(3).tolist()))
ilhas.sort(key=lambda t: -t[0])
print("ILHAS", len(ilhas), json.dumps(ilhas[:12]))
# cor por vertice
img = next(i for i in bpy.data.images if i.size[0] > 0)
w, h = img.size; px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
uvl = bm.loops.layers.uv.active
co = []; cor = []
for f in bm.faces:
    for l in f.loops:
        u, v = l[uvl].uv
        cor.append(px[int(v % 1.0 * (h - 1)), int(u % 1.0 * (w - 1)), :3]); co.append(l.vert.co[:])
co = np.array(co); cor = np.array(cor)
zmin, zmax = co[:, 2].min(), co[:, 2].max()
for i in range(n_f):
    z0 = zmin + (zmax - zmin) * i / n_f; z1 = zmin + (zmax - zmin) * (i + 1) / n_f
    m = (co[:, 2] >= z0) & (co[:, 2] < z1)
    if not m.any(): continue
    c = co[m]; k = cor[m].mean(0)
    print("FATIA %2d z %.3f..%.3f  x %.3f..%.3f  y %.3f..%.3f  n %6d  cor %.2f %.2f %.2f" % (i, z0, z1, c[:,0].min(), c[:,0].max(), c[:,1].min(), c[:,1].max(), m.sum(), k[0], k[1], k[2]))
