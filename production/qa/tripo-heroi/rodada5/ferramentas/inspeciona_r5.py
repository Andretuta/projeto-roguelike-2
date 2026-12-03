#!/usr/bin/env python3
"""inspeciona_r5.py - inspeciona os novos clipes do Tripo, grupos de vertices do casaco
e albedo do cabelo de costas (ne) vs frente (se), renderizando pranchas rapidas para escolha de trechos."""
import json
import math
import os
import sys

kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

SAIDA = kv["saida"]
os.makedirs(SAIDA, exist_ok=True)
CONCEPT = kv["concept"]

sc = B._cena(256, 1)  # rapido 256x256 so para inspecao de trechos
cam = B._camera(sc, 256, (128.0, 224.0))

esq = os.path.join(CONCEPT, "heroi_capa_esqueleto_tripo_v1_meshopt.glb")
pivo, arms, malhas, acoes = B._acoes_do_glb(esq)
arm = arms[0]

CLIPS = [
    ("idle", "heroi_capa_parado_idle_tripo_v1_clip.glb"),
    ("slash", "heroi_capa_golpe_slash_tripo_v1_clip.glb"),
    ("chop", "heroi_capa_golpe_chop_tripo_v1_clip.glb"),
    ("fall", "heroi_capa_queda_fall_tripo_v1_clip.glb"),
    ("dive", "heroi_capa_esquiva_dive_tripo_v1_clip.glb"),
    ("run", "heroi_capa_corrida_tripo_v1_clip.glb"),
]

clip_acoes = {}
for tag, fn in CLIPS:
    p = os.path.join(CONCEPT, fn)
    novas = B._acoes_de_clipes([p])
    print("CLIP", tag, fn, [(a.name, tuple(a.frame_range)) for a in novas], flush=True)
    if novas:
        clip_acoes[tag] = novas[0]

# --- 1. Inspeciona malha, ossos, casaco e cabelo ---
info = {"ossos": [], "malhas": [], "clips": {}, "casaco": {}, "cabelo_tex": {}}
for b in arm.data.bones:
    info["ossos"].append({
        "nome": b.name,
        "pai": b.parent.name if b.parent else None,
        "head": [round(v, 4) for v in b.head_local],
        "tail": [round(v, 4) for v in b.tail_local],
    })

# Analise de vertices por altura Z na pose de descanso
bpy.context.view_layer.update()
for ob in malhas:
    me = ob.data
    vgs = [vg.name for vg in ob.vertex_groups]
    zs = [v.co.z for v in me.vertices]
    zmin, zmax = min(zs), max(zs)
    # Faixas de altura do corpo (0 = pe, 1 = topo da cabeca)
    faixas = {}
    for label, z0, z1 in [
        ("canela_pe", 0.0, 0.25),
        ("joelho_aba_baixa", 0.25, 0.42),
        ("coxa_aba_alta", 0.42, 0.56),
        ("cinto_fivela", 0.54, 0.64),
        ("tronco", 0.62, 0.80),
        ("cabeca_cabelo", 0.80, 1.01),
    ]:
        z_lo = zmin + z0 * (zmax - zmin)
        z_hi = zmin + z1 * (zmax - zmin)
        cont = {}
        n_v = 0
        for v in me.vertices:
            if z_lo <= v.co.z <= z_hi:
                n_v += 1
                for g in v.groups:
                    if g.weight >= 0.15:
                        nm = vgs[g.group]
                        cont[nm] = cont.get(nm, 0) + 1
        top = sorted(cont.items(), key=lambda kv_: -kv_[1])[:12]
        faixas[label] = {"n_verts": n_v, "top_ossos": top}
    info["malhas"].append({
        "nome": ob.name,
        "n_verts": len(me.vertices),
        "n_polys": len(me.polygons),
        "z_range": [round(zmin, 4), round(zmax, 4)],
        "faixas": faixas,
    })

# Analise da textura base na cabeca: frente (+Y ou -Y) vs costas!
# Vamos renderizar uma passada "cor" (textura pura sem luz) em se e ne, e medir a cor da cabeca!
mats = {s.material for o in malhas for s in o.material_slots if s.material}
for m in mats:
    B._saidas_de_passada(m)

# Posiciona pivo como no render_r4 (escala neutra 1.0 primeiro)
B._por_acao(arms, None)
for b in arm.pose.bones:
    b.location = (0, 0, 0)
    b.rotation_quaternion = (1, 0, 0, 0)
    b.scale = (1, 1, 1)
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
bpy.context.view_layer.update()
pts = B._vertices_mundo(malhas)
zmin = min(p.z for p in pts)
zmax = max(p.z for p in pts)
pe_ = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
pivo.location = (
    -(min(p.x for p in pe_) + max(p.x for p in pe_)) / 2,
    -(min(p.y for p in pe_) + max(p.y for p in pe_)) / 2,
    -zmin,
)
bpy.context.view_layer.update()
base = pivo.matrix_world.copy()
pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES["se"]), 4, "Z") @ base
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
cs_g = [inv @ p for p in B._vertices_mundo(malhas)]
alto_g = (max(c.y for c in cs_g) - min(c.y for c in cs_g)) / B.PX
fator = 148.0 / max(alto_g, 1e-6)
base = Matrix.Scale(fator, 4) @ base
loc0 = arm.location.copy()

# Renderiza cor pura (albedo da textura sem luz) em se e ne para medir cabelo frente vs costas
B._passada(mats, "cor")
sc.view_settings.view_transform = "Standard"
sc.render.filter_size = 1.5
sc.eevee.taa_render_samples = 4
for d in ("se", "ne"):
    pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES[d]), 4, "Z") @ base
    bpy.context.view_layer.update()
    out_p = os.path.join(SAIDA, f"albedo_descanso_{d}.png")
    sc.render.filepath = out_p
    bpy.ops.render.render(write_still=True)

# --- 2. Renderiza quadros de inspecao de cada clipe novo (albedo puro, se) ---
SAMPLES = {
    "idle": 32,
    "slash": 40,
    "chop": 40,
    "fall": 24,
    "dive": 24,
}
sc.render.resolution_x = sc.render.resolution_y = 192
sc.eevee.taa_render_samples = 2

for tag, n_samp in SAMPLES.items():
    acao = clip_acoes.get(tag)
    if acao is None:
        continue
    f0, f1 = B._por_acao(arms, acao)
    for b in arm.pose.bones:
        b.scale = (1, 1, 1)
    hip_traj = []
    rhand_traj = []
    for f in range(int(f0), int(f1) + 1):
        sc.frame_set(f)
        bpy.context.view_layer.update()
        hh = arm.pose.bones["Hip"].head.copy()
        rh = arm.pose.bones["R_Hand"].head.copy()
        hip_traj.append([f, round(hh.x, 3), round(hh.y, 3), round(hh.z, 3)])
        rhand_traj.append([f, round(rh.x, 3), round(rh.y, 3), round(rh.z, 3)])
    info["clips"][tag] = {
        "acao": acao.name,
        "f0": f0, "f1": f1, "fps": sc.render.fps,
        "dur_s": round((f1 - f0) / sc.render.fps, 3),
        "hip_f0": hip_traj[0], "hip_f1": hip_traj[-1],
        "rhand_vel": [
            [rhand_traj[i][0], round(math.dist(rhand_traj[i][1:], rhand_traj[i - 1][1:]), 4)]
            for i in range(1, len(rhand_traj))
        ],
    }

    pasta_f = os.path.join(SAIDA, "frames_" + tag)
    os.makedirs(pasta_f, exist_ok=True)
    rest_hip = arm.data.bones["Hip"].head_local
    pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES["se"]), 4, "Z") @ base
    amostras = []
    for idx in range(n_samp):
        f = f0 + (f1 - f0) * idx / max(n_samp - 1, 1)
        sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
        bpy.context.view_layer.update()
        h_now = arm.pose.bones["Hip"].head
        arm.location = loc0 - Vector((h_now.x - rest_hip.x, h_now.y - rest_hip.y, 0.0))
        bpy.context.view_layer.update()
        out_f = os.path.join(pasta_f, f"{idx:02d}.png")
        sc.render.filepath = out_f
        bpy.ops.render.render(write_still=True)
        amostras.append({"idx": idx, "frame": round(f, 2), "sec": round((f - f0) / sc.render.fps, 2)})
    info["clips"][tag]["amostras"] = amostras
    print("MAPA_OK", tag, f0, f1, flush=True)

with open(os.path.join(SAIDA, "inspecao_r5.json"), "w", encoding="utf-8") as fh:
    json.dump(info, fh, indent=1)
print("INSPECAO_R5_DONE", flush=True)
