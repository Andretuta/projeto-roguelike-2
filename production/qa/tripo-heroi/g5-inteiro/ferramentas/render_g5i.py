#!/usr/bin/env python3
"""render_e2.py - argumentos do boneco: glb=, clip_run/idle/chop/fall=, limpa_pesos=0|1, cabeca= tronco= perna= braco= mao= pe= (escala dos ossos; na v2 use 1.0). Rodada 6 etapa 2 (golpes KayKit + espada no punho em todas as animações); base: render_r6b.py, Rodada 6b (ataque1 do KayKit; base: render_r5b.py da Rodada 5b do heroi 3D fluido (refino completo dos itens a-e do CHEFAO COPIAS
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
RUN_BOB_PX = float(kv.get("run_bob_px", "0"))
IDLE_RESP = float(kv.get("idle_resp", "0"))
RUN_TRAVA = float(kv.get("run_trava", "0"))
ANCORA_SEM_ESPADA = kv.get("ancora_sem_espada", "0") == "1"
RUN_FIXO = kv.get("run_fixo", "0") == "1"
_RUN_HREF = [None]
RUN_VOO = [float(x) for x in kv.get("run_voo", "").split(",") if x]
RUN_APOIO = {"R": [int(x) for x in kv.get("run_apoio_r", "0,1,2").split(",")], "L": [int(x) for x in kv.get("run_apoio_l", "5,6,7").split(",")]}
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

# boneco por argumento (v2 do Tripo): glb=<caminho>; clipes: clip_run=, clip_idle=, clip_chop=, clip_fall= (padrão: os da v1)
esq_path = kv.get("glb", os.path.join(CONCEPT, "heroi_capa_esqueleto_tripo_v1_meshopt.glb"))
pivo, arms, malhas, acoes = B._acoes_do_glb(esq_path)
arm = arms[0]
ob_hero = malhas[0]

# Esqueleto de referencia v1 (retarget osso-a-osso em espaco de mundo para clipes Tripo e guarda)
RETARGET_V1 = kv.get("retarget_v1", "")
arm_v1 = None
if RETARGET_V1:
    _antes_v1 = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=RETARGET_V1)
    _novos_v1 = [o for o in bpy.data.objects if o not in _antes_v1]
    arm_v1 = [o for o in _novos_v1 if o.type == "ARMATURE"][0]
    for _o in _novos_v1:
        _o.hide_render = True
    for _b in arm_v1.data.bones:
        _b.inherit_scale = "NONE"
    print("R2_RETARGET_V1_OK", os.path.basename(RETARGET_V1), "ossos=", len(arm_v1.data.bones), flush=True)

# Gancho do conserto de pesos do casaco (6 ossos Coat_* filhos de Pelvis)
_DIR_CASACO = os.path.dirname(os.path.abspath(__file__))
if _DIR_CASACO not in sys.path:
    sys.path.insert(0, _DIR_CASACO)
from liga_casaco import liga_ossos_casaco  # noqa: E402
_n_casaco_lig = liga_ossos_casaco(arm) if kv.get("liga_casaco", "1") == "1" else 0
print("CASACO_OSSOS_LIGADOS", _n_casaco_lig, flush=True)

CLIP_FILES = {
    "run":  "heroi_capa_corrida_tripo_v1_clip.glb",
    "idle": "heroi_capa_parado_idle_tripo_v1_clip.glb",
    "chop": "heroi_capa_golpe_chop_tripo_v1_clip.glb",
    "fall": "heroi_capa_queda_fall_tripo_v1_clip.glb",
}
clip_acoes = {}
for tag, fn in CLIP_FILES.items():
    fn = kv.get("clip_" + tag, fn)
    novas = B._acoes_de_clipes([fn if os.path.isabs(fn) else os.path.join(CONCEPT, fn)])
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


# limpa_pesos=0 desliga a limpeza de pesos do casaco/luvas (feita para a v1; na v2 precisa ser reconferida)
n_coat, n_glove = limpa_pesos_casaco(ob_hero) if kv.get("limpa_pesos", "1") == "1" else (0, 0)
info["pesos_limpos"] = {"casaco_cinto": n_coat, "luvas": n_glove}
print("R5B_PESOS_LIMPOS", n_coat, n_glove, flush=True)


# ===========================================================================
# 2. ATRIBUTOS DE VERTICE: ROSTO + CABELO DE COSTAS + MECHA CIANO ESTENDIDA
# ===========================================================================
CABECA = ("Head", "FacialBone", "L_Eye", "R_Eye")
MECHA_EXTRA = [float(x) for x in kv["mecha_extra"].split(",")] if kv.get("mecha_extra") else None  # y0,y1,z0,x0
for ob in malhas:
    idx_cab = {ob.vertex_groups[n].index for n in CABECA if n in ob.vertex_groups}
    at_rosto = ob.data.attributes.get("rosto") or ob.data.attributes.new("rosto", "FLOAT", "POINT")
    at_cab = ob.data.attributes.get("cabelo_tras") or ob.data.attributes.new("cabelo_tras", "FLOAT", "POINT")
    at_mecha = ob.data.attributes.get("mecha_ciano") or ob.data.attributes.new("mecha_ciano", "FLOAT", "POINT")
    rvals, cvals, mvals = [], [], []
    for v in ob.data.vertices:
        wc = sum(g.weight for g in v.groups if g.group in idx_cab)
        rvals.append(wc)
        if kv.get("v2", "0") == "1":
            # heroi v2: a mecha ciano e o cabelo branco ja vem da textura retocada; sem crista nem clareamento de tras (feitos para a v1)
            cvals.append(0.0)
            mvals.append(0.0)
        elif wc > 0.25 and v.co.z > 0.822:
            fx = max(0.0, min(1.0, (0.026 - v.co.x) / 0.022))
            fz = max(0.0, min(1.0, (v.co.z - 0.918) / 0.022))
            cvals.append(max(fx, fz))
            # Crista estreita da mecha ciano (~2,5 cm no alto da franja/coroa) para manter a marca do heroi
            # visivel mesmo deitado na morte (q5..q19 se/ne) e corrida, sem alargar no resto da cabeca!
            in_crista_orig = (0.014 < v.co.y < 0.038 and v.co.z > 0.942 and v.co.x > 0.006)
            in_crista_topo = (-0.012 < v.co.y < 0.022 and v.co.z > 0.964 and -0.028 < v.co.x < 0.034)
            # etapa 3: a mecha continua pela coroa do mesmo lado (para trás), para não sumir quando a cabeça vira
            in_crista_coroa = (MECHA_EXTRA is not None and MECHA_EXTRA[0] < v.co.y < MECHA_EXTRA[1]
                               and v.co.z > MECHA_EXTRA[2] and v.co.x > MECHA_EXTRA[3])
            mvals.append(1.0 if (in_crista_orig or in_crista_topo or in_crista_coroa) else 0.0)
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
    if any(k in nome for k in ("Thigh", "Calf", "KneeShareBone")) or nome.startswith("Coat_"):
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


F_V1 = {"cabeca": 1.28, "tronco": 0.96, "perna": 0.94, "braco": 0.94, "mao": 1.18, "pe": 1.16}


def escala_v1(nome):
    c = F_V1["cabeca"]
    if nome in CABECA: return (c, c, c)
    if nome.startswith("NeckTwist"): return (1.06, 0.72, 1.06)
    if nome == "Pelvis": return (1.05, 1.02, 1.05)
    if nome in ("Waist", "Spine01", "Spine02"): return (1.04, F_V1["tronco"], 1.04)
    if any(k in nome for k in ("Thigh", "Calf", "KneeShareBone")) or nome.startswith("Coat_"): return (1.05, F_V1["perna"], 1.05)
    if nome.endswith("Foot") or nome.endswith("ToeBase"): return (F_V1["pe"],) * 3
    if any(k in nome for k in ("Upperarm", "Forearm", "ElbowShareBone")): return (1.06, F_V1["braco"], 1.06)
    if nome.endswith("Hand") or any(k in nome for k in DEDOS): return (F_V1["mao"],) * 3
    if "Clavicle" in nome: return (1.0, 0.94, 1.0)
    return (1.0, 1.0, 1.0)


def _zera_v1():
    for b in arm_v1.pose.bones:
        b.location = (0, 0, 0)
        b.rotation_quaternion = (1, 0, 0, 0)
        b.scale = escala_v1(b.name)


def _aplica_escala_v1():
    for b in arm_v1.pose.bones:
        b.scale = escala_v1(b.name)


_ARM_CURVA = arm_v1 if arm_v1 is not None else arm
_ARMS_CURVA = [arm_v1] if arm_v1 is not None else arms
_REST_HIP_CURVA = _ARM_CURVA.data.bones["Hip"].head_local.copy()


def _ajusta_rot_curva(acao, osso_nome, eixo_mundo, rad):
    bn = _ARM_CURVA.data.bones[osso_nome]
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


# Heroi v2 (legado): rest_braco so vale quando retarget_v1 nao esta ativo
REST_BRACO = 0.0 if arm_v1 is not None else float(kv.get("rest_braco", "0"))
if abs(REST_BRACO) > 1e-6:
    for _tag, _ac in clip_acoes.items():
        _ajusta_rot_curva(_ac, "L_Upperarm", (1, 0, 0), math.radians(-REST_BRACO * float(kv.get("rest_sinal", "1"))))
        _ajusta_rot_curva(_ac, "R_Upperarm", (1, 0, 0), math.radians(REST_BRACO * float(kv.get("rest_sinal", "1"))))

# Prepara `run`: ereto + queixo erguido
run_acao = clip_acoes["run"]
B._por_acao(_ARMS_CURVA, run_acao)
if arm_v1 is not None:
    _aplica_escala_v1()
run_f0, run_f1 = run_acao.frame_range
if "run_fim" in kv:    # folhas-guia 2D: o clipe tem 2 ciclos de 15 quadros; run_fim=15 amostra UM ciclo fechado (contatos em q0 e q5)
    run_f1 = run_f0 + float(kv["run_fim"])
tot_inc = 0.0
for k in range(10):
    t = run_f0 + (run_f1 - run_f0) * k / 10.0
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    v = _ARM_CURVA.pose.bones["Head"].head - _ARM_CURVA.pose.bones["Hip"].head
    tot_inc += math.atan2(v.x, v.z)
antes_run = tot_inc / 10.0
print("RUN_INCL_ANTES_GRAUS", round(math.degrees(antes_run), 2), flush=True)
if "run_incl_alvo" in kv and abs(antes_run) > 1e-6:   # inclinacao residual do tronco (graus, para a frente) em vez do fator ereto
    ERETO = 1.0 - math.radians(float(kv["run_incl_alvo"])) / antes_run
if ERETO > 0:
    _ajusta_rot_curva(run_acao, "Waist", (0, 1, 0), -ERETO * antes_run)
_ajusta_rot_curva(run_acao, "Head", (0, 1, 0), math.radians(-16.0))

sc.frame_set(int(run_f0)); upd(); h0 = _ARM_CURVA.pose.bones["Hip"].head.copy()
sc.frame_set(int(run_f1)); upd(); h1 = _ARM_CURVA.pose.bones["Hip"].head.copy()
run_dv = Vector((h1.x - h0.x, h1.y - h0.y, 0.0))
soma = Vector((0, 0, 0))
for k in range(10):
    t = run_f0 + (run_f1 - run_f0) * k / 10.0
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    h = _ARM_CURVA.pose.bones["Hip"].head
    soma += Vector((h.x, h.y, 0.0)) - run_dv * ((t - run_f0) / max(run_f1 - run_f0, 1e-6))
run_centro = soma / 10.0 - Vector((_REST_HIP_CURVA.x, _REST_HIP_CURVA.y, 0.0))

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
# RODADA 6, ETAPA 2 ([2] Artista Técnico, 01/12/2026): golpes do KayKit Adventurers (Kay Lousberg, CC0 1.0)
# transferidos para o esqueleto do herói (Tripo) com a técnica aprovada na etapa 1b:
#   - rotação de mundo relativa ao descanso sobre uma pose de referência alinhada à pose T da fonte;
#   - espada filha do R_Hand com encaixe fixo copiado do handslot.r da fonte (a mão segue o handslot);
#   - pernas partem da guarda do idle: pé de trás preso no mundo do jogo, o da frente dá o passo do
#     impulso e pousa no acerto; IK de duas juntas; recuperação puxa o corpo para a guarda do idle.
# Novidades da etapa 2:
#   - ataque1: peito inclinado para dentro do corte e cabeça para o alvo nos quadros ativos;
#   - ataque2: 1H_Melee_Attack_Slice_Horizontal tocado de trás para a frente (varre da direita para a
#     esquerda: o combo alterna de lado; a espada continua na mão direita, nada espelhado);
#   - ataque3/especial: 2H_Melee_Attack_Chop, mão esquerda no pomo por IK de duas juntas;
#   - TODAS as animações usam a mesma espada filha do R_Hand: nas que vêm dos clipes Tripo (idle,
#     corrida, morte) e na esquiva de poses, só o punho gira para a lâmina apontar onde apontava;
#   - esquivak: Dodge_Forward do KayKit (0,4 s -> 0,22 s), para comparar com a esquiva atual;
#   - golpeado: Hit_A do KayKit em 6 quadros (prévia, fora do atlas).
# Bloco inserido no render_e2.py antes de "todos = set(mats)".
# ===========================================================================
KAY = kv.get("kaykit", "")
LUNGE_U = float(kv.get("lunge_u", "0.4"))
PE_NO_MUNDO = kv.get("pe_no_mundo", "1") == "1"  # etapa 4: pé de trás preso no mundo enquanto o corpo gira
U_BL = 0.64
PASSO_ALTO = float(kv.get("passo_alto", "0.03"))
C3 = Matrix(((0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0)))  # fonte (frente -Y) -> herói (frente +X)
C3i = C3.inverted()
MAPA = [
    ("hips", "Hip"), ("spine", "Waist"), ("chest", "Spine02"), ("head", "Head"),
    ("upperarm.l", "L_Upperarm"), ("lowerarm.l", "L_Forearm"), ("hand.l", "L_Hand"),
    ("upperarm.r", "R_Upperarm"), ("lowerarm.r", "R_Forearm"), ("hand.r", "R_Hand"),
]
MAPA_PERNA = [
    ("upperleg.l", "L_Thigh"), ("lowerleg.l", "L_Calf"), ("foot.l", "L_Foot"),
    ("upperleg.r", "R_Thigh"), ("lowerleg.r", "R_Calf"), ("foot.r", "R_Foot"),
]


def _lista(nome, padrao):
    return [float(x) for x in kv.get(nome, padrao).split(",")]


T_A12 = [0.0, 0.035, 0.07, 0.11, 0.15, 0.1875, 0.225, 0.2625]
T_A3 = [0.0, 0.035, 0.07, 0.105, 0.14, 0.17333, 0.20667] + [0.24 + 0.31 * i / 7.0 for i in range(7)]
GOLPES = {
    "ataque1": dict(
        acao=kv.get("a1_acao", "1H_Melee_Attack_Slice_Diagonal"), T=_lista("a1_t", ",".join(str(x) for x in T_A12)), lunge_t=0.15, t_pouso=0.07,
        fonte=_lista("a1_fonte", "2.0,5.0,10.0,10.5,11.25,13.0,17.0,22.0"),
        idle_w=_lista("a1_idle_w", "0,0,0,0,0,0.2,0.45,0.75"),
        drop=_lista("a1_drop", "0,0.5,1,1,1.1,1.1,0.7,0.2"),
        recolhe=_lista("a1_recolhe", "0,0,0,0,0,0,0.5,1"),
        queda=float(kv.get("a1_queda", "0.05")), kh=0.2, atraso=0.3,
        inclina=_lista("a1_inclina", "0,0.3,1,1,0.6,0.3,0.1,0"), inclina_graus=float(kv.get("a1_inclina_graus", "12")),
        cabeca=_lista("a1_cabeca", "0,0.3,1,1,0.6,0.3,0.1,0"), duas_maos=False, reverso=False,
        # etapa 3: cadeia em sucessão (quadril puxa, depois tronco, ombro, cotovelo, punho por último):
        # cada grupo de ossos pode ler a fonte num quadro próprio
        grupos={g_: (_lista("a1_f_" + g_, kv["a1_f_" + g_]), ossos_) for g_, ossos_ in (
            ("quadril", ("hips",)), ("tronco", ("spine", "chest", "head")), ("braco", ("upperarm.r",)),
            ("antebraco", ("lowerarm.r",)), ("mao", ("hand.r", "handslot.r"))) if ("a1_f_" + g_) in kv}),
    "ataque2": dict(
        acao=kv.get("a2_acao", "1H_Melee_Attack_Slice_Horizontal"), T=_lista("a2_t", ",".join(str(x) for x in T_A12)), lunge_t=0.15, t_pouso=0.07,
        fonte=_lista("a2_fonte", "11.0,11.5,6.75,6.0,5.0,4.0,4.0,3.0"),
        idle_w=_lista("a2_idle_w", "0.3,0,0,0,0,0.2,0.45,0.75"),
        drop=_lista("a2_drop", "0.3,0.6,1,1,1.1,1.0,0.7,0.2"),
        recolhe=_lista("a2_recolhe", "0,0,0,0,0,0,0.5,1"),
        queda=float(kv.get("a2_queda", "0.05")), kh=float(kv.get("a2_kh", "0.2")), atraso=float(kv.get("a2_atraso", "0.3")),
        inclina=_lista("a2_inclina", "0,0.3,1,1,0.6,0.3,0.1,0"), inclina_graus=float(kv.get("a2_inclina_graus", "10")),
        cabeca=_lista("a2_cabeca", "0,0.3,1,1,0.6,0.3,0.1,0"), duas_maos=False, reverso=kv.get("a2_reverso", "1") == "1"),
    "ataque3": dict(
        acao=kv.get("a3_acao", "2H_Melee_Attack_Chop"), T=_lista("a3_t", ",".join(str(x) for x in T_A3)), lunge_t=0.24, t_pouso=0.14,
        fonte=_lista("a3_fonte", "2.0,6.0,10.0,15.0,20.0,20.75,21.5,23.0,25.0,27.5,30.0,33.0,36.0,39.0"),
        idle_w=_lista("a3_idle_w", "0,0,0,0,0,0,0,0,0,0.1,0.3,0.55,0.8,1.0"),
        drop=_lista("a3_drop", "0,0.3,0.4,0.5,1,1.2,1.3,1.3,1.2,1.0,0.8,0.5,0.25,0"),
        recolhe=_lista("a3_recolhe", "0,0,0,0,0,0,0,0,0,0,0,0.4,0.8,1"),
        queda=float(kv.get("a3_queda", "0.07")), kh=0.2, atraso=0.3,
        inclina=_lista("a3_inclina", "0,0,0,0,0,0,0,0,0,0,0,0,0,0"), inclina_graus=float(kv.get("a3_inclina_graus", "0")),
        cabeca=_lista("a3_cabeca", "0,0,0,0,0.6,0.6,0.6,0.4,0.2,0,0,0,0,0"), duas_maos=True, reverso=False,
        # volta à guarda em q10-q13: a mão esquerda solta, a espada vai para o lugar do idle e o giro/escala do
        # corpo vão para os do idle; q13 = idle q0 (a âncora vertical do golpe casa com a do idle)
        solta=_lista("a3_solta", "0,0,0,0,0,0,0,0,0,0,0.25,0.5,0.75,1"),
        giro_idle_w=_lista("a3_giro_idle_w", "0,0,0,0,0,0,0,0,0,0,0.25,0.5,0.75,1"), casa_idle=True),
}
# etapa 4: qualquer golpe pode fechar no idle (giro/escala/âncora) e soltar a mão esquerda, por parâmetro
for _p, _g in (("a1", "ataque1"), ("a2", "ataque2"), ("a3", "ataque3")):
    if _p + "_acao0" in kv:
        GOLPES[_g]["acao0"] = kv[_p + "_acao0"]
    if _p + "_giro_idle_w" in kv:
        GOLPES[_g]["giro_idle_w"] = _lista(_p + "_giro_idle_w", "")
    if _p + "_solta" in kv:
        GOLPES[_g]["solta"] = _lista(_p + "_solta", "")
    if _p + "_casa_idle" in kv:
        GOLPES[_g]["casa_idle"] = kv[_p + "_casa_idle"] == "1"
    if _p + "_lunge_t" in kv:
        GOLPES[_g]["lunge_t"] = float(kv[_p + "_lunge_t"])
    if _p + "_t_pouso" in kv:
        GOLPES[_g]["t_pouso"] = float(kv[_p + "_t_pouso"])
    if _p + "_atraso" in kv:
        GOLPES[_g]["atraso"] = float(kv[_p + "_atraso"])
    if _p + "_braco" in kv:
        GOLPES[_g]["braco"] = _lista(_p + "_braco", "")
        GOLPES[_g]["braco_graus"] = float(kv.get(_p + "_braco_graus", "0"))
    _n = len(GOLPES[_g]["T"])
    for _campo in ("fonte", "idle_w", "drop", "recolhe", "inclina", "cabeca", "solta", "giro_idle_w", "braco"):
        if _campo in GOLPES[_g] and len(GOLPES[_g][_campo]) != _n:
            raise SystemExit(f"E4_ERRO {_g}.{_campo} tem {len(GOLPES[_g][_campo])} valores, T tem {_n}")
GIRO_ATUAL = [0.0]
MQ_ATUAL = [None]  # (giro/escala do quadro, giro/escala do idle) do pivô, para prender o pé no mundo
info["e2"] = {n: {k: v for k, v in g.items()} for n, g in GOLPES.items()}
print("E2_PARAMS", json.dumps(info["e2"]), flush=True)

FONTE = kv.get("fonte", "kaykit")


def _fcurves(act):
    try:
        return list(act.fcurves)
    except AttributeError:
        out = []
        for ly in act.layers:
            for st in ly.strips:
                for cb in st.channelbags:
                    out += list(cb.fcurves)
        return out


if FONTE == "mixamo":
    # fonte = FBX do Mixamo (sem malha), um arquivo por golpe: mixamo_fbx=<a.fbx>;<b.fbx>...
    # A ação de cada arquivo ganha o nome do arquivo (sem .fbx) -> use a1_acao=, a2_acao=, a3_acao=.
    # Os ossos ganham os nomes do KayKit que o resto do render usa (o MAPA não muda) e a mão ganha um
    # "handslot" (o Mixamo não tem): Y = linha dos nós dos dedos (mínimo -> indicador) = eixo do cabo,
    # X = dedos (punho -> médio), como o handslot do KayKit. A pose de referência do herói continua alinhada à
    # pose de repouso da fonte (pose T do Mixamo; o herói Tripo está em pose A, ~58 graus nos braços).
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import mixamo_tripo as MT  # noqa: E402
    REN_MX = {"Hips": "hips", "Spine": "spine", "Spine2": "chest", "Head": "head",
              "LeftArm": "upperarm.l", "LeftForeArm": "lowerarm.l", "LeftHand": "hand.l",
              "RightArm": "upperarm.r", "RightForeArm": "lowerarm.r", "RightHand": "hand.r",
              "LeftUpLeg": "upperleg.l", "LeftLeg": "lowerleg.l", "LeftFoot": "foot.l",
              "RightUpLeg": "upperleg.r", "RightLeg": "lowerleg.r", "RightFoot": "foot.r"}

    def _novo_nome(n):
        b_ = MT.sem_prefixo(n)
        return REN_MX.get(b_, b_)

    arm_s = None
    _novos = []
    _apelidos = kv.get("mixamo_nomes", "").split(",") if kv.get("mixamo_nomes") else []
    for _ifp, _fp in enumerate(kv["mixamo_fbx"].split(";")):
        _antes = set(bpy.data.objects)
        _acts0 = set(bpy.data.actions)
        bpy.ops.import_scene.fbx(filepath=_fp, automatic_bone_orientation=False, ignore_leaf_bones=False)
        _nv = [o for o in bpy.data.objects if o not in _antes]
        _arm_i = max((o for o in _nv if o.type == "ARMATURE"), key=lambda o: len(o.data.bones))
        _acts = [x for x in bpy.data.actions if x not in _acts0]
        for _i, _act in enumerate(_acts):
            _act.name = (_apelidos[_ifp] if _ifp < len(_apelidos) else os.path.splitext(os.path.basename(_fp))[0]) + ("" if _i == 0 else f"_{_i}")
            _act.use_fake_user = True
            for _fc in _fcurves(_act):
                if _fc.data_path.startswith('pose.bones["'):
                    _bn = _fc.data_path.split('"')[1]
                    _fc.data_path = _fc.data_path.replace(f'["{_bn}"]', f'["{_novo_nome(_bn)}"]', 1)
        if _arm_i.animation_data:
            _arm_i.animation_data.action = None
        if arm_s is None:
            arm_s = _arm_i
            for _b in arm_s.data.bones:
                _b.name = _novo_nome(_b.name)
            _novos += _nv
        else:
            for _o in _nv:
                bpy.data.objects.remove(_o, do_unlink=True)
    # handslots
    bpy.context.view_layer.objects.active = arm_s
    for _o in bpy.context.selected_objects:
        _o.select_set(False)
    arm_s.hide_set(False)
    arm_s.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    _eb = arm_s.data.edit_bones
    for _lado, _L in (("r", "Right"), ("l", "Left")):
        _h = _eb["hand." + _lado]
        _dedos1 = [_eb[f"{_L}Hand{d}1"].head for d in ("Index", "Middle", "Ring", "Pinky")]
        _centro = sum(_dedos1, Vector()) / 4.0
        _y = (_eb[f"{_L}HandIndex1"].head - _eb[f"{_L}HandPinky1"].head).normalized()
        _x = _eb[f"{_L}HandMiddle1"].head - _h.head
        _x = (_x - _x.dot(_y) * _y).normalized()
        _hs = _eb.new("handslot." + _lado)
        _hs.head = _centro
        _hs.tail = _centro + _y * (_h.length * 0.5)
        _hs.align_roll(_x.cross(_y))
        _hs.parent = _h
        _hs.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    info["e2"]["fonte"] = {"tipo": "mixamo", "arquivos": [os.path.basename(x) for x in kv["mixamo_fbx"].split(";")],
                           "acoes": [x.name for x in bpy.data.actions if x.use_fake_user]}
elif FONTE == "ual":
    # fonte = Universal Animation Library (Quaternius, CC0) 1 e/ou 2: GLB(s) com o mesmo esqueleto de 65 ossos (pose T, frente -Y).
    # ual_glb=<a.glb>;<b.glb>: o primeiro fornece o esqueleto; as acoes dos outros sao aplicadas nele. Os ossos ganham os nomes do KayKit
    # e a mao ganha um handslot (linha dos nos dos dedos), como na fonte mixamo.
    REN_UAL = {"pelvis": "hips", "spine_01": "spine", "spine_03": "chest", "Head": "head",
               "upperarm_l": "upperarm.l", "lowerarm_l": "lowerarm.l", "hand_l": "hand.l",
               "upperarm_r": "upperarm.r", "lowerarm_r": "lowerarm.r", "hand_r": "hand.r",
               "thigh_l": "upperleg.l", "calf_l": "lowerleg.l", "foot_l": "foot.l",
               "thigh_r": "upperleg.r", "calf_r": "lowerleg.r", "foot_r": "foot.r"}
    arm_s = None
    _novos = []
    for _fp in kv["ual_glb"].split(";"):
        _antes = set(bpy.data.objects)
        _acts0 = set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=_fp)
        _nv = [o for o in bpy.data.objects if o not in _antes]
        _arm_i = max((o for o in _nv if o.type == "ARMATURE"), key=lambda o: len(o.data.bones))
        for _act in [x for x in bpy.data.actions if x not in _acts0]:
            _act.use_fake_user = True
            for _fc in _fcurves(_act):
                if _fc.data_path.startswith('pose.bones["'):
                    _bn = _fc.data_path.split('"')[1]
                    if _bn in REN_UAL:
                        _fc.data_path = _fc.data_path.replace(f'["{_bn}"]', f'["{REN_UAL[_bn]}"]', 1)
        if _arm_i.animation_data:
            for _tr in list(_arm_i.animation_data.nla_tracks):
                _arm_i.animation_data.nla_tracks.remove(_tr)
            _arm_i.animation_data.action = None
        if arm_s is None:
            arm_s = _arm_i
            for _b in arm_s.data.bones:
                if _b.name in REN_UAL:
                    _b.name = REN_UAL[_b.name]
            _novos += _nv
        else:
            for _o in _nv:
                bpy.data.objects.remove(_o, do_unlink=True)
    bpy.context.view_layer.objects.active = arm_s
    for _o in bpy.context.selected_objects:
        _o.select_set(False)
    arm_s.hide_set(False)
    arm_s.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    _eb = arm_s.data.edit_bones
    for _lado in ("r", "l"):
        _h = _eb["hand." + _lado]
        _dedos1 = [_eb[f"{_d}_01_{_lado}"].head for _d in ("index", "middle", "ring", "pinky")]
        _centro = sum(_dedos1, Vector()) / 4.0
        _y = (_eb[f"index_01_{_lado}"].head - _eb[f"pinky_01_{_lado}"].head).normalized()
        _x = _eb[f"middle_01_{_lado}"].head - _h.head
        _x = (_x - _x.dot(_y) * _y).normalized()
        _hs = _eb.new("handslot." + _lado)
        _hs.head = _centro
        _hs.tail = _centro + _y * (_h.length * 0.5)
        _hs.align_roll(_x.cross(_y))
        _hs.parent = _h
        _hs.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    info["e2"]["fonte"] = {"tipo": "ual", "arquivos": [os.path.basename(x) for x in kv["ual_glb"].split(";")]}
else:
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
_NOMES_S = [m[0] for m in MAPA] + [m[0] for m in MAPA_PERNA] + ["handslot.r", "handslot.l"]
S_REST = {s: (MW_S @ _bs[s].matrix_local).to_3x3().normalized() for s in _NOMES_S}


def fonte_em(acao, f):
    act = bpy.data.actions[acao]
    ad_s.action = act
    if getattr(act, "slots", None):
        ad_s.action_slot = act.slots[0]
    sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
    upd()
    mw = arm_s.matrix_world
    rots = {s: (mw @ arm_s.pose.bones[s].matrix).to_3x3().normalized() for s in _NOMES_S}
    hips = (mw @ arm_s.pose.bones["hips"].head).copy()
    return rots, hips


HIPS0 = {}
for _n in [x for x in set(g["acao"] for g in GOLPES.values()) | {"Dodge_Forward", "Hit_A"} if x in bpy.data.actions]:
    HIPS0[_n] = fonte_em(_n, 0.0)[1]
    # o encaixe handslot.r -> hand.r se mexe no clipe? (a mão do herói segue o handslot, então a espada fica exata)
    _r0, _ = fonte_em(_n, 0.0)
    _rel0 = (_r0["hand.r"].inverted() @ _r0["handslot.r"]).to_quaternion()
    _dv = 0.0
    _fim = bpy.data.actions[_n].frame_range[1]
    for _f in [x * 0.5 for x in range(0, int(_fim * 2) + 1)]:
        _r, _ = fonte_em(_n, _f)
        _dv = max(_dv, math.degrees(_rel0.rotation_difference((_r["hand.r"].inverted() @ _r["handslot.r"]).to_quaternion()).angle))
    info["e2"].setdefault("handslot_desvio_graus", {})[_n] = round(_dv, 2)

# perna da fonte x perna do herói (para o deslocamento de peso do quadril)
B._por_acao(arms, None)
zera_pose()
upd()
_P = arm.pose.bones
_perna_h = (_P["L_Calf"].head - _P["L_Thigh"].head).length + (_P["L_Foot"].head - _P["L_Calf"].head).length
_perna_s = ((MW_S @ _bs["lowerleg.l"].head_local - MW_S @ _bs["upperleg.l"].head_local).length
            + (MW_S @ _bs["foot.l"].head_local - MW_S @ _bs["lowerleg.l"].head_local).length)
R_K = _perna_h / _perna_s
info["e2"]["r_perna"] = R_K
# frente do rosto no referencial da cabeça (o herói em descanso olha para +X da armadura)
HEAD_FWD_LOCAL = _P["Head"].matrix.to_3x3().normalized().inverted() @ Vector((1.0, 0.0, 0.0))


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


def rot_sobre(nome, de, para, frac=1.0):
    upd()
    pb = arm.pose.bones[nome]
    q_ = de.rotation_difference(para)
    if frac < 1.0:
        q_ = Quaternion((1, 0, 0, 0)).slerp(q_, frac)
    R = q_.to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix


def maos_e2(esquerda_fechada=False):
    """Mão direita fechada no cabo; a esquerda relaxada (ou fechada no pomo, no golpe de duas mãos)."""
    eixo = Vector((1, 0, 0))
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            fechada = b.name.startswith("R_") or esquerda_fechada
            ang = math.radians(78.0 if fechada else 26.0)
            ang *= (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


def ik_duas(raiz, meio, fim, alvo_fim, R_fim=None, voltas=2):
    """IK de duas juntas: leva a cabeça de `fim` até alvo_fim mantendo o plano do cotovelo/joelho atual.
    R_fim (giro de mundo da ponta) é reposto no fim. Devolve o erro."""
    erro = 0.0
    P = arm.pose.bones
    for _ in range(voltas):
        upd()
        if R_fim is None:
            R_keep = P[fim].matrix.to_3x3().normalized()
        else:
            R_keep = R_fim
        H, K, A = P[raiz].head.copy(), P[meio].head.copy(), P[fim].head.copy()
        a, b = (K - H).length, (A - K).length
        v = alvo_fim - H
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
        rot_sobre(raiz, K - H, Kn - H)
        upd()
        K2, A2 = P[meio].head.copy(), P[fim].head.copy()
        rot_sobre(meio, A2 - K2, Ae - K2)
        pon_rot(fim, R_keep)
        upd()
        erro = (P[fim].head - alvo_fim).length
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
    ik_duas(th, ca, ft, bola_alvo - off, R_ft, voltas=1)
    return (P[toe].head - bola_alvo).length


def ik_perna(lado, bola_alvo, R_fixo=None, voltas=2):
    erro = 0.0
    for _ in range(voltas):
        erro = _ik_perna_1(lado, bola_alvo, R_fixo)
    return erro


# --- pose de referência do herói alinhada à pose T da fonte ---
RET_OSSOS = [
    "Hip", "Pelvis", "Waist", "Spine01", "Spine02", "NeckTwist01", "NeckTwist02", "Head",
    "L_Clavicle", "L_Upperarm", "L_Forearm", "L_Hand",
    "R_Clavicle", "R_Upperarm", "R_Forearm", "R_Hand",
    "L_Thigh", "L_Calf", "L_Foot", "L_ToeBase",
    "R_Thigh", "R_Calf", "R_Foot", "R_ToeBase",
]

zera_pose()
maos_e2()
upd()
# Mixamo: só os braços mudam de postura no repouso (pose T x pose A do Tripo); cabeça, tronco e pernas estão
# na mesma postura neutra, só com eixos de osso diferentes (a cabeça difere 47 graus) -> esses não são mirados.
MIRA_SO = None if FONTE not in ("mixamo", "ual") else set(kv.get("mira_ossos", "upperarm.l,lowerarm.l,hand.l,upperarm.r,lowerarm.r,hand.r").split(","))
if arm_v1 is not None:
    for _cl in ("L_Clavicle", "R_Clavicle"):
        _b1 = arm_v1.data.bones[_cl]
        mira(_cl, (_b1.tail_local - _b1.head_local).normalized())
for _s, _hn in MAPA + MAPA_PERNA:
    if MIRA_SO is not None and _s not in MIRA_SO:
        continue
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
    info["e2"]["roll_mao_" + _lado] = round(_ang, 1)
upd()
D_T = {_hn: arm.pose.bones[_hn].matrix.to_3x3().normalized() for _, _hn in MAPA + MAPA_PERNA}
D_T_ALL = {bn: arm.pose.bones[bn].matrix.to_3x3().normalized() for bn in RET_OSSOS if bn in arm.pose.bones}
SNAP_REF = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}
_P = arm.pose.bones

# Retarget osso-a-osso em espaco de mundo a partir do esqueleto de referencia v1
V1_TO_V2 = {}
LAMINA_LOCAL_V1 = None
R_PERNA_V2_V1 = 1.0
CHAVES_ESQ_V1 = None


def _mira_em(arm_a, nome, alvo):
    upd()
    pb = arm_a.pose.bones[nome]
    d = (pb.tail - pb.head).normalized()
    t = Vector(alvo).normalized()
    R = d.rotation_difference(t).to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix
    upd()


def _gira_osso_em(arm_a, nome, eixo_arm, graus):
    upd()
    pb = arm_a.pose.bones[nome]
    R = Quaternion(Vector(eixo_arm).normalized(), math.radians(graus)).to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix
    upd()


def _rot_sobre_em(arm_a, nome, de, para, frac=1.0):
    upd()
    pb = arm_a.pose.bones[nome]
    q_ = de.rotation_difference(para)
    if frac < 1.0:
        q_ = Quaternion((1, 0, 0, 0)).slerp(q_, frac)
    R = q_.to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix
    upd()


def _fecha_maos_em(arm_a, so_direita=False):
    eixo = Vector((1, 0, 0))
    ang_base = math.radians(78.0)
    for b in arm_a.pose.bones:
        if any(k in b.name for k in DEDOS):
            if so_direita and b.name.startswith("L_"):
                continue
            ang = ang_base * (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


def _congela_v1():
    upd()
    snap = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm_v1.pose.bones}
    B._por_acao([arm_v1], None)
    for bn, (l, r, s_) in snap.items():
        pb = arm_v1.pose.bones[bn]
        pb.location, pb.rotation_quaternion, pb.scale = l, r, s_
    upd()


def _punho_para_v1(dir_arm):
    alvo = Vector(dir_arm).normalized()
    upd()
    cur = (arm_v1.pose.bones["R_Hand"].matrix.to_3x3().normalized() @ LAMINA_LOCAL_V1).normalized()
    resto = math.degrees(cur.angle(alvo))
    _rot_sobre_em(arm_v1, "R_Hand", cur, alvo, frac=1.0)
    upd()
    cur2 = (arm_v1.pose.bones["R_Hand"].matrix.to_3x3().normalized() @ LAMINA_LOCAL_V1).normalized()
    return (0.0, round(resto, 1), round(math.degrees(cur2.angle(alvo)), 1))


if arm_v1 is not None:
    B._por_acao([arm_v1], None)
    _zera_v1()
    _fecha_maos_em(arm_v1, so_direita=False)
    upd()
    _perna_v1 = ((arm_v1.pose.bones["L_Calf"].head - arm_v1.pose.bones["L_Thigh"].head).length
                 + (arm_v1.pose.bones["L_Foot"].head - arm_v1.pose.bones["L_Calf"].head).length)
    R_PERNA_V2_V1 = _perna_h / max(_perna_v1, 1e-6)
    for _s, _hn in MAPA + MAPA_PERNA:
        if MIRA_SO is not None and _s not in MIRA_SO:
            continue
        _b = _bs[_s]
        _mira_em(arm_v1, _hn, C3 @ (MW_S.to_3x3() @ (_b.tail_local - _b.head_local)).normalized())
    for _lado, _sl in (("R", "r"), ("L", "l")):
        upd()
        _P1 = arm_v1.pose.bones
        _y = (_P1[_lado + "_Hand"].tail - _P1[_lado + "_Hand"].head).normalized()
        _kh = _P1[_lado + "_Index1"].head - _P1[_lado + "_Pinky1"].head
        _ks = C3 @ (S_REST["handslot." + _sl] @ Vector((0.0, 1.0, 0.0)))
        _kh = (_kh - _kh.dot(_y) * _y).normalized()
        _ks = (_ks - _ks.dot(_y) * _y).normalized()
        _ang = math.degrees(math.atan2(_kh.cross(_ks).dot(_y), _kh.dot(_ks)))
        _gira_osso_em(arm_v1, _lado + "_Hand", _y, _ang)
        info["e2"]["roll_mao_v1_" + _lado] = round(_ang, 1)
    upd()
    _G_V1 = (C3 @ (S_REST["handslot.r"] @ Vector((0, 1, 0)))).normalized()
    LAMINA_LOCAL_V1 = (arm_v1.pose.bones["R_Hand"].matrix.to_3x3().normalized().inverted() @ _G_V1).normalized()
    for _bn in RET_OSSOS:
        if _bn in arm_v1.pose.bones and _bn in D_T_ALL:
            _R1_T = arm_v1.pose.bones[_bn].matrix.to_3x3().normalized()
            V1_TO_V2[_bn] = _R1_T.inverted() @ D_T_ALL[_bn]
    info["e2"]["retarget_v1_ossos"] = len(V1_TO_V2)
    info["e2"]["r_perna_v2_v1"] = round(R_PERNA_V2_V1, 4)
    print("R2_V1_TO_V2_PRONTO ossos=", len(V1_TO_V2), "r_perna_v2_v1=", round(R_PERNA_V2_V1, 4), flush=True)

    def _desc_v1(bn):
        b = arm_v1.data.bones[bn]
        return (b.tail_local - b.head_local).normalized()

    def _cap_v1(esp_dir):
        upd()
        return {
            "hip_loc": arm_v1.pose.bones["Hip"].location.copy(),
            "rots": {b.name: b.rotation_quaternion.copy() for b in arm_v1.pose.bones},
            "esp": Vector(esp_dir).normalized(),
        }

    def _guarda_v1(s=0.0):
        B._por_acao([arm_v1], None); _zera_v1(); _fecha_maos_em(arm_v1); upd()
        hip = arm_v1.pose.bones["Hip"]
        hip.matrix = Matrix.Translation((0.0, 0.0, -0.048 + 0.010 * s)) @ hip.matrix; upd()
        _gira_osso_em(arm_v1, "Hip", (0, 0, 1), -10)
        _mira_em(arm_v1, "Waist", (0.10 + 0.015 * s, 0.0, 0.995))
        _gira_osso_em(arm_v1, "Waist", (0, 0, 1), -6)
        _mira_em(arm_v1, "Spine02", (0.08 + 0.015 * s, -0.02, 0.996))
        _mira_em(arm_v1, "R_Upperarm", (0.12, -0.58, -0.80))
        _mira_em(arm_v1, "R_Forearm", (0.58, -0.60, -0.55 + 0.03 * s))
        _mira_em(arm_v1, "R_Hand", (0.62, -0.56, -0.55 + 0.03 * s))
        _mira_em(arm_v1, "L_Upperarm", (0.25, 0.34, -0.90))
        _mira_em(arm_v1, "L_Forearm", (0.86, 0.22, -0.30 + 0.04 * s))
        _mira_em(arm_v1, "L_Hand", (0.90, 0.14, -0.26 + 0.04 * s))
        _mira_em(arm_v1, "L_Thigh", (0.36, 0.28, -0.89)); _mira_em(arm_v1, "L_Calf", (-0.02, 0.18, -0.98))
        _mira_em(arm_v1, "R_Thigh", (-0.22, -0.34, -0.91)); _mira_em(arm_v1, "R_Calf", (-0.34, -0.18, -0.92))
        _mira_em(arm_v1, "Head", _desc_v1("Head") + Vector((-0.18, 0.02, 0.13 + 0.012 * s)))
        return _cap_v1((0.50, -0.82, -0.28 + 0.03 * s))

    CHAVES_ESQ_V1 = []
    B._por_acao([arm_v1], None); _zera_v1(); _fecha_maos_em(arm_v1); upd()
    arm_v1.pose.bones["Hip"].matrix = Matrix.Translation((-0.04, 0.0, -0.115)) @ arm_v1.pose.bones["Hip"].matrix; upd()
    _mira_em(arm_v1, "Waist", (0.48, 0.0, 0.88)); _mira_em(arm_v1, "Spine01", (0.50, 0.0, 0.87)); _mira_em(arm_v1, "Spine02", (0.52, 0.0, 0.85))
    _mira_em(arm_v1, "R_Upperarm", (-0.48, -0.46, -0.74)); _mira_em(arm_v1, "R_Forearm", (-0.68, -0.48, -0.55)); _mira_em(arm_v1, "R_Hand", (-0.72, -0.46, -0.52))
    _mira_em(arm_v1, "L_Upperarm", (0.52, 0.30, -0.80)); _mira_em(arm_v1, "L_Forearm", (0.88, 0.16, -0.44))
    _mira_em(arm_v1, "L_Thigh", (0.64, 0.20, -0.74)); _mira_em(arm_v1, "L_Calf", (-0.26, 0.14, -0.95))
    _mira_em(arm_v1, "R_Thigh", (-0.48, -0.22, -0.85)); _mira_em(arm_v1, "R_Calf", (-0.72, -0.12, -0.68))
    _mira_em(arm_v1, "Head", _desc_v1("Head") + Vector((-0.38, 0.0, 0.28)))
    CHAVES_ESQ_V1.append((0.00, _cap_v1((-0.78, -0.48, -0.38))))

    B._por_acao([arm_v1], None); _zera_v1(); _fecha_maos_em(arm_v1); upd()
    arm_v1.pose.bones["Hip"].matrix = Matrix.Translation((0.12, 0.0, -0.155)) @ arm_v1.pose.bones["Hip"].matrix; upd()
    _mira_em(arm_v1, "Waist", (0.75, 0.0, 0.66)); _mira_em(arm_v1, "Spine01", (0.78, 0.0, 0.62)); _mira_em(arm_v1, "Spine02", (0.81, 0.0, 0.58))
    _mira_em(arm_v1, "R_Upperarm", (-0.74, -0.40, -0.54)); _mira_em(arm_v1, "R_Forearm", (-0.90, -0.34, -0.26)); _mira_em(arm_v1, "R_Hand", (-0.92, -0.32, -0.22))
    _mira_em(arm_v1, "L_Upperarm", (0.68, 0.26, -0.68)); _mira_em(arm_v1, "L_Forearm", (0.94, 0.12, -0.30))
    _mira_em(arm_v1, "L_Thigh", (0.76, 0.18, -0.62)); _mira_em(arm_v1, "L_Calf", (-0.20, 0.14, -0.97))
    _mira_em(arm_v1, "R_Thigh", (-0.74, -0.20, -0.64)); _mira_em(arm_v1, "R_Calf", (-0.90, -0.10, -0.42))
    _mira_em(arm_v1, "Head", _desc_v1("Head") + Vector((-0.52, 0.0, 0.42)))
    CHAVES_ESQ_V1.append((0.40, _cap_v1((-0.94, -0.30, -0.14))))

    B._por_acao([arm_v1], None); _zera_v1(); _fecha_maos_em(arm_v1); upd()
    arm_v1.pose.bones["Hip"].matrix = Matrix.Translation((0.06, 0.0, -0.080)) @ arm_v1.pose.bones["Hip"].matrix; upd()
    _mira_em(arm_v1, "Waist", (0.34, 0.0, 0.94)); _mira_em(arm_v1, "Spine02", (0.32, 0.0, 0.95))
    _mira_em(arm_v1, "R_Upperarm", (-0.18, -0.52, -0.84)); _mira_em(arm_v1, "R_Forearm", (0.24, -0.54, -0.81)); _mira_em(arm_v1, "R_Hand", (0.32, -0.52, -0.79))
    _mira_em(arm_v1, "L_Upperarm", (0.34, 0.28, -0.90)); _mira_em(arm_v1, "L_Forearm", (0.86, 0.20, -0.46))
    _mira_em(arm_v1, "L_Thigh", (0.50, 0.24, -0.83)); _mira_em(arm_v1, "L_Calf", (-0.02, 0.16, -0.98))
    _mira_em(arm_v1, "R_Thigh", (-0.36, -0.28, -0.89)); _mira_em(arm_v1, "R_Calf", (-0.48, -0.16, -0.86))
    _mira_em(arm_v1, "Head", _desc_v1("Head") + Vector((-0.28, 0.0, 0.22)))
    CHAVES_ESQ_V1.append((0.80, _cap_v1((0.20, -0.76, -0.62))))

    CHAVES_ESQ_V1.append((1.00, _guarda_v1(0.0)))


def _aplica_pose_lista_v1(chaves, u):
    def _interp(sa, sb, t):
        B._por_acao([arm_v1], None)
        _zera_v1()
        arm_v1.pose.bones["Hip"].location = sa["hip_loc"].lerp(sb["hip_loc"], t)
        for b in arm_v1.pose.bones:
            qa, qb = sa["rots"][b.name], sb["rots"][b.name]
            if qa.dot(qb) < 0.0:
                qb = -qb
            b.rotation_quaternion = qa.slerp(qb, t)
        _fecha_maos_em(arm_v1, so_direita=False)
        upd()
        ea, eb = sa["esp"], sb["esp"]
        return (Quaternion((1, 0, 0, 0)).slerp(ea.rotation_difference(eb), t) @ ea).normalized()
    if u <= chaves[0][0]: return _interp(chaves[0][1], chaves[0][1], 0.0)
    if u >= chaves[-1][0]: return _interp(chaves[-1][1], chaves[-1][1], 0.0)
    for i in range(len(chaves) - 1):
        t0, s0 = chaves[i]; t1, s1 = chaves[i + 1]
        if t0 <= u <= t1:
            return _interp(s0, s1, (u - t0) / max(t1 - t0, 1e-6))
    return _interp(chaves[-1][1], chaves[-1][1], 0.0)


def _retarget_de_v1(so_direita=False, hip_desl_v1=None):
    """Transfere a pose atual de arm_v1 para arm (v2) osso-a-osso em espaco de mundo."""
    upd()
    B._por_acao(arms, None)
    zera_pose()
    fecha_maos(so_direita=so_direita)
    upd()
    h1 = arm_v1.pose.bones["Hip"].head.copy()
    dh1 = h1 - _REST_HIP_CURVA
    if hip_desl_v1 is not None:
        dh1 = Vector((dh1.x - hip_desl_v1.x, dh1.y - hip_desl_v1.y, dh1.z))
    hip_loc = rest_hip + dh1 * R_PERNA_V2_V1
    for bn in RET_OSSOS:
        if bn not in V1_TO_V2:
            continue
        R1 = arm_v1.pose.bones[bn].matrix.to_3x3().normalized()
        R2 = R1 @ V1_TO_V2[bn]
        if bn == "Hip":
            pon_rot(bn, R2, loc=hip_loc)
        else:
            pon_rot(bn, R2)
    upd()


def _centro_punho(lado):
    pts = [_P["%s_%s1" % (lado, n)].head for n in ("Index", "Mid", "Ring", "Pinky")] + \
          [_P["%s_%s3" % (lado, n)].tail for n in ("Index", "Mid", "Ring", "Pinky")]
    return sum(pts, Vector((0, 0, 0))) / len(pts)


# encaixe da espada (uma vez), copiado do handslot.r: lâmina = Y do handslot, fio = X do handslot,
# passando pelo centro do punho fechado do herói.
GRIP_ARM = _centro_punho("R")
G_ARM = (C3 @ (S_REST["handslot.r"] @ Vector((0, 1, 0)))).normalized()
_e = C3 @ (S_REST["handslot.r"] @ Vector((1, 0, 0)))
E_ARM = (_e - _e.dot(G_ARM) * G_ARM).normalized()
R_MAO_REF = _P["R_Hand"].matrix.to_3x3().normalized()
LAMINA_LOCAL = (R_MAO_REF.inverted() @ G_ARM).normalized()          # eixo da lâmina no referencial da mão
GRIP_LOCAL = R_MAO_REF.inverted() @ (GRIP_ARM - _P["R_Hand"].head)  # centro do punho no referencial da mão
# mão esquerda no pomo: o punho esquerdo fecha logo abaixo do direito, no eixo do cabo
maos_e2(esquerda_fechada=True)
upd()
R_MAOE_REF = _P["L_Hand"].matrix.to_3x3().normalized()
PUNHO_E_LOCAL = R_MAOE_REF.inverted() @ (_centro_punho("L") - _P["L_Hand"].head)
LARG_PUNHO = (_P["R_Index1"].head - _P["R_Pinky1"].head).length
POMO_DIST = max(0.068, LARG_PUNHO * 1.15)  # do centro do punho direito ao centro do esquerdo, ao longo do cabo
info["e2"]["pomo_dist"] = round(POMO_DIST, 4)
maos_e2()
upd()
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
    info["e2"]["espada_encaixe_erro"] = erro
    print("E2_ESPADA_PRESA erro=%.6f" % erro, flush=True)
    _espada_presa[0] = True


def ponta_espada_mundo():
    ob = [o for o in partes_espada if o.name.startswith("espada_ponta")][-1]
    return ob.matrix_world @ Vector((0.0, y_tip, 0.0)), ob.matrix_world @ Vector((0.0, -0.068, 0.0))


def lamina_arm():
    upd()
    return (arm.pose.bones["R_Hand"].matrix.to_3x3().normalized() @ LAMINA_LOCAL).normalized()


PUNHO_MODO = kv.get("punho", "total")
PUNHO_MAX = float(kv.get("punho_max", "35"))


def punho_para(dir_arm):
    """A lâmina (filha da mão) passa a apontar para perto de dir_arm (a direção que a 5b dava à espada solta).
    modo antebraco: primeiro o antebraço gira no próprio eixo (virar a palma, natural), depois o pulso
    corrige o resto até PUNHO_MAX graus. modo total: o pulso corrige tudo. modo nenhum: nada.
    Devolve (giro do antebraço, giro do pulso, desvio final da lâmina) em graus."""
    alvo = Vector(dir_arm).normalized()
    if PUNHO_MODO == "nenhum":
        return (0.0, 0.0, round(math.degrees(lamina_arm().angle(alvo)), 1))
    g_ante = 0.0
    if PUNHO_MODO == "antebraco":
        upd()
        pbf = arm.pose.bones["R_Forearm"]
        eixo_f = (pbf.tail - pbf.head).normalized()
        R_m = arm.pose.bones["R_Hand"].matrix.to_3x3().normalized()
        melhor = (9e9, 0.0)
        for g_ in range(-180, 181, 3):
            Rg = Matrix.Rotation(math.radians(g_), 3, eixo_f)
            ang = (Rg @ R_m @ LAMINA_LOCAL).angle(alvo)
            # torção de antebraço custa: prefere giros pequenos quando o ganho é pouco
            custo = math.degrees(ang) + 0.15 * abs(g_)
            if custo < melhor[0]:
                melhor = (custo, float(g_))
        g_ante = melhor[1]
        if abs(g_ante) > 0.01:
            gira_osso("R_Forearm", eixo_f, g_ante)
    cur = lamina_arm()
    resto = math.degrees(cur.angle(alvo))
    lim = 999.0 if PUNHO_MODO == "total" else PUNHO_MAX
    frac = 1.0 if resto <= lim else lim / resto
    rot_sobre("R_Hand", cur, alvo, frac=frac)
    upd()
    return (round(g_ante, 1), round(resto * frac, 1), round(math.degrees(lamina_arm().angle(alvo)), 1))


def congela_pose():
    """Tira a ação da armadura sem mudar a pose (o render reavaliaria a ação e apagaria o giro do punho)."""
    upd()
    snap = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}
    B._por_acao(arms, None)
    for bn, (l, r, s_) in snap.items():
        pb = arm.pose.bones[bn]
        pb.location, pb.rotation_quaternion, pb.scale = l, r, s_
    upd()


def calcanhar(lado, bola, R_pe, folga=0.995):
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
                break
            if (ank - H).length <= alc:
                return Rg, sinal * g_
    print("E2_CALCANHAR_SEM_SOLUCAO", lado, round((bola - H).length, 4), round(alc, 4), flush=True)
    return R_pe, 0.0


def _slerp_m(Ra, Rb, w):
    if w <= 0.0:
        return Ra
    return Ra.to_quaternion().slerp(Rb.to_quaternion(), w).to_matrix()


def _suave(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


# --- idle (clipe Tripo) com a espada no punho ---
IDLE_ESP = [(0.50, -0.82, -0.26 + 0.03 * math.sin(2.0 * math.pi * k / 12.0)) for k in range(12)]
GIRO_PUNHO = {}


def pose_idle(k, nq=12):
    if arm_v1 is not None:
        B._por_acao([arm_v1], idle_acao)
        _aplica_escala_v1()
        _fecha_maos_em(arm_v1, so_direita=True)
        t = IDLE_FRAMES[k]
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        h1 = arm_v1.pose.bones["Hip"].head.copy()
        desl1 = Vector((h1.x - _REST_HIP_CURVA.x, h1.y - _REST_HIP_CURVA.y, 0.0))
        _congela_v1()
        GIRO_PUNHO[("idle", k)] = _punho_para_v1(IDLE_ESP[k])
        _retarget_de_v1(so_direita=True, hip_desl_v1=desl1)
        return Vector((0.0, 0.0, 0.0))
    B._por_acao(arms, idle_acao)
    aplica_escala()
    fecha_maos(so_direita=True)
    t = IDLE_FRAMES[k]
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    h = arm.pose.bones["Hip"].head
    desl = Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
    congela_pose()
    GIRO_PUNHO[("idle", k)] = punho_para(IDLE_ESP[k])
    return desl


# guarda do idle (quadro 0) no referencial dos golpes (arm.location = loc0), já com o punho girado
_desl = pose_idle(0)
_P = arm.pose.bones
_h = _P["Hip"].head.copy()
IDLE_HIP = _h - _desl
IDLE_BALL = {l_: _P[l_ + "_ToeBase"].head - _desl for l_ in ("L", "R")}
IDLE_FOOT_R = {l_: _P[l_ + "_Foot"].matrix.to_3x3().normalized() for l_ in ("L", "R")}
IDLE_ROT = {h_: _P[h_].matrix.to_3x3().normalized() for _, h_ in MAPA}
IDLE_LOCAL = {b.name: b.rotation_quaternion.copy() for b in arm.pose.bones}
_SEM_MISTURA = set(h_ for _, h_ in MAPA) | {"Hip"}
OFF_LOCAL = {l_: IDLE_FOOT_R[l_].inverted() @ (_P[l_ + "_ToeBase"].head - _P[l_ + "_Foot"].head) for l_ in ("L", "R")}
FRENTE = "L" if IDLE_BALL["L"].x > IDLE_BALL["R"].x else "R"
TRAS = "R" if FRENTE == "L" else "L"
info["e2"]["pe_da_frente_no_idle"] = FRENTE
B._por_acao(arms, None)

_CACHE = {}
DIAG = {}
MEDINDO = [False]


def _diag_comum(nome, k, extra):
    if MEDINDO[0]:
        return
    P = arm.pose.bones
    tip, pom = ponta_espada_mundo()
    inv_c = cam.matrix_world.inverted()
    lam = (inv_c @ tip - inv_c @ pom)
    mr = arm.matrix_world @ P["R_Hand"].head
    ml = arm.matrix_world @ P["L_Hand"].head
    d = {"k": k, "giro": GIRO_ATUAL[0],
         "lamina_tela_px": round(Vector((lam.x, lam.y)).length / B.PX, 1),
         "lamina_total_px": round(lam.length / B.PX, 1),
         "ponta_tela_y": round((inv_c @ tip).y / B.PX, 1),
         "ponta_px": [round(128 + (inv_c @ tip).x / B.PX, 1), round(224 - (inv_c @ tip).y / B.PX, 1)],
         "punho_px": [round(128 + (inv_c @ pom).x / B.PX, 1), round(224 - (inv_c @ pom).y / B.PX, 1)],
         "mao_r_px": [round(128 + (inv_c @ mr).x / B.PX, 1), round(224 - (inv_c @ mr).y / B.PX, 1)],
         "mao_l_px": [round(128 + (inv_c @ ml).x / B.PX, 1), round(224 - (inv_c @ ml).y / B.PX, 1)],
         "cabeca_px": [round(128 + (inv_c @ (arm.matrix_world @ ((P["Head"].head + P["Head"].tail) * 0.5))).x / B.PX, 1),
                       round(224 - (inv_c @ (arm.matrix_world @ ((P["Head"].head + P["Head"].tail) * 0.5))).y / B.PX, 1)]}
    def _pxw(v):
        w = inv_c @ v
        return [round(128 + w.x / B.PX, 1), round(224 - w.y / B.PX, 1)]
    for _nm in ("L_Foot", "R_Foot", "L_ToeBase", "R_ToeBase", "Hip"):    # guias 2D: pe de apoio e quadril por osso
        if _nm in P:
            _h = arm.matrix_world @ P[_nm].head; _t = arm.matrix_world @ P[_nm].tail
            d["osso_" + _nm] = {"head_px": _pxw(_h), "tail_px": _pxw(_t), "head_z": round(_h.z, 4), "tail_z": round(_t.z, 4)}
    lw = (tip - pom).normalized()
    oc = arm.matrix_world @ P["R_Upperarm"].head
    d["lamina_dir_mundo"] = [round(x, 5) for x in lw]
    la = lamina_arm()  # na armadura do herói: +X = frente do herói, +Z = cima
    d["lamina_az_el"] = [round(math.degrees(math.atan2(la.y, la.x)), 1), round(math.degrees(math.asin(max(-1.0, min(1.0, la.z)))), 1)]
    d["ombro_px"] = [round(128 + (inv_c @ oc).x / B.PX, 1), round(224 - (inv_c @ oc).y / B.PX, 1)]
    d.update(extra)
    DIAG.setdefault(nome, []).append(d)


DIAG_MAO_E = []
_cad = []
_b = arm.data.bones["L_Hand"]
while _b is not None:
    _cad.append(_b.name)
    _b = _b.parent
info["e2"]["cadeia_mao_esquerda"] = _cad
print("E2_CADEIA_MAO_E", _cad, flush=True)


def mao_esquerda_no_pomo(solta=0.0):
    """Mão esquerda fechada no pomo (giro de mundo da fonte 2H) por IK de duas juntas. Os braços do herói
    são curtos: se a esquerda não alcança, a espada inteira (mesmo giro) chega para perto do peito o mínimo
    necessário e o braço direito acompanha, também por IK."""
    P = arm.pose.bones
    upd()
    if solta >= 0.999:
        return None
    R_mao = P["R_Hand"].matrix.to_3x3().normalized()
    R_e = P["L_Hand"].matrix.to_3x3().normalized()
    pulso_e_livre = P["L_Hand"].head.copy()
    lam = (R_mao @ LAMINA_LOCAL).normalized()
    off_d = R_mao @ GRIP_LOCAL
    off_e = R_e @ PUNHO_E_LOCAL
    grip0 = P["R_Hand"].head + off_d
    grip = grip0.copy()
    alc = {l_: (P[l_ + "_Forearm"].head - P[l_ + "_Upperarm"].head).length + (P[l_ + "_Hand"].head - P[l_ + "_Forearm"].head).length
           for l_ in ("L", "R")}
    om = {l_: P[l_ + "_Upperarm"].head.copy() for l_ in ("L", "R")}
    for _ in range(40):
        pulso = {"R": grip - off_d, "L": grip - lam * POMO_DIST - off_e}
        ok = True
        for l_ in ("L", "R"):
            v = pulso[l_] - om[l_]
            lim = alc[l_] * 0.97
            if v.length > lim:
                grip -= v.normalized() * (v.length - lim)
                ok = False
        if ok:
            break
    grip = grip0 + (grip - grip0) * (1.0 - solta)
    pulso = {"R": grip - off_d, "L": (grip - lam * POMO_DIST - off_e).lerp(pulso_e_livre, solta)}
    erro_d = 0.0
    if (grip - grip0).length > 1e-5:
        erro_d = ik_duas("R_Upperarm", "R_Forearm", "R_Hand", pulso["R"], R_mao)
    erro = ik_duas("L_Upperarm", "L_Forearm", "L_Hand", pulso["L"], R_e)
    upd()
    real = P["L_Hand"].head + P["L_Hand"].matrix.to_3x3().normalized() @ PUNHO_E_LOCAL
    alvo_punho = ((P["R_Hand"].head + P["R_Hand"].matrix.to_3x3().normalized() @ GRIP_LOCAL) - lam * POMO_DIST).lerp(
        pulso_e_livre + R_e @ PUNHO_E_LOCAL, solta)
    DIAG_MAO_E.append({"espada_aproximada": round((grip - grip0).length, 4), "alcance": round(alc["L"], 4),
                       "erro_pulso_e": round(erro, 4), "erro_pulso_d": round(erro_d, 4)})
    return round((real - alvo_punho).length, 4)


def aplica_golpe(nome, k):
    G = GOLPES[nome]
    if not _espada_presa[0]:
        prende_espada()
    chave = (nome, k, round(GIRO_ATUAL[0], 3))
    if chave in _CACHE:
        for bn, (l, r, sc_) in _CACHE[chave].items():
            pb = arm.pose.bones[bn]
            pb.location, pb.rotation_quaternion, pb.scale = l, r, sc_
        upd()
        return
    esc = arm.matrix_world.to_scale()
    s_mundo = (esc.x + esc.y + esc.z) / 3.0
    lunge_total = LUNGE_U * U_BL / s_mundo                 # em unidades da armadura
    t = G["T"][k]
    g = math.radians(GIRO_ATUAL[0])
    vdir = Vector((math.cos(-g), math.sin(-g), 0.0))       # direção do jogo vista pela armadura
    volta = vdir * (lunge_total * min(t / G["lunge_t"], 1.0))
    passo = vdir * (lunge_total * _suave(t / G["t_pouso"]))
    alto = PASSO_ALTO * math.sin(math.pi * min(t / G["t_pouso"], 1.0))
    w = G["idle_w"][k]
    acao_k = G["acao0"] if (k == 0 and G.get("acao0")) else G["acao"]     # v2: o q0 pode vir de outro clipe (guarda do ataque1)
    rots, hips = fonte_em(acao_k, G["fonte"][k])
    for _g, (_lst, _ossos) in G.get("grupos", {}).items():
        if abs(_lst[k] - G["fonte"][k]) > 1e-6:
            _r2, _h2 = fonte_em(acao_k, _lst[k])
            for _s in _ossos:
                rots[_s] = _r2[_s]
            if "hips" in _ossos:
                hips = _h2
    h0 = HIPS0[acao_k]
    B._por_acao(arms, None)
    zera_pose()
    solta = G.get("solta", [0.0] * len(G["T"]))[k]
    maos_e2(esquerda_fechada=G["duas_maos"] and solta < 0.5)
    if w > 0.0:
        for b in arm.pose.bones:
            if b.name in _SEM_MISTURA or any(x in b.name for x in DEDOS) or                     any(x in b.name for x in ("Thigh", "Calf", "Foot", "ToeBase", "KneeShareBone")) or b.name.startswith("Coat_"):
                continue
            b.rotation_quaternion = Quaternion((1, 0, 0, 0)).slerp(IDLE_LOCAL[b.name], w)
    upd()
    peso = C3 @ Vector((hips.x - h0.x, hips.y - h0.y, 0.0)) * (R_K * G["kh"])
    if G["reverso"]:
        peso = -peso  # tocado de trás para a frente: o peso vai para a frente no corte, como no golpe de verdade
    hip_alvo = IDLE_HIP + (peso + Vector((0.0, 0.0, -G["queda"] * G["drop"][k])) - volta * G["atraso"]) * (1.0 - w)
    for s_, hn in MAPA:
        if hn == "R_Hand":
            s_ = "handslot.r"
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        Rt = _slerp_m(Rt, IDLE_ROT[hn], w)
        if hn == "Hip":
            pon_rot(hn, Rt, loc=hip_alvo)
        else:
            pon_rot(hn, Rt)
    # peito para dentro do corte (para a frente e um pouco para o lado da lâmina) e cabeça para o alvo
    wi = G["inclina"][k] * G["inclina_graus"]
    if wi > 0.01:
        direita = vdir.cross(Vector((0.0, 0.0, 1.0)))
        lado_corte = -1.0 if G["reverso"] else 1.0  # ataque1 corta para a direita; o ataque2, para a esquerda
        ld = (vdir * math.cos(math.radians(20.0)) + direita * (lado_corte * math.sin(math.radians(20.0)))).normalized()
        eixo = Vector((0.0, 0.0, 1.0)).cross(ld).normalized()
        gira_osso("Waist", eixo, 0.4 * wi)
        gira_osso("Spine02", eixo, 0.6 * wi)
    # etapa 4: seguimento dos braços para baixo depois do contato (o clipe do Mixamo freia cedo)
    wp = G.get("braco", [0.0] * len(G["T"]))[k] * G.get("braco_graus", 0.0)
    if abs(wp) > 0.01:
        eixo_b = Vector((0.0, 0.0, 1.0)).cross(vdir).normalized()
        gira_osso("R_Clavicle", eixo_b, 0.3 * wp)
        gira_osso("R_Upperarm", eixo_b, 0.7 * wp)
    wc = G["cabeca"][k]
    giro_cab = 0.0
    if wc > 0.01:
        upd()
        R_h = arm.pose.bones["Head"].matrix.to_3x3().normalized()
        cur = (R_h @ HEAD_FWD_LOCAL).normalized()
        alvo = (vdir * math.cos(math.radians(18.0)) - Vector((0.0, 0.0, math.sin(math.radians(18.0))))).normalized()
        giro_cab = math.degrees(cur.angle(alvo)) * 0.7 * wc
        rot_sobre("Head", cur, alvo, frac=0.7 * wc)
    erro_mao_e = None
    if G["duas_maos"]:
        erro_mao_e = mao_esquerda_no_pomo(solta)
    rc = G["recolhe"][k]
    # etapa 4: o corpo gira do giro do idle para o do golpe (e volta); os pés não podem girar junto. O de trás
    # fica onde o idle o deixou NO MUNDO; o da frente sai de lá e pousa na guarda do golpe com o passo.
    corr = Matrix.Identity(4)
    if PE_NO_MUNDO and MQ_ATUAL[0] is not None and "giro_idle_w" in G:
        a_cur, a_idle = MQ_ATUAL[0]
        upd()
        X = pivo.matrix_world.inverted() @ arm.matrix_world
        corr = X.inverted() @ a_cur.inverted() @ a_idle @ X
    c3 = corr.to_3x3().normalized()
    sp = _suave(t / G["t_pouso"])
    base_f = (corr @ IDLE_BALL[FRENTE]).lerp(IDLE_BALL[FRENTE], sp)
    rf_f = _slerp_m(c3 @ IDLE_FOOT_R[FRENTE], IDLE_FOOT_R[FRENTE], sp)
    alvo = {TRAS: corr @ IDLE_BALL[TRAS] - volta + vdir * (lunge_total * rc) + Vector((0.0, 0.0, PASSO_ALTO * math.sin(math.pi * rc))),
            FRENTE: base_f + passo - volta + Vector((0.0, 0.0, alto))}
    rpe0 = {TRAS: c3 @ IDLE_FOOT_R[TRAS], FRENTE: rf_f}
    erros, calc = {}, {}
    for lado in ("L", "R"):
        R_pe, calc[lado] = calcanhar(lado, alvo[lado], rpe0[lado])
        erros[lado] = ik_perna(lado, alvo[lado], R_pe)
    upd()
    P = arm.pose.bones
    # bola do pé de trás no mundo do jogo, na tela (px do quadro de 256): o sprite anda "volta" no jogo
    _inv_c = cam.matrix_world.inverted()
    _bt = _inv_c @ (arm.matrix_world @ (P[TRAS + "_ToeBase"].head + volta))
    _bf = _inv_c @ (arm.matrix_world @ (P[FRENTE + "_ToeBase"].head + volta))
    _diag_comum(nome, k, {
        "bola_tras_jogo_px": [round(128 + _bt.x / B.PX, 2), round(224 - _bt.y / B.PX, 2)],
        "bola_frente_jogo_px": [round(128 + _bf.x / B.PX, 2), round(224 - _bf.y / B.PX, 2)],
        "fonte_f": G["fonte"][k], "t": t, "idle_w": w,
        "bola_L_mundo_jogo": [round(x, 4) for x in (P["L_ToeBase"].head + volta)],
        "bola_R_mundo_jogo": [round(x, 4) for x in (P["R_ToeBase"].head + volta)],
        "erro_ik": {kk: round(vv, 4) for kk, vv in erros.items()},
        "calcanhar_graus": calc, "erro_mao_esquerda": erro_mao_e, "giro_cabeca_graus": round(giro_cab, 1),
    })
    _CACHE[chave] = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}


# --- esquiva do KayKit (Dodge_Forward): corpo todo da fonte, pernas inclusive; no lugar (o jogo anda o sprite) ---
EK_FONTE = _lista("ek_fonte", "0.0,1.6,3.2,4.8,6.4,8.0")
EK_IDLE_W = _lista("ek_idle_w", "0,0,0,0,0.25,0.5")
GH_FONTE = _lista("gh_fonte", "1.0,2.5,4.0,6.0,9.0,13.0")


def aplica_clipe_inteiro(nome, k, acao, f, w, pernas_da_fonte=True):
    if not _espada_presa[0]:
        prende_espada()
    rots, hips = fonte_em(acao, f)
    h0 = HIPS0[acao]
    B._por_acao(arms, None)
    zera_pose()
    maos_e2()
    upd()
    dz = (hips.z - h0.z) * R_K
    dx = C3 @ Vector((hips.x - h0.x, hips.y - h0.y, 0.0)) * R_K
    if pernas_da_fonte:
        # pernas da fonte (quase esticadas): o quadril parte da altura de descanso, no lugar (o jogo anda o sprite)
        hip_alvo = Vector((IDLE_HIP.x, IDLE_HIP.y, rest_hip.z + dz)).lerp(IDLE_HIP, w)
    else:
        hip_alvo = IDLE_HIP + (Vector((0.0, 0.0, dz)) + dx * 0.6) * (1.0 - w)
    lista = MAPA + (MAPA_PERNA if pernas_da_fonte else [])
    for s_, hn in lista:
        if hn == "R_Hand":
            s_ = "handslot.r"
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        if hn in IDLE_ROT:
            Rt = _slerp_m(Rt, IDLE_ROT[hn], w)
        if hn == "Hip":
            pon_rot(hn, Rt, loc=hip_alvo)
        else:
            pon_rot(hn, Rt)
    erros = {}
    if pernas_da_fonte:
        # o pé mais baixo encosta no chão em todo quadro (corpo todo da fonte: sem IK)
        upd()
        P = arm.pose.bones
        z_pe = min(min(P[l_ + "_ToeBase"].head.z, P[l_ + "_Foot"].head.z) for l_ in ("L", "R"))
        z_chao = min(IDLE_BALL["L"].z, IDLE_BALL["R"].z)
        hb = P["Hip"]
        hb.matrix = Matrix.Translation((0.0, 0.0, z_chao - z_pe)) @ hb.matrix
        upd()
    if not pernas_da_fonte:
        for lado in ("L", "R"):
            R_pe, _ = calcanhar(lado, IDLE_BALL[lado], IDLE_FOOT_R[lado])
            erros[lado] = round(ik_perna(lado, IDLE_BALL[lado], R_pe), 4)
    elif w > 0.0:
        # mistura com a guarda: as pernas vão para os pés do idle na mesma fração
        upd()
        P = arm.pose.bones
        for lado in ("L", "R"):
            b_ = P[lado + "_ToeBase"].head.copy()
            alvo_b = b_.lerp(IDLE_BALL[lado], w)
            erros[lado] = round(ik_perna(lado, alvo_b, _slerp_m(P[lado + "_Foot"].matrix.to_3x3().normalized(), IDLE_FOOT_R[lado], w)), 4)
    upd()
    _diag_comum(nome, k, {"fonte_f": f, "idle_w": w, "erro_ik": erros})


todos = set(mats)
for ob in partes_espada:
    todos |= {s.material for s in ob.material_slots if s.material}


def mede_cam_y_min_e_centro_x():
    upd()
    inv_c = cam.matrix_world.inverted()
    cs = [inv_c @ p for p in B._vertices_mundo([o for o in malhas if not (ANCORA_SEM_ESPADA and o in partes_espada)])]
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

    if kv.get("espada_so", "0") == "1" and anim_nome in GOLPES:
        _esc = [o for o in malhas if o not in partes_espada and not o.hide_render]
        for o in _esc:
            o.hide_render = True
        sc.render.filepath = os.path.join(SAIDA, f"{anim_nome}_{dir_nome}_{k:02d}_esp.png")
        bpy.ops.render.render(write_still=True)
        for o in _esc:
            o.hide_render = False

    if kv.get("so_toon", "0") == "1":
        return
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


def _corrida_v1(k, nq):
    B._por_acao([arm_v1], run_acao)
    _aplica_escala_v1()
    _fecha_maos_em(arm_v1, so_direita=False)
    t = run_f0 + (run_f1 - run_f0) * k / nq
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    desl_run = run_dv * ((t - run_f0) / max(run_f1 - run_f0, 1e-6)) + run_centro
    _congela_v1()
    bal = math.sin(2.0 * math.pi * k / nq)
    GIRO_PUNHO[("corrida", k)] = _punho_para_v1((-0.36 + 0.10 * bal, -0.78, -0.46 + 0.06 * bal))
    _retarget_de_v1(so_direita=False, hip_desl_v1=desl_run)


def _trava_corrida(k, nq):
    """folhas-guia 2D: o pe de apoio recua POR IGUAL (RUN_TRAVA unidades do esqueleto por quadro, para tras) nos quadros de apoio."""
    for lado, ks in RUN_APOIO.items():
        if k in ks and ks.index(k) > 0:
            j = ks.index(k)
            _corrida_v1(ks[0], nq)
            b0 = arm.pose.bones[lado + "_ToeBase"].head.copy()
            h0 = arm.pose.bones["Hip"].head.copy()
            _corrida_v1(k, nq)
            hk = arm.pose.bones["Hip"].head
            # relativo ao quadril em x e y (o corpo fica fixo no quadro); z = altura do chao do quadro de apoio inicial
            alvo = Vector((hk.x + (b0.x - h0.x) - RUN_TRAVA * j, hk.y + (b0.y - h0.y), b0.z))
            erro = ik_perna(lado, alvo)
            print("RUN_TRAVA", k, lado, "erro", round(erro, 4), flush=True)


# ---- folhas-guia 2D (prova-2): clipe inteiro de uma fonte (UAL), no lugar, sem trava de pe por quadro ----
# gx_nomes=a,b ; gx_<n>_acao=<acao> ; gx_<n>_n=<quadros> ; gx_<n>_range=f0,f1 (padrao: faixa da acao) ; gx_<n>_ciclo=1|0 ; gx_<n>_f=<lista de quadros da fonte> (sobrepoe)
GX = {}
GXMIN = {}


def _gx_pose(acao, f):
    if acao not in HIPS0:
        HIPS0[acao] = fonte_em(acao, 0.0)[1]
    rots, hips = fonte_em(acao, f)
    h0 = HIPS0[acao]
    B._por_acao(arms, None)
    zera_pose()
    maos_e2()
    upd()
    dz = (hips.z - h0.z) * R_K
    hip_alvo = Vector((IDLE_HIP.x, IDLE_HIP.y, rest_hip.z + dz))
    for s_, hn in MAPA + MAPA_PERNA:
        if hn == "R_Hand":
            s_ = "handslot.r"
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        if hn == "Hip":
            pon_rot(hn, Rt, loc=hip_alvo)
        else:
            pon_rot(hn, Rt)
    upd()
    P = arm.pose.bones
    return min(min(P[l_ + "_ToeBase"].head.z, P[l_ + "_Foot"].head.z) for l_ in ("L", "R"))


def aplica_gx(nome, k):
    G = GX[nome]
    if nome not in GXMIN:
        GXMIN[nome] = min(_gx_pose(a_, f_) for a_, f_ in G["f"])
    _gx_pose(*G["f"][k])
    if G.get("espada"):    # sabre solto: a lamina aponta para essa direcao (espaco da armadura), como na corrida da prova-1
        punho_para(G["espada"])
    z_chao = min(IDLE_BALL["L"].z, IDLE_BALL["R"].z)
    P = arm.pose.bones
    hb = P["Hip"]
    hb.matrix = Matrix.Translation((0.0, 0.0, z_chao - GXMIN[nome])) @ hb.matrix
    upd()
    GIRO_PUNHO[(nome, k)] = None


def seta_frame_anim(anim, k, nq):
    if not _espada_presa[0]:
        prende_espada()
    if anim == "idle":
        desl = pose_idle(k, nq)
        if IDLE_RESP > 0:    # folhas-guia 2D: respiracao exagerada (peito e ombros sobem e descem) para o 2D ler o movimento
            _ph = math.sin(2.0 * math.pi * k / nq)
            for _nm, _ax, _g in (("Spine01", (0, 1, 0), 0.6), ("Spine02", (0, 1, 0), 1.0),
                                 ("L_Clavicle", (1, 0, 0), 1.6), ("R_Clavicle", (1, 0, 0), -1.6)):
                if _nm in arm.pose.bones:
                    gira_osso(_nm, _ax, IDLE_RESP * _g * _ph)
        arm.location = loc0 - desl
        upd()
    elif anim == "corrida":
        if arm_v1 is not None:
            _corrida_v1(k, nq)
            if RUN_TRAVA > 0:
                _trava_corrida(k, nq)
            arm.location = loc0
            if RUN_FIXO:    # folhas-guia 2D: o quadril fica no mesmo lugar do mundo em todos os quadros (so sobe e desce)
                if _RUN_HREF[0] is None:
                    _corrida_v1(0, nq)
                    _RUN_HREF[0] = arm.pose.bones["Hip"].head.copy()
                    _corrida_v1(k, nq)
                    if RUN_TRAVA > 0:
                        _trava_corrida(k, nq)
                _hk = arm.pose.bones["Hip"].head
                arm.location = loc0 - Vector((_hk.x - _RUN_HREF[0].x, _hk.y - _RUN_HREF[0].y, 0.0))
            if RUN_BOB_PX > 0:    # folhas-guia 2D: sobe-e-desce extra do quadril (voo em q3 e q8, contato em q0 e q5)
                _lift = 0.5 - 0.5 * math.cos(2.0 * math.pi * (k - 0.3) / (nq / 2.0))
                if RUN_VOO:
                    _lift = RUN_VOO[k % len(RUN_VOO)]
                arm.location = arm.location + Vector((0.0, 0.0, RUN_BOB_PX * _lift * B.PX / math.cos(B.ELEV)))
            upd()
        else:
            B._por_acao(arms, run_acao)
            aplica_escala()
            fecha_maos(so_direita=False)
            t = run_f0 + (run_f1 - run_f0) * k / nq
            arm.location = loc0 - run_dv * ((t - run_f0) / max(run_f1 - run_f0, 1e-6)) - run_centro
            sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
            upd()
            congela_pose()
            bal = math.sin(2.0 * math.pi * k / nq)
            GIRO_PUNHO[("corrida", k)] = punho_para((-0.36 + 0.10 * bal, -0.78, -0.46 + 0.06 * bal))
    elif anim in GX:
        arm.location = loc0
        sc.frame_set(1)
        aplica_gx(anim, k)
    elif anim in GOLPES:
        arm.location = loc0
        sc.frame_set(1)
        aplica_golpe(anim, k)
    elif anim == "esquiva":
        arm.location = loc0
        sc.frame_set(1)
        if arm_v1 is not None and CHAVES_ESQ_V1 is not None:
            esp = _aplica_pose_lista_v1(CHAVES_ESQ_V1, k / max(nq - 1, 1))
            GIRO_PUNHO[("esquiva", k)] = _punho_para_v1(esp)
            _retarget_de_v1(so_direita=False, hip_desl_v1=None)
        else:
            esp = aplica_pose_lista(CHAVES_ESQ, k / max(nq - 1, 1))
            GIRO_PUNHO[("esquiva", k)] = punho_para(esp)
    elif anim == "esquivak":
        arm.location = loc0
        sc.frame_set(1)
        aplica_clipe_inteiro("esquivak", k, "Dodge_Forward", EK_FONTE[k], EK_IDLE_W[k], pernas_da_fonte=True)
    elif anim == "golpeado":
        arm.location = loc0
        sc.frame_set(1)
        aplica_clipe_inteiro("golpeado", k, "Hit_A", GH_FONTE[k], 0.0, pernas_da_fonte=False)
    elif anim == "morte":
        if arm_v1 is not None:
            B._por_acao([arm_v1], clip_acoes["fall"])
            _aplica_escala_v1()
            _fecha_maos_em(arm_v1, so_direita=True)
            t = FALL_FRAMES[k]
            sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
            upd()
            h1 = arm_v1.pose.bones["Hip"].head.copy()
            desl_m = Vector((h1.x - _REST_HIP_CURVA.x, h1.y - _REST_HIP_CURVA.y, 0.0))
            pbh = arm_v1.pose.bones["R_Hand"]
            pbf = arm_v1.pose.bones["R_Forearm"]
            d_loc = (pbh.matrix.to_3x3().normalized() @ Vector((0.88, 0.44, 0.16))).normalized()
            fdir = (pbf.tail - pbf.head).normalized()
            ax = fdir.cross(d_loc)
            if ax.length > 1e-4:
                d_loc = (Quaternion(ax.normalized(), math.radians(12.0)) @ d_loc).normalized()
            _congela_v1()
            GIRO_PUNHO[("morte", k)] = _punho_para_v1(d_loc)
            _retarget_de_v1(so_direita=True, hip_desl_v1=desl_m)
            arm.location = loc0
            upd()
        else:
            B._por_acao(arms, clip_acoes["fall"])
            aplica_escala()
            fecha_maos(so_direita=True)
            t = FALL_FRAMES[k]
            sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
            upd()
            h = arm.pose.bones["Hip"].head
            arm.location = loc0 - Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
            upd()
            # mesma direção que a 5b dava à espada solta (mão + 12 graus), agora girando só o punho
            pbh = arm.pose.bones["R_Hand"]
            pbf = arm.pose.bones["R_Forearm"]
            d_loc = (pbh.matrix.to_3x3().normalized() @ Vector((0.88, 0.44, 0.16))).normalized()
            fdir = (pbf.tail - pbf.head).normalized()
            ax = fdir.cross(d_loc)
            if ax.length > 1e-4:
                d_loc = (Quaternion(ax.normalized(), math.radians(12.0)) @ d_loc).normalized()
            congela_pose()
            GIRO_PUNHO[("morte", k)] = punho_para(d_loc)


# (quadros, giro_extra_se, giro_extra_ne, escala_extra) — os da 5b, menos os golpes novos
SPEC = {
    "idle":     (12, -16.0,  -8.0, 1.03),
    "corrida":  (10,   0.0,   0.0, 1.08),
    "ataque1":  (len(GOLPES["ataque1"]["T"]), float(kv.get("a1_giro_se", "30")), float(kv.get("a1_giro_ne", "0")), 1.01),
    "ataque2":  (len(GOLPES["ataque2"]["T"]), float(kv.get("a2_giro_se", "0")), float(kv.get("a2_giro_ne", "0")), 1.01),
    "ataque3":  (len(GOLPES["ataque3"]["T"]), float(kv.get("a3_giro_se", "0")), float(kv.get("a3_giro_ne", "0")), 1.02),
    "esquiva":  (6,   -4.0, -24.0, 1.04),
    "esquivak": (6, float(kv.get("ek_giro_se", "-4")), float(kv.get("ek_giro_ne", "-24")), 1.04),
    "golpeado": (6, -16.0, -8.0, 1.03),
    "morte":    (20, -12.0,   0.0, 1.00),
}

for _gn in [x for x in kv.get("gx_nomes", "").split(",") if x]:
    _ac = kv["gx_%s_acao" % _gn]
    _r0, _r1 = bpy.data.actions[_ac].frame_range
    if "gx_%s_range" % _gn in kv:
        _r0, _r1 = [float(x) for x in kv["gx_%s_range" % _gn].split(",")]
    _nq = int(kv.get("gx_%s_n" % _gn, "6"))
    if "gx_%s_f" % _gn in kv:
        _ff = []
    elif kv.get("gx_%s_ciclo" % _gn, "0") == "1":
        _ff = [_r0 + (_r1 - _r0) * i / _nq for i in range(_nq)]
    else:
        _ff = [_r0 + (_r1 - _r0) * i / max(_nq - 1, 1) for i in range(_nq)]
    _ff = [(_t.split(":")[0], float(_t.split(":")[1])) if ":" in _t else (_ac, float(_t)) for _t in
           (kv["gx_%s_f" % _gn].split(",") if "gx_%s_f" % _gn in kv else [str(x) for x in _ff])]
    GX[_gn] = {"acao": _ac, "f": _ff}
    if "gx_%s_espada" % _gn in kv:
        GX[_gn]["espada"] = [float(x) for x in kv["gx_%s_espada" % _gn].split(",")]
    SPEC[_gn] = (len(_ff), 0.0, 0.0, 1.03)

os.makedirs(SAIDA, exist_ok=True)
SO_DIAG = kv.get("so_diag", "0") == "1"
SO_KS = {}
for _it in kv.get("ks", "").split(";"):
    if ":" in _it:
        _a, _l = _it.split(":")
        SO_KS[_a] = [int(x) for x in _l.split(",")]

# ---- G5 (01/12/2026): preparo virado para o mouse -------------------------------------------------------------
# PREPARO_N = quadros de preparo de cada golpe (actor_sprites.json, "phases"[0]). No modo g5=1, o quadro 0 do preparo
# fica EXATAMENTE na direção da tela pedida (DIRECOES[d], sem o giro de guarda do idle) e o giro vai, em linha reta,
# até o giro do quadro seguinte do atlas de hoje (lado "se" para s/se/e, lado "ne" para ne/norte), onde o jogo troca.
G5 = kv.get("g5", "0") == "1"
PREPARO_N = {"ataque1": 3, "ataque2": 3, "ataque3": 4}
LADO_DEPOIS = {"s": "se", "se": "se", "e": "se", "ne": "ne", "norte": "ne"}
FULL = kv.get("full", "0") == "1"      # golpe inteiro (preparo + ativo + recuperacao) nas 5 vistas
def g_ativo(anim, d):
    """giro do corpo (em relacao a direcao da vista d) durante o ativo; padrao = o do lado se/ne de hoje; kv g_<anim>_<d>=graus"""
    k_ = "g_%s_%s" % (anim, d)
    if k_ in kv:
        return float(kv[k_])
    nq_, g_se_, g_ne_, esc_ = SPEC[anim]
    return g_se_ if LADO_DEPOIS[d] == "se" else g_ne_

def y_ativo(anim, d):
    return float(B.DIRECOES[d]) + g_ativo(anim, d)

def yaw_preparo(anim, d, k):
    nq_, g_se_, g_ne_, esc_ = SPEC[anim]
    n = PREPARO_N[anim]
    t = k / float(max(n - 1, 1))
    y0 = float(B.DIRECOES[d])
    if FULL:
        y1 = y_ativo(anim, d)
    else:
        lado = LADO_DEPOIS[d]
        y1 = float(B.DIRECOES[lado]) + (g_se_ if lado == "se" else g_ne_)
    return y0 + (y1 - y0) * t

def mat_quadro(anim, d, k, legado=False):
    """Giro e escala do corpo neste quadro (nos golpes que fecham no idle, vão para os do idle no fim)."""
    nq_, g_se_, g_ne_, esc_ = SPEC[anim]
    lado_ = LADO_DEPOIS[d]
    gi_l = SPEC["idle"][1] if lado_ == "se" else SPEC["idle"][2]
    if FULL and not legado and anim in PREPARO_N:
        if k < PREPARO_N[anim]:
            yw_ = yaw_preparo(anim, d, k)
            esc2 = esc_
        else:
            wgt = GOLPES[anim]["giro_idle_w"][k] if (anim in GOLPES and "giro_idle_w" in GOLPES[anim]) else 0.0
            y_idle = float(B.DIRECOES[lado_]) + gi_l
            yw_ = y_ativo(anim, d) + (y_idle - y_ativo(anim, d)) * wgt
            esc2 = esc_ + (SPEC["idle"][3] - esc_) * wgt
        GIRO_ATUAL[0] = yw_ - B.DIRECOES[d]
        MQ_ATUAL[0] = (Matrix.Rotation(math.radians(yw_), 4, "Z") @ Matrix.Scale(esc2, 4) @ base,
                       Matrix.Rotation(math.radians(B.DIRECOES[lado_] + gi_l), 4, "Z") @ Matrix.Scale(SPEC["idle"][3], 4) @ base)
        return MQ_ATUAL[0][0]
    if G5 and not legado and anim in PREPARO_N and k < PREPARO_N[anim]:
        yw_ = yaw_preparo(anim, d, k)
        GIRO_ATUAL[0] = yw_ - B.DIRECOES[d]
        gi_ = SPEC["idle"][1] if d == "se" else SPEC["idle"][2]
        MQ_ATUAL[0] = (Matrix.Rotation(math.radians(yw_), 4, "Z") @ Matrix.Scale(esc_, 4) @ base,
                       Matrix.Rotation(math.radians(B.DIRECOES[d] + gi_), 4, "Z") @ Matrix.Scale(SPEC["idle"][3], 4) @ base)
        return MQ_ATUAL[0][0]
    g_ = g_se_ if d == "se" else g_ne_
    if anim in GOLPES and "giro_idle_w" in GOLPES[anim]:
        yw = GOLPES[anim]["giro_idle_w"][k]
        gi = SPEC["idle"][1] if d == "se" else SPEC["idle"][2]
        g_ = g_ + (gi - g_) * yw
        esc_ = esc_ + (SPEC["idle"][3] - esc_) * yw
    GIRO_ATUAL[0] = g_
    a_cur = Matrix.Rotation(math.radians(B.DIRECOES[d] + g_), 4, "Z") @ Matrix.Scale(esc_, 4) @ base
    gi_ = SPEC["idle"][1] if d == "se" else SPEC["idle"][2]
    MQ_ATUAL[0] = (a_cur, Matrix.Rotation(math.radians(B.DIRECOES[d] + gi_), 4, "Z") @ Matrix.Scale(SPEC["idle"][3], 4) @ base)
    return a_cur


def ancora(anim, d):
    """dz que põe o ponto mais baixo do corpo da animação na linha do chão (como na 5b)."""
    if G5 and d not in ("se", "ne") and not (FULL and anim in PREPARO_N) and anim not in GX:
        d = LADO_DEPOIS[d]
    nq_ = SPEC[anim][0]
    MEDINDO[0] = True
    if anim == "morte":
        pivo.matrix_world = mat_quadro(anim, d, 0)
        seta_frame_anim(anim, 0, nq_)
        ys = [mede_cam_y_min_e_centro_x()[0]]
    else:
        ys = []
        for k in range(nq_):
            pivo.matrix_world = mat_quadro(anim, d, k, legado=not (FULL and anim in PREPARO_N))
            _CACHE.clear()
            seta_frame_anim(anim, k, nq_)
            ys.append(mede_cam_y_min_e_centro_x()[0])
    MEDINDO[0] = False
    return (0.0 - min(ys)) / math.cos(B.ELEV), ys


# ---- modo varre=1: acha, por vista, o giro do ativo (g_<anim>_<d>) que poe a lamina na linha da mira no ultimo quadro do ativo
AIM_TELA = {"e": (1, 0), "se": (1, 1), "s": (0, 1), "ne": (1, -1), "norte": (0, -1)}
KFIM = {"ataque1": 6, "ataque2": 6, "ataque3": 7}
def dif_lamina(anim, d, k):
    nq_ = SPEC[anim][0]
    pivo.matrix_world = mat_quadro(anim, d, k)
    _CACHE.clear()
    seta_frame_anim(anim, k, nq_)
    tip, pom = ponta_espada_mundo()
    inv_c = cam.matrix_world.inverted()
    v = (inv_c @ tip - inv_c @ pom)
    a_ = math.degrees(math.atan2(-v.y, v.x))        # y de tela para baixo
    am = AIM_TELA[d]
    b_ = math.degrees(math.atan2(am[1], am[0]))
    return (a_ - b_ + 180.0) % 360.0 - 180.0, math.hypot(v.x, v.y) / B.PX

# ---- v2 (02/12/2026): inclinacao da lamina em S/SE para ela nao virar toco em escorco ----
# O erro de mira pode chegar a INCL_ERR graus (so nas vistas de INCL_DIRS); procura, por quadro, a menor inclinacao (ponta para baixo p graus e giro y graus em torno da vertical)
# que leva o comprimento da lamina na tela a pelo menos INCL_MIN x INCL_REF px, sem passar de INCL_ERR graus de erro de mira. Mede pela geometria da espada projetada na camera.
INCL_DIRS = [x for x in kv.get("incl_dirs", "").split(",") if x]
INCL_ANIMS = [x for x in kv.get("incl_anims", "ataque1").split(",") if x]
INCL_MIN = float(kv.get("incl_min", "0.62"))
INCL_REF = float(kv.get("incl_ref", "95.4"))
INCL_ERR = float(kv.get("incl_err", "14"))
INCL_PMAX = float(kv.get("incl_pmax", "40"))
INCL_LIVRE = float(kv.get("incl_livre", "60"))   # quadros fora da mira (preparo/recuperacao): quanto o angulo da lamina na tela pode mudar
def _geo_lamina_na_tela(dir_w):
    tip, pom = ponta_espada_mundo()
    L = (tip - pom).length
    inv3 = cam.matrix_world.inverted().to_3x3()
    v = inv3 @ (dir_w.normalized() * L)
    return v.x, v.y, L
def aplica_incl(anim, d, k):
    if anim not in INCL_ANIMS or d not in INCL_DIRS:
        return
    if ("%s_%d" % (d, k)) in kv.get("incl_skip", "").split(","):
        return
    upd()
    tip, pom = ponta_espada_mundo()
    cur_w = (tip - pom).normalized()
    Zw = Vector((0.0, 0.0, 1.0))
    am = AIM_TELA[d]; b_ = math.degrees(math.atan2(am[1], am[0]))
    def avalia(p, y):
        d1 = Matrix.Rotation(math.radians(y), 3, "Z") @ cur_w
        ax = d1.cross(Zw)
        if ax.length > 1e-6:
            d1 = Matrix.Rotation(math.radians(-p), 3, ax.normalized()) @ d1
        vx, vy, L = _geo_lamina_na_tela(d1)
        a_ = math.degrees(math.atan2(-vy, vx))
        return d1, math.hypot(vx, vy) / B.PX / INCL_REF, (a_ - b_ + 180.0) % 360.0 - 180.0
    d0, l0, e0 = avalia(0.0, 0.0)
    def ok_e(e1):      # quadro ja na mira: erro <= INCL_ERR; quadro fora da mira (preparo): a inclinacao muda o angulo na tela em no maximo INCL_ERR
        return abs(e1) <= INCL_ERR if abs(e0) <= INCL_ERR else abs((e1 - e0 + 180.0) % 360.0 - 180.0) <= INCL_LIVRE
    escolha = (0.0, 0.0, l0, e0, d0)
    if l0 < INCL_MIN:
        livre = abs(e0) > INCL_ERR
        PS = [0.0] + [sg * x for x in range(2, int(INCL_PMAX) + 1, 2) for sg in ((1.0, -1.0) if livre else (1.0,))]
        YS = [0.0] + [sg * x for x in (range(4, 50, 4) if livre else (4, 8, 12, 15)) for sg in (1.0, -1.0)]
        melhor = None
        for p in PS:
            for y in YS:
                d1, l1, e1 = avalia(p, y)
                if l1 >= INCL_MIN and ok_e(e1):
                    custo = abs(p) + 0.5 * abs(y)
                    if melhor is None or custo < melhor[0]:
                        melhor = (custo, p, y, l1, e1, d1)
        if melhor is None:     # nao atinge: pega o de maior comprimento dentro do erro permitido
            for p in PS:
                for y in YS:
                    d1, l1, e1 = avalia(p, y)
                    if ok_e(e1) and (melhor is None or l1 > melhor[3]):
                        melhor = (0.0, p, y, l1, e1, d1)
        if melhor is not None:
            escolha = (melhor[1], melhor[2], melhor[3], melhor[4], melhor[5])
    p, y, l1, e1, d1 = escolha
    if p != 0.0 or y != 0.0:
        cur_a = lamina_arm()
        alvo_a = (arm.matrix_world.to_3x3().inverted() @ d1).normalized()
        rot_sobre("R_Hand", cur_a, alvo_a)
        upd()
    if not MEDINDO[0] and DIAG.get(anim):
        e = DIAG[anim][-1]
        tip, pom = ponta_espada_mundo(); inv_c = cam.matrix_world.inverted(); lam = inv_c @ tip - inv_c @ pom
        P_ = arm.pose.bones; mr = arm.matrix_world @ P_["R_Hand"].head
        e["lamina_tela_px"] = round(Vector((lam.x, lam.y)).length / B.PX, 1)
        e["ponta_px"] = [round(128 + (inv_c @ tip).x / B.PX, 1), round(224 - (inv_c @ tip).y / B.PX, 1)]
        e["punho_px"] = [round(128 + (inv_c @ pom).x / B.PX, 1), round(224 - (inv_c @ pom).y / B.PX, 1)]
        e["mao_r_px"] = [round(128 + (inv_c @ mr).x / B.PX, 1), round(224 - (inv_c @ mr).y / B.PX, 1)]
        e["ponta_tela_y"] = round((inv_c @ tip).y / B.PX, 1)
        e["incl"] = {"pitch_baixo_graus": p, "giro_graus": y, "comp_pct_antes": round(100 * l0, 1), "comp_pct_depois": round(100 * l1, 1), "erro_mira_depois": round(e1, 1)}

if kv.get("varre", "0") == "1":
    res_v = {}
    for anim in ANIMS:
        k = int(kv.get("kfim_" + anim, KFIM[anim]))
        res_v[anim] = {}
        for d in DIRS:
            def f(g):
                kv["g_%s_%s" % (anim, d)] = str(g)
                return dif_lamina(anim, d, k)
            melhor = None
            for g in range(-120, 121, 10):
                df_, ln_ = f(g)
                if ln_ > 20 and (melhor is None or abs(df_) < abs(melhor[1])):
                    melhor = (g, df_, ln_)
            g0 = melhor[0]
            for g in range(g0 - 8, g0 + 9, 2):
                df_, ln_ = f(g)
                if ln_ > 20 and abs(df_) < abs(melhor[1]):
                    melhor = (g, df_, ln_)
            res_v[anim][d] = {"g": melhor[0], "dif_graus": round(melhor[1], 1), "lamina_tela_px": round(melhor[2], 1), "kfim": k}
            print("VARRE", anim, d, res_v[anim][d], flush=True)
    with open(os.path.join(SAIDA, "g_otimo.json"), "w", encoding="utf-8") as fh:
        json.dump(res_v, fh, indent=1)
    sys.exit(0)

for anim in ANIMS:
    nq, g_se, g_ne, esc_extra = SPEC[anim]
    info["anims"][anim] = {"quadros": nq, "dirs": {}}

    for d in DIRS:
        dz_anim, ys_raw = ancora(anim, d)
        if anim in GOLPES and GOLPES[anim].get("casa_idle"):
            # o último quadro é o idle q0: mesma altura de chão que o idle tem no atlas
            dz_i, ys_i = ancora("idle", d)
            y_idle_q0 = ys_i[0] + dz_i * math.cos(B.ELEV)
            dz_anim = (y_idle_q0 - ys_raw[nq - 1]) / math.cos(B.ELEV)
            print("E4_ANCORA", anim, d, "ys_raw=", [round(y / B.PX, 1) for y in ys_raw], "idle=", [round(y / B.PX, 1) for y in ys_i],
                  "dz_i=", round(dz_i, 4), "dz=", round(dz_anim, 4), flush=True)
        alturas = []
        ks = SO_KS.get(anim, list(range(nq)))
        for k in ks:
            pivo.matrix_world = Matrix.Translation((0.0, 0.0, dz_anim)) @ mat_quadro(anim, d, k)
            _CACHE.clear()
            seta_frame_anim(anim, k, nq)
            aplica_incl(anim, d, k)
            ymin, xmid, ymax = mede_cam_y_min_e_centro_x()
            alturas.append(round((ymax - ymin) / B.PX, 1))
            if anim not in GOLPES and anim not in ("esquivak", "golpeado"):
                _diag_comum(anim, k, {"giro_punho_graus": GIRO_PUNHO.get((anim, k))})
            DIAG[anim][-1]["_dir"] = d
            # ponta x sola da bota, em px de tela (a ponta não pode descer abaixo das botas)
            DIAG[anim][-1]["sola_tela_y"] = round(ymin / B.PX, 1)
            if not SO_DIAG:
                render_passadas(anim, d, k)

        info["anims"][anim]["dirs"][d] = {"dz": round(dz_anim, 4), "alturas_px": alturas}
        print("E2_ANIM_OK", anim, d, len(ks), "/", nq, "alturas_px=", alturas, flush=True)

info["e2"]["diag"] = DIAG
info["e2"]["diag_mao_esquerda"] = DIAG_MAO_E
with open(os.path.join(SAIDA, "info_e2.json"), "w", encoding="utf-8") as fh:
    json.dump(info, fh, indent=1, default=str)
print("E2_RENDER_DONE", ANIMS, DIRS, flush=True)
