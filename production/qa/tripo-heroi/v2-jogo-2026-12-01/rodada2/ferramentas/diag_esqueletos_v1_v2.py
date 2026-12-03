# -*- coding: utf-8 -*-
"""diag_esqueletos_v1_v2.py - compara pose de descanso (direcao, roll, comprimentos) entre v1 e v2."""
import json
import math
import os
import sys
import bpy
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
glb_v1, glb_v2, out_json = a[0], a[1], a[2]

def load_arm(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(path))
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    bpy.context.view_layer.update()
    data = {}
    for b in arm.data.bones:
        d = (b.tail_local - b.head_local)
        l = d.length
        dn = d.normalized() if l > 1e-8 else Vector((0, 0, 1))
        M = b.matrix_local.to_3x3().normalized()
        data[b.name] = {
            "parent": b.parent.name if b.parent else None,
            "head": list(b.head_local),
            "tail": list(b.tail_local),
            "len": l,
            "dir": list(dn),
            "col_x": list(M.col[0]),
            "col_y": list(M.col[1]),
            "col_z": list(M.col[2]),
            "mat": [list(row) for row in M],
        }
    return data

d1 = load_arm(glb_v1)
d2 = load_arm(glb_v2)

chave = [
    "BoneRoot", "Hip", "Pelvis", "Waist", "Spine01", "Spine02", "NeckTwist01", "NeckTwist02", "Head",
    "L_Clavicle", "L_Upperarm", "L_Forearm", "L_Hand",
    "R_Clavicle", "R_Upperarm", "R_Forearm", "R_Hand",
    "L_Thigh", "L_Calf", "L_Foot", "L_ToeBase",
    "R_Thigh", "R_Calf", "R_Foot", "R_ToeBase",
]
res = {}
print("=== COMPARACAO OSSOS PRINCIPAIS (v1 vs v2) ===")
for n in chave:
    if n not in d1 or n not in d2:
        print(f"FALTANDO: {n}")
        continue
    v1, v2 = d1[n], d2[n]
    u1, u2 = Vector(v1["dir"]), Vector(v2["dir"])
    ang_dir = math.degrees(u1.angle(u2))
    # angulo total entre matrizes de descanso
    from mathutils import Matrix
    M1 = Matrix(v1["mat"])
    M2 = Matrix(v2["mat"])
    qdiff = (M1.inverted() @ M2).to_quaternion()
    ang_tot = math.degrees(qdiff.angle)
    # angulo de roll apos alinhar dir u2 -> u1
    R_align = u2.rotation_difference(u1).to_matrix()
    M2a = R_align @ M2
    qroll = (M1.inverted() @ M2a).to_quaternion()
    ang_roll = math.degrees(qroll.angle)
    # elevacao abaixo da horizontal (para bracos)
    el1 = math.degrees(math.asin(max(-1.0, min(1.0, u1.z))))
    el2 = math.degrees(math.asin(max(-1.0, min(1.0, u2.z))))
    res[n] = {
        "ang_dir": round(ang_dir, 2),
        "ang_tot": round(ang_tot, 2),
        "ang_roll_apos_mira": round(ang_roll, 2),
        "el_v1": round(el1, 1),
        "el_v2": round(el2, 1),
        "len_v1": round(v1["len"], 4),
        "len_v2": round(v2["len"], 4),
        "head_v1": [round(x, 4) for x in v1["head"]],
        "head_v2": [round(x, 4) for x in v2["head"]],
    }
    print(f"{n:14s} dir={ang_dir:5.1f}deg  tot={ang_tot:5.1f}deg  roll_pos_mira={ang_roll:5.1f}deg  el=({el1:5.1f}->{el2:5.1f})  len=({v1['len']:.3f}->{v2['len']:.3f})")

# Nos dedos (linha Pinky1 -> Index1)
for lado in ("L", "R"):
    k1 = (Vector(d1[f"{lado}_Index1"]["head"]) - Vector(d1[f"{lado}_Pinky1"]["head"])).normalized()
    k2 = (Vector(d2[f"{lado}_Index1"]["head"]) - Vector(d2[f"{lado}_Pinky1"]["head"])).normalized()
    print(f"KNUCKLE {lado}: v1={[round(x,3) for x in k1]} v2={[round(x,3) for x in k2]} ang={math.degrees(k1.angle(k2)):.1f}deg")

with open(out_json, "w", encoding="utf-8") as fh:
    json.dump(res, fh, indent=2)
print("DIAG_OK", out_json)
