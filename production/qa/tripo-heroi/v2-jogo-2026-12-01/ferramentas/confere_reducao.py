# -*- coding: utf-8 -*-
"""Confere a malha reduzida contra a original: pesos (osso dominante, soma, influencias), UV/textura (cor amostrada
no UV do vertice mais proximo) e buracos (arestas abertas). Uso:
blender -b --factory-startup --python confere_reducao.py -- <glb_original> <glb_reduzido> <saida.json>"""
import json, os, sys
import bpy, bmesh
import numpy as np
from mathutils import kdtree

a = sys.argv[sys.argv.index("--") + 1:]


def carrega(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(path))
    ob = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
    return ob


def dados(ob):
    me = ob.data
    n = len(me.vertices)
    co = np.zeros(n * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    names = [g.name for g in ob.vertex_groups]
    W = np.zeros((n, len(names)), np.float32)
    for v in me.vertices:
        for g in v.groups:
            W[v.index, g.group] = g.weight
    uv = me.uv_layers.active.data
    loop_v = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", loop_v)
    uvs = np.zeros(len(me.loops) * 2, np.float32); uv.foreach_get("uv", uvs); uvs = uvs.reshape(-1, 2)
    uv_v = np.zeros((n, 2), np.float32); uv_v[loop_v] = uvs
    img = None
    for m in ob.data.materials:
        for nd in (m.node_tree.nodes if m and m.use_nodes else []):
            if nd.type == "TEX_IMAGE" and nd.image: img = nd.image; break
        if img: break
    tex = None
    if img is not None:
        px = np.array(img.pixels[:], np.float32).reshape(img.size[1], img.size[0], 4)
        tex = px
    bm = bmesh.new(); bm.from_mesh(me)
    abertas = sum(1 for e in bm.edges if len(e.link_faces) == 1)
    nao_var = sum(1 for e in bm.edges if len(e.link_faces) > 2)
    bm.free()
    return dict(co=co, names=names, W=W, uv=uv_v, tex=tex, abertas=abertas, nao_var=nao_var, tris=len(me.polygons), nv=n)


def amostra(tex, uv):
    h, w = tex.shape[:2]
    x = np.clip((uv[:, 0] % 1.0) * (w - 1), 0, w - 1).astype(int)
    y = np.clip((uv[:, 1] % 1.0) * (h - 1), 0, h - 1).astype(int)
    return tex[y, x, :3]


A = dados(carrega(a[0]))
B = dados(carrega(a[1]))
kd = kdtree.KDTree(len(A["co"]))
for i, c in enumerate(A["co"]): kd.insert(c, i)
kd.balance()
idx = np.array([kd.find(c)[1] for c in B["co"]])
dist = np.array([kd.find(c)[2] for c in B["co"]])
dom_a = A["W"].argmax(1)[idx]
dom_b = B["W"].argmax(1)
nomes_a = A["names"]; nomes_b = B["names"]
mesmo = float(np.mean([nomes_a[x] == nomes_b[y] for x, y in zip(dom_a, dom_b)]))
soma = B["W"].sum(1)
infl = (B["W"] > 1e-4).sum(1)
cores_a = amostra(A["tex"], A["uv"][idx]); cores_b = amostra(B["tex"], B["uv"])
dcor = np.abs(cores_a - cores_b).mean(1)
out = {
    "original": {"triangulos": A["tris"], "vertices": A["nv"], "grupos": len(nomes_a), "arestas_abertas": A["abertas"], "arestas_nao_variedade": A["nao_var"]},
    "reduzida": {"triangulos": B["tris"], "vertices": B["nv"], "grupos": len(nomes_b), "arestas_abertas": B["abertas"], "arestas_nao_variedade": B["nao_var"]},
    "mesmos_nomes_de_osso": sorted(nomes_a) == sorted(nomes_b),
    "osso_dominante_igual_ao_vertice_mais_proximo": round(mesmo, 4),
    "dist_media_ao_original_mm": round(float(dist.mean() * 1000), 3), "dist_max_ao_original_mm": round(float(dist.max() * 1000), 3),
    "soma_pesos_min": round(float(soma.min()), 4), "soma_pesos_max": round(float(soma.max()), 4),
    "vertices_sem_peso": int((soma < 0.5).sum()),
    "influencias_max": int(infl.max()), "influencias_media": round(float(infl.mean()), 3),
    "cor_uv_dif_media_0a1": round(float(dcor.mean()), 4), "cor_uv_dif_p99": round(float(np.percentile(dcor, 99)), 4),
    "textura": [int(A["tex"].shape[1]), int(A["tex"].shape[0])] if A["tex"] is not None else None,
}
json.dump(out, open(a[2], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("CONFERE_OK", json.dumps(out, ensure_ascii=False))
