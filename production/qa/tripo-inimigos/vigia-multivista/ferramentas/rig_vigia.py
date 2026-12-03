# -*- coding: utf-8 -*-
"""rig_vigia.py - monta o Vigia em PECAS RIGIDAS com esqueleto proprio (peso 100% por peca), sem janela.
blender -b --factory-startup --python rig_vigia.py -- <glb_bruto(material)> <mesh_rig.npz> <partes.json> <textura.png> <saida.glb> [<saida.blend>] [debug]
Eixos: frente +X, esquerda do boneco (laminas) +Y, direita (pendulo) -Y, cima +Z. Ossos dos membros ficam no plano YZ: eixo X local = X do mundo."""
import sys, os, json, math
import numpy as np, bpy
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
src, npz, pj, tex, out = a[0], a[1], a[2], a[3], a[4]
blend = a[5] if len(a) > 5 and a[5] != "-" else None
debug = "debug" in a
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
me = ob.data
d = np.load(npz)
V, F, UV, fpart = d["V"].astype(np.float64), d["F"], d["UV"], d["fpart"]
P = json.load(open(pj, encoding="utf-8"))
PARTES, OSSOS = P["partes"], P["ossos"]
me.clear_geometry()
me.from_pydata(V.tolist(), [], F.tolist()); me.update()
uvl = me.uv_layers.new(name="UVMap")
uvl.data.foreach_set("uv", UV.reshape(-1, 2).astype(np.float32).ravel())
for p in me.polygons:
    p.use_smooth = True; p.material_index = 0
import bmesh
bm = bmesh.new(); bm.from_mesh(me)
if "nF0" in d.files:
    # tampas ja trianguladas em partes2.py (ear clipping): so deixa as faces de tampa chapadas e as arestas de corte duras
    nF0 = int(d["nF0"])
    bm.faces.ensure_lookup_table()
    for f in bm.faces[nF0:]:
        f.smooth = False
        for e in f.edges: e.smooth = False
    n_cap = len(bm.faces) - nF0
else:
    bd = [e for e in bm.edges if e.is_boundary]
    for e in bd: e.smooth = False
    res = bmesh.ops.holes_fill(bm, edges=bd, sides=100000)
    newf = bmesh.ops.triangulate(bm, faces=res["faces"])["faces"]
    uvlay = bm.loops.layers.uv.active
    for f in newf:
        f.smooth = False; f.material_index = 0
        for l in f.loops: l[uvlay].uv = (0.9434, 0.8652)
    n_cap = len(newf)
bm.to_mesh(me); bm.free(); me.update()
print("TAMPAS: faces de tampa", n_cap)
img = bpy.data.images.load(os.path.abspath(tex)); img.name = "Vigia_Textura_Ajustada"; img.pack()
for mat in bpy.data.materials:
    if mat.node_tree:
        for n in mat.node_tree.nodes:
            if n.type == "TEX_IMAGE":
                n.image = img
ob.name = "Vigia_Malha"; me.name = "Vigia_Malha"
ob.parent = None; ob.matrix_world = Matrix.Identity(4)
for c in list(ob.constraints): ob.constraints.remove(c)

# ---- vertice -> peca
vpart = -np.ones(len(V), np.int32)
for k in range(3):
    vpart[F[:, k]] = fpart
assert (vpart >= 0).all()
for i, n in enumerate(PARTES):
    vg = ob.vertex_groups.new(name=n)
    idx = np.where(vpart == i)[0]
    if len(idx): vg.add(idx.tolist(), 1.0, "REPLACE")

# ---- esqueleto
arm = bpy.data.armatures.new("Vigia_Esqueleto"); ao = bpy.data.objects.new("Vigia_Esqueleto", arm)
bpy.context.scene.collection.objects.link(ao)
bpy.context.view_layer.objects.active = ao; ao.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
eb = {}
for o in OSSOS:
    b = arm.edit_bones.new(o["nome"]); b.head = Vector(o["cabeca"]); b.tail = Vector(o["cauda"])
    if (b.tail - b.head).length < 1e-4: b.tail = b.head + Vector((0, 0, 0.05))
    dirn = (b.tail - b.head).normalized()
    # eixo X local = X do mundo para ossos no plano YZ; ossos ao longo de X usam Z do mundo como eixo Z local
    if abs(dirn.x) < 0.5:
        zref = Vector((1, 0, 0)).cross(dirn)
    else:
        zref = Vector((0, 0, 1))
    b.align_roll(zref)
    eb[o["nome"]] = b
for o in OSSOS:
    if o["pai"]: eb[o["nome"]].parent = eb[o["pai"]]
bpy.ops.object.mode_set(mode="OBJECT")
ob.parent = ao
md = ob.modifiers.new("Esqueleto", "ARMATURE"); md.object = ao
# eixos medidos no repouso
eixos = {}
for b in arm.bones:
    m = b.matrix_local.to_3x3()
    eixos[b.name] = dict(X=[round(x, 3) for x in m.col[0]], Y=[round(x, 3) for x in m.col[1]], Z=[round(x, 3) for x in m.col[2]],
                         cabeca=[round(x, 4) for x in b.head_local], cauda=[round(x, 4) for x in b.tail_local], comprimento=round(b.length, 4),
                         pai=b.parent.name if b.parent else None)
json.dump(eixos, open(os.path.splitext(os.path.abspath(out))[0] + "_ossos_eixos.json", "w"), indent=1)

if debug:
    import colorsys
    ob.data.materials.clear()
    for i, n in enumerate(PARTES):
        m = bpy.data.materials.new(n); r, g, bb = colorsys.hsv_to_rgb((i * 0.173) % 1.0, 0.75, 0.95)
        m.diffuse_color = (r, g, bb, 1); ob.data.materials.append(m)
    for p, f in zip(me.polygons, fpart): p.material_index = int(f)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.splitext(os.path.abspath(out))[0] + "_debug.blend")
    print("DEBUG_OK"); sys.exit(0)

bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); ao.select_set(True)
bpy.context.view_layer.objects.active = ao
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
if blend: bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(blend))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(out), export_format="GLB", export_image_format="AUTO", use_selection=True, export_skins=True, export_animations=False)
print("RIG_OK", len(V), len(F), "ossos", len(arm.bones))
