# -*- coding: utf-8 -*-
"""extrai_ual.py <glb_ual> <saida.json> <clip:passo,clip2:passo2...> : amostra clipes de animacao de um GLB da Quaternius (CC0) em Blender sem janela.
Para cada quadro amostrado guarda, no espaco do esqueleto: rotacao 3x3 (pose) dos ossos mapeados, cabeca de cada osso (pontos) e a cabeca/cauda dos ossos de direcao. Roda so leitura: nao altera o GLB."""
import sys, json, bpy
a = sys.argv[sys.argv.index("--") + 1:]
glb, saida, pedidos = a[0], a[1], a[2].split(",")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
OSSOS = ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r",
         "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
def m3(m): return [list(r) for r in m.to_3x3()]
bpy.context.view_layer.update()
rest = {}
for n in OSSOS:
    b = arm.data.bones[n]
    rest[n] = {"rot": m3(b.matrix_local), "head": list(b.head_local), "tail": list(b.tail_local)}
out = {"rest": rest, "clips": {}, "fps": bpy.context.scene.render.fps}
if arm.animation_data is None: arm.animation_data_create()
for ped in pedidos:
    nome, passo = (ped.split(":") + ["1"])[:2]
    act = bpy.data.actions[nome]
    arm.animation_data.action = act
    try:
        if act.slots: arm.animation_data.action_slot = act.slots[0]
    except Exception as e:
        print("slot:", e)
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    frames = {}
    f = f0
    lst = list(range(f0, f1 + 1, int(passo)))
    if lst[-1] != f1: lst.append(f1)
    for f in lst:
        bpy.context.scene.frame_set(f)
        bpy.context.view_layer.update()
        d = {}
        for n in OSSOS:
            pb = arm.pose.bones[n]
            d[n] = {"rot": m3(pb.matrix), "head": list(pb.head), "tail": list(pb.tail)}
        frames[str(f)] = d
    out["clips"][nome] = {"range": [f0, f1], "frames": frames}
    print("CLIP", nome, f0, f1, len(frames), flush=True)
json.dump(out, open(saida, "w"))
