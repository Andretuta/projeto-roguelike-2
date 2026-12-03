# Previa sem janela: boneco do Mixamo fazendo os golpes baixados, na camera do jogo (se / ne).
# Uso: blender -b --factory-startup --python previa_mixamo.py -- <fbx_com_malha> <pasta_fbx> <pasta_saida> [n_quadros]
import bpy, sys, os, math, glob, json
from mathutils import Vector, Matrix
argv = sys.argv[sys.argv.index("--") + 1:]
base, pasta, saida = argv[0], argv[1], argv[2]
NQ = int(argv[3]) if len(argv) > 3 else 14
os.makedirs(saida, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=base)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
acoes = {}
nome_base = os.path.splitext(os.path.basename(base))[0]
if arm.animation_data and arm.animation_data.action:
    acoes[nome_base] = arm.animation_data.action
for f in sorted(glob.glob(os.path.join(pasta, "*.fbx"))):
    nome = os.path.splitext(os.path.basename(f))[0]
    if nome == nome_base:
        continue
    antes_o = set(bpy.data.objects); antes_a = set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=f)
    novas = [a for a in bpy.data.actions if a not in antes_a]
    for o in [o for o in bpy.data.objects if o not in antes_o]:
        bpy.data.objects.remove(o, do_unlink=True)
    if novas:
        acoes[nome] = max(novas, key=lambda a: a.frame_range[1] - a.frame_range[0])

def osso(fim):
    for b in arm.pose.bones:
        if b.name.split(":")[-1] == fim:
            return b
    return None

sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x = 300; sc.render.resolution_y = 300
sc.display.shading.light = "STUDIO"; sc.display.shading.show_object_outline = True
sc.display.shading.color_type = "SINGLE"; sc.display.shading.single_color = (0.82, 0.78, 0.70)
sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.08, 0.10, 0.16)
cam_d = bpy.data.cameras.new("c"); cam_d.type = "ORTHO"; cam_d.ortho_scale = 4.4
cam = bpy.data.objects.new("c", cam_d); sc.collection.objects.link(cam); sc.camera = cam

# repouso: mede altura e para onde o boneco olha
ad = arm.animation_data or arm.animation_data_create()
ad.action = None
for pb in arm.pose.bones:
    pb.matrix_basis = Matrix.Identity(4)
bpy.context.view_layer.update()
AW = arm.matrix_world
cab = osso("Head"); pe = osso("LeftToeBase") or osso("LeftFoot"); pe0 = osso("LeftFoot")
altura = (AW @ cab.tail).z
frente = (AW @ pe.head) - (AW @ pe0.head); frente.z = 0; frente.normalize()
cam_d.ortho_scale = altura * 2.3
JANELA = float(argv[4]) if len(argv) > 4 else 0.0
az_frente = math.atan2(frente.x, -frente.y)   # angulo do "olhar" em volta de Z

def poe_camera(az_graus, centro):
    az = math.radians(az_graus) + az_frente
    el = math.radians(30)
    d = Vector((math.cos(el) * math.sin(az), -math.cos(el) * math.cos(az), math.sin(el)))
    cam.location = centro + d * 12
    cam.rotation_euler = (centro - cam.location).to_track_quat("-Z", "Y").to_euler()

# espada de leitura: sai do punho fechado pelo lado do indicador (linha dos nos dos dedos)
mao = osso("RightHand"); ind = osso("RightHandIndex1"); mind = osso("RightHandPinky1"); meio = osso("RightHandMiddle1")
p_ind, p_min, p_meio = AW @ ind.head, AW @ mind.head, AW @ meio.head
dir_l = (p_ind - p_min).normalized()
comp = 0.55 * altura
bpy.ops.mesh.primitive_cube_add(size=1)
esp = bpy.context.object
esp.parent = arm; esp.parent_type = "BONE"; esp.parent_bone = mao.name
bpy.context.view_layer.update()
rot = Vector((0, 0, 1)).rotation_difference(dir_l).to_matrix().to_4x4()
palma = (AW @ mao.head) * 0.4 + p_meio * 0.6
esp.matrix_world = Matrix.Translation(palma + dir_l * (comp * 0.5 - 0.06 * altura)) @ rot @ Matrix.Diagonal((0.018 * altura, 0.018 * altura, comp, 1.0))
mat = bpy.data.materials.new("lamina"); esp.data.materials.append(mat)
esp.color = (0.3, 0.9, 1.0, 1.0)
sc.display.shading.color_type = "OBJECT"
for o in bpy.data.objects:
    if o.type == "MESH" and o is not esp:
        o.color = (0.82, 0.78, 0.70, 1.0)

info = {}
quadril = osso("Hips")
for nome, act in acoes.items():
    ad.action = act
    try:
        if getattr(act, "slots", None): ad.action_slot = act.slots[0]
    except Exception as e:
        print("slot", e)
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    # ponta da lamina por quadro, para medir o arco e a velocidade
    pontas = []
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        m = esp.matrix_world
        pontas.append(m @ Vector((0, 0, 0.5)))
    vel = [(pontas[i + 1] - pontas[i]).length for i in range(len(pontas) - 1)]
    pico = max(range(len(vel)), key=lambda i: vel[i]) if vel else 0
    if JANELA > 0:
        a = max(f0, f0 + pico - int(JANELA * 60 * 0.6)); b = min(f1, f0 + pico + int(JANELA * 60 * 0.4))
    else:
        a, b = f0, f1
    quadros = [round(a + (b - a) * i / (NQ - 1)) for i in range(NQ)]
    sc.frame_set(f0); h0 = (AW @ quadril.head).copy()
    sc.frame_set(f1); h1 = (AW @ quadril.head).copy()
    info[nome] = {"f0": f0, "f1": f1, "quadros_60": f1 - f0 + 1, "segundos": round((f1 - f0) / 60.0, 3),
                  "pico_quadro": f0 + pico, "pico_seg": round(pico / 60.0, 3),
                  "vel_pico_alturas_por_s": round(max(vel) * 60 / altura, 2) if vel else 0,
                  "anda_quadril": round((h1 - h0).length / altura, 3), "amostras": quadros}
    for tag, az in (("se", 35), ("ne", 145)):
        for k, f in enumerate(quadros):
            sc.frame_set(f)
            c = AW @ quadril.head
            poe_camera(az, Vector((c.x, c.y, altura * 0.55)))
            sc.render.filepath = os.path.join(saida, "%s_%s_%02d.png" % (nome, tag, k))
            bpy.ops.render.render(write_still=True)
with open(os.path.join(saida, "info.json"), "w", encoding="utf-8") as f:
    json.dump({"altura": altura, "ossos": len(arm.pose.bones), "acoes": info}, f, indent=1)
print("INFO", json.dumps(info))
