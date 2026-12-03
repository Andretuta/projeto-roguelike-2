# -*- coding: utf-8 -*-
"""poses_vigia.py - renderiza as poses de esforco do Vigia (poses_def.json, de mede_poses.py) e, se pedido, grava cada pose como 1 frame de uma acao no GLB.
blender -b --factory-startup --python poses_vigia.py -- <rig.blend> <partes.json> <poses_def.json> <pasta_saida> [<saida_glb_com_poses.glb>]
Giros: lista (eixo do mundo, graus) em torno da CABECA do osso, relativos ao pai, na ordem da lista (X frente, Y esquerda do boneco, Z cima)."""
import sys, os, json, math
import numpy as np, bpy
from mathutils import Matrix, Vector

a = sys.argv[sys.argv.index("--") + 1:]
blend, pj, pdef, outd = a[0], a[1], a[2], os.path.abspath(a[3])
glb_out = a[4] if len(a) > 4 else None
os.makedirs(outd, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(blend))
sc = bpy.context.scene
ao = bpy.data.objects["Vigia_Esqueleto"]; mo = bpy.data.objects["Vigia_Malha"]
P = json.load(open(pj, encoding="utf-8")); OSSOS = P["ossos"]
DD = json.load(open(pdef, encoding="utf-8")); D = DD["poses"]
H = {o["nome"]: np.array(o["cabeca"]) for o in OSSOS}; PAI = {o["nome"]: o["pai"] for o in OSSOS}; ORD = [o["nome"] for o in OSSOS]

def Rot(ax, deg):
    r = math.radians(deg); c, s = math.cos(r), math.sin(r)
    return {"X": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "Y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), "Z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[ax]

def compose(spec, dz=0.0):
    Mb = {}
    for b in ORD:
        R = np.eye(3)
        for ax, g in spec.get(b, []): R = Rot(ax, g) @ R
        h = H[b]; M = np.eye(4); M[:3, :3] = R; M[:3, 3] = h - R @ h
        Mb[b] = (Mb[PAI[b]] @ M) if PAI[b] else M
    if dz:
        T = np.eye(4); T[2, 3] = dz; Mb = {b: T @ m for b, m in Mb.items()}
    return Mb

sc.render.engine = "BLENDER_WORKBENCH"
sh = sc.display.shading; sh.light = "FLAT"; sh.color_type = "TEXTURE"
sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.55, 0.57, 0.6)
sc.view_settings.view_transform = "Standard"
sc.render.resolution_x = 560; sc.render.resolution_y = 640
cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"; cd.ortho_scale = 1.9
cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); sc.camera = cam
alvo = bpy.data.objects.new("alvo", None); sc.collection.objects.link(alvo)
tr = cam.constraints.new("TRACK_TO"); tr.target = alvo; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
VIEWS = {"frente": (1, 0, 0.12), "lado": (0, -1, 0.12), "tq": (0.75, 0.66, 0.35)}
EXT = DD["abertura_extra"]
ZOOMS = [("12_agachado", "joelhos", (0.8, 0.6, 0.2), (0.0, 0.0, -0.3), 0.7), ("12_agachado", "quadril", (0.8, -0.6, 0.2), (0.0, 0.0, -0.1), 0.6),
         ("01b_", "ombro", (0.6, -0.8, 0.3), (0.1, -0.25, 0.1), 0.7), ("01b_", "lado", (0, -1, 0.1), (0.1, -0.25, 0.05), 0.9),
         ("03_", "ombroD", (0.6, -0.8, 0.3), (0.1, -0.25, 0.1), 0.7), ("08_", "ombroE", (0.6, 0.8, 0.3), (0.1, 0.25, 0.1), 0.7),
         ("09a_", "ombroE", (0.6, 0.8, 0.3), (0.1, 0.25, 0.1), 0.7)]
bpy.context.view_layer.objects.active = ao
for pb in ao.pose.bones: pb.rotation_mode = "QUATERNION"
def aplica(Mb):
    for b in ORD:
        pb = ao.pose.bones[b]
        pb.matrix = Matrix(Mb[b].tolist()) @ pb.bone.matrix_local
        bpy.context.view_layer.update()
store = {}
for nome, info in D.items():
    spec = {k: [tuple(x) for x in v] for k, v in info["giros"].items()}
    Mb = compose(spec, info["dz_chao"]); aplica(Mb)
    for vn, dv in VIEWS.items():
        alvo.location = (0, 0, 0); cd.ortho_scale = 1.9
        cam.location = Vector(dv).normalized() * 6
        sc.render.filepath = os.path.join(outd, "%s__%s.png" % (nome, vn)); bpy.ops.render.render(write_still=True)
    for pref, zn_, dv, cc, os_ in [z for z in ZOOMS if nome.startswith(z[0])]:
        alvo.location = cc; cd.ortho_scale = os_; cam.location = Vector(cc) + Vector(dv).normalized() * 6
        sc.render.filepath = os.path.join(outd, "zoom_%s__%s.png" % (nome, zn_)); bpy.ops.render.render(write_still=True)
    store[nome] = {pb.name: (tuple(pb.location), tuple(pb.rotation_quaternion)) for pb in ao.pose.bones}
if glb_out:
    ao.animation_data_create()
    frame = 1
    for nome in D:
        for pb in ao.pose.bones:
            loc, q = store[nome][pb.name]
            pb.location = loc; pb.rotation_quaternion = q
            pb.keyframe_insert("location", frame=frame); pb.keyframe_insert("rotation_quaternion", frame=frame)
        sc.timeline_markers.new(nome, frame=frame); frame += 1
    try: ao.animation_data.action.name = "Vigia_poses_esforco"
    except Exception: pass
    for pb in ao.pose.bones:
        pb.location = (0, 0, 0); pb.rotation_quaternion = (1, 0, 0, 0)
    for o in bpy.data.objects: o.select_set(False)
    mo.select_set(True); ao.select_set(True); bpy.context.view_layer.objects.active = ao
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(glb_out), export_format="GLB", export_image_format="AUTO", use_selection=True, export_skins=True, export_animations=True)
print("POSES_OK")
