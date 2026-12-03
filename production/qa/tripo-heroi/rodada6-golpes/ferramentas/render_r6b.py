#!/usr/bin/env python3
"""render_r6b.py - Rodada 6b (ataque1 do KayKit; base: render_r5b.py da Rodada 5b do heroi 3D fluido (refino completo dos itens a-e do CHEFAO COPIAS
+ itens 1-4 do Diretor de Arte, 0 creditos).

Correcoes da Rodada 5b sobre a Rodada 5:
  (a) esquiva ne (costas): inclinacao rasante funda + abertura de yaw ne (-24 deg -> 111 deg)
      para ler como dash explosivo igual ao se;
  (b) ataque1 e ataque2 ne: fim do braco esquerdo em T (contra-peso natural dobrado), torcao real
      de Hip+Waist+Spine01+Spine02, passo largo e yaw ne -22 deg (113 deg);
  (c) ataque1 se ATIVO 02-03: vetor da espada matematicamente perpendicular ao raio da camera
      (98%-99% do comprimento total da lamina varrendo no plano da tela nos dois quadros ativos!);
  (d) idle: base aberta de guarda heroica (joelhos dobrados, braco esquerdo em guarda, presenca)
      + ponta da espada parando acima do tornozelo (nunca abaixo das botas, item 3 do Dir. de Arte);
  (e) ataque3: tronco e cabeca sobem cedo na recuperacao (k=8..13), mesma duracao 0,55 s e acerto;
  (1) mecha ciano preservada e emissiva (#3FE0E8) em TODOS os quadros (inclusive morte q5..q19 se/ne
      e corrida q0/q5), usando deteccao por razao de matiz + crista da mecha no topo-frente-esquerda.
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
# 1. LIMPEZA CIRURGICA DE PESOS DO CASACO, CINTO E LUVAS (14.643 vertices!)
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

    n_coat = n_glove = 0
    for v in me.vertices:
        z, ay = v.co.z, abs(v.co.y)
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
print("R5B_PESOS_LIMPOS", n_coat, n_glove, flush=True)


# ===========================================================================
# 2. ATRIBUTOS DE VERTICE: ROSTO + CABELO DE COSTAS + MECHA CIANO ESTENDIDA
# ===========================================================================
CABECA = ("Head", "FacialBone", "L_Eye", "R_Eye")
for ob in malhas:
    idx_cab = {ob.vertex_groups[n].index for n in CABECA if n in ob.vertex_groups}
    at_rosto = ob.data.attributes.get("rosto") or ob.data.attributes.new("rosto", "FLOAT", "POINT")
    at_cab = ob.data.attributes.get("cabelo_tras") or ob.data.attributes.new("cabelo_tras", "FLOAT", "POINT")
    at_mecha = ob.data.attributes.get("mecha_ciano") or ob.data.attributes.new("mecha_ciano", "FLOAT", "POINT")
    rvals, cvals, mvals = [], [], []
    for v in ob.data.vertices:
        wc = sum(g.weight for g in v.groups if g.group in idx_cab)
        rvals.append(wc)
        if wc > 0.25 and v.co.z > 0.822:
            fx = max(0.0, min(1.0, (0.026 - v.co.x) / 0.022))
            fz = max(0.0, min(1.0, (v.co.z - 0.918) / 0.022))
            cvals.append(max(fx, fz))
            # Crista estreita da mecha ciano (~2,5 cm no alto da franja/coroa) para manter a marca do heroi
            # visivel mesmo deitado na morte (q5..q19 se/ne) e corrida, sem alargar no resto da cabeca!
            in_crista_orig = (0.014 < v.co.y < 0.038 and v.co.z > 0.942 and v.co.x > 0.006)
            in_crista_topo = (-0.012 < v.co.y < 0.022 and v.co.z > 0.964 and -0.028 < v.co.x < 0.034)
            mvals.append(1.0 if (in_crista_orig or in_crista_topo) else 0.0)
        else:
            cvals.append(0.0)
            mvals.append(0.0)
    at_rosto.data.foreach_set("value", rvals)
    at_cab.data.foreach_set("value", cvals)
    at_mecha.data.foreach_set("value", mvals)


# ===========================================================================
# 3. SHADER TOON QUENTE + CABELO BRANCO NE + MECHA CIANO EMISSIVA SEMPRE VISIVEL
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


def _trata_cabelo_e_mecha(nodes, links, fonte):
    """(1) Detecta ciano por razao de matiz (mesmo texels ciano escuros na sombra!) + crista mecha_ciano;
    (2) Eleva o cabelo branco de costas (ne) sem jamais lavar o ciano;
    (3) Devolve (albedo_tratado, mascara_ciano_emissivo)."""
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

    max_b = nodes.new("ShaderNodeMath")
    max_b.operation = "MAXIMUM"
    links.new(sep.outputs["Blue"], max_b.inputs[0])
    max_b.inputs[1].default_value = 0.02

    ratio_c = nodes.new("ShaderNodeMath")
    ratio_c.operation = "DIVIDE"
    links.new(diff_c.outputs[0], ratio_c.inputs[0])
    links.new(max_b.outputs[0], ratio_c.inputs[1])

    # Ciano real da textura (inclusive sombreado, sem pegar borda cinza-azulada!):
    tex_cyan = nodes.new("ShaderNodeMapRange")
    tex_cyan.clamp = True
    tex_cyan.inputs["From Min"].default_value = 0.24
    tex_cyan.inputs["From Max"].default_value = 0.42
    tex_cyan.inputs["To Min"].default_value = 0.0
    tex_cyan.inputs["To Max"].default_value = 1.0
    links.new(ratio_c.outputs[0], tex_cyan.inputs["Value"])

    # Protege pele/olhos (R - B > 0.09)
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

    # Atributo da crista da mecha + ciano original da textura (apenas na cabeca!)
    at_rosto = nodes.new("ShaderNodeAttribute")
    at_rosto.attribute_type = "GEOMETRY"
    at_rosto.attribute_name = "rosto"
    in_head = nodes.new("ShaderNodeMapRange")
    in_head.clamp = True
    in_head.inputs["From Min"].default_value = 0.3
    in_head.inputs["From Max"].default_value = 0.6
    links.new(at_rosto.outputs["Fac"], in_head.inputs["Value"])

    at_m = nodes.new("ShaderNodeAttribute")
    at_m.attribute_type = "GEOMETRY"
    at_m.attribute_name = "mecha_ciano"

    cyan_any = nodes.new("ShaderNodeMath")
    cyan_any.operation = "MAXIMUM"
    links.new(tex_cyan.outputs["Result"], cyan_any.inputs[0])
    links.new(at_m.outputs["Fac"], cyan_any.inputs[1])

    cyan_head = nodes.new("ShaderNodeMath")
    cyan_head.operation = "MULTIPLY"
    links.new(cyan_any.outputs[0], cyan_head.inputs[0])
    links.new(in_head.outputs["Result"], cyan_head.inputs[1])

    cyan_clean = nodes.new("ShaderNodeMath")
    cyan_clean.operation = "MULTIPLY"
    links.new(cyan_head.outputs[0], cyan_clean.inputs[0])
    links.new(not_skin.outputs["Result"], cyan_clean.inputs[1])

    not_cyan = nodes.new("ShaderNodeMath")
    not_cyan.operation = "SUBTRACT"
    not_cyan.inputs[0].default_value = 1.0
    links.new(cyan_clean.outputs[0], not_cyan.inputs[1])

    # Equaliza cabelo branco de costas (ne) sem tocar no ciano nem na pele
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
    links.new(not_cyan.outputs[0], m1.inputs[1])
    m2 = nodes.new("ShaderNodeMath")
    m2.operation = "MULTIPLY"
    links.new(m1.outputs[0], m2.inputs[0])
    links.new(not_skin.outputs["Result"], m2.inputs[1])

    mix_tex = nodes.new("ShaderNodeMix")
    mix_tex.data_type, mix_tex.blend_type = "RGBA", "MIX"
    links.new(m2.outputs[0], mix_tex.inputs[0])
    links.new(fonte, mix_tex.inputs[6])
    links.new(tint.outputs[2], mix_tex.inputs[7])
    return mix_tex.outputs[2], cyan_clean.outputs[0]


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
    cyan_mask_out = None
    if mascara and fonte is not None:
        fonte, cyan_mask_out = _trata_cabelo_e_mecha(nodes, links, fonte)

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

        # Mecha ciano do heroi sempre viva (com sombreamento toon leve 2 tons: #1FA8C2 sombra -> #42E8F0 luz,
        # preservando volume natural de anime sem chapar nem apagar na morte!)
        if cyan_mask_out is not None:
            r_ciano = _monta_rampa(
                nodes, links, bw.outputs[0],
                hexlin("22b0cc"), hexlin("35d4e2"), hexlin("48ecf4"),
                0.14, 0.56,
            )
            mix_cy = nodes.new("ShaderNodeMix")
            mix_cy.data_type, mix_cy.blend_type = "RGBA", "MIX"
            links.new(cyan_mask_out, mix_cy.inputs[0])
            links.new(mul.outputs[2], mix_cy.inputs[6])
            links.new(r_ciano, mix_cy.inputs[7])
            links.new(mix_cy.outputs[2], em.inputs[0])
        else:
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
# 4. ESPADA DA CAPA K (largo motivo de relogio + lamina reta clara + ponta ciano)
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
m_lamina = novo_mat("espada_lamina", "dde6f5")
m_fio_ciano = novo_mat("espada_fio_ciano", "5be8f0", emite=True)
m_ponta = novo_mat("espada_ponta", "3fe0e8", emite=True)

L_LAM = float(kv.get("lamina", "0.48"))

bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=10, radius1=0.013, radius2=0.014, depth=0.11,
    matrix=Matrix.Translation((0, -0.005, 0)) @ Matrix.Rotation(math.radians(-90), 4, "X"),
)
obj_espada("espada_cabo", bm, m_cabo)

bm = bmesh.new()
bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.023, matrix=Matrix.Translation((0, -0.068, 0)))
obj_espada("espada_pomo", bm, m_latao)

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

for sx in (-1.0, 1.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(
        bm, size=1.0,
        matrix=Matrix.Translation((sx * 0.030, (y0 + y_mid) * 0.5, 0))
        @ Matrix.Rotation(math.radians(-sx * 1.4), 4, "Z")
        @ Matrix.Diagonal((0.008, (y_mid - y0) * 0.96, 0.007, 1.0)),
    )
    obj_espada("espada_fio", bm, m_fio_ciano)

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
# 5. RIG, ESCALA E FECHAMENTO DA MAO DIREITA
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
    eixo = Vector((1, 0, 0))
    ang_base = math.radians(78.0)
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            if so_direita and b.name.startswith("L_"):
                continue
            ang = ang_base * (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


for tag, acao in clip_acoes.items():
    for fc in curvas(acao):
        if any(k in fc.data_path for k in DEDOS):
            if tag in ("run", "chop", "idle") or 'pose.bones["R_' in fc.data_path:
                tira_curva(acao, fc)


def posiciona_espada_dir(dir_arm, desloc_mao=(0.0, 0.0, 0.0)):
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
    upd()
    pbh = arm.pose.bones["R_Hand"]
    pbf = arm.pose.bones["R_Forearm"]
    hand_mat = pbh.matrix.to_3x3().normalized()
    d_loc = (hand_mat @ Vector((0.88, 0.44, 0.16))).normalized()
    if abs(pitch_extra_deg) > 0.01:
        fdir = (pbf.tail - pbf.head).normalized()
        ax = fdir.cross(d_loc)
        if ax.length > 1e-4:
            d_loc = (Quaternion(ax.normalized(), math.radians(pitch_extra_deg)) @ d_loc).normalized()
    posiciona_espada_dir(d_loc)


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
# 6. POSES HEROICAS 5b (itens a, b, c, d + espada idle acima do tornozelo!)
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
    upd()
    return {
        "hip_loc": arm.pose.bones["Hip"].location.copy(),
        "rots": {b.name: b.rotation_quaternion.copy() for b in arm.pose.bones},
        "esp": Vector(esp_dir).normalized(),
    }


def aplica_pose_interp(snap_a, snap_b, t):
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
    ea, eb = snap_a["esp"], snap_b["esp"]
    q_esp = ea.rotation_difference(eb)
    q_part = Quaternion((1, 0, 0, 0)).slerp(q_esp, t)
    return (q_part @ ea).normalized()


def aplica_pose_lista(chaves, u):
    if u <= chaves[0][0]:
        return aplica_pose_interp(chaves[0][1], chaves[0][1], 0.0)
    if u >= chaves[-1][0]:
        return aplica_pose_interp(chaves[-1][1], chaves[-1][1], 0.0)
    for i in range(len(chaves) - 1):
        t0, s0 = chaves[i]
        t1, s1 = chaves[i + 1]
        if t0 <= u <= t1:
            return aplica_pose_interp(s0, s1, (u - t0) / max(t1 - t0, 1e-6))
    return aplica_pose_interp(chaves[-1][1], chaves[-1][1], 0.0)


def _pose_guarda_snap(s=0.0):
    """Guarda heroica de combate (base aberta, joelhos dobrados, braco esquerdo em guarda,
    espada erguida na diagonal para a ponta parar na altura do tornozelo, NUNCA no chao!)."""
    B._por_acao(arms, None)
    zera_pose()
    fecha_maos()
    upd()
    hip = arm.pose.bones["Hip"]
    hip.matrix = Matrix.Translation((0.0, 0.0, -0.048 + 0.010 * s)) @ hip.matrix
    upd()
    gira_osso("Hip", (0, 0, 1), -10)
    mira("Waist", (0.10 + 0.015 * s, 0.0, 0.995))
    gira_osso("Waist", (0, 0, 1), -6)
    mira("Spine02", (0.08 + 0.015 * s, -0.02, 0.996))
    # Braco direito dobrado em guarda ativa -> mao mais alta, espada diagonal com ponta acima do tornozelo!
    mira("R_Upperarm", (0.12, -0.58, -0.80))
    mira("R_Forearm", (0.58, -0.60, -0.55 + 0.03 * s))
    mira("R_Hand", (0.62, -0.56, -0.55 + 0.03 * s))
    # Braco esquerdo em guarda ativa (cotovelo dobrado, mao a frente do peito, ZERO pose de boneco!)
    mira("L_Upperarm", (0.25, 0.34, -0.90))
    mira("L_Forearm", (0.86, 0.22, -0.30 + 0.04 * s))
    mira("L_Hand", (0.90, 0.14, -0.26 + 0.04 * s))
    # Base larga com joelhos levemente dobrados (presenca heroica!)
    mira("L_Thigh", (0.36, 0.28, -0.89))
    mira("L_Calf", (-0.02, 0.18, -0.98))
    mira("R_Thigh", (-0.22, -0.34, -0.91))
    mira("R_Calf", (-0.34, -0.18, -0.92))
    mira("Head", descanso_dir("Head") + Vector((-0.18, 0.02, 0.13 + 0.012 * s)))
    # Espada diagonal aberta -> ponta para na altura do tornozelo (y <= 214, acima das botas y=224!)
    return captura_pose((0.50, -0.82, -0.28 + 0.03 * s))


def _build_ataque1_chaves():
    """8 quadros (phases [2, 2, 4]): corte horizontal forehand largo.
    Correcoes 5b:
      - k=2 (ATIVO 1) e k=3 (ATIVO 2) com lamina 98% perpendicular a camera no se (zero toco!);
      - torcao real de Hip+Waist+Spine01+Spine02 e passo largo (le no se E no ne);
      - braco esquerdo dobrado em contra-peso natural (ZERO braco em T no ne!)."""
    snaps = []
    # k=0 (u=0): inicio do preparo (coil para direita)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.02, -0.02, -0.045)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), -18)
    mira("Waist", (0.06, -0.05, 0.99)); gira_osso("Waist", (0, 0, 1), -18)
    mira("Spine02", (0.04, -0.05, 0.99)); gira_osso("Spine02", (0, 0, 1), -16)
    mira("R_Upperarm", (-0.18, -0.74, 0.28)); mira("R_Forearm", (-0.16, -0.78, 0.30)); mira("R_Hand", (-0.18, -0.76, 0.32))
    mira("L_Upperarm", (0.45, 0.36, -0.82)); mira("L_Forearm", (0.86, 0.14, -0.46))
    mira("L_Thigh", (0.36, 0.26, -0.90)); mira("L_Calf", (-0.02, 0.16, -0.98))
    mira("R_Thigh", (-0.24, -0.32, -0.92)); mira("R_Calf", (-0.36, -0.18, -0.92))
    mira("Head", descanso_dir("Head") + Vector((-0.16, 0.05, 0.12)))
    snaps.append((0.00, captura_pose((-0.36, -0.78, 0.50))))

    # k=1 (u=1/7): pico do preparo (torso bem torcido atras-direita, espada alta)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.06, -0.03, -0.055)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), -28)
    mira("Waist", (0.04, -0.08, 0.99)); gira_osso("Waist", (0, 0, 1), -28)
    mira("Spine01", (0.02, -0.06, 0.99)); gira_osso("Spine01", (0, 0, 1), -16)
    mira("Spine02", (0.00, -0.07, 0.99)); gira_osso("Spine02", (0, 0, 1), -22)
    mira("R_Upperarm", (-0.36, -0.74, 0.56)); mira("R_Forearm", (-0.48, -0.68, 0.56)); mira("R_Hand", (-0.50, -0.64, 0.58))
    mira("L_Upperarm", (0.58, 0.34, -0.74)); mira("L_Forearm", (0.90, 0.04, -0.42))
    mira("L_Thigh", (0.42, 0.26, -0.87)); mira("L_Calf", (-0.02, 0.16, -0.98))
    mira("R_Thigh", (-0.32, -0.34, -0.88)); mira("R_Calf", (-0.44, -0.18, -0.88))
    mira("Head", descanso_dir("Head") + Vector((-0.18, 0.07, 0.13)))
    snaps.append((1.0 / 7.0, captura_pose((-0.62, -0.50, 0.60))))

    # k=2 (u=2/7): ATIVO 1 — passo explosivo a frente, tronco inclinado e torcendo,
    # lamina (+0.94, +0.16, -0.31) = 90,2% diagonal (-42 deg) no se E 80,2% horizontal no ne (sem fincar no chao!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.05, 0.01, -0.085)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), 16)
    mira("Waist", (0.30, 0.04, 0.95)); gira_osso("Waist", (0, 0, 1), 16)
    mira("Spine01", (0.32, 0.05, 0.94)); gira_osso("Spine01", (0, 0, 1), 14)
    mira("Spine02", (0.34, 0.06, 0.94)); gira_osso("Spine02", (0, 0, 1), 18)
    mira("R_Upperarm", (0.86, -0.14, -0.36)); mira("R_Forearm", (0.92, 0.08, -0.32)); mira("R_Hand", (0.94, 0.14, -0.30))
    # Braco esquerdo recolhido para tras-baixo (contra-peso natural, NADA de braco em T!)
    mira("L_Upperarm", (-0.32, 0.32, -0.89)); mira("L_Forearm", (-0.52, 0.24, -0.82))
    mira("L_Thigh", (0.58, 0.22, -0.78)); mira("L_Calf", (-0.10, 0.15, -0.98))
    mira("R_Thigh", (-0.48, -0.26, -0.84)); mira("R_Calf", (-0.64, -0.15, -0.75))
    mira("Head", descanso_dir("Head") + Vector((-0.28, -0.04, 0.20)))
    snaps.append((2.0 / 7.0, captura_pose((0.94, 0.16, -0.31))))

    # k=3 (u=3/7): ATIVO 2 — corte atravessa largo em diagonal alta para frente-esquerda!
    # Lamina (+0.42, +0.72, +0.55) = 97,6% no se (+31 deg, sem encostar na borda!) E 89,7% no ne!
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.06, 0.02, -0.085)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), 28)
    mira("Waist", (0.32, 0.08, 0.94)); gira_osso("Waist", (0, 0, 1), 28)
    mira("Spine01", (0.34, 0.08, 0.94)); gira_osso("Spine01", (0, 0, 1), 18)
    mira("Spine02", (0.34, 0.09, 0.94)); gira_osso("Spine02", (0, 0, 1), 24)
    mira("R_Upperarm", (0.64, 0.56, 0.12)); mira("R_Forearm", (0.54, 0.68, 0.34)); mira("R_Hand", (0.46, 0.72, 0.46))
    # Braco esquerdo dobrado junto ao flanco esquerdo (contra-peso atletico!)
    mira("L_Upperarm", (-0.40, 0.34, -0.85)); mira("L_Forearm", (-0.28, 0.42, -0.86))
    mira("L_Thigh", (0.62, 0.22, -0.75)); mira("L_Calf", (-0.12, 0.15, -0.98))
    mira("R_Thigh", (-0.52, -0.26, -0.81)); mira("R_Calf", (-0.68, -0.15, -0.72))
    mira("Head", descanso_dir("Head") + Vector((-0.30, -0.08, 0.22)))
    snaps.append((3.0 / 7.0, captura_pose((0.42, 0.72, 0.55))))

    # k=4 (u=4/7): arrasto final largo para a esquerda
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.08, 0.03, -0.065)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), 30)
    mira("Waist", (0.24, 0.06, 0.97)); gira_osso("Waist", (0, 0, 1), 28)
    mira("Spine02", (0.24, 0.06, 0.97)); gira_osso("Spine02", (0, 0, 1), 22)
    mira("R_Upperarm", (0.42, 0.68, -0.56)); mira("R_Forearm", (0.24, 0.86, -0.44)); mira("R_Hand", (0.14, 0.92, -0.36))
    mira("L_Upperarm", (-0.30, 0.34, -0.89)); mira("L_Forearm", (-0.12, 0.42, -0.90))
    mira("L_Thigh", (0.48, 0.24, -0.84)); mira("L_Calf", (-0.04, 0.16, -0.98))
    mira("R_Thigh", (-0.36, -0.28, -0.89)); mira("R_Calf", (-0.48, -0.16, -0.86))
    mira("Head", descanso_dir("Head") + Vector((-0.24, -0.06, 0.18)))
    snaps.append((4.0 / 7.0, captura_pose((0.14, 0.94, -0.28))))

    # k=7 (u=1.0): volta a guarda heroica aberta
    snaps.append((1.0, _pose_guarda_snap(0.2)))
    return snaps


def _build_ataque2_chaves():
    """8 quadros (phases [2, 2, 4]): retorno diagonal backhand esquerda-baixo -> direita-cima.
    Correcoes 5b: torcao forte de Hip+Waist+Spine, passo largo, braco esquerdo dobrado (sem T!)."""
    snaps = []
    # k=0: encadeia da esquerda-baixo
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.01, 0.03, -0.060)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), 24)
    mira("Waist", (0.22, 0.06, 0.97)); gira_osso("Waist", (0, 0, 1), 24)
    mira("Spine02", (0.22, 0.06, 0.97)); gira_osso("Spine02", (0, 0, 1), 18)
    mira("R_Upperarm", (0.36, 0.58, -0.72)); mira("R_Forearm", (0.22, 0.78, -0.58)); mira("R_Hand", (0.16, 0.82, -0.55))
    mira("L_Upperarm", (-0.28, 0.34, -0.90)); mira("L_Forearm", (-0.18, 0.42, -0.89))
    mira("L_Thigh", (0.38, 0.26, -0.89)); mira("L_Calf", (-0.02, 0.16, -0.98))
    mira("R_Thigh", (-0.26, -0.28, -0.92)); mira("R_Calf", (-0.38, -0.16, -0.91))
    mira("Head", descanso_dir("Head") + Vector((-0.20, -0.04, 0.15)))
    snaps.append((0.00, captura_pose((-0.08, 0.86, -0.50))))

    # k=1: preparo fundo esquerda-baixo (torso bem torcido e agachado!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.04, 0.04, -0.085)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), 32)
    mira("Waist", (0.28, 0.09, 0.95)); gira_osso("Waist", (0, 0, 1), 32)
    mira("Spine01", (0.28, 0.09, 0.95)); gira_osso("Spine01", (0, 0, 1), 16)
    mira("Spine02", (0.28, 0.09, 0.95)); gira_osso("Spine02", (0, 0, 1), 24)
    mira("R_Upperarm", (0.30, 0.62, -0.72)); mira("R_Forearm", (0.12, 0.78, -0.60)); mira("R_Hand", (0.04, 0.80, -0.60))
    mira("L_Upperarm", (-0.36, 0.34, -0.87)); mira("L_Forearm", (-0.30, 0.40, -0.87))
    mira("L_Thigh", (0.46, 0.26, -0.85)); mira("L_Calf", (-0.06, 0.16, -0.98))
    mira("R_Thigh", (-0.32, -0.28, -0.90)); mira("R_Calf", (-0.46, -0.16, -0.87))
    mira("Head", descanso_dir("Head") + Vector((-0.26, -0.06, 0.18)))
    snaps.append((1.0 / 7.0, captura_pose((-0.24, 0.82, -0.52))))

    # k=2: ATIVO 1 (chicote subindo com avanco baixo de quadril e lamina aberta em se e ne!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.08, 0.0, -0.085)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), -16)
    mira("Waist", (0.32, -0.05, 0.94)); gira_osso("Waist", (0, 0, 1), -16)
    mira("Spine01", (0.34, -0.05, 0.94)); gira_osso("Spine01", (0, 0, 1), -14)
    mira("Spine02", (0.34, -0.06, 0.94)); gira_osso("Spine02", (0, 0, 1), -18)
    mira("R_Upperarm", (0.62, 0.48, 0.14)); mira("R_Forearm", (0.70, 0.44, 0.22)); mira("R_Hand", (0.72, 0.42, 0.26))
    # Braco esquerdo dobrado a frente/lado do tronco (zero T!)
    mira("L_Upperarm", (0.14, 0.36, -0.92)); mira("L_Forearm", (0.62, 0.34, -0.71))
    mira("L_Thigh", (0.60, 0.22, -0.77)); mira("L_Calf", (-0.10, 0.15, -0.98))
    mira("R_Thigh", (-0.48, -0.30, -0.82)); mira("R_Calf", (-0.64, -0.16, -0.75))
    mira("Head", descanso_dir("Head") + Vector((-0.26, 0.03, 0.19)))
    snaps.append((2.0 / 7.0, captura_pose((0.46, 0.62, 0.63))))

    # k=3: ATIVO 2 (extensao maxima diagonal com passo baixo e lamina (-0.90, -0.05, 0.43):
    # 91,5% no se E 83,0% no ne -> zero toco em ambos os lados!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.09, -0.02, -0.075)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), -28)
    mira("Waist", (0.28, -0.08, 0.95)); gira_osso("Waist", (0, 0, 1), -28)
    mira("Spine01", (0.28, -0.08, 0.95)); gira_osso("Spine01", (0, 0, 1), -18)
    mira("Spine02", (0.26, -0.08, 0.96)); gira_osso("Spine02", (0, 0, 1), -24)
    mira("R_Upperarm", (-0.34, -0.70, 0.56)); mira("R_Forearm", (-0.62, -0.46, 0.56)); mira("R_Hand", (-0.78, -0.24, 0.48))
    mira("L_Upperarm", (0.26, 0.36, -0.89)); mira("L_Forearm", (0.76, 0.26, -0.58))
    mira("L_Thigh", (0.64, 0.22, -0.74)); mira("L_Calf", (-0.12, 0.15, -0.98))
    mira("R_Thigh", (-0.52, -0.32, -0.79)); mira("R_Calf", (-0.68, -0.16, -0.72))
    mira("Head", descanso_dir("Head") + Vector((-0.24, 0.06, 0.19)))
    snaps.append((3.0 / 7.0, captura_pose((-0.90, -0.05, 0.43))))

    # k=4: follow-through alto na direita
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.06, -0.02, -0.040)) @ arm.pose.bones["Hip"].matrix; upd()
    gira_osso("Hip", (0, 0, 1), -20)
    mira("Waist", (0.14, -0.05, 0.99)); gira_osso("Waist", (0, 0, 1), -18)
    mira("Spine02", (0.12, -0.05, 0.99))
    mira("R_Upperarm", (0.26, -0.74, 0.62)); mira("R_Forearm", (0.28, -0.72, 0.64)); mira("R_Hand", (0.24, -0.68, 0.68))
    mira("L_Upperarm", (0.22, 0.34, -0.91)); mira("L_Forearm", (0.78, 0.24, -0.55))
    mira("L_Thigh", (0.44, 0.24, -0.86)); mira("L_Calf", (0.02, 0.16, -0.98))
    mira("R_Thigh", (-0.30, -0.30, -0.91)); mira("R_Calf", (-0.42, -0.18, -0.89))
    mira("Head", descanso_dir("Head") + Vector((-0.20, 0.04, 0.16)))
    snaps.append((4.0 / 7.0, captura_pose((0.12, -0.74, 0.66))))

    snaps.append((1.0, _pose_guarda_snap(-0.2)))
    return snaps


def _build_esquiva_chaves():
    """6 quadros (0,22 s = 27,3 qps): dash rasante bem inclinado (le como dash explosivo em se E ne!)."""
    snaps = []
    # k=0: impulso agachado fundo
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((-0.04, 0.0, -0.115)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.48, 0.0, 0.88)); mira("Spine01", (0.50, 0.0, 0.87)); mira("Spine02", (0.52, 0.0, 0.85))
    mira("R_Upperarm", (-0.48, -0.46, -0.74)); mira("R_Forearm", (-0.68, -0.48, -0.55)); mira("R_Hand", (-0.72, -0.46, -0.52))
    mira("L_Upperarm", (0.52, 0.30, -0.80)); mira("L_Forearm", (0.88, 0.16, -0.44))
    mira("L_Thigh", (0.64, 0.20, -0.74)); mira("L_Calf", (-0.26, 0.14, -0.95))
    mira("R_Thigh", (-0.48, -0.22, -0.85)); mira("R_Calf", (-0.72, -0.12, -0.68))
    mira("Head", descanso_dir("Head") + Vector((-0.38, 0.0, 0.28)))
    snaps.append((0.00, captura_pose((-0.78, -0.48, -0.38))))

    # k=2 (u=0.40): pico do dash rasante (tronco quase horizontal ~52 deg, perna traseira toda esticada,
    # espada horizontal varrendo atras -> silhueta de dash inconfundivel em se E ne!)
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.12, 0.0, -0.155)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.75, 0.0, 0.66)); mira("Spine01", (0.78, 0.0, 0.62)); mira("Spine02", (0.81, 0.0, 0.58))
    mira("R_Upperarm", (-0.74, -0.40, -0.54)); mira("R_Forearm", (-0.90, -0.34, -0.26)); mira("R_Hand", (-0.92, -0.32, -0.22))
    mira("L_Upperarm", (0.68, 0.26, -0.68)); mira("L_Forearm", (0.94, 0.12, -0.30))
    mira("L_Thigh", (0.76, 0.18, -0.62)); mira("L_Calf", (-0.20, 0.14, -0.97))
    mira("R_Thigh", (-0.74, -0.20, -0.64)); mira("R_Calf", (-0.90, -0.10, -0.42))
    mira("Head", descanso_dir("Head") + Vector((-0.52, 0.0, 0.42)))
    snaps.append((0.40, captura_pose((-0.94, -0.30, -0.14))))

    # k=4 (u=0.80): pisada de freio baixa
    B._por_acao(arms, None); zera_pose(); fecha_maos(); upd()
    arm.pose.bones["Hip"].matrix = Matrix.Translation((0.06, 0.0, -0.080)) @ arm.pose.bones["Hip"].matrix; upd()
    mira("Waist", (0.34, 0.0, 0.94)); mira("Spine02", (0.32, 0.0, 0.95))
    mira("R_Upperarm", (-0.18, -0.52, -0.84)); mira("R_Forearm", (0.24, -0.54, -0.81)); mira("R_Hand", (0.32, -0.52, -0.79))
    mira("L_Upperarm", (0.34, 0.28, -0.90)); mira("L_Forearm", (0.86, 0.20, -0.46))
    mira("L_Thigh", (0.50, 0.24, -0.83)); mira("L_Calf", (-0.02, 0.16, -0.98))
    mira("R_Thigh", (-0.36, -0.28, -0.89)); mira("R_Calf", (-0.48, -0.16, -0.86))
    mira("Head", descanso_dir("Head") + Vector((-0.28, 0.0, 0.22)))
    snaps.append((0.80, captura_pose((0.20, -0.76, -0.62))))

    snaps.append((1.00, _pose_guarda_snap(0.0)))
    return snaps


# ===========================================================================
# 7. CALIBRACAO DE PIVO, ESCALA E AJUSTE DE CURVAS DOS CLIPES TRIPO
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

CHAVES_A1 = _build_ataque1_chaves()
CHAVES_A2 = _build_ataque2_chaves()
CHAVES_ESQ = _build_esquiva_chaves()


def _ajusta_rot_curva(acao, osso_nome, eixo_mundo, rad):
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


# Prepara `run`: ereto + queixo erguido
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
_ajusta_rot_curva(run_acao, "Head", (0, 1, 0), math.radians(-16.0))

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

# Prepara `chop` (item e): levanta mais cedo tronco e cabeca!
chop_acao = clip_acoes["chop"]
_ajusta_rot_curva(chop_acao, "Head", (0, 1, 0), math.radians(-24.0))
_ajusta_rot_curva(chop_acao, "Waist", (0, 1, 0), math.radians(-14.0))

# Prepara `idle` (item d + item 3): injeta postura de guarda heroica (base aberta, joelhos dobrados,
# braco esquerdo em guarda, braco direito erguido para espada parar no tornozelo) NAS CURVAS do clipe Tripo!
idle_acao = clip_acoes["idle"]
# Base aberta e joelhos levemente dobrados (preservando 100% da respiracao organica do Tripo!)
_ajusta_rot_curva(idle_acao, "L_Thigh", (0, 1, 0), math.radians(-22.0))   # coxa esquerda a frente
_ajusta_rot_curva(idle_acao, "L_Thigh", (1, 0, 0), math.radians(14.0))    # abre para esquerda
_ajusta_rot_curva(idle_acao, "L_Calf",  (0, 1, 0), math.radians(24.0))    # dobra joelho esquerdo
_ajusta_rot_curva(idle_acao, "L_Foot",  (0, 1, 0), math.radians(-4.0))
_ajusta_rot_curva(idle_acao, "R_Thigh", (0, 1, 0), math.radians(16.0))    # coxa direita atras
_ajusta_rot_curva(idle_acao, "R_Thigh", (1, 0, 0), math.radians(-16.0))   # abre para direita
_ajusta_rot_curva(idle_acao, "R_Calf",  (0, 1, 0), math.radians(18.0))    # dobra joelho direito
_ajusta_rot_curva(idle_acao, "R_Foot",  (0, 1, 0), math.radians(-16.0))
# Tronco em guarda heroica 3/4 + queixo erguido
_ajusta_rot_curva(idle_acao, "Waist",   (0, 1, 0), math.radians(8.0))
_ajusta_rot_curva(idle_acao, "Waist",   (0, 0, 1), math.radians(-10.0))
_ajusta_rot_curva(idle_acao, "Spine02", (0, 0, 1), math.radians(-6.0))
_ajusta_rot_curva(idle_acao, "Head",    (0, 1, 0), math.radians(-16.0))
_ajusta_rot_curva(idle_acao, "Head",    (0, 0, 1), math.radians(10.0))
# Braco esquerdo em guarda ativa (cotovelo dobrado a frente, sem postura de boneco!)
_ajusta_rot_curva(idle_acao, "L_Upperarm", (0, 1, 0), math.radians(-18.0))
_ajusta_rot_curva(idle_acao, "L_Upperarm", (1, 0, 0), math.radians(14.0))
_ajusta_rot_curva(idle_acao, "L_Forearm",  (0, 1, 0), math.radians(-48.0))
# Braco direito dobrado/erguido para segurar a espada com ponta parando na altura do tornozelo!
_ajusta_rot_curva(idle_acao, "R_Upperarm", (1, 0, 0), math.radians(-26.0))
_ajusta_rot_curva(idle_acao, "R_Upperarm", (0, 1, 0), math.radians(-16.0))
_ajusta_rot_curva(idle_acao, "R_Forearm",  (0, 1, 0), math.radians(-34.0))

# Item (e): recuperacao do ataque3 sobe o tronco MUITO mais cedo (mesmo [4, 3, 7] e 0,55 s!)
CHOP_FRAMES = [
    28.0, 34.0, 39.5, 44.5,             # PREP 4q (erguendo acima da cabeca)
    47.0, 50.0, 53.5,                   # ATIVO 3q (impacto pesado!)
    57.0, 94.0, 112.0, 126.0, 138.0, 148.0, 156.0,  # REC 7q (sobe ja em k=8..10, ereto em k=11..13!)
]
CHOP_ESP_DIRS = [
    (0.32, -0.58, -0.75),  # k=0 windup 1
    (0.45, -0.45,  0.77),  # k=1 windup 2
    (0.10, -0.25,  0.96),  # k=2 windup 3
    (-0.42, -0.18, 0.89),  # k=3 windup 4 (pico!)
    (0.55, -0.25,  0.79),  # k=4 ATIVO 1
    (0.74, -0.34, -0.58),  # k=5 ATIVO 2
    (0.68, -0.22, -0.70),  # k=6 ATIVO 3
    (0.62, -0.16, -0.77),  # k=7 REC 1 (fundo)
    (0.58, -0.30, -0.76),  # k=8 REC 2 (subindo cedo!)
    (0.54, -0.48, -0.69),  # k=9 REC 3 (tronco erguendo!)
    (0.52, -0.62, -0.58),  # k=10 REC 4
    (0.52, -0.72, -0.46),  # k=11 REC 5 (ereto!)
    (0.50, -0.78, -0.37),  # k=12 REC 6
    (0.50, -0.82, -0.28),  # k=13 REC 7 (guarda!)
]

FALL_FRAMES = [18.0 + (56.0 - 18.0) * k / 19.0 for k in range(20)]
IDLE_FRAMES = [36.0 * (0.5 - 0.5 * math.cos(2.0 * math.pi * k / 12.0)) for k in range(12)]

# ===========================================================================
# RODADA 6b ([2] Artista Técnico, 01/12/2026): ataque1 = 1H_Melee_Attack_Slice_Diagonal do KayKit
# Adventurers (Kay Lousberg, CC0 1.0) transferido para o esqueleto do herói (Tripo).
# Mesma técnica aprovada na etapa 1 (rotação de mundo relativa ao descanso sobre uma pose de referência
# alinhada à pose T da fonte; espada filha do R_Hand com encaixe fixo), com:
#   - encaixe da espada copiado do osso handslot.r da fonte (a lâmina sai na linha do punho fechado);
#   - pernas NÃO vêm da fonte (o pé de trás dela escorrega): partem da guarda do idle do herói;
#     o pé de trás fica preso no mundo do jogo, o da frente dá o passo do impulso (0,4 U) e pousa no
#     acerto; os dois pés mantêm o giro do idle; IK de duas juntas;
#   - quadril: deslocamento de peso da fonte (fração KH) + descida QUEDA no acerto;
#   - recuperação: os 2 últimos quadros puxam o corpo para a guarda do idle (IDLE_W);
#   - giro extra opcional por direção (giro_se / giro_ne) para a varrida aparecer inteira; o passo e o
#     pé preso seguem a direção do jogo, não a do corpo girado.
# Bloco inserido no render_r6b.py antes de "todos = set(mats)".
# ===========================================================================
KAY = kv["kaykit"]
ACAO_K = kv.get("acao_k", "1H_Melee_Attack_Slice_Diagonal")
LUNGE_U = float(kv.get("lunge_u", "0.4"))
LUNGE_T = float(kv.get("lunge_t", "0.15"))
U_BL = 0.64
QUEDA = float(kv.get("queda", "0.05"))
KH = float(kv.get("kh", "0.2"))
ATRASO = float(kv.get("atraso", "0.3"))  # fração do impulso que o quadril fica para trás no golpe (volta na recuperação)
PASSO_ALTO = float(kv.get("passo_alto", "0.03"))
T_POUSO = float(kv.get("t_pouso", "0.07"))
GIRO_SE = float(kv.get("giro_se", "0"))
GIRO_NE = float(kv.get("giro_ne", "0"))
C3 = Matrix(((0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0)))  # fonte (frente -Y) -> herói (frente +X)
C3i = C3.inverted()
MAPA = [
    ("hips", "Hip"), ("spine", "Waist"), ("chest", "Spine02"), ("head", "Head"),
    ("upperarm.l", "L_Upperarm"), ("lowerarm.l", "L_Forearm"), ("hand.l", "L_Hand"),
    ("upperarm.r", "R_Upperarm"), ("lowerarm.r", "R_Forearm"), ("hand.r", "R_Hand"),
]
A1_FONTE = [float(x) for x in kv.get("a1_fonte", "2.0,5.0,9.75,10.5,11.25,13.0,17.0,22.0").split(",")]
A1_T = [0.0, 0.035, 0.07, 0.11, 0.15, 0.1875, 0.225, 0.2625]
IDLE_W = [float(x) for x in kv.get("idle_w", "0,0,0,0,0,0,0.35,0.7").split(",")]
DROP = [float(x) for x in kv.get("drop", "0,0.5,1,1,1,0.7,0.4,0.2").split(",")]
# recuperação: o pé de trás recolhe o impulso e fecha a guarda do idle no último quadro
RECOLHE = [float(x) for x in kv.get("recolhe", "0,0,0,0,0,0,0.5,1").split(",")]
GIRO_ATUAL = [0.0]
info["r6b"] = {"acao": ACAO_K, "a1_fonte": A1_FONTE, "queda": QUEDA, "kh": KH, "atraso": ATRASO, "idle_w": IDLE_W, "drop": DROP, "recolhe": RECOLHE}
print("R6B_PARAMS", info["r6b"], flush=True)

_antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=KAY)
_novos = [o for o in bpy.data.objects if o not in _antes]
arm_s = [o for o in _novos if o.type == "ARMATURE"][0]
for _o in _novos:
    _o.hide_render = True
ad_s = arm_s.animation_data or arm_s.animation_data_create()
for _tr in list(ad_s.nla_tracks):
    _tr.mute = True
MW_S = arm_s.matrix_world.copy()
_bs = arm_s.data.bones
S_REST = {s: (MW_S @ _bs[s].matrix_local).to_3x3().normalized() for s in [m[0] for m in MAPA] + ["handslot.r", "handslot.l"]}


def fonte_em(f):
    act = bpy.data.actions[ACAO_K]
    ad_s.action = act
    if getattr(act, "slots", None):
        ad_s.action_slot = act.slots[0]
    sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
    upd()
    mw = arm_s.matrix_world
    nomes = [m[0] for m in MAPA] + ["handslot.r"]
    rots = {s: (mw @ arm_s.pose.bones[s].matrix).to_3x3().normalized() for s in nomes}
    hips = (mw @ arm_s.pose.bones["hips"].head).copy()
    return rots, hips


# o encaixe handslot.r -> hand.r fica parado no clipe? (se fica, a espada filha da mão é exata)
_rel0 = (S_REST["hand.r"].inverted() @ S_REST["handslot.r"]).to_quaternion()
_desvio = 0.0
for _f in [x * 0.5 for x in range(0, 49)]:
    _r, _ = fonte_em(_f)
    _rel = (_r["hand.r"].inverted() @ _r["handslot.r"]).to_quaternion()
    _desvio = max(_desvio, math.degrees(_rel0.rotation_difference(_rel).angle))
info["r6b"]["handslot_desvio_max_graus"] = round(_desvio, 3)
_, HIPS_S0 = fonte_em(0.0)
print("R6B_HANDSLOT_DESVIO_MAX_GRAUS %.3f" % _desvio, flush=True)

# perna da fonte x perna do herói (para o deslocamento de peso do quadril)
B._por_acao(arms, None)
zera_pose()
upd()
_P = arm.pose.bones
_perna_h = (_P["L_Calf"].head - _P["L_Thigh"].head).length + (_P["L_Foot"].head - _P["L_Calf"].head).length
_perna_s = ((MW_S @ _bs["lowerleg.l"].head_local - MW_S @ _bs["upperleg.l"].head_local).length
            + (MW_S @ _bs["foot.l"].head_local - MW_S @ _bs["lowerleg.l"].head_local).length)
R_K = _perna_h / _perna_s
info["r6b"]["r_perna"] = R_K


def pon_rot(nome, R_alvo, loc=None):
    upd()
    pb = arm.pose.bones[nome]
    if loc is not None:
        esc = pb.matrix.to_scale()
        pb.matrix = Matrix.Translation(loc) @ R_alvo.to_4x4() @ Matrix.Diagonal((esc.x, esc.y, esc.z, 1.0))
        return
    Rc = pb.matrix.to_3x3().normalized()
    D = (R_alvo @ Rc.inverted()).to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ D @ Matrix.Translation(-h) @ pb.matrix


def rot_sobre(nome, de, para):
    upd()
    pb = arm.pose.bones[nome]
    R = de.rotation_difference(para).to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix


def maos_r6():
    """Mão direita fechada no cabo (martelo); a esquerda relaxada (dedos meio dobrados)."""
    eixo = Vector((1, 0, 0))
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            ang = math.radians(78.0 if b.name.startswith("R_") else 26.0)
            ang *= (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


def ik_perna(lado, bola_alvo, R_fixo=None, voltas=2):
    erro = 0.0
    for _ in range(voltas):
        erro = _ik_perna_1(lado, bola_alvo, R_fixo)
    return erro


def _ik_perna_1(lado, bola_alvo, R_fixo=None):
    th, ca, ft, toe = lado + "_Thigh", lado + "_Calf", lado + "_Foot", lado + "_ToeBase"
    upd()
    P = arm.pose.bones
    if R_fixo is not None:
        pon_rot(ft, R_fixo)
        upd()
    R_ft = P[ft].matrix.to_3x3().normalized()
    off = P[toe].head - P[ft].head
    ank = bola_alvo - off
    H, K, A = P[th].head.copy(), P[ca].head.copy(), P[ft].head.copy()
    a, b = (K - H).length, (A - K).length
    v = ank - H
    d = min(max(v.length, abs(a - b) + 1e-4), (a + b) * 0.999)
    u = v.normalized()
    n = v.cross(K - H)
    if n.length < 1e-7:
        n = u.cross(Vector((0.0, 1.0, 0.0)))
    n.normalize()
    w = n.cross(u).normalized()
    if w.dot(K - H) < 0:
        w = -w
    cos_a = max(-1.0, min(1.0, (a * a + d * d - b * b) / (2 * a * d)))
    sin_a = math.sqrt(max(0.0, 1.0 - cos_a * cos_a))
    Kn = H + u * (a * cos_a) + w * (a * sin_a)
    Ae = H + u * d
    rot_sobre(th, K - H, Kn - H)
    upd()
    K2, A2 = P[ca].head.copy(), P[ft].head.copy()
    rot_sobre(ca, A2 - K2, Ae - K2)
    pon_rot(ft, R_ft)
    upd()
    return (P[toe].head - bola_alvo).length


# --- guarda do idle do herói (quadro 0), no mesmo referencial do ataque1 (arm.location = loc0) ---
B._por_acao(arms, idle_acao)
aplica_escala()
fecha_maos(so_direita=True)
sc.frame_set(0)
upd()
_P = arm.pose.bones
_h = _P["Hip"].head.copy()
_desl = Vector((_h.x - rest_hip.x, _h.y - rest_hip.y, 0.0))
IDLE_HIP = _h - _desl
IDLE_BALL = {l_: _P[l_ + "_ToeBase"].head - _desl for l_ in ("L", "R")}
IDLE_FOOT_R = {l_: _P[l_ + "_Foot"].matrix.to_3x3().normalized() for l_ in ("L", "R")}
IDLE_ROT = {h_: _P[h_].matrix.to_3x3().normalized() for _, h_ in MAPA}
# bola do pé no referencial do osso do pé (para levantar o calcanhar girando sobre a bola)
OFF_LOCAL = {l_: IDLE_FOOT_R[l_].inverted() @ (_P[l_ + "_ToeBase"].head - _P[l_ + "_Foot"].head) for l_ in ("L", "R")}
FRENTE = "L" if IDLE_BALL["L"].x > IDLE_BALL["R"].x else "R"
TRAS = "R" if FRENTE == "L" else "L"
info["r6b"]["pe_da_frente_no_idle"] = FRENTE
print("R6B_IDLE pe_frente=%s bolaL=%s bolaR=%s" % (FRENTE, tuple(round(x, 3) for x in IDLE_BALL["L"]),
                                                   tuple(round(x, 3) for x in IDLE_BALL["R"])), flush=True)
B._por_acao(arms, None)

# --- pose de referência do herói alinhada à pose T da fonte ---
zera_pose()
maos_r6()
upd()
for _s, _hn in MAPA:
    _b = _bs[_s]
    mira(_hn, C3 @ (MW_S.to_3x3() @ (_b.tail_local - _b.head_local)).normalized())
for _lado, _sl in (("R", "r"), ("L", "l")):
    # linha dos nós dos dedos (mínimo -> indicador) = eixo do cabo = Y do handslot da fonte
    upd()
    _P = arm.pose.bones
    _y = (_P[_lado + "_Hand"].tail - _P[_lado + "_Hand"].head).normalized()
    _kh = _P[_lado + "_Index1"].head - _P[_lado + "_Pinky1"].head
    _ks = C3 @ (S_REST["handslot." + _sl] @ Vector((0.0, 1.0, 0.0)))
    _kh = (_kh - _kh.dot(_y) * _y).normalized()
    _ks = (_ks - _ks.dot(_y) * _y).normalized()
    _ang = math.degrees(math.atan2(_kh.cross(_ks).dot(_y), _kh.dot(_ks)))
    gira_osso(_lado + "_Hand", _y, _ang)
    info["r6b"]["roll_mao_" + _lado] = round(_ang, 1)
upd()
D_T = {_hn: arm.pose.bones[_hn].matrix.to_3x3().normalized() for _, _hn in MAPA}
SNAP_REF = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}

# encaixe da espada (uma vez), copiado do handslot.r: lâmina = Y do handslot, fio = X do handslot,
# passando pelo centro do punho fechado do herói.
_P = arm.pose.bones
_pts = [_P["R_%s1" % n].head for n in ("Index", "Mid", "Ring", "Pinky")] + [_P["R_%s3" % n].tail for n in ("Index", "Mid", "Ring", "Pinky")]
GRIP_ARM = sum(_pts, Vector((0, 0, 0))) / len(_pts)
G_ARM = (C3 @ (S_REST["handslot.r"] @ Vector((0, 1, 0)))).normalized()
_e = C3 @ (S_REST["handslot.r"] @ Vector((1, 0, 0)))
E_ARM = (_e - _e.dot(G_ARM) * G_ARM).normalized()
_espada_presa = [False]


def prende_espada():
    for _bn, (_l, _r, _sc) in SNAP_REF.items():
        _pb = arm.pose.bones[_bn]
        _pb.location, _pb.rotation_quaternion, _pb.scale = _l, _r, _sc
    upd()
    mw = arm.matrix_world
    c_w = mw @ GRIP_ARM
    R3 = mw.to_3x3().normalized()
    yl = (R3 @ G_ARM).normalized()
    xl = (R3 @ E_ARM).normalized()
    zl = xl.cross(yl).normalized()
    esc = mw.to_scale()
    s = (esc.x + esc.y + esc.z) / 3.0
    M = Matrix.Translation(c_w) @ Matrix((xl, yl, zl)).transposed().to_4x4() @ Matrix.Scale(s, 4)
    for ob in partes_espada:
        ob.parent = None
        ob.matrix_world = M
        ob.parent = arm
        ob.parent_type = "BONE"
        ob.parent_bone = "R_Hand"
        ob.matrix_parent_inverse = Matrix.Identity(4)
        ob.matrix_basis = Matrix.Identity(4)
    upd()
    for ob in partes_espada:
        ob.matrix_basis = ob.matrix_world.inverted() @ M
    upd()
    erro = max((ob.matrix_world.translation - M.translation).length for ob in partes_espada)
    info["r6b"]["espada_encaixe_erro"] = erro
    print("R6B_ESPADA_PRESA erro=%.6f" % erro, flush=True)
    _espada_presa[0] = True


def ponta_espada_mundo():
    ob = [o for o in partes_espada if o.name.startswith("espada_ponta")][-1]
    return ob.matrix_world @ Vector((0.0, y_tip, 0.0)), ob.matrix_world @ Vector((0.0, -0.068, 0.0))


def calcanhar(lado, bola, R_pe, folga=0.995):
    """Se o tornozelo não alcança com o pé chato, gira o pé sobre a bola (calcanhar sobe) o mínimo
    necessário. A bola não sai do lugar. Devolve (giro do pé, graus)."""
    upd()
    P = arm.pose.bones
    H = P[lado + "_Thigh"].head
    alc = ((P[lado + "_Calf"].head - H).length + (P[lado + "_Foot"].head - P[lado + "_Calf"].head).length) * folga
    frente = R_pe @ OFF_LOCAL[lado]
    eixo = Vector((frente.x, frente.y, 0.0)).cross(Vector((0.0, 0.0, 1.0)))
    if eixo.length < 1e-6:
        return R_pe, 0.0
    eixo.normalize()
    for sinal in (1.0, -1.0):
        for g_ in range(0, 82, 2):
            Rg = Matrix.Rotation(math.radians(sinal * g_), 3, eixo) @ R_pe
            ank = bola - Rg @ OFF_LOCAL[lado]
            if g_ == 0:
                if (ank - H).length <= alc:
                    return R_pe, 0.0
                continue
            if (bola - Rg @ OFF_LOCAL[lado]).z < (bola - R_pe @ OFF_LOCAL[lado]).z:
                break  # este sentido abaixa o calcanhar: tenta o outro
            if (ank - H).length <= alc:
                return Rg, sinal * g_
    print("R6B_CALCANHAR_SEM_SOLUCAO", lado, round((bola - H).length, 4), round(alc, 4), flush=True)
    return R_pe, 0.0


def _slerp_m(Ra, Rb, w):
    if w <= 0.0:
        return Ra
    return Ra.to_quaternion().slerp(Rb.to_quaternion(), w).to_matrix()


def _suave(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


_CACHE_A1 = {}
DIAG_A1 = []


def aplica_a1_r6b(k):
    if not _espada_presa[0]:
        prende_espada()
    chave = (k, round(GIRO_ATUAL[0], 3))
    if chave in _CACHE_A1:
        for bn, (l, r, sc_) in _CACHE_A1[chave].items():
            pb = arm.pose.bones[bn]
            pb.location, pb.rotation_quaternion, pb.scale = l, r, sc_
        upd()
        return
    esc = arm.matrix_world.to_scale()
    s_mundo = (esc.x + esc.y + esc.z) / 3.0
    lunge_total = LUNGE_U * U_BL / s_mundo                 # em unidades da armadura
    t = A1_T[k]
    g = math.radians(GIRO_ATUAL[0])
    vdir = Vector((math.cos(-g), math.sin(-g), 0.0))       # direção do jogo vista pela armadura
    volta = vdir * (lunge_total * min(t / LUNGE_T, 1.0))   # o sprite anda isto; o desenho volta isto
    passo = vdir * (lunge_total * _suave(t / T_POUSO))     # o pé da frente anda o impulso e pousa no acerto
    alto = PASSO_ALTO * math.sin(math.pi * min(t / T_POUSO, 1.0))
    w = IDLE_W[k]
    rots, hips = fonte_em(A1_FONTE[k])
    B._por_acao(arms, None)
    zera_pose()
    maos_r6()
    upd()
    peso = C3 @ Vector((hips.x - HIPS_S0.x, hips.y - HIPS_S0.y, 0.0)) * (R_K * KH)
    hip_alvo = IDLE_HIP + (peso + Vector((0.0, 0.0, -QUEDA * DROP[k])) - volta * ATRASO) * (1.0 - w)
    for s_, hn in MAPA:
        if hn == "R_Hand":
            s_ = "handslot.r"  # a mão gira junto com o encaixe da arma: a espada fica igual à da fonte
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        Rt = _slerp_m(Rt, IDLE_ROT[hn], w)
        if hn == "Hip":
            pon_rot(hn, Rt, loc=hip_alvo)
        else:
            pon_rot(hn, Rt)
    rc = RECOLHE[k]
    alvo = {TRAS: IDLE_BALL[TRAS] - volta + vdir * (lunge_total * rc) + Vector((0.0, 0.0, PASSO_ALTO * math.sin(math.pi * rc))),
            FRENTE: IDLE_BALL[FRENTE] + passo - volta + Vector((0.0, 0.0, alto))}
    erros = {}
    calc = {}
    for lado in ("L", "R"):
        R_pe, calc[lado] = calcanhar(lado, alvo[lado], IDLE_FOOT_R[lado])
        erros[lado] = ik_perna(lado, alvo[lado], R_pe)
    upd()
    P = arm.pose.bones
    tip, pom = ponta_espada_mundo()
    inv_c = cam.matrix_world.inverted()
    lam = (inv_c @ tip - inv_c @ pom)
    DIAG_A1.append({
        "k": k, "giro": GIRO_ATUAL[0], "fonte_f": A1_FONTE[k], "t": t, "idle_w": w,
        "bola_L_mundo_jogo": [round(x, 4) for x in (P["L_ToeBase"].head + volta)],
        "bola_R_mundo_jogo": [round(x, 4) for x in (P["R_ToeBase"].head + volta)],
        "erro_ik": {kk: round(vv, 4) for kk, vv in erros.items()},
        "calcanhar_graus": calc,
        "dist_quadril_bola": {l_: round((alvo[l_] - P[l_ + "_Thigh"].head).length, 4) for l_ in ("L", "R")},
        "perna_mais_pe": {l_: round((P[l_ + "_Calf"].head - P[l_ + "_Thigh"].head).length + (P[l_ + "_Foot"].head - P[l_ + "_Calf"].head).length + OFF_LOCAL[l_].length, 4) for l_ in ("L", "R")},
        "lamina_tela_px": round(Vector((lam.x, lam.y)).length / B.PX, 1),
        "lamina_total_px": round(lam.length / B.PX, 1),
        "ponta_espada_mundo": [round(x, 4) for x in tip],
    })
    _CACHE_A1[chave] = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}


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
        # Ponta da espada para acima do tornozelo (nunca desce abaixo das botas!)
        posiciona_espada_dir((0.50, -0.82, -0.26 + 0.03 * s))
    elif anim == "corrida":
        B._por_acao(arms, run_acao)
        aplica_escala()
        fecha_maos(so_direita=False)
        t = run_f0 + (run_f1 - run_f0) * k / nq
        arm.location = loc0 - run_dv * ((t - run_f0) / max(run_f1 - run_f0, 1e-6)) - run_centro
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        bal = math.sin(2.0 * math.pi * k / nq)
        posiciona_espada_dir((-0.36 + 0.10 * bal, -0.78, -0.46 + 0.06 * bal))
    elif anim == "ataque1":
        arm.location = loc0
        sc.frame_set(1)
        aplica_a1_r6b(k)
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
        arm.location = loc0 - Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
        upd()
        posiciona_espada_da_mao(pitch_extra_deg=12.0)


# Configuracao oficial 5b: (quadros, giro_extra_se, giro_extra_ne, escala_extra)
# Note os yaw ne abertos em ataque1/2 (-22 deg) e esquiva (-24 deg) para passo/torcao/dash rasante lerem no ne!
SPEC = {
    "idle":    (12, -16.0,  -8.0, 1.03),
    "corrida": (10,   0.0,   0.0, 1.08),
    "ataque1": (8, GIRO_SE, GIRO_NE, 1.01),
    "ataque2": (8,  -10.0, -22.0, 1.01),
    "ataque3": (14, -10.0, -10.0, 1.02),
    "esquiva": (6,   -4.0, -24.0, 1.04),
    "morte":   (20, -12.0,   0.0, 1.00),
}

os.makedirs(SAIDA, exist_ok=True)

AMOSTRA_KS = {
    "idle":    [0],
    "corrida": [0, 5],
    "ataque1": [1, 2, 3],
    "ataque2": [2, 3],
    "ataque3": [5, 8, 10, 13],
    "esquiva": [2],
    "morte":   [6, 12, 19],
}

for anim in ANIMS:
    nq, g_se, g_ne, esc_extra = SPEC[anim]
    info["anims"][anim] = {"quadros": nq, "dirs": {}}
    base_anim = Matrix.Scale(esc_extra, 4) @ base

    for d in DIRS:
        ang = B.DIRECOES[d] + (g_se if d == "se" else g_ne)
        GIRO_ATUAL[0] = (g_se if d == "se" else g_ne)
        mat_dir = Matrix.Rotation(math.radians(ang), 4, "Z") @ base_anim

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
            if kv.get("so_diag", "0") != "1":
                render_passadas(anim, d, k)

        info["anims"][anim]["dirs"][d] = {"dz": round(dz_anim, 4), "alturas_px": alturas}
        print("R6B_ANIM_OK", anim, d, len(ks), "/", nq, "alturas_px=", alturas, flush=True)

info["r6b"]["diag_ataque1"] = DIAG_A1
with open(os.path.join(SAIDA, "info_r6b.json"), "w", encoding="utf-8") as fh:
    json.dump(info, fh, indent=1)
print("R6B_RENDER_DONE", "amostra=" + str(AMOSTRA), ANIMS, DIRS, flush=True)
