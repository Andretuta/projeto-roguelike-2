#!/usr/bin/env python3
"""teste_fix_e_trechos.py - testa a limpeza de pesos do casaco, o albedo branco do cabelo de costas (ne)
e renderiza fatias detalhadas dos trechos candidatos de idle, chop, fall e dive."""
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

# --- FIX 1: Limpa sangramento de pesos de maos/dedos/antebracos nos vertices do casaco/pernas ---
ARM_G = {
    vg.index
    for vg in ob.vertex_groups
    if any(k in vg.name for k in ("Hand", "Forearm", "Elbow", "Index", "Mid", "Ring", "Pinky", "Thumb"))
}
LEG_G = {
    vg.index
    for vg in ob.vertex_groups
    if any(k in vg.name for k in ("Thigh", "Calf", "Knee", "Pelvis", "Hip", "Waist"))
}
vg_lthigh = ob.vertex_groups["L_Thigh"]
vg_rthigh = ob.vertex_groups["R_Thigh"]
vg_pelvis = ob.vertex_groups["Pelvis"]

fixed_coat = 0
for v in me.vertices:
    # Em A-pose, as maos/dedos reais ficam em |y| >= 0.183; todo o casaco/pernas fica em |y| < 0.180 e z < 0.60
    if v.co.z < 0.60 and abs(v.co.y) < 0.180:
        w_arm = sum(g.weight for g in v.groups if g.group in ARM_G)
        if w_arm > 0.0:
            # Remove todos os pesos de braco/mao/dedo deste vertice do casaco
            arm_ids = [g.group for g in v.groups if g.group in ARM_G]
            for gid in arm_ids:
                ob.vertex_groups[gid].remove([v.index])
            # Verifica o peso restante de perna/pelvis
            rem = [(g.group, g.weight) for g in v.groups if g.weight > 0.0]
            tot = sum(w for _, w in rem)
            if tot > 1e-4:
                for gid, w in rem:
                    ob.vertex_groups[gid].add([v.index], w / tot, "REPLACE")
            else:
                # Vertice da ponta da aba que so tinha peso de Pinky3 -> atribui a coxa do mesmo lado + pelvis
                thigh = vg_lthigh if v.co.y >= 0.0 else vg_rthigh
                w_p = max(0.0, min(0.5, (v.co.z - 0.36) / 0.20))
                thigh.add([v.index], 1.0 - w_p, "REPLACE")
                if w_p > 0.01:
                    vg_pelvis.add([v.index], w_p, "REPLACE")
            fixed_coat += 1
print("FIXED_COAT_VERTS:", fixed_coat, flush=True)

# --- FIX 2: Atributo de cabelo (tras/topo da cabeca) para equalizar albedo do cabelo no ne ---
CABECA = ("Head", "FacialBone", "L_Eye", "R_Eye")
idx_cab = {ob.vertex_groups[n].index for n in CABECA if n in ob.vertex_groups}
at_cabelo = ob.data.attributes.new("cabelo_tras", "FLOAT", "POINT")
# Transicao suave: atras dos olhos (x < 0.025) ou topo da cabeca (z > 0.925), sempre dentro da cabeca (z > 0.825)
cvals = []
for v in me.vertices:
    wc = sum(g.weight for g in v.groups if g.group in idx_cab)
    if wc > 0.3 and v.co.z > 0.825:
        # 1.0 atras de x=0.015 ou acima de z=0.935; 0.0 na face frontal (x > 0.032 e z < 0.915)
        fx = max(0.0, min(1.0, (0.032 - v.co.x) / 0.020))
        fz = max(0.0, min(1.0, (v.co.z - 0.915) / 0.022))
        cvals.append(max(fx, fz))
    else:
        cvals.append(0.0)
at_cabelo.data.foreach_set("value", cvals)

# Monta shader de cor com equalizacao do cabelo de tras (preservando a mecha ciano!)
mats = {s.material for s in ob.material_slots if s.material}
for m in mats:
    B._saidas_de_passada(m)
    nt = m.node_tree
    nodes, links = nt.nodes, nt.links
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    tex_out = bsdf.inputs["Base Color"].links[0].from_socket
    # Separa RGB da textura (espaco linear) para detectar ciano (G e B bem maiores que R)
    sep = nodes.new("ShaderNodeSeparateColor")
    links.new(tex_out, sep.inputs["Color"])
    min_gb = nodes.new("ShaderNodeMath")
    min_gb.operation = "MINIMUM"
    links.new(sep.outputs["Green"], min_gb.inputs[0])
    links.new(sep.outputs["Blue"], min_gb.inputs[1])
    diff_c = nodes.new("ShaderNodeMath")
    diff_c.operation = "SUBTRACT"
    links.new(min_gb.outputs[0], diff_c.inputs[0])
    links.new(sep.outputs["Red"], diff_c.inputs[1])
    # is_not_cyan = 1 quando (min(G,B)-R) < 0.04, 0 quando > 0.10
    not_cyan = nodes.new("ShaderNodeMapRange")
    not_cyan.clamp = True
    not_cyan.inputs["From Min"].default_value = 0.03
    not_cyan.inputs["From Max"].default_value = 0.09
    not_cyan.inputs["To Min"].default_value = 1.0
    not_cyan.inputs["To Max"].default_value = 0.0
    links.new(diff_c.outputs[0], not_cyan.inputs["Value"])

    # Luminancia da textura no cabelo: eleva cinza assado para branco-marfim claro mantendo contraste dos fios!
    # Curva suave: albedo_novo = pow(tex, 0.42) * (0.98, 0.94, 0.89) misturado por cabelo_tras * not_cyan
    # Usando Gamma 0.45 + leve ganho quente para igualar ao cabelo da frente (se)
    gam = nodes.new("ShaderNodeGamma")
    gam.inputs["Gamma"].default_value = 0.42
    links.new(tex_out, gam.inputs["Color"])
    tint = nodes.new("ShaderNodeMix")
    tint.data_type, tint.blend_type = "RGBA", "MULTIPLY"
    tint.inputs[0].default_value = 1.0
    links.new(gam.outputs["Color"], tint.inputs[6])
    tint.inputs[7].default_value = (0.96, 0.86, 0.78, 1.0)  # linear warm white matching se hair!

    at_n = nodes.new("ShaderNodeAttribute")
    at_n.attribute_type = "GEOMETRY"
    at_n.attribute_name = "cabelo_tras"
    mask_h = nodes.new("ShaderNodeMath")
    mask_h.operation = "MULTIPLY"
    links.new(at_n.outputs["Fac"], mask_h.inputs[0])
    links.new(not_cyan.outputs["Result"], mask_h.inputs[1])

    mix_tex = nodes.new("ShaderNodeMix")
    mix_tex.data_type, mix_tex.blend_type = "RGBA", "MIX"
    links.new(mask_h.outputs[0], mix_tex.inputs[0])
    links.new(tex_out, mix_tex.inputs[6])
    links.new(tint.outputs[2], mix_tex.inputs[7])

    # Troca a entrada da passada_cor para testar o albedo corrigido
    o_cor = next(n for n in nodes if n.type == "OUTPUT_MATERIAL" and n.name == "passada_cor")
    emis = o_cor.inputs["Surface"].links[0].from_node
    for lk in list(emis.inputs["Color"].links):
        links.remove(lk)
    links.new(mix_tex.outputs[2], emis.inputs["Color"])

# Carrega os clipes
clip_map = {}
for tag, fn in [
    ("idle", "heroi_capa_parado_idle_tripo_v1_clip.glb"),
    ("chop", "heroi_capa_golpe_chop_tripo_v1_clip.glb"),
    ("fall", "heroi_capa_queda_fall_tripo_v1_clip.glb"),
    ("dive", "heroi_capa_esquiva_dive_tripo_v1_clip.glb"),
    ("run", "heroi_capa_corrida_tripo_v1_clip.glb"),
]:
    clip_map[tag] = B._acoes_de_clipes([os.path.join(CONCEPT, fn)])[0]

# Proporcao calibrada (cabeca 1.28, tronco 0.96, perna 0.94 -> ~4,6 cabecas, casaco longo intacto!)
F = {"cabeca": 1.28, "tronco": 0.96, "perna": 0.94, "braco": 0.94, "mao": 1.18, "pe": 1.16}
DEDOS = ("Index", "Mid", "Ring", "Pinky", "Thumb")
for b in arm.data.bones:
    b.inherit_scale = "NONE"

def escala_de(nome):
    c = F["cabeca"]
    if nome in CABECA:
        return (c, c, c)
    if nome.startswith("NeckTwist"):
        return (1.06, 0.72, 1.06)
    if nome in ("Pelvis",):
        return (1.05, 1.02, 1.05)
    if nome in ("Waist", "Spine01", "Spine02"):
        return (1.04, F["tronco"], 1.04)
    if any(k in nome for k in ("Thigh", "Calf", "KneeShareBone")):
        return (1.05, F["perna"], 1.05)
    if nome.endswith("Foot") or nome.endswith("ToeBase"):
        return (F["pe"],) * 3
    if any(k in nome for k in ("Upperarm", "Forearm", "ElbowShareBone")):
        return (1.06, F["braco"], 1.06)
    if nome.endswith("Hand") or any(k in nome for k in DEDOS):
        return (F["mao"],) * 3
    if "Clavicle" in nome:
        return (1.0, 0.94, 1.0)
    return (1.0, 1.0, 1.0)

def aplica_escala():
    for b in arm.pose.bones:
        b.scale = escala_de(b.name)

B._por_acao(arms, None)
for b in arm.pose.bones:
    b.location = (0, 0, 0)
    b.rotation_quaternion = (1, 0, 0, 0)
aplica_escala()
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
bpy.context.view_layer.update()
pts = B._vertices_mundo(malhas)
zmin, zmax = min(p.z for p in pts), max(p.z for p in pts)
pe_ = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
pivo.location = (-(min(p.x for p in pe_) + max(p.x for p in pe_)) / 2,
                 -(min(p.y for p in pe_) + max(p.y for p in pe_)) / 2, -zmin)
bpy.context.view_layer.update()
base = pivo.matrix_world.copy()
pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES["se"]), 4, "Z") @ base
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
cs = [inv @ p for p in B._vertices_mundo(malhas)]
fator = 144.0 / max((max(c.y for c in cs) - min(c.y for c in cs)) / B.PX, 1e-6)
base = Matrix.Scale(fator, 4) @ base
loc0 = arm.location.copy()
rest_hip = arm.data.bones["Hip"].head_local

B._passada(mats, "cor")
sc.view_settings.view_transform = "Standard"
sc.render.filter_size = 1.5
sc.eevee.taa_render_samples = 4

# Teste 1: descanso se e ne (verificar casaco longo + fivela + cabelo branco ne!)
for d in ("se", "ne"):
    pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES[d]), 4, "Z") @ base
    arm.location = loc0
    bpy.context.view_layer.update()
    sc.render.filepath = os.path.join(SAIDA, f"fix_descanso_{d}.png")
    bpy.ops.render.render(write_still=True)

# Teste 2: fatias finas de chop (f=24..108, 16 amostras), fall (f=16..58, 16 amostras), dive (f=18..58, 16 amostras)
sc.render.resolution_x = sc.render.resolution_y = 224
sc.eevee.taa_render_samples = 2
FATIAS = {
    "chop_fino": ("chop", 26, 108, 16),
    "fall_fino": ("fall", 18, 56, 16),
    "dive_fino": ("dive", 20, 56, 16),
    "idle_fino": ("idle", 0, 72, 12),
}
meta = {}
for nome, (tag, fa, fb, nq) in FATIAS.items():
    acao = clip_map[tag]
    B._por_acao(arms, acao)
    aplica_escala()
    pasta = os.path.join(SAIDA, nome)
    os.makedirs(pasta, exist_ok=True)
    pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES["se"]), 4, "Z") @ base
    frames = []
    for k in range(nq):
        f = fa + (fb - fa) * k / max(nq - 1, 1)
        sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
        bpy.context.view_layer.update()
        h = arm.pose.bones["Hip"].head
        arm.location = loc0 - Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
        bpy.context.view_layer.update()
        sc.render.filepath = os.path.join(pasta, f"{k:02d}.png")
        bpy.ops.render.render(write_still=True)
        frames.append(round(f, 1))
    meta[nome] = frames
    print("FATIA_OK", nome, frames, flush=True)

with open(os.path.join(SAIDA, "fatias.json"), "w", encoding="utf-8") as fh:
    json.dump(meta, fh, indent=1)
print("TESTE_FIX_OK", flush=True)
