"""cria_fbx_teste_mixamo.py - FBX SINTÉTICO no padrão do Mixamo (prefixo mixamorig:, T-pose, olhando -Y,
esquerda em +X, 1 ação de 12 quadros com o braço direito descendo), só para provar o le_fbx_mixamo.py sem
arquivo real.  blender -b --factory-startup -P cria_fbx_teste_mixamo.py -- saida=<arquivo.fbx>"""
import math, sys, bpy
from mathutils import Vector
kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.object.armature_add(enter_editmode=True)
arm = bpy.context.object
eb = arm.data.edit_bones
eb.remove(eb[0])
P = "mixamorig:"
def osso(n, h, t, pai=None):
    b = eb.new(P + n); b.head = Vector(h); b.tail = Vector(t)
    if pai: b.parent = eb[P + pai]; b.use_connect = False
osso("Hips", (0, 0, 1.0), (0, 0, 1.1)); osso("Spine", (0, 0, 1.1), (0, 0, 1.2), "Hips")
osso("Spine1", (0, 0, 1.2), (0, 0, 1.3), "Spine"); osso("Spine2", (0, 0, 1.3), (0, 0, 1.45), "Spine1")
osso("Neck", (0, 0, 1.45), (0, 0, 1.55), "Spine2"); osso("Head", (0, 0, 1.55), (0, 0, 1.75), "Neck")
osso("HeadTop_End", (0, 0, 1.75), (0, 0, 1.8), "Head")
for lado, s in (("Left", 1), ("Right", -1)):
    osso(lado + "Shoulder", (s * 0.05, 0, 1.42), (s * 0.18, 0, 1.42), "Spine2")
    osso(lado + "Arm", (s * 0.18, 0, 1.42), (s * 0.45, 0, 1.42), lado + "Shoulder")
    osso(lado + "ForeArm", (s * 0.45, 0, 1.42), (s * 0.70, 0, 1.42), lado + "Arm")
    osso(lado + "Hand", (s * 0.70, 0, 1.42), (s * 0.78, 0, 1.42), lado + "ForeArm")
    for i, d in enumerate(("Thumb", "Index", "Middle", "Ring", "Pinky")):
        pai = lado + "Hand"
        for j in range(1, 5):
            x0 = s * (0.78 + 0.025 * (j - 1)); y = -0.02 + 0.01 * i
            osso(f"{lado}Hand{d}{j}", (x0, y, 1.42), (x0 + s * 0.025, y, 1.42), pai); pai = f"{lado}Hand{d}{j}"
    osso(lado + "UpLeg", (s * 0.1, 0, 0.95), (s * 0.1, 0, 0.5), "Hips")
    osso(lado + "Leg", (s * 0.1, 0, 0.5), (s * 0.1, 0, 0.08), lado + "UpLeg")
    osso(lado + "Foot", (s * 0.1, 0, 0.08), (s * 0.1, -0.12, 0.02), lado + "Leg")
    osso(lado + "ToeBase", (s * 0.1, -0.12, 0.02), (s * 0.1, -0.18, 0.02), lado + "Foot")
    osso(lado + "Toe_End", (s * 0.1, -0.18, 0.02), (s * 0.1, -0.22, 0.02), lado + "ToeBase")
bpy.ops.object.mode_set(mode="POSE")
act = bpy.data.actions.new("Golpe_Teste"); arm.animation_data_create().action = act
pb = arm.pose.bones[P + "RightArm"]; pb.rotation_mode = "XYZ"
for f in range(1, 13):
    pb.rotation_euler = (0, 0, 0); pb.rotation_euler[1] = math.radians(-80 * (f - 1) / 11)
    pb.keyframe_insert("rotation_euler", frame=f)
    hp = arm.pose.bones[P + "Hips"]; hp.location = (0, 0.02 * (f - 1) / 11, 0); hp.keyframe_insert("location", frame=f)
bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, 12
bpy.context.scene.render.fps = 30
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.fbx(filepath=kv["saida"], use_selection=False, object_types={"ARMATURE"}, add_leaf_bones=False,
                         bake_anim=True, global_scale=1.0, apply_unit_scale=True)
print("FBX_TESTE_OK", kv["saida"])
