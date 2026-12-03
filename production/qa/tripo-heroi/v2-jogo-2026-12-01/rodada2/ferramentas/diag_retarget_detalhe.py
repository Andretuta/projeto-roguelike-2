# -*- coding: utf-8 -*-
"""diag_retarget_detalhe.py - inspeciona curvas dos clipes Tripo, roll de bracos/maos v1 vs v2 vs Mixamo."""
import math, os, sys
import bpy
from mathutils import Matrix, Quaternion, Vector

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
CONCEPT = os.path.join(ROOT, "assets", "art", "concept", "tripo-heroi")
V1 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "pesos-casaco-2026-12-01", "heroi_casaco_consertado_v1_meshopt.glb")
V2 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "v2-jogo-2026-12-01", "malha", "heroi_v2b_150k_esqueleto_tex.glb")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=V1)
arm1 = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
arm1.name = "Arm_v1"

antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=V2)
arm2 = [o for o in bpy.data.objects if o not in antes and o.type == "ARMATURE"][0]
arm2.name = "Arm_v2"
bpy.context.view_layer.update()

print("=== ROLL ANATOMICO BRACOS E MAOS (v1 vs v2) ===")
for lado in ("L", "R"):
    for bn in (f"{lado}_Clavicle", f"{lado}_Upperarm", f"{lado}_Forearm", f"{lado}_Hand"):
        b1 = arm1.data.bones[bn]
        b2 = arm2.data.bones[bn]
        d1 = (b1.tail_local - b1.head_local).normalized()
        d2 = (b2.tail_local - b2.head_local).normalized()
        M1 = b1.matrix_local.to_3x3().normalized()
        M2 = b2.matrix_local.to_3x3().normalized()
        R_d = d2.rotation_difference(d1).to_matrix()
        M2a = R_d @ M2
        # eixo local X apos alinhar Y (d2 -> d1)
        x1 = M1.col[0].normalized()
        x2a = M2a.col[0].normalized()
        roll_mat = math.degrees(math.atan2(x2a.cross(x1).dot(d1), x2a.dot(x1)))
        print(f"  {bn:12s}: d1={[round(v,3) for v in d1]} d2={[round(v,3) for v in d2]}  roll_mat_X={roll_mat:6.1f}deg")

    # Compara geometria real da mao (knuckle = Index1 - Pinky1) apos alinhar Hand dir d2->d1
    b1 = arm1.data.bones[f"{lado}_Hand"]
    b2 = arm2.data.bones[f"{lado}_Hand"]
    d1 = (b1.tail_local - b1.head_local).normalized()
    d2 = (b2.tail_local - b2.head_local).normalized()
    R_d = d2.rotation_difference(d1).to_matrix()
    k1 = arm1.data.bones[f"{lado}_Index1"].head_local - arm1.data.bones[f"{lado}_Pinky1"].head_local
    k2 = R_d @ (arm2.data.bones[f"{lado}_Index1"].head_local - arm2.data.bones[f"{lado}_Pinky1"].head_local)
    k1p = (k1 - k1.dot(d1) * d1).normalized()
    k2p = (k2 - k2.dot(d1) * d1).normalized()
    roll_kn = math.degrees(math.atan2(k2p.cross(k1p).dot(d1), k2p.dot(k1p)))
    # Compara tambem Thumb1 - Mid1
    t1 = arm1.data.bones[f"{lado}_Thumb1"].head_local - arm1.data.bones[f"{lado}_Mid1"].head_local
    t2 = R_d @ (arm2.data.bones[f"{lado}_Thumb1"].head_local - arm2.data.bones[f"{lado}_Mid1"].head_local)
    t1p = (t1 - t1.dot(d1) * d1).normalized()
    t2p = (t2 - t2.dot(d1) * d1).normalized()
    roll_th = math.degrees(math.atan2(t2p.cross(t1p).dot(d1), t2p.dot(t1p)))
    print(f"  >> {lado}_Hand anatomical roll (Index-Pinky): {roll_kn:6.1f}deg  (Thumb-Mid): {roll_th:6.1f}deg")

    # Compara dobra natural do cotovelo (plano Upperarm x Forearm)
    u1 = (arm1.data.bones[f"{lado}_Forearm"].head_local - arm1.data.bones[f"{lado}_Upperarm"].head_local).normalized()
    f1 = (arm1.data.bones[f"{lado}_Hand"].head_local - arm1.data.bones[f"{lado}_Forearm"].head_local).normalized()
    u2 = (arm2.data.bones[f"{lado}_Forearm"].head_local - arm2.data.bones[f"{lado}_Upperarm"].head_local).normalized()
    f2 = (arm2.data.bones[f"{lado}_Hand"].head_local - arm2.data.bones[f"{lado}_Forearm"].head_local).normalized()
    print(f"  >> {lado} cotovelo ang v1={math.degrees(u1.angle(f1)):.1f}deg  v2={math.degrees(u2.angle(f2)):.1f}deg")
    print(f"  >> {lado} ombro->mao len: v1={(arm1.data.bones[f'{lado}_Hand'].head_local - arm1.data.bones[f'{lado}_Upperarm'].head_local).length:.4f} "
          f"v2={(arm2.data.bones[f'{lado}_Hand'].head_local - arm2.data.bones[f'{lado}_Upperarm'].head_local).length:.4f}")

# Verifica quais ossos tem fcurves nos clipes Tripo
def fcurves(act):
    out = []
    try: return list(act.fcurves)
    except AttributeError:
        for l in act.layers:
            for s in l.strips:
                for cb in s.channelbags:
                    out += list(cb.fcurves)
    return out

for tag, fn in (("idle", "heroi_capa_parado_idle_tripo_v1_clip.glb"),
                ("run", "heroi_capa_corrida_tripo_v1_clip.glb"),
                ("fall", "heroi_capa_queda_fall_tripo_v1_clip.glb")):
    acts0 = set(bpy.data.actions)
    obs0 = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(CONCEPT, fn))
    acts = [a for a in bpy.data.actions if a not in acts0]
    bones_rot = set()
    bones_loc = set()
    for a in acts:
        for fc in fcurves(a):
            if fc.data_path.startswith('pose.bones["'):
                bn = fc.data_path.split('"')[1]
                if "rotation" in fc.data_path: bones_rot.add(bn)
                if "location" in fc.data_path: bones_loc.add(bn)
    print(f"CLIP {tag}: {len(bones_rot)} bones rot, loc={sorted(bones_loc)}")
    for o in [x for x in bpy.data.objects if x not in obs0]:
        bpy.data.objects.remove(o, do_unlink=True)
