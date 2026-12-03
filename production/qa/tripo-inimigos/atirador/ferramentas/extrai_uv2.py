"""extrai_uv2.py (rodada do Diretor de Arte: + peso de ombro por vértice e índices dos vértices, para as linhas de tinta das ombreiras)
extrai_uv.py - salva a textura (png) e, por triângulo, UV + normal de mundo + centro (npz). -- <glb> <pasta_saida>"""
import os, sys
import bpy, numpy as np
glb, saida = sys.argv[sys.argv.index("--")+1:][:2]
os.makedirs(saida, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
ob = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices)); me = ob.data
me.calc_loop_triangles()
img = None
for m in me.materials:
    for nd in m.node_tree.nodes:
        if nd.type == "TEX_IMAGE": img = nd.image
img.save_render(os.path.join(saida, "textura_original.png"))
uv = me.uv_layers.active.data
vg = {g.index: g.name for g in ob.vertex_groups}
wm = np.zeros(len(me.vertices), np.float32)
wsh = np.zeros(len(me.vertices), np.float32)
for v in me.vertices:
    wm[v.index] = sum(g.weight for g in v.groups if vg[g.group] in ('L_Hand',))
    wsh[v.index] = sum(g.weight for g in v.groups if vg[g.group] in ('L_Clavicle', 'R_Clavicle', 'L_Upperarm', 'R_Upperarm'))
tris = me.loop_triangles
T = len(tris)
uvs = np.zeros((T, 3, 2), np.float32); nrm = np.zeros((T, 3), np.float32); cen = np.zeros((T, 3), np.float32); mao = np.zeros(T, np.float32); pos = np.zeros((T, 3, 3), np.float32); vid = np.zeros((T, 3), np.int32); wsh3 = np.zeros((T, 3), np.float32)
for i, t in enumerate(tris):
    for k in range(3): uvs[i, k] = uv[t.loops[k]].uv
    for k in range(3): pos[i, k] = me.vertices[t.vertices[k]].co[:]
    for k in range(3): vid[i, k] = t.vertices[k]; wsh3[i, k] = wsh[t.vertices[k]]
    mao[i] = np.mean([wm[v] for v in t.vertices]); nrm[i] = t.normal; cen[i] = np.mean([me.vertices[v].co[:] for v in t.vertices], axis=0)
np.savez(os.path.join(saida, "tris_uv.npz"), uvs=uvs, nrm=nrm, cen=cen, pos=pos, mao=mao, vid=vid, wsh=wsh3)
print("UV_OK", T, img.size[:], img.name)
