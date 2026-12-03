# Sonda sem janela do KayKit Knight (CC0): ossos, ações, encaixe da espada no handslot.r e
# amostras do golpe (ponta da lâmina, mão, quadril, pés) para escolher os quadros da etapa 1b.
#   blender -b --factory-startup -P sonda_kaykit.py -- <Knight.glb> <saida.json> [acao1,acao2]
import json
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
glb, saida = argv[0], argv[1]
acoes_amostra = argv[2].split(",") if len(argv) > 2 else ["1H_Melee_Attack_Slice_Diagonal"]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
sc = bpy.context.scene
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
mw = arm.matrix_world
out = {"fps": sc.render.fps, "arm_mw": [list(r) for r in mw], "ossos": {}, "acoes": {}, "objetos": []}
for b in arm.data.bones:
    out["ossos"][b.name] = {"pai": b.parent.name if b.parent else None,
                            "head": list(mw @ b.head_local), "tail": list(mw @ b.tail_local),
                            "mat": [list(r) for r in (mw @ b.matrix_local)]}
for o in bpy.data.objects:
    out["objetos"].append({"nome": o.name, "tipo": o.type, "pai": o.parent.name if o.parent else None,
                           "parent_type": o.parent_type, "parent_bone": o.parent_bone,
                           "verts": len(o.data.vertices) if o.type == "MESH" else 0})
for a in bpy.data.actions:
    ossos_anim = sorted({fc.data_path.split('"')[1] for fc in getattr(a, "fcurves", []) if '"' in fc.data_path})
    if not ossos_anim and getattr(a, "layers", None):
        for ly in a.layers:
            for st in ly.strips:
                for cb in st.channelbags:
                    ossos_anim += [fc.data_path.split('"')[1] for fc in cb.fcurves if '"' in fc.data_path]
        ossos_anim = sorted(set(ossos_anim))
    out["acoes"][a.name] = {"range": list(a.frame_range), "ossos_animados": ossos_anim}

# espada: malha filha do handslot.r -> eixo da lâmina no espaço do handslot.r
esp = [o for o in bpy.data.objects if o.type == "MESH" and o.parent_bone == "handslot.r"]
ad = arm.animation_data or arm.animation_data_create()
for tr in list(ad.nla_tracks):
    tr.mute = True
if esp:
    e = esp[0]
    sc.frame_set(0)
    bpy.context.view_layer.update()
    hs = mw @ arm.pose.bones["handslot.r"].matrix
    loc = [hs.inverted() @ (e.matrix_world @ v.co) for v in e.data.vertices]
    ext = {ax: (min(p[i] for p in loc), max(p[i] for p in loc)) for i, ax in enumerate("xyz")}
    out["espada"] = {"nome": e.name, "ext_no_handslot": ext}
    # ponta = vértice mais longe da origem do handslot
    pt = max(loc, key=lambda p: p.length)
    out["espada"]["ponta_local"] = list(pt)

def amostra(nome):
    act = bpy.data.actions[nome]
    ad.action = act
    if getattr(act, "slots", None):
        ad.action_slot = act.slots[0]
    f0, f1 = act.frame_range
    lin = []
    f = f0
    pl = Vector(out["espada"]["ponta_local"]) if esp else Vector((0, 0.5, 0))
    while f <= f1 + 1e-6:
        sc.frame_set(int(f), subframe=f - int(f))
        bpy.context.view_layer.update()
        P = lambda n: list(mw @ arm.pose.bones[n].head)
        hs = mw @ arm.pose.bones["handslot.r"].matrix
        lin.append({"f": round(f, 2), "tip": list(hs @ pl), "slot": list(hs.translation),
                    "hips": P("hips"), "foot_l": P("foot.l"), "foot_r": P("foot.r"),
                    "toes_l": P("toes.l"), "toes_r": P("toes.r"), "head": P("head"),
                    "hand_l": P("hand.l"), "slot_l": list((mw @ arm.pose.bones["handslot.l"].matrix).translation),
                    "pomo": list(hs @ Vector((0.0, -0.068, 0.0)))})
        f += 0.5
    return lin

for n in acoes_amostra:
    if n in bpy.data.actions:
        out["amostra_" + n] = amostra(n)
json.dump(out, open(saida, "w", encoding="utf-8"), indent=1)
print("SONDA_KAYKIT_OK", len(out["ossos"]), len(out["acoes"]))
