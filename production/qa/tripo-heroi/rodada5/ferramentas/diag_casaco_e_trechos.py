#!/usr/bin/env python3
"""diag_casaco_e_trechos.py - verifica pesos de mao/dedos no casaco, vertices do cabelo
e renderiza zooms finos de chop, fall, dive e idle com o casaco consertado."""
import json
import math
import os
import sys

kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

SAIDA = kv["saida"]
CONCEPT = kv["concept"]
os.makedirs(SAIDA, exist_ok=True)

sc = B._cena(256, 1)
cam = B._camera(sc, 256, (128.0, 224.0))
pivo, arms, malhas, _ = B._acoes_do_glb(os.path.join(CONCEPT, "heroi_capa_esqueleto_tripo_v1_meshopt.glb"))
arm = arms[0]
ob = malhas[0]
me = ob.data

# 1. Diagnostico de posicoes de ossos de braco/mao vs coxas/pelvis
bpos = {}
for name in ("Hip", "Pelvis", "Waist", "Spine01", "Spine02", "Head",
             "L_Thigh", "R_Thigh", "L_Calf", "R_Calf",
             "L_Upperarm", "R_Upperarm", "L_Forearm", "R_Forearm",
             "L_Hand", "R_Hand", "L_Pinky3", "R_Pinky3"):
    if name in arm.data.bones:
        b = arm.data.bones[name]
        bpos[name] = {
            "head": [round(c, 4) for c in b.head_local],
            "tail": [round(c, 4) for c in b.tail_local],
        }
print("BONES_LOCAL:", json.dumps(bpos), flush=True)

# 2. Analisa vertices com peso em maos/dedos/antebracos: distancia ate R_Hand/L_Hand vs distancia ate linha central (X,Y perto de 0)
ARM_BONES = {
    vg.index: vg.name
    for vg in ob.vertex_groups
    if any(k in vg.name for k in ("Hand", "Forearm", "Elbow", "Index", "Mid", "Ring", "Pinky", "Thumb"))
}
LEG_PELVIS = {
    vg.index: vg.name
    for vg in ob.vertex_groups
    if any(k in vg.name for k in ("Thigh", "Calf", "Knee", "Pelvis", "Hip", "Waist"))
}

# Coordenadas em espaco da armadura (mesmo de v.co? verificar matrix_local)
print("OB_MAT:", [list(r) for r in ob.matrix_local], "ARM_MAT:", [list(r) for r in arm.matrix_local], flush=True)

# Checa bounding box dos vertices por grupo
for gname in ("L_Hand", "R_Hand", "L_Pinky3", "R_Pinky3", "L_Thigh", "R_Thigh", "Pelvis", "Waist", "Head"):
    if gname not in ob.vertex_groups:
        continue
    gi = ob.vertex_groups[gname].index
    pts = [v.co for v in me.vertices if any(g.group == gi and g.weight > 0.1 for g in v.groups)]
    if pts:
        xs = [p.x for p in pts]
        ys = [p.y for p in pts]
        zs = [p.z for p in pts]
        print(f"VG {gname:12s} n={len(pts):5d} x=[{min(xs):.3f},{max(xs):.3f}] y=[{min(ys):.3f},{max(ys):.3f}] z=[{min(zs):.3f},{max(zs):.3f}]", flush=True)

# Checa quantos vertices tem peso de mao/dedo E estao perto do tronco/pernas (ou tem peso de perna/pelvis)
def dist_seg(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length

# Arm bone segments in mesh space (bone head/tail are in armature local space; check transform)
arm_to_me = ob.matrix_world.inverted() @ arm.matrix_world
def bseg(nm):
    b = arm.data.bones[nm]
    return arm_to_me @ b.head_local, arm_to_me @ b.tail_local

l_arm_segs = [bseg(n) for n in ("L_Forearm", "L_Hand", "L_Mid3", "L_Pinky3", "L_Thumb3") if n in arm.data.bones]
r_arm_segs = [bseg(n) for n in ("R_Forearm", "R_Hand", "R_Mid3", "R_Pinky3", "R_Thumb3") if n in arm.data.bones]
leg_segs = [bseg(n) for n in ("Pelvis", "Waist", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf") if n in arm.data.bones]

# Tambem inspeciona a imagem de textura para ver cor de cada vertice (luva marrom vs casaco marfim!)
img = None
for m in {s.material for s in ob.material_slots if s.material}:
    for n in m.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image is not None:
            img = n.image
            break
print("TEX_IMG:", img.name if img else None, img.size[:] if img else None, flush=True)

# Conta vertices de "sangramento" de dedo/mao no casaco
# Em A-pose, as maos estao em |X| > 0.23 aproximadamente (ou no eixo lateral do modelo)
bleed_mixed = 0
bleed_close_leg = 0
for v in me.vertices:
    w_arm = sum(g.weight for g in v.groups if g.group in ARM_BONES)
    if w_arm <= 0.001:
        continue
    w_leg = sum(g.weight for g in v.groups if g.group in LEG_PELVIS)
    d_arm = min(dist_seg(v.co, a, b) for a, b in (l_arm_segs + r_arm_segs))
    d_leg = min(dist_seg(v.co, a, b) for a, b in leg_segs)
    if w_leg > 0.02:
        bleed_mixed += 1
    if d_leg < d_arm * 1.15 and v.co.z < 0.62:
        bleed_close_leg += 1
print(f"BLEED_STATS: mixed_arm_leg={bleed_mixed} close_to_leg_z<0.62={bleed_close_leg}", flush=True)

# Inspeciona coordenadas da cabeca/cabelo para separar cabelo tras vs rosto
head_gi = ob.vertex_groups["Head"].index
hpts = [v.co for v in me.vertices if any(g.group == head_gi and g.weight > 0.3 for g in v.groups)]
print("HEAD_BBOX:",
      "x=", round(min(p.x for p in hpts), 3), round(max(p.x for p in hpts), 3),
      "y=", round(min(p.y for p in hpts), 3), round(max(p.y for p in hpts), 3),
      "z=", round(min(p.z for p in hpts), 3), round(max(p.z for p in hpts), 3), flush=True)
# Direcao da frente da cabeca (L_Eye / R_Eye)
for nm in ("L_Eye", "R_Eye", "FacialBone", "Head"):
    if nm in arm.data.bones:
        b = arm.data.bones[nm]
        print("HEAD_BONE", nm, [round(c, 4) for c in (arm_to_me @ b.head_local)], [round(c, 4) for c in (arm_to_me @ b.tail_local)], flush=True)
