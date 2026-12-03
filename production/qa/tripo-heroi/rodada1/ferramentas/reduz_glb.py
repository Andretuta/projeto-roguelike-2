"""reduz_glb.py - heroi do Tripo reduzido para o prototipo do 3D ao vivo (caminho B).
blender -b --factory-startup --python reduz_glb.py -- ferr=<tools/blender> esq=<glb> clipe=<glb> saida=<glb> tris=10000 tex=1024
Decimate (colapso) ate ~tris triangulos, textura reduzida, a corrida sem a deriva
(tendencia linear de cada curva de posicao do Hip tirada; o balanco fica), GLB com
esqueleto e a animacao "run".
"""
import sys, os
kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)
antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=kv["esq"])
novos = [o for o in bpy.data.objects if o not in antes]
for o in novos:
    if o.type == "MESH" and not o.visible_get():
        bpy.data.objects.remove(o, do_unlink=True)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
malha = [o for o in bpy.data.objects if o.type == "MESH"][0]
acoes = B._acoes_de_clipes([kv["clipe"]])
run = [a for a in acoes if a.name == "run"][0]

# deriva: tira a tendencia linear das curvas de posicao do Hip
def curvas(acao):
    try:
        return list(acao.fcurves)
    except AttributeError:
        out = []
        for l in acao.layers:
            for s in l.strips:
                for cb in s.channelbags:
                    out += list(cb.fcurves)
        return out
f0, f1 = run.frame_range
for fc in curvas(run):
    if fc.data_path == 'pose.bones["Hip"].location':
        v0, v1 = fc.evaluate(f0), fc.evaluate(f1)
        for kp in fc.keyframe_points:
            t = (kp.co.x - f0) / max(f1 - f0, 1e-6)
            d = (v1 - v0) * t
            kp.co.y -= d
            kp.handle_left.y -= d
            kp.handle_right.y -= d
        print("deriva tirada", fc.array_index, round(v1 - v0, 4))

# decimate antes da armadura
n0 = sum(len(p.vertices) - 2 for p in malha.data.polygons)
dec = malha.modifiers.new("reduz", "DECIMATE")
dec.ratio = float(kv.get("tris", "10000")) / max(n0, 1)
bpy.context.view_layer.objects.active = malha
while malha.modifiers[0].name != "reduz":
    bpy.ops.object.modifier_move_up(modifier="reduz")
bpy.ops.object.modifier_apply(modifier="reduz")
n1 = sum(len(p.vertices) - 2 for p in malha.data.polygons)
print("triangulos", n0, "->", n1)

# textura menor
tex = int(kv.get("tex", "1024"))
for img in bpy.data.images:
    if img.size[0] > tex:
        img.scale(tex, tex)
        img.pack()

# a acao fica ligada e numa faixa de NLA com o nome "run"
if arm.animation_data is None:
    arm.animation_data_create()
arm.animation_data.action = run
try:
    if arm.animation_data.action_slot is None and len(run.slots):
        arm.animation_data.action_slot = run.slots[0]
except AttributeError:
    pass
bpy.ops.object.select_all(action="SELECT")
os.makedirs(os.path.dirname(kv["saida"]), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=kv["saida"], export_format="GLB", use_selection=False,
                          export_animations=True, export_animation_mode="ACTIONS",
                          export_skins=True, export_image_format="JPEG", export_jpeg_quality=90)
print("REDUZ_OK", n1, os.path.getsize(kv["saida"]))
