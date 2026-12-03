#!/usr/bin/env python3
"""render_r5.py - Rodada 5 do heroi 3D fluido (Tripo clips + casaco longo + espada da capa + cabelo ne branco).

Melhorias da Rodada 5 sobre a Rodada 4:
  1. Limpeza cirurgica dos 13.781+ vertices do casaco/cinto com peso vazado de maos/dedos/antebracos
     (L_Pinky3, R_Pinky3, Forearm, Hand) -> casaco volta a descer ate os joelhos com fivela de engrenagem visivel!
  2. Equalizacao do albedo do cabelo de costas (ne) via atributo de vertice `cabelo_tras` (preservando a mecha ciano),
     eliminando a sombra cinza-escura assada na textura do Tripo;
  3. Espada redesenhada no formato da capa (capa_K_letra_veloz_salto_1280x720.png): lamina reta clara com fio ciano,
     guarda de latao com mostrador de relogio circular e ponta ciano luminosa; mao direita fechada no cabo;
  4. Animacoes fluidas (24-27 qps em golpes/esquiva/morte, 12-15 qps em parado/corrida; duracoes e instantes de acerto
     identicos ao combate):
       - idle    (12 q @ 12 qps = 1,00 s)  <- clipe Tripo `idle` (respiracao natural + espada na guarda)
       - corrida (10 q @ 15 qps = 0,667 s) <- clipe Tripo `run`  (ciclo exato de 2 passos, ereto)
       - ataque1 (8 q, phases [2,2,4], 0,30 s = 26,7 qps) <- corte horizontal forehand SLERP suave
       - ataque2 (8 q, phases [2,2,4], 0,30 s = 26,7 qps) <- retorno diagonal backhand SLERP suave
       - ataque3 (14 q, phases [4,3,7], 0,55 s = 25,5 qps) <- clipe Tripo `chop` (golpe pesado overhead)
       - esquiva (6 q, 0,22 s = 27,3 qps)  <- dash rasante SLERP suave (clipe `dive` rejeitado: mergulho de piscina)
       - morte   (20 q, 0,80 s = 25,0 qps) <- clipe Tripo `fall` (queda completa ate o piso)
"""
import json
import math
import os
import sys

kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Quaternion, Vector  # noqa: E402

SAIDA = kv["saida"]
CONCEPT = kv["concept"]
DIRS = kv.get("dirs", "se,ne").split(",")
ANIMS = kv.get("anims", "idle,corrida,ataque1,ataque2,ataque3,esquiva,morte").split(",")
SS = int(kv.get("ss", "4"))
ALTURA = float(kv.get("altura", "143"))
ERETO = float(kv.get("ereto", "0.82"))
TAA = int(kv.get("taa", "16"))
FILTER_SIZE = float(kv.get("filter_size", "1.5"))
AMOSTRA = kv.get("amostra", "0") == "1"

# Proporcoes de jogo (~4,5-4,6 cabecas, preservando comprimento total do casaco e fivela de engrenagem!)
F = {
    "cabeca": float(kv.get("cabeca", 1.28)),
    "tronco": float(kv.get("tronco", 0.96)),
    "perna":  float(kv.get("perna",  0.94)),
    "braco":  float(kv.get("braco",  0.94)),
    "mao":    float(kv.get("mao",    1.18)),
    "pe":     float(kv.get("pe",     1.16)),
}

q = 256
sc = B._cena(q, SS)
cam = B._camera(sc, q, (128.0, 224.0))

esq_path = os.path.join(CONCEPT, "heroi_capa_esqueleto_tripo_v1_meshopt.glb")
pivo, arms, malhas, acoes = B._acoes_do_glb(esq_path)
arm = arms[0]
ob_hero = malhas[0]
me_hero = ob_hero.data

# Carrega os clipes do Tripo
CLIP_FILES = {
    "run":  "heroi_capa_corrida_tripo_v1_clip.glb",
    "idle": "heroi_capa_parado_idle_tripo_v1_clip.glb",
    "chop": "heroi_capa_golpe_chop_tripo_v1_clip.glb",
    "fall": "heroi_capa_queda_fall_tripo_v1_clip.glb",
}
clip_acoes = {}
for tag, fn in CLIP_FILES.items():
    novas = B._acoes_de_clipes([os.path.join(CONCEPT, fn)])
    if novas:
        clip_acoes[tag] = novas[0]

info = {"fatores": F, "taa": TAA, "filter_size": FILTER_SIZE, "anims": {}}


def upd():
    bpy.context.view_layer.update()


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    return tuple(srgb_lin(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4)) + (1.0,)


def curvas(acao):
    try:
        return list(acao.fcurves)
    except AttributeError:
        out = []
        for l in acao.layers:
            for s in l.strips:
                for cb in s.channelbags:
                    out += list(cb.fcurves)
        return out


def tira_curva(acao, fc):
    try:
        acao.fcurves.remove(fc)
        return
    except (AttributeError, RuntimeError, TypeError):
        pass
    for l in acao.layers:
        for s in l.strips:
            for cb in s.channelbags:
                if fc in list(cb.fcurves):
                    cb.fcurves.remove(fc)
                    return


# ===========================================================================
# 1. LIMPEZA CIRURGICA DE PESOS DO CASACO, CINTO E LUVAS
# ===========================================================================
def limpa_pesos_casaco(ob):
    me = ob.data
    arm_g = {
        vg.index for vg in ob.vertex_groups
        if any(k in vg.name for k in ("Hand", "Forearm", "Elbow", "Index", "Mid", "Ring", "Pinky", "Thumb"))
    }
    body_g = {
        vg.index for vg in ob.vertex_groups
        if any(k in vg.name for k in ("Thigh", "Calf", "Knee", "Pelvis", "Hip", "Waist", "Spine"))
    }
    vg_lthigh = ob.vertex_groups["L_Thigh"]
    vg_rthigh = ob.vertex_groups["R_Thigh"]
    vg_pelvis = ob.vertex_groups["Pelvis"]
    vg_waist = ob.vertex_groups["Waist"]
    vg_lhand = ob.vertex_groups["L_Hand"]
    vg_rhand = ob.vertex_groups["R_Hand"]

    n_coat = 0
    n_glove = 0
    for v in me.vertices:
        z, ay = v.co.z, abs(v.co.y)
        # Caso A: vertices do casaco, pernas e cinto (em A-pose ficam dentro de |y| < 0.178 abaixo de z=0.66;
        # no cinto z in [0.56, 0.66] a largura do tronco e |y| < 0.135)
        is_lower_coat = (z < 0.59 and ay < 0.178)
        is_belt_waist = (0.59 <= z < 0.67 and ay < 0.138)
        if is_lower_coat or is_belt_waist:
            arm_ids = [g.group for g in v.groups if g.group in arm_g and g.weight > 0.0]
            if arm_ids:
                for gid in arm_ids:
                    ob.vertex_groups[gid].remove([v.index])
                rem = [(g.group, g.weight) for g in v.groups if g.weight > 0.0]
                tot = sum(w for _, w in rem)
                if tot > 1e-4:
                    for gid, w in rem:
                        ob.vertex_groups[gid].add([v.index], w / tot, "REPLACE")
                else:
                    if z >= 0.56:
                        vg_waist.add([v.index], 0.6, "REPLACE")
                        vg_pelvis.add([v.index], 0.4, "REPLACE")
                    else:
                        thigh = vg_lthigh if v.co.y >= 0.0 else vg_rthigh
                        w_p = max(0.0, min(0.5, (z - 0.36) / 0.20))
                        thigh.add([v.index], 1.0 - w_p, "REPLACE")
                        if w_p > 0.01:
                            vg_pelvis.add([v.index], w_p, "REPLACE")
                n_coat += 1
        # Caso B: vertices reais das luvas/maos/dedos (|y| >= 0.180 e z < 0.62) nunca devem ficar presos ao cinto/coxas!
        elif z < 0.62 and ay >= 0.180:
            body_ids = [g.group for g in v.groups if g.group in body_g and g.weight > 0.0]
            if body_ids:
                for gid in body_ids:
                    ob.vertex_groups[gid].remove([v.index])
                rem = [(g.group, g.weight) for g in v.groups if g.weight > 0.0]
                tot = sum(w for _, w in rem)
                if tot > 1e-4:
                    for gid, w in rem:
                        ob.vertex_groups[gid].add([v.index], w / tot, "REPLACE")
                else:
                    (vg_lhand if v.co.y >= 0.0 else vg_rhand).add([v.index], 1.0, "REPLACE")
                n_glove += 1
    return n_coat, n_glove


n_coat, n_glove = limpa_pesos_casaco(ob_hero)
info["pesos_limpos"] = {"casaco_cinto": n_coat, "luvas": n_glove}
print("R5_PESOS_LIMPOS", n_coat, n_glove, flush=True)


# ===========================================================================
# 2. ATRIBUTOS DE VERTICE: ROSTO + CABELO DE COSTAS (NE) + FIVELA
# ===========================================================================
CABECA = ("Head", "FacialBone", "L_Eye", "R_Eye")
for ob in malhas:
    idx_cab = {ob.vertex_groups[n].index for n in CABECA if n in ob.vertex_groups}
    at_rosto = ob.data.attributes.get("rosto") or ob.data.attributes.new("rosto", "FLOAT", "POINT")
    at_cab = ob.data.attributes.get("cabelo_tras") or ob.data.attributes.new("cabelo_tras", "FLOAT", "POINT")
    rvals, cvals = [], []
    for v in ob.data.vertices:
        wc = sum(g.weight for g in v.groups if g.group in idx_cab)
        rvals.append(wc)
        # Cabelo de tras e topo da cabeca: x < 0.025 (atras dos olhos) ou z > 0.922 (topo do cabelo)
        if wc > 0.25 and v.co.z > 0.822:
            fx = max(0.0, min(1.0, (0.026 - v.co.x) / 0.022))
            fz = max(0.0, min(1.0, (v.co.z - 0.918) / 0.022))
            cvals.append(max(fx, fz))
        else:
            cvals.append(0.0)
    at_rosto.data.foreach_set("value", rvals)
    at_cab.data.foreach_set("value", cvals)


# ===========================================================================
# 3. SHADER TOON QUENTE + EQUALIZACAO DE CABELO BRANCO + NORMAIS BACKFACING
# ===========================================================================
SOMBRA_CORPO = (0.82, 0.79, 0.80, 1.0)
MEIO_CORPO = (1.16, 1.09, 1.00, 1.0)
CLARO_CORPO = (1.35, 1.24, 1.09, 1.0)

SOMBRA_ROSTO = (0.98, 0.94, 0.91, 1.0)
MEIO_ROSTO = (1.16, 1.11, 1.04, 1.0)
CLARO_ROSTO = (1.28, 1.21, 1.10, 1.0)


def _monta_rampa(nodes, links, bw_out, c0, c1, c2, p1=0.14, p2=0.56):
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    el = ramp.color_ramp.elements
    el[0].position, el[0].color = 0.0, c0
    el[1].position, el[1].color = p1, c1
    e3 = el.new(p2)
    e3.color = c2
    links.new(bw_out, ramp.inputs[0])
    return ramp.outputs[0]


def _corrige_passada_nor_backfacing(mat):
    nt = mat.node_tree
    nodes, links = nt.nodes, nt.links
    o_nor = next((n for n in nodes if n.type == "OUTPUT_MATERIAL" and n.name == "passada_nor"), None)
    if o_nor is None:
        return
    geo = nodes.new("ShaderNodeNewGeometry")
    neg = nodes.new("ShaderNodeVectorMath")
    neg.operation = "SCALE"
    neg.inputs["Scale"].default_value = -1.0
    links.new(geo.outputs["Normal"], neg.inputs[0])

    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "VECTOR"
    vec_a = next(s for s in mix.inputs if s.name == "A" and s.type == "VECTOR")
    vec_b = next(s for s in mix.inputs if s.name == "B" and s.type == "VECTOR")
    vec_out = next(s for s in mix.outputs if s.type == "VECTOR")
    links.new(geo.outputs["Backfacing"], mix.inputs["Factor"])
    links.new(geo.outputs["Normal"], vec_a)
    links.new(neg.outputs["Vector"], vec_b)

    xf = nodes.new("ShaderNodeVectorTransform")
    xf.vector_type, xf.convert_from, xf.convert_to = "NORMAL", "WORLD", "CAMERA"
    norm = nodes.new("ShaderNodeVectorMath")
    norm.operation = "NORMALIZE"
    flip = nodes.new("ShaderNodeVectorMath")
    flip.operation = "MULTIPLY"
    flip.inputs[1].default_value = (1.0, 1.0, -1.0)
    mad = nodes.new("ShaderNodeVectorMath")
    mad.operation = "MULTIPLY_ADD"
    mad.inputs[1].default_value = (0.5, 0.5, 0.5)
    mad.inputs[2].default_value = (0.5, 0.5, 0.5)
    e_nor = nodes.new("ShaderNodeEmission")

    links.new(vec_out, xf.inputs[0])
    links.new(xf.outputs[0], norm.inputs[0])
    links.new(norm.outputs[0], flip.inputs[0])
    links.new(flip.outputs[0], mad.inputs[0])
    links.new(mad.outputs[0], e_nor.inputs["Color"])
    for lk in list(o_nor.inputs["Surface"].links):
        links.remove(lk)
    links.new(e_nor.outputs[0], o_nor.inputs["Surface"])


def _equaliza_cabelo_tras(nodes, links, fonte):
    """Eleva o albedo cinza assado do cabelo de costas (ne) para o mesmo branco-marfim do se,
    preservando integralmente a mecha ciano e o contraste suave entre as mechas."""
    sep = nodes.new("ShaderNodeSeparateColor")
    links.new(fonte, sep.inputs["Color"])
    min_gb = nodes.new("ShaderNodeMath")
    min_gb.operation = "MINIMUM"
    links.new(sep.outputs["Green"], min_gb.inputs[0])
    links.new(sep.outputs["Blue"], min_gb.inputs[1])
    diff_c = nodes.new("ShaderNodeMath")
    diff_c.operation = "SUBTRACT"
    links.new(min_gb.outputs[0], diff_c.inputs[0])
    links.new(sep.outputs["Red"], diff_c.inputs[1])

    not_cyan = nodes.new("ShaderNodeMapRange")
    not_cyan.clamp = True
    not_cyan.inputs["From Min"].default_value = 0.025
    not_cyan.inputs["From Max"].default_value = 0.085
    not_cyan.inputs["To Min"].default_value = 1.0
    not_cyan.inputs["To Max"].default_value = 0.0
    links.new(diff_c.outputs[0], not_cyan.inputs["Value"])

    # Tambem protege pele do pescoco/orelha (R - B > 0.14 em linear)
    diff_skin = nodes.new("ShaderNodeMath")
    diff_skin.operation = "SUBTRACT"
    links.new(sep.outputs["Red"], diff_skin.inputs[0])
    links.new(sep.outputs["Blue"], diff_skin.inputs[1])
    not_skin = nodes.new("ShaderNodeMapRange")
    not_skin.clamp = True
    not_skin.inputs["From Min"].default_value = 0.09
    not_skin.inputs["From Max"].default_value = 0.17
    not_skin.inputs["To Min"].default_value = 1.0
    not_skin.inputs["To Max"].default_value = 0.0
    links.new(diff_skin.outputs[0], not_skin.inputs["Value"])

    # Gamma 0.23 + tom branco-marfim luminoso (iguala exatamente o cabelo branco do se: L ~205-210!)
    gam = nodes.new("ShaderNodeGamma")
    gam.inputs["Gamma"].default_value = 0.23
    links.new(fonte, gam.inputs["Color"])
    tint = nodes.new("ShaderNodeMix")
    tint.data_type, tint.blend_type = "RGBA", "MULTIPLY"
    tint.inputs[0].default_value = 1.0
    links.new(gam.outputs["Color"], tint.inputs[6])
    tint.inputs[7].default_value = (1.06, 0.99, 0.92, 1.0)

    at_c = nodes.new("ShaderNodeAttribute")
    at_c.attribute_type = "GEOMETRY"
    at_c.attribute_name = "cabelo_tras"
    m1 = nodes.new("ShaderNodeMath")
    m1.operation = "MULTIPLY"
    links.new(at_c.outputs["Fac"], m1.inputs[0])
    links.new(not_cyan.outputs["Result"], m1.inputs[1])
    m2 = nodes.new("ShaderNodeMath")
    m2.operation = "MULTIPLY"
    links.new(m1.outputs[0], m2.inputs[0])
    links.new(not_skin.outputs["Result"], m2.inputs[1])

    mix_tex = nodes.new("ShaderNodeMix")
    mix_tex.data_type, mix_tex.blend_type = "RGBA", "MIX"
    links.new(m2.outputs[0], mix_tex.inputs[0])
    links.new(fonte, mix_tex.inputs[6])
    links.new(tint.outputs[2], mix_tex.inputs[7])
    return mix_tex.outputs[2]


def toon(m, fonte=None, cor=None, emite=False, mascara=False):
    m.use_nodes = True
    nt = m.node_tree
    nodes, links = nt.nodes, nt.links
    bsdf = [n for n in nodes if n.type == "BSDF_PRINCIPLED"]
    if bsdf and fonte is None and bsdf[0].inputs["Base Color"].is_linked:
        fonte = bsdf[0].inputs["Base Color"].links[0].from_socket
    for n in nodes:
        if n.type == "TEX_IMAGE":
            n.interpolation = "Cubic"
    if mascara and fonte is not None:
        fonte = _equaliza_cabelo_tras(nodes, links, fonte)

    em = nodes.new("ShaderNodeEmission")
    if emite:
        em.inputs[0].default_value = cor
    else:
        dif = nodes.new("ShaderNodeBsdfDiffuse")
        dif.inputs["Color"].default_value = (1, 1, 1, 1)
        s2r = nodes.new("ShaderNodeShaderToRGB")
        links.new(dif.outputs[0], s2r.inputs[0])
        bw = nodes.new("ShaderNodeRGBToBW")
        links.new(s2r.outputs[0], bw.inputs[0])

        r_corpo = _monta_rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO, 0.14, 0.56)
        if mascara and fonte is not None:
            r_rosto = _monta_rampa(nodes, links, bw.outputs[0], SOMBRA_ROSTO, MEIO_ROSTO, CLARO_ROSTO, 0.08, 0.58)
            at = nodes.new("ShaderNodeAttribute")
            at.attribute_type = "GEOMETRY"
            at.attribute_name = "rosto"
            gt = nodes.new("ShaderNodeMath")
            gt.operation = "GREATER_THAN"
            gt.inputs[1].default_value = 0.5
            links.new(at.outputs["Fac"], gt.inputs[0])
            mix_r = nodes.new("ShaderNodeMix")
            mix_r.data_type, mix_r.blend_type = "RGBA", "MIX"
            links.new(gt.outputs[0], mix_r.inputs[0])
            links.new(r_corpo, mix_r.inputs[6])
            links.new(r_rosto, mix_r.inputs[7])
            luz_final = mix_r.outputs[2]
        else:
            luz_final = r_corpo

        mul = nodes.new("ShaderNodeMix")
        mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
        mul.inputs[0].default_value = 1.0
        if fonte is not None:
            links.new(fonte, mul.inputs[6])
        else:
            mul.inputs[6].default_value = cor
        links.new(luz_final, mul.inputs[7])
        links.new(mul.outputs[2], em.inputs[0])

    outs = [n for n in nodes if n.type == "OUTPUT_MATERIAL"]
    out = outs[0] if outs else nodes.new("ShaderNodeOutputMaterial")
    links.new(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = False
    B._saidas_de_passada(m)
    _corrige_passada_nor_backfacing(m)
    out.name = "passada_toon"


mats = {s.material for o in malhas for s in o.material_slots if s.material}
for m in mats:
    toon(m, mascara=True)


# ===========================================================================
# 4. ESPADA DA CAPA (capa_K_letra_veloz_salto_1280x720.png)
# Lamina reta clara + fio/ponta ciano luminosa + guarda de latao com relogio!
# ===========================================================================
partes_espada = []


def novo_mat(nome, hexcor, emite=False):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    toon(m, cor=hexlin(hexcor), emite=emite)
    return m


def obj_espada(nome, bm, mat):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(nome, me)
    sc.collection.objects.link(ob)
    partes_espada.append(ob)
    return ob


m_cabo = novo_mat("espada_cabo", "6b4428")
m_latao = novo_mat("espada_latao", "e2b444")
m_latao_esc = novo_mat("espada_latao_esc", "9c7224")
m_mostrador = novo_mat("espada_mostrador", "1d2b46")
m_lamina = novo_mat("espada_lamina", "dde6f5")      # aco-marfim claro (nao fica roxo na sala!)
m_fio_ciano = novo_mat("espada_fio_ciano", "5be8f0", emite=True)
m_ponta = novo_mat("espada_ponta", "3fe0e8", emite=True)

L_LAM = float(kv.get("lamina", "0.49"))  # grande e heroica, reta como na capa K!

# Cabo de couro marrom (centrado na mao em y=0)
bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=10, radius1=0.013, radius2=0.014, depth=0.11,
    matrix=Matrix.Translation((0, -0.005, 0)) @ Matrix.Rotation(math.radians(-90), 4, "X"),
)
obj_espada("espada_cabo", bm, m_cabo)

# Pomo de latao em engrenagem/esfera na ponta traseira do cabo
bm = bmesh.new()
bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.023, matrix=Matrix.Translation((0, -0.068, 0)))
obj_espada("espada_pomo", bm, m_latao)

# Guarda reta de latao (bracos horizontais largos, com pontas chanfradas como na capa K)
bm = bmesh.new()
bmesh.ops.create_cube(
    bm, size=1.0,
    matrix=Matrix.Translation((0, 0.056, 0)) @ Matrix.Diagonal((0.165, 0.022, 0.022, 1.0)),
)
obj_espada("espada_guarda_barra", bm, m_latao)
for sx in (-0.084, 0.084):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, segments=10, radius1=0.017, radius2=0.011, depth=0.024,
        matrix=Matrix.Translation((sx, 0.056, 0)) @ Matrix.Rotation(math.radians(90 if sx > 0 else -90), 4, "Y"),
    )
    obj_espada("espada_guarda_ponta", bm, m_latao)

# Motivo de relogio circular de latao no centro da guarda (aro + mostrador + pino)
bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=18, radius1=0.036, radius2=0.036, depth=0.028,
    matrix=Matrix.Translation((0, 0.060, 0)),
)
obj_espada("espada_relogio_aro", bm, m_latao)

bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=16, radius1=0.024, radius2=0.024, depth=0.032,
    matrix=Matrix.Translation((0, 0.060, 0)),
)
obj_espada("espada_relogio_face", bm, m_mostrador)

bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=10, radius1=0.010, radius2=0.010, depth=0.036,
    matrix=Matrix.Translation((0, 0.060, 0)),
)
obj_espada("espada_relogio_eixo", bm, m_latao_esc)

# Lamina reta facetada (forma diamante/losango no corte transversal, encorpada para ler bem em qualquer angulo!)
y0, y_mid, y_tip = 0.070, 0.070 + L_LAM * 0.72, 0.070 + L_LAM
w0, wm, e0, em = 0.036, 0.026, 0.017, 0.013
bm = bmesh.new()
v0 = [bm.verts.new(p) for p in [(-w0, y0, 0), (0, y0, e0), (w0, y0, 0), (0, y0, -e0)]]
v1 = [bm.verts.new(p) for p in [(-wm, y_mid, 0), (0, y_mid, em), (wm, y_mid, 0), (0, y_mid, -em)]]
for i in range(4):
    j = (i + 1) % 4
    bm.faces.new((v0[i], v0[j], v1[j], v1[i]))
bm.faces.new(tuple(reversed(v0)))
bm.faces.new(tuple(v1))
obj_espada("espada_lamina", bm, m_lamina)

# Detalhe ciano na base da lamina (losango de energia perto da guarda, como na capa K)
bm = bmesh.new()
yd0, yd1 = y0 + 0.035, y0 + 0.115
cd = [
    bm.verts.new((0, yd0, 0)),
    bm.verts.new((0.022, (yd0 + yd1) * 0.5, 0)),
    bm.verts.new((0, yd1, 0)),
    bm.verts.new((-0.022, (yd0 + yd1) * 0.5, 0)),
    bm.verts.new((0, (yd0 + yd1) * 0.5, 0.016)),
    bm.verts.new((0, (yd0 + yd1) * 0.5, -0.016)),
]
for a_, b_ in ((0, 1), (1, 2), (2, 3), (3, 0)):
    bm.faces.new((cd[a_], cd[b_], cd[4]))
    bm.faces.new((cd[b_], cd[a_], cd[5]))
obj_espada("espada_nucleo_ciano", bm, m_fio_ciano)

# Fio ciano brilhante ao longo das duas bordas da lamina (leitura iconica da capa K!)
for sx in (-1.0, 1.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(
        bm, size=1.0,
        matrix=Matrix.Translation((sx * 0.030, (y0 + y_mid) * 0.5, 0))
        @ Matrix.Rotation(math.radians(-sx * 1.4), 4, "Z")
        @ Matrix.Diagonal((0.008, (y_mid - y0) * 0.96, 0.007, 1.0)),
    )
    obj_espada("espada_fio", bm, m_fio_ciano)

# Ponta longa e afiada ciano emissiva (terco final da lamina, igual a capa K!)
bm = bmesh.new()
vp = [bm.verts.new(p) for p in [(-wm * 1.05, y_mid - 0.012, 0), (0, y_mid - 0.012, em * 1.05),
                                (wm * 1.05, y_mid - 0.012, 0), (0, y_mid - 0.012, -em * 1.05)]]
vtip = bm.verts.new((0, y_tip, 0))
for i in range(4):
    j = (i + 1) % 4
    bm.faces.new((vp[i], vp[j], vtip))
bm.faces.new(tuple(reversed(vp)))
obj_espada("espada_ponta", bm, m_ponta)


# ===========================================================================
# 5. RIG, ESCALA DE PROPORCAO E FECHAMENTO DA MAO DIREITA NO CABO
# ===========================================================================
DEDOS = ("Index", "Mid", "Ring", "Pinky", "Thumb")


def escala_de(nome):
    c = F["cabeca"]
    if nome in CABECA:
        return (c, c, c)
    if nome.startswith("NeckTwist"):
        return (1.06, 0.72, 1.06)
    if nome == "Pelvis":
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


for b in arm.data.bones:
    b.inherit_scale = "NONE"


def aplica_escala():
    for b in arm.pose.bones:
        b.scale = escala_de(b.name)


def zera_pose():
    for b in arm.pose.bones:
        b.location = (0, 0, 0)
        b.rotation_quaternion = (1, 0, 0, 0)
        b.scale = escala_de(b.name)


def fecha_maos(so_direita=False):
    """Fecha os dedos em punho firme no cabo da espada (sem afetar o casaco, que ja foi limpo!)."""
    eixo = Vector((1, 0, 0))
    ang_base = math.radians(78.0)
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            if so_direita and b.name.startswith("L_"):
                continue
            ang = ang_base * (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


# Remove curvas dos dedos da mao direita (e esquerda na corrida/chop) dos clipes para fechar firme no cabo!
for tag, acao in clip_acoes.items():
    for fc in curvas(acao):
        if any(k in fc.data_path for k in DEDOS):
            if tag in ("run", "chop", "idle") or 'pose.bones["R_' in fc.data_path:
                tira_curva(acao, fc)


def posiciona_espada_dir(dir_arm, desloc_mao=(0.0, 0.0, 0.0)):
    """Coloca a espada na mao direita apontando na direcao dir_arm (espaco da armadura)."""
    upd()
    pbh = arm.pose.bones["R_Hand"]
    meio_local = pbh.head + (pbh.tail - pbh.head) * 0.62 + Vector(desloc_mao)
    meio = arm.matrix_world @ meio_local
    dirc = (arm.matrix_world.to_3x3().normalized() @ Vector(dir_arm)).normalized()
    up_ = Vector((0, 0, 1))
    if abs(dirc.dot(up_)) > 0.96:
        up_ = Vector((1, 0, 0))
    xl = dirc.cross(up_).normalized()
    zl = xl.cross(dirc).normalized()
    esc = arm.matrix_world.to_scale()
    s = (esc.x + esc.y + esc.z) / 3.0
    mw = Matrix.Translation(meio) @ Matrix((xl, dirc, zl)).transposed().to_4x4() @ Matrix.Scale(s, 4)
    for ob in partes_espada:
        ob.parent = None
        ob.matrix_world = mw
    upd()


def posiciona_espada_da_mao(pitch_extra_deg=0.0):
    """Calcula a direcao natural da espada a partir da orientacao real do punho direito no clipe Tripo."""
    upd()
    pbh = arm.pose.bones["R_Hand"]
    pbf = arm.pose.bones["R_Forearm"]
    # O cabo atravessa a palma (eixo X local da mao ou perpendicular ao antebraco para frente-baixo)
    hand_mat = pbh.matrix.to_3x3().normalized()
    # Em rest pose da R_Hand: +X e para frente (+X do corpo, polegar), +Y e ao longo dos dedos, +Z e costas da mao
    # Uma espada segura no punho aponta em +X local da mao (para frente do polegar) com leve inclinacao para +Y!
    d_loc = (hand_mat @ Vector((0.88, 0.44, 0.16))).normalized()
    if abs(pitch_extra_deg) > 0.01:
        fdir = (pbf.tail - pbf.head).normalized()
        ax = fdir.cross(d_loc)
        if ax.length > 1e-4:
            d_loc = (Quaternion(ax.normalized(), math.radians(pitch_extra_deg)) @ d_loc).normalized()
    posiciona_espada_dir(d_loc)


# Luz solar para o toon
sun_d = bpy.data.lights.new("sol", "SUN")
sun_d.energy = math.pi
sun_d.use_shadow = False
sun = bpy.data.objects.new("sol", sun_d)
sc.collection.objects.link(sun)
L_ = (cam.matrix_world.to_3x3() @ Vector(B.LUZ_DIR)).normalized()
sun.rotation_euler = L_.to_track_quat("Z", "Y").to_euler()
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0, 0, 0)


# ===========================================================================
# 6. SISTEMA DE KEYFRAMES SLERP SUAVE PARA ATAQUE1 (8q), ATAQUE2 (8q), ESQUIVA (6q)
# ===========================================================================
def mira(nome, alvo):
    upd()
    pb = arm.pose.bones[nome]
    d = (pb.tail - pb.head).normalized()
    t = Vector(alvo).normalized()
    R = d.rotation_difference(t).to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix
    upd()


def gira_osso(nome, eixo_arm, graus):
    upd()
    pb = arm.pose.bones[nome]
    R = Quaternion(Vector(eixo_arm).normalized(), math.radians(graus)).to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix
    upd()


def descanso_dir(nome):
    b = arm.data.bones[nome]
    return (b.tail_local - b.head_local).normalized()


def captura_pose(esp_dir):
    """Salva o estado completo de quaternions + localizacao do Hip + direcao da espada."""
    upd()
    snap = {
        "hip_loc": arm.pose.bones["Hip"].location.copy(),
        "rots": {b.name: b.rotation_quaternion.copy() for b in arm.pose.bones},
        "esp": Vector(esp_dir).normalized(),
    }
    return snap


def aplica_pose_interp(snap_a, snap_b, t):
    """Interpola suavemente (SLERP) entre duas poses chave."""
    B._por_acao(arms, None)
    zera_pose()
    arm.pose.bones["Hip"].location = snap_a["hip_loc"].lerp(snap_b["hip_loc"], t)
    for b in arm.pose.bones:
        qa = snap_a["rots"][b.name]
        qb = snap_b["rots"][b.name]
        if qa.dot(qb) < 0.0:
            qb = -qb
        b.rotation_quaternion = qa.slerp(qb, t)
    fecha_maos(so_direita=False)
    upd()
    # SLERP tambem no vetor da espada para o arco de corte ficar fluido e sem encurtar!
    ea, eb = snap_a["esp"], snap_b["esp"]
    q_esp = ea.rotation_difference(eb)
    q_part = Quaternion((1, 0, 0, 0)).slerp(q_esp, t)
    return (q_part @ ea).normalized()


def aplica_pose_lista(chaves, u):
    """Amostra uma linha do tempo normalizada u in [0, 1] sobre uma lista [(t_i, snap_i), ...]."""
    if u <= chaves[0][0]:
        return aplica_pose_interp(chaves[0][1], chaves[0][1], 0.0)
    if u >= chaves[-1][0]:
        return aplica_pose_interp(chaves[-1][1], chaves[-1][1], 0.0)
    for i in range(len(chaves) - 1):
        t0, s0 = chaves[i]
        t1, s1 = chaves[i + 1]
        if t0 <= u <= t1:
            local = (u - t0) / max(t1 - t0, 1e-6)
            return aplica_pose_interp(s0, s1, local)
    return aplica_pose_interp(chaves[-1][1], chaves[-1][1], 0.0)


def _pose_guarda_snap(s=0.0):
    B._por_acao(arms, None)
    zera_pose()
    fecha_maos()
    upd()
    hip = arm.pose.bones["Hip"]
    hip.matrix = Matrix.Translation((0.0, 0.0, -0.015 + 0.008 * s)) @ hip.matrix
    upd()
    mira("Waist", (0.05 + 0.01 * s, 0.0, 0.998))
    mira("Spine02", (0.04 + 0.01 * s, -0.02, 0.998))
    mira("R_Upperarm", (0.08, -0.46, -0.88))
    mira("R_Forearm", (0.44, -0.46, -0.77 + 0.02 * s))
    mira("R_Hand", (0.48, -0.44, -0.76 + 0.02 * s))
    mira("L_Upperarm", (0.14, 0.28, -0.95))
    mira("L_Forearm", (0.76, 0.22, -0.42 + 0.03 * s))
    mira("L_Hand", (0.82, 0.16, -0.36 + 0.03 * s))
    mira("L_Thigh", (0.24, 0.22, -0.94))
    mira("L_Calf", (0.03, 0.15, -0.98))
    mira("R_Thigh", (-0.12, -0.25, -0.96))
    mira("R_Calf", (-0.20, -0.15, -0.97))
    mira("Head", descanso_dir("Head") + Vector((-0.16, 0.0, 0.11 + 0.01 * s)))
    return captura_pose((0.36, -0.68, -0.60 + 0.03 * s))


def _build_ataque1_chaves():
    """8 quadros (phases [2, 2, 4]): corte horizontal largo direita->esquerda."""
    # k=0,1: windup (coil direita); k=2,3: active (corte largo frente->esquerda); k=4..7: follow-through e volta
    snaps = []
    # t=0.00: inicio do preparo (saindo da guarda para a direita)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.02, -0.01, -0.02)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.03, -0.04, 0.99)); gira_osso("Waist", (0, 0, 1), -16)
    mira("Spine02", (0.02, -0.04, 0.99)); gira_osso("Spine02", (0, 0, 1), -14)
    mira("R_Upperarm", (-0.12, -0.72, 0.22)); mira("R_Forearm", (-0.10, -0.76, 0.24)); mira("R_Hand", (-0.12, -0.74, 0.26))
    mira("L_Upperarm", (0.40, 0.42, -0.80)); mira("L_Forearm", (0.84, 0.16, -0.48))
    mira("L_Thigh", (0.28, 0.22, -0.93)); mira("L_Calf", (0.04, 0.14, -0.98))
    mira("R_Thigh", (-0.18, -0.28, -0.94)); mira("R_Calf", (-0.26, -0.16, -0.95))
    mira("Head", descanso_dir("Head") + Vector((-0.15, 0.04, 0.11)))
    snaps.append((0.00, captura_pose((-0.12, -0.76, 0.42))))

    # t=0.143 (k=1): pico do preparo (torcido atras-direita, espada alta)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.05, -0.02, -0.03)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.01, -0.07, 0.99)); gira_osso("Waist", (0, 0, 1), -32)
    mira("Spine02", (-0.01, -0.06, 0.99)); gira_osso("Spine02", (0, 0, 1), -26)
    mira("R_Upperarm", (-0.30, -0.76, 0.56)); mira("R_Forearm", (-0.42, -0.70, 0.56)); mira("R_Hand", (-0.44, -0.66, 0.60))
    mira("L_Upperarm", (0.58, 0.42, -0.68)); mira("L_Forearm", (0.90, 0.10, -0.42))
    mira("L_Thigh", (0.34, 0.24, -0.91)); mira("L_Calf", (0.05, 0.15, -0.98))
    mira("R_Thigh", (-0.24, -0.32, -0.91)); mira("R_Calf", (-0.34, -0.18, -0.92))
    mira("Head", descanso_dir("Head") + Vector((-0.16, 0.06, 0.12)))
    snaps.append((1.0 / 7.0, captura_pose((-0.34, -0.62, 0.70))))

    # t=0.286 (k=2): ATIVO 1 (inicio do corte largo varrendo aberto diante da camera)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.06, 0.01, -0.04)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.20, 0.02, 0.98)); gira_osso("Waist", (0, 0, 1), 10)
    mira("Spine02", (0.22, 0.03, 0.97)); gira_osso("Spine02", (0, 0, 1), 12)
    mira("R_Upperarm", (0.82, -0.35, -0.02)); mira("R_Forearm", (0.90, -0.26, -0.04)); mira("R_Hand", (0.92, -0.22, -0.04))
    mira("L_Upperarm", (-0.25, 0.68, -0.68)); mira("L_Forearm", (-0.48, 0.68, -0.54))
    mira("L_Thigh", (0.44, 0.24, -0.86)); mira("L_Calf", (-0.02, 0.15, -0.98))
    mira("R_Thigh", (-0.34, -0.28, -0.89)); mira("R_Calf", (-0.48, -0.16, -0.86))
    mira("Head", descanso_dir("Head") + Vector((-0.22, -0.02, 0.16)))
    snaps.append((2.0 / 7.0, captura_pose((0.86, -0.48, -0.04))))

    # t=0.429 (k=3): ATIVO 2 (extensao maxima do corte atravessando a frente-esquerda!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.09, 0.02, -0.05)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.24, 0.05, 0.97)); gira_osso("Waist", (0, 0, 1), 30)
    mira("Spine02", (0.26, 0.06, 0.96)); gira_osso("Spine02", (0, 0, 1), 26)
    mira("R_Upperarm", (0.76, 0.45, -0.22)); mira("R_Forearm", (0.78, 0.56, -0.16)); mira("R_Hand", (0.76, 0.62, -0.14))
    mira("L_Upperarm", (-0.45, 0.72, -0.52)); mira("L_Forearm", (-0.68, 0.62, -0.38))
    mira("L_Thigh", (0.48, 0.24, -0.84)); mira("L_Calf", (-0.05, 0.15, -0.98))
    mira("R_Thigh", (-0.38, -0.28, -0.88)); mira("R_Calf", (-0.52, -0.16, -0.84))
    mira("Head", descanso_dir("Head") + Vector((-0.24, -0.06, 0.18)))
    snaps.append((3.0 / 7.0, captura_pose((0.68, 0.72, -0.12))))

    # t=0.571 (k=4): arrasto final (lamina cruza completa para a esquerda)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.06, 0.03, -0.04)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.18, 0.05, 0.98)); gira_osso("Waist", (0, 0, 1), 36)
    mira("Spine02", (0.18, 0.05, 0.98)); gira_osso("Spine02", (0, 0, 1), 24)
    mira("R_Upperarm", (0.44, 0.68, -0.56)); mira("R_Forearm", (0.26, 0.86, -0.42)); mira("R_Hand", (0.16, 0.92, -0.36))
    mira("L_Upperarm", (-0.34, 0.58, -0.74)); mira("L_Forearm", (-0.28, 0.62, -0.72))
    mira("L_Thigh", (0.40, 0.24, -0.88)); mira("L_Calf", (0.01, 0.16, -0.98))
    mira("R_Thigh", (-0.28, -0.28, -0.91)); mira("R_Calf", (-0.38, -0.16, -0.91))
    mira("Head", descanso_dir("Head") + Vector((-0.20, -0.05, 0.15)))
    snaps.append((4.0 / 7.0, captura_pose((0.12, 0.94, -0.28))))

    # t=1.00 (k=7): retorna a guarda (k=5 e k=6 saem interpolados fluidamente!)
    snaps.append((1.0, _pose_guarda_snap(0.2)))
    return snaps


def _build_ataque2_chaves():
    """8 quadros (phases [2, 2, 4]): retorno diagonal backhand esquerda-baixo -> direita-cima."""
    snaps = []
    # t=0.00 (k=0): encadeia da esquerda-baixo
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.01, 0.02, -0.04)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.16, 0.05, 0.98)); gira_osso("Waist", (0, 0, 1), 28)
    mira("Spine02", (0.16, 0.05, 0.98)); gira_osso("Spine02", (0, 0, 1), 18)
    mira("R_Upperarm", (0.36, 0.58, -0.72)); mira("R_Forearm", (0.24, 0.76, -0.60)); mira("R_Hand", (0.18, 0.80, -0.58))
    mira("L_Upperarm", (-0.26, 0.52, -0.81)); mira("L_Forearm", (-0.38, 0.52, -0.76))
    mira("L_Thigh", (0.30, 0.25, -0.92)); mira("L_Calf", (0.01, 0.16, -0.98))
    mira("R_Thigh", (-0.18, -0.26, -0.95)); mira("R_Calf", (-0.28, -0.16, -0.94))
    mira("Head", descanso_dir("Head") + Vector((-0.18, -0.03, 0.13)))
    snaps.append((0.00, captura_pose((-0.08, 0.84, -0.52))))

    # t=0.143 (k=1): preparo fundo esquerda-baixo
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.03, 0.03, -0.06)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.20, 0.07, 0.97)); gira_osso("Waist", (0, 0, 1), 38)
    mira("Spine02", (0.20, 0.07, 0.97)); gira_osso("Spine02", (0, 0, 1), 26)
    mira("R_Upperarm", (0.30, 0.62, -0.72)); mira("R_Forearm", (0.12, 0.78, -0.60)); mira("R_Hand", (0.04, 0.80, -0.60))
    mira("L_Upperarm", (-0.36, 0.58, -0.73)); mira("L_Forearm", (-0.50, 0.54, -0.68))
    mira("L_Thigh", (0.34, 0.26, -0.90)); mira("L_Calf", (-0.02, 0.16, -0.98))
    mira("R_Thigh", (-0.22, -0.26, -0.94)); mira("R_Calf", (-0.32, -0.16, -0.93))
    mira("Head", descanso_dir("Head") + Vector((-0.22, -0.05, 0.15)))
    snaps.append((1.0 / 7.0, captura_pose((-0.24, 0.82, -0.52))))

    # t=0.286 (k=2): ATIVO 1 (chicote subindo aberto diante da camera!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.05, 0.0, -0.03)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.16, -0.02, 0.98)); gira_osso("Waist", (0, 0, 1), -8)
    mira("Spine02", (0.16, -0.02, 0.98)); gira_osso("Spine02", (0, 0, 1), -10)
    mira("R_Upperarm", (0.62, 0.50, 0.10)); mira("R_Forearm", (0.72, 0.45, 0.18)); mira("R_Hand", (0.74, 0.44, 0.22))
    mira("L_Upperarm", (0.08, 0.62, -0.78)); mira("L_Forearm", (0.38, 0.68, -0.62))
    mira("L_Thigh", (0.42, 0.22, -0.88)); mira("L_Calf", (0.03, 0.15, -0.98))
    mira("R_Thigh", (-0.30, -0.30, -0.90)); mira("R_Calf", (-0.42, -0.16, -0.89))
    mira("Head", descanso_dir("Head") + Vector((-0.20, 0.02, 0.15)))
    snaps.append((2.0 / 7.0, captura_pose((0.68, 0.62, 0.36))))

    # t=0.429 (k=3): ATIVO 2 (extensao maxima diagonal direita-cima, lamina aberta!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.08, -0.02, -0.01)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.12, -0.06, 0.99)); gira_osso("Waist", (0, 0, 1), -28)
    mira("Spine02", (0.12, -0.06, 0.99)); gira_osso("Spine02", (0, 0, 1), -26)
    mira("R_Upperarm", (0.35, -0.76, 0.54)); mira("R_Forearm", (0.36, -0.74, 0.56)); mira("R_Hand", (0.34, -0.72, 0.60))
    mira("L_Upperarm", (0.24, 0.66, -0.71)); mira("L_Forearm", (0.58, 0.66, -0.46))
    mira("L_Thigh", (0.46, 0.22, -0.86)); mira("L_Calf", (0.05, 0.15, -0.98))
    mira("R_Thigh", (-0.36, -0.32, -0.87)); mira("R_Calf", (-0.48, -0.16, -0.86))
    mira("Head", descanso_dir("Head") + Vector((-0.20, 0.05, 0.16)))
    snaps.append((3.0 / 7.0, captura_pose((-0.18, -0.78, 0.60))))

    # t=0.571 (k=4): follow-through alto na direita
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.04, -0.01, -0.02)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.08, -0.04, 0.99)); gira_osso("Waist", (0, 0, 1), -18)
    mira("Spine02", (0.06, -0.04, 0.99))
    mira("R_Upperarm", (0.26, -0.74, 0.62)); mira("R_Forearm", (0.28, -0.72, 0.64)); mira("R_Hand", (0.24, -0.68, 0.68))
    mira("L_Upperarm", (0.18, 0.40, -0.90)); mira("L_Forearm", (0.72, 0.30, -0.55))
    mira("L_Thigh", (0.34, 0.24, -0.91)); mira("L_Calf", (0.04, 0.16, -0.98))
    mira("R_Thigh", (-0.20, -0.30, -0.93)); mira("R_Calf", (-0.30, -0.18, -0.94))
    mira("Head", descanso_dir("Head") + Vector((-0.18, 0.03, 0.14)))
    snaps.append((4.0 / 7.0, captura_pose((0.14, -0.72, 0.68))))

    # t=1.00 (k=7): volta a guarda
    snaps.append((1.0, _pose_guarda_snap(-0.2)))
    return snaps


def _build_esquiva_chaves():
    """6 quadros (0,22 s = 27,3 qps): dash rasante fluido (impulso -> voo baixo -> freio)."""
    snaps = []
    # k=0: impulso agachado
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.03, 0.0, -0.08)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.34, 0.0, 0.94)); mira("Spine02", (0.38, 0.0, 0.92))
    mira("R_Upperarm", (-0.38, -0.50, -0.78)); mira("R_Forearm", (-0.56, -0.55, -0.62)); mira("R_Hand", (-0.60, -0.55, -0.58))
    mira("L_Upperarm", (0.42, 0.35, -0.84)); mira("L_Forearm", (0.84, 0.20, -0.50))
    mira("L_Thigh", (0.52, 0.22, -0.82)); mira("L_Calf", (-0.18, 0.14, -0.97))
    mira("R_Thigh", (-0.34, -0.24, -0.91)); mira("R_Calf", (-0.60, -0.14, -0.79))
    mira("Head", descanso_dir("Head") + Vector((-0.30, 0.0, 0.22)))
    snaps.append((0.00, captura_pose((-0.70, -0.54, -0.46))))

    # k=2 (u=0.40): pico do dash aerodinamico (corpo esticado a frente, espada varrendo atras!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.09, 0.0, -0.10)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.54, 0.0, 0.84)); mira("Spine02", (0.58, 0.0, 0.81))
    mira("R_Upperarm", (-0.66, -0.44, -0.60)); mira("R_Forearm", (-0.86, -0.38, -0.34)); mira("R_Hand", (-0.88, -0.36, -0.30))
    mira("L_Upperarm", (0.60, 0.30, -0.74)); mira("L_Forearm", (0.92, 0.14, -0.36))
    mira("L_Thigh", (0.66, 0.20, -0.72)); mira("L_Calf", (-0.12, 0.14, -0.98))
    mira("R_Thigh", (-0.60, -0.22, -0.77)); mira("R_Calf", (-0.80, -0.12, -0.59))
    mira("Head", descanso_dir("Head") + Vector((-0.44, 0.0, 0.34)))
    snaps.append((0.40, captura_pose((-0.90, -0.36, -0.22))))

    # k=4 (u=0.80): pisada de freio
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.05, 0.0, -0.05)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.24, 0.0, 0.97)); mira("Spine02", (0.22, 0.0, 0.97))
    mira("R_Upperarm", (-0.12, -0.48, -0.87)); mira("R_Forearm", (0.20, -0.48, -0.85)); mira("R_Hand", (0.26, -0.46, -0.85))
    mira("L_Upperarm", (0.30, 0.28, -0.91)); mira("L_Forearm", (0.82, 0.22, -0.52))
    mira("L_Thigh", (0.42, 0.24, -0.87)); mira("L_Calf", (0.04, 0.16, -0.98))
    mira("R_Thigh", (-0.28, -0.26, -0.92)); mira("R_Calf", (-0.38, -0.16, -0.91))
    mira("Head", descanso_dir("Head") + Vector((-0.25, 0.0, 0.18)))
    snaps.append((0.80, captura_pose((0.06, -0.68, -0.73))))

    # k=5 (u=1.00): retomando a guarda
    snaps.append((1.00, _pose_guarda_snap(0.0)))
    return snaps


# ===========================================================================
# 7. CALIBRACAO DE PIVO, ESCALA E PREPARACAO DOS CLIPES TRIPO
# ===========================================================================
B._por_acao(arms, None)
zera_pose()
fecha_maos()
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
upd()
pts = B._vertices_mundo(malhas)
zmin, zmax = min(p.z for p in pts), max(p.z for p in pts)
pe_ = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
pivo.location = (
    -(min(p.x for p in pe_) + max(p.x for p in pe_)) / 2,
    -(min(p.y for p in pe_) + max(p.y for p in pe_)) / 2,
    -zmin,
)
upd()
base = pivo.matrix_world.copy()
loc0 = arm.location.copy()
rest_hip = arm.data.bones["Hip"].head_local.copy()

# Calibra escala global na pose de guarda em se -> altura ALTURA px (~143 px, +2 px contorno = 145 px!)
snap_guarda0 = _pose_guarda_snap(0.0)
aplica_pose_interp(snap_guarda0, snap_guarda0, 0.0)
pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES["se"] - 16.0), 4, "Z") @ base
upd()
inv = cam.matrix_world.inverted()
cs_g = [inv @ p for p in B._vertices_mundo(malhas)]
alto_g = (max(c.y for c in cs_g) - min(c.y for c in cs_g)) / B.PX
fator = ALTURA / max(alto_g, 1e-6)
base = Matrix.Scale(fator, 4) @ base
info["fator"] = fator
info["alto_guarda_raw_px"] = alto_g

# Prepara as chaves SLERP (agora que o rig ja esta zerado/calibrado)
CHAVES_A1 = _build_ataque1_chaves()
CHAVES_A2 = _build_ataque2_chaves()
CHAVES_ESQ = _build_esquiva_chaves()


def _ajusta_rot_curva(acao, osso_nome, eixo_mundo, rad):
    """Aplica rotacao constante em torno de eixo_mundo nas keyframes quaternion de um osso na acao."""
    bn = arm.data.bones[osso_nome]
    eixo_l = (bn.matrix_local.to_3x3().inverted() @ Vector(eixo_mundo)).normalized()
    cq = Quaternion(eixo_l, rad)
    fcs = sorted(
        [fc for fc in curvas(acao) if fc.data_path == f'pose.bones["{osso_nome}"].rotation_quaternion'],
        key=lambda fc: fc.array_index,
    )
    if len(fcs) == 4:
        for i in range(len(fcs[0].keyframe_points)):
            qv = Quaternion([fcs[j].keyframe_points[i].co.y for j in range(4)])
            q2 = cq @ qv
            for j in range(4):
                kp = fcs[j].keyframe_points[i]
                dlt = q2[j] - kp.co.y
                kp.co.y += dlt
                kp.handle_left.y += dlt
                kp.handle_right.y += dlt
        for fc in fcs:
            fc.update()


# Prepara clipe `run` (ereto + queixo erguido)
run_acao = clip_acoes["run"]
B._por_acao(arms, run_acao)
run_f0, run_f1 = run_acao.frame_range
tot_inc = 0.0
for k in range(10):
    t = run_f0 + (run_f1 - run_f0) * k / 10.0
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    v = arm.pose.bones["Head"].head - arm.pose.bones["Hip"].head
    tot_inc += math.atan2(v.x, v.z)
antes_run = tot_inc / 10.0
if ERETO > 0:
    _ajusta_rot_curva(run_acao, "Waist", (0, 1, 0), -ERETO * antes_run)
_ajusta_rot_curva(run_acao, "Head", (0, 1, 0), math.radians(-15.0))

# Deriva do `run`
sc.frame_set(int(run_f0)); upd(); h0 = arm.pose.bones["Hip"].head.copy()
sc.frame_set(int(run_f1)); upd(); h1 = arm.pose.bones["Hip"].head.copy()
run_dv = Vector((h1.x - h0.x, h1.y - h0.y, 0.0))
soma = Vector((0, 0, 0))
for k in range(10):
    t = run_f0 + (run_f1 - run_f0) * k / 10.0
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    h = arm.pose.bones["Hip"].head
    soma += Vector((h.x, h.y, 0.0)) - run_dv * ((t - run_f0) / max(run_f1 - run_f0, 1e-6))
run_centro = soma / 10.0 - Vector((rest_hip.x, rest_hip.y, 0.0))

# Prepara clipe `chop`: levanta um pouco a cabeca para o rosto ler na camera de 30 deg!
chop_acao = clip_acoes["chop"]
_ajusta_rot_curva(chop_acao, "Head", (0, 1, 0), math.radians(-18.0))
# Leve elevacao do tronco no chop para nao ficar tao curvado no inicio/fim
_ajusta_rot_curva(chop_acao, "Waist", (0, 1, 0), math.radians(-10.0))

# Prepara clipe `idle`: levanta o queixo e abre levemente o braco direito NAS CURVAS DA ACAO
# (assim o render nunca reseta o osso e a espada fica 100% travada na mao direita em se e ne!)
idle_acao = clip_acoes["idle"]
_ajusta_rot_curva(idle_acao, "Head", (0, 1, 0), math.radians(-12.0))
_ajusta_rot_curva(idle_acao, "R_Upperarm", (1, 0, 0), math.radians(-18.0))
_ajusta_rot_curva(idle_acao, "R_Upperarm", (0, 1, 0), math.radians(-12.0))
_ajusta_rot_curva(idle_acao, "R_Forearm", (0, 1, 0), math.radians(-16.0))

# Timestamps exatos de cada quadro no clipe `chop` (14 quadros, phases [4, 3, 7]):
# windup (4): ergue acima da cabeca; active (3): golpe pesado descendo; recovery (7): impacto + volta a guarda!
CHOP_FRAMES = [28.0, 34.0, 39.5, 44.5,   47.0, 50.0, 53.5,   58.0, 68.0, 82.0, 98.0, 114.0, 130.0, 146.0]
# Direcao da espada no chop (acompanha com precisao o arco overhead real da mao direita do Tripo!)
CHOP_ESP_DIRS = [
    (0.32, -0.58, -0.75),  # k=0 windup 1 (preparando)
    (0.45, -0.45,  0.77),  # k=1 windup 2 (erguendo)
    (0.10, -0.25,  0.96),  # k=2 windup 3 (alto)
    (-0.42, -0.18, 0.89),  # k=3 windup 4 (pico atras da cabeca!)
    (0.55, -0.25,  0.79),  # k=4 ATIVO 1 (descendo rapido!)
    (0.76, -0.32, -0.56),  # k=5 ATIVO 2 (corte pesado legivel em se e ne!)
    (0.68, -0.18, -0.71),  # k=6 ATIVO 3 (impacto baixo!)
    (0.60, -0.10, -0.79),  # k=7 rec 1 (fundo do golpe)
    (0.56, -0.12, -0.82),  # k=8 rec 2
    (0.54, -0.20, -0.82),  # k=9 rec 3
    (0.52, -0.30, -0.80),  # k=10 rec 4
    (0.48, -0.40, -0.78),  # k=11 rec 5
    (0.44, -0.52, -0.73),  # k=12 rec 6
    (0.38, -0.62, -0.68),  # k=13 rec 7 (volta a guarda)
]

# Timestamps do `fall` (20 quadros, f=18.0 -> 56.0: cambaleia, tomba e desaba no piso!)
FALL_FRAMES = [18.0 + (56.0 - 18.0) * k / 19.0 for k in range(20)]

# Timestamps do `idle` (12 quadros em laco suave: 0 -> 36 -> 0 com respiracao natural do clipe Tripo!)
IDLE_FRAMES = [36.0 * (0.5 - 0.5 * math.cos(2.0 * math.pi * k / 12.0)) for k in range(12)]

todos = set(mats)
for ob in partes_espada:
    todos |= {s.material for s in ob.material_slots if s.material}


def mede_cam_y_min_e_centro_x():
    upd()
    inv_c = cam.matrix_world.inverted()
    cs = [inv_c @ p for p in B._vertices_mundo(malhas)]
    ys = [c.y for c in cs]
    xs = [c.x for c in cs]
    return min(ys), (min(xs) + max(xs)) * 0.5, max(ys)


def render_passadas(anim_nome, dir_nome, k):
    B._passada(todos, "toon")
    sc.view_settings.view_transform = "Standard"
    sc.render.filter_size = FILTER_SIZE
    sc.eevee.taa_render_samples = TAA
    sc.render.filepath = os.path.join(SAIDA, f"{anim_nome}_{dir_nome}_{k:02d}_toon.png")
    bpy.ops.render.render(write_still=True)

    B._passada(todos, "nor")
    sc.view_settings.view_transform = "Raw"
    sc.render.filter_size = 1.0
    sc.eevee.taa_render_samples = 8
    sc.render.filepath = os.path.join(SAIDA, f"{anim_nome}_{dir_nome}_{k:02d}_nor.png")
    bpy.ops.render.render(write_still=True)

    B._passada(todos, "prof")
    sc.view_settings.view_transform = "Raw"
    sc.render.filter_size = 0.0
    sc.eevee.taa_render_samples = 1
    sc.render.filepath = os.path.join(SAIDA, f"{anim_nome}_{dir_nome}_{k:02d}_prof.png")
    bpy.ops.render.render(write_still=True)


def seta_frame_anim(anim, k, nq):
    """Posiciona o esqueleto e a espada no quadro k de `anim`, removendo deriva da raiz."""
    if anim == "idle":
        B._por_acao(arms, idle_acao)
        aplica_escala()
        fecha_maos(so_direita=True)
        t = IDLE_FRAMES[k]
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        h = arm.pose.bones["Hip"].head
        arm.location = loc0 - Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
        upd()
        s = math.sin(2.0 * math.pi * k / nq)
        posiciona_espada_dir((0.40, -0.66, -0.63 + 0.03 * s))
    elif anim == "corrida":
        B._por_acao(arms, run_acao)
        aplica_escala()
        fecha_maos(so_direita=False)
        t = run_f0 + (run_f1 - run_f0) * k / nq
        arm.location = loc0 - run_dv * ((t - run_f0) / max(run_f1 - run_f0, 1e-6)) - run_centro
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        bal = math.sin(2.0 * math.pi * k / nq)
        posiciona_espada_dir((-0.36 + 0.10 * bal, -0.78, -0.52 + 0.06 * bal))
    elif anim == "ataque1":
        arm.location = loc0
        sc.frame_set(1)
        esp = aplica_pose_lista(CHAVES_A1, k / max(nq - 1, 1))
        posiciona_espada_dir(esp)
    elif anim == "ataque2":
        arm.location = loc0
        sc.frame_set(1)
        esp = aplica_pose_lista(CHAVES_A2, k / max(nq - 1, 1))
        posiciona_espada_dir(esp)
    elif anim == "ataque3":
        B._por_acao(arms, chop_acao)
        aplica_escala()
        fecha_maos(so_direita=False)
        t = CHOP_FRAMES[k]
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        h = arm.pose.bones["Hip"].head
        arm.location = loc0 - Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
        upd()
        posiciona_espada_dir(CHOP_ESP_DIRS[k])
    elif anim == "esquiva":
        arm.location = loc0
        sc.frame_set(1)
        esp = aplica_pose_lista(CHAVES_ESQ, k / max(nq - 1, 1))
        posiciona_espada_dir(esp)
    elif anim == "morte":
        B._por_acao(arms, clip_acoes["fall"])
        aplica_escala()
        fecha_maos(so_direita=True)
        t = FALL_FRAMES[k]
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        h = arm.pose.bones["Hip"].head
        # Mantem o centro do corpo no quadro enquanto tomba (remove deriva exagerada de X/Y)
        arm.location = loc0 - Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
        upd()
        posiciona_espada_da_mao(pitch_extra_deg=12.0)


# Configuracao oficial R5: (quadros, giro_extra_se, giro_extra_ne, escala_extra)
SPEC = {
    "idle":    (12, -16.0, 0.0, 1.00),
    "corrida": (10,   0.0, 0.0, 1.08),
    "ataque1": (8,  -10.0, 0.0, 1.00),
    "ataque2": (8,  -10.0, 0.0, 1.00),
    "ataque3": (14, -10.0, 0.0, 1.02),
    "esquiva": (6,    0.0, 0.0, 1.02),
    "morte":   (20, -12.0, 0.0, 1.00),
}

os.makedirs(SAIDA, exist_ok=True)

# Em modo amostra, renderiza apenas quadros representativos para verificacao visual rapida!
AMOSTRA_KS = {
    "idle":    [0, 6],
    "corrida": [0, 5],
    "ataque1": [1, 2, 3],
    "ataque2": [1, 2, 3],
    "ataque3": [3, 5, 13],
    "esquiva": [2],
    "morte":   [0, 10, 19],
}

for anim in ANIMS:
    nq, g_se, g_ne, esc_extra = SPEC[anim]
    info["anims"][anim] = {"quadros": nq, "dirs": {}}
    base_anim = Matrix.Scale(esc_extra, 4) @ base

    for d in DIRS:
        ang = B.DIRECOES[d] + (g_se if d == "se" else g_ne)
        mat_dir = Matrix.Rotation(math.radians(ang), 4, "Z") @ base_anim

        # Ancoragem vertical consistente dos pes no pivo y=224
        if anim == "morte":
            pivo.matrix_world = mat_dir
            seta_frame_anim(anim, 0, nq)
            ymin0, _, _ = mede_cam_y_min_e_centro_x()
            dz_anim = (0.0 - ymin0) / math.cos(B.ELEV)
        else:
            ymins = []
            for k in range(nq):
                pivo.matrix_world = mat_dir
                seta_frame_anim(anim, k, nq)
                ymin, _, _ = mede_cam_y_min_e_centro_x()
                ymins.append(ymin)
            dz_anim = (0.0 - min(ymins)) / math.cos(B.ELEV)

        mat_anc = Matrix.Translation((0.0, 0.0, dz_anim)) @ mat_dir
        alturas = []
        ks = AMOSTRA_KS[anim] if AMOSTRA else list(range(nq))
        for k in ks:
            pivo.matrix_world = mat_anc
            seta_frame_anim(anim, k, nq)
            ymin, xmid, ymax = mede_cam_y_min_e_centro_x()
            alturas.append(round((ymax - ymin) / B.PX, 1))
            render_passadas(anim, d, k)

        info["anims"][anim]["dirs"][d] = {"dz": round(dz_anim, 4), "alturas_px": alturas}
        print("R5_ANIM_OK", anim, d, len(ks), "/", nq, "alturas_px=", alturas, flush=True)

with open(os.path.join(SAIDA, "info_r5.json"), "w", encoding="utf-8") as fh:
    json.dump(info, fh, indent=1)
print("R5_RENDER_DONE", "amostra=" + str(AMOSTRA), ANIMS, DIRS, flush=True)
