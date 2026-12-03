"""analisa_fonte.py - (Blender -b) mede nos clipes de espada do UAL2 (Quaternius, CC0): velocidade da
ponta da espada (eixo Z local de hand_r, como na previa do chefe), altura e posicao dos pes, pelve e
raiz (versao RM). Saida JSON por quadro (a 24 qps, passo 0,5 quadro)."""
import bpy, sys, json
from mathutils import Vector
kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
res = {}
for tag, glb in (("std", kv["std"]), ("rm", kv["rm"])):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    sc = bpy.context.scene
    ad = arm.animation_data or arm.animation_data_create()
    for tr in list(ad.nla_tracks):
        tr.mute = True
    for nome in kv["acoes"].split(","):
        act = bpy.data.actions.get(nome)
        if act is None:
            continue
        ad.action = act
        if getattr(act, "slots", None):
            ad.action_slot = act.slots[0]
        f0, f1 = act.frame_range
        linhas = []
        f = f0
        while f <= f1 + 1e-6:
            sc.frame_set(int(f), subframe=f - int(f))
            bpy.context.view_layer.update()
            mw = arm.matrix_world
            P = lambda n: mw @ arm.pose.bones[n].head
            hm = mw @ arm.pose.bones["hand_r"].matrix
            tip = hm @ Vector((0, 0, 0.9))
            linhas.append({"f": round(f, 2), "tip": list(tip), "hand": list(hm.translation),
                           "pelvis": list(P("pelvis")), "root": list(P("root")),
                           "foot_l": list(P("foot_l")), "foot_r": list(P("foot_r")),
                           "ball_l": list(P("ball_l")), "ball_r": list(P("ball_r")),
                           "hand_l": list(P("hand_l"))})
            f += 0.5
        res[tag + ":" + nome] = linhas
json.dump(res, open(kv["saida"], "w"))
print("FONTE_OK", list(res.keys()))
