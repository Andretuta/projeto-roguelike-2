# -*- coding: utf-8 -*-
"""render_vigia.py - renderiza o Vigia (rig v2, 17 ossos, peca rigida por osso) em quadro de 512 px a 4x (2048),
toon do heroi (rampa quente de 3 tons, luz do jogo), passadas toon/nor/prof. Pivo [256,468], corpo de 300 px.

blender -b --factory-startup --python render_vigia.py -- ferr=<tools/blender> saida=<pasta> glb=<glb>
        [anims=idle,andar,...] [dirs=se,ne] [ss=4] [altura=300] [taa=16] [ks=0,1] [pivo_y=468] [giro=270] [medir=1]"""
import json
import math
import os
import sys

kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
import anim_tique as A  # noqa: E402
import pose_lib as P  # noqa: E402
import rig_tique as R  # noqa: E402

SAIDA = kv["saida"]
os.makedirs(SAIDA, exist_ok=True)
SPEC = dict(A.QUADROS)
if "spec" in kv:   # ex.: spec=idle:4,andar:6,aviso:4,ataque:6,dano:2,morte:6 (guias 2D)
    SPEC.update({a_.split(":")[0]: int(a_.split(":")[1]) for a_ in kv["spec"].split(",")})
GUIA = kv.get("guia", "0") == "1"
ANIMS = kv.get("anims", ",".join(SPEC)).split(",")
DIRS = kv.get("dirs", "se,ne").split(",")
SS = int(kv.get("ss", "4"))
LARGURA = float(kv.get("largura", "58"))
TAA = int(kv.get("taa", "16"))
KS = [int(x) for x in kv["ks"].split(",")] if "ks" in kv else None
GIRO = float(kv.get("giro", "0"))
q = int(kv.get("q", "128"))
PIVO_PX = (q / 2.0, float(kv.get("pivo_y", "92")))
arm, MALHA, RINFO = R.monta(kv["glb"])
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE"
sc.render.resolution_x = sc.render.resolution_y = q * SS
sc.render.resolution_percentage = 100
sc.render.film_transparent = True
sc.render.filter_size = 0.0
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.render.image_settings.color_depth = "8"
sc.view_settings.look = "None"
sc.view_settings.exposure = 0.0
sc.view_settings.gamma = 1.0
cam = B._camera(sc, q, PIVO_PX)
pivo = bpy.data.objects.new("pivo", None)
sc.collection.objects.link(pivo)
arm.parent = pivo
malhas = [MALHA]
for pb in arm.pose.bones:
    pb.rotation_mode = "QUATERNION"
for mod in MALHA.modifiers:
    if mod.type == "ARMATURE":
        mod.use_deform_preserve_volume = False


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _hex_lin(h):
    return (srgb_lin(int(h[0:2], 16) / 255), srgb_lin(int(h[2:4], 16) / 255), srgb_lin(int(h[4:6], 16) / 255), 1.0)


# --- mascaras no repouso ---
pivo.matrix_world = Matrix.Identity(4)
P.zera(arm)
bpy.context.view_layer.update()
REST = np.array([p[:] for p in B._vertices_mundo(malhas)])
me = MALHA.data
vg = {g_.index: g_.name for g_ in MALHA.vertex_groups}
osso_de = np.empty(len(REST), dtype=object)
for v in me.vertices:
    best = max(v.groups, key=lambda x: x.weight)
    osso_de[v.index] = vg[best.group]
PES = np.array([str(o).startswith("Tibia_") for o in osso_de])
MAND = np.isin(osso_de, ["MandE", "MandD"])
# ponta vermelha: terco externo (mais a frente, -Y) de cada mandibula
PONTA = np.zeros(len(REST), dtype=bool)
for _m in ("MandE", "MandD"):
    _ix = np.where(osso_de == _m)[0]
    if len(_ix):
        _y = REST[_ix, 1]
        PONTA[_ix[_y < _y.min() + float(kv.get("ponta", "0.55")) * (_y.max() - _y.min())]] = True
_pf = float(kv.get("ponta_cab_y", "-0.45"))
PONTA |= (osso_de == "Corpo") & (REST[:, 1] < _pf) & (np.abs(REST[:, 0]) < 0.12) & (REST[:, 2] < 0.34)
print(f"MASCARAS pes={int(PES.sum())} mand={int(MAND.sum())} ponta={int(PONTA.sum())}", flush=True)
_ro = float(kv.get("olho_r", "0.06"))
_zo = float(kv.get("olho_z", "0.24"))
_CORPO = (osso_de == "Corpo")


def masc_olhos(cx0):
    """(OLHO, ANEL, OLHO_G) para olhos centrados em x = -cx0 e +cx0"""
    olho = np.zeros(len(REST), dtype=bool)
    anel = np.zeros(len(REST), dtype=bool)
    grande = np.zeros(len(REST), dtype=bool)
    for _cx in (-cx0, cx0):
        dd = np.hypot(REST[:, 0] - _cx, REST[:, 1] + 0.373)
        olho |= _CORPO & (dd < _ro) & (REST[:, 2] > _zo)
        grande |= _CORPO & (dd < _ro + float(kv.get("olho_extra", "0.03"))) & (REST[:, 2] > _zo - 0.03)
    for _cx in (-cx0, cx0):
        dd = np.hypot(REST[:, 0] - _cx, REST[:, 1] + 0.373)
        anel |= _CORPO & (dd >= _ro) & (dd < _ro * float(kv.get("anel_k", "1.5"))) & (REST[:, 2] > _zo - 0.04) & ~olho
    return olho, anel, grande


OLHO, ANEL, OLHO_G = masc_olhos(0.09)
print(f"OLHO n={int(OLHO.sum())} anel n={int(ANEL.sum())}", flush=True)
ca2 = me.color_attributes.new("verm2", "FLOAT_COLOR", "POINT")
ca = me.color_attributes.new("verm", "FLOAT_COLOR", "POINT")


def grava_atributos():
    for i in range(len(REST)):
        ca2.data[i].color = (1.0 if OLHO_G[i] else 0.0, 0.0, 0.0, 1.0)
        ca.data[i].color = (1.0 if PONTA[i] else 0.0, 1.0 if OLHO[i] else 0.0, 1.0 if ANEL[i] else 0.0, 1.0)


grava_atributos()
_SEP_ATUAL = [0.0]


def afasta_olhos(sep):
    """sep = afastamento total (unidades do modelo) entre os dois olhos; so move a mascara, nao muda cor nem tamanho"""
    global OLHO, ANEL, OLHO_G
    if abs(sep - _SEP_ATUAL[0]) < 1e-9:
        return
    OLHO, ANEL, OLHO_G = masc_olhos(0.09 + sep / 2.0)
    grava_atributos()
    _SEP_ATUAL[0] = sep
TRINCA = False

# --- patas 1 px mais grossas (no jogo as patas finas somem no piso): infla ao longo da normal, antes do esqueleto ---
_leg_k = float(kv.get("leg_k", "0.022"))
if _leg_k > 0:
    _pat = np.array([str(o).startswith(("Coxa_", "Tibia_")) for o in osso_de])
    for _v in me.vertices:
        if _pat[_v.index]:
            _v.co = _v.co + _v.normal * _leg_k
    me.update()
    print(f"PATAS infladas {int(_pat.sum())} vertices k={_leg_k}", flush=True)

# --- toon do heroi (rampa quente de 3 tons) ---
SOMBRA_K = float(kv.get("sombra", "0.70"))
MEIO_K = float(kv.get("meio", "1.20"))
P1_RAMPA = float(kv.get("p1", "0.20"))
SOMBRA_CORPO = (SOMBRA_K, SOMBRA_K * 0.96, SOMBRA_K * 0.98, 1.0)
MEIO_CORPO = (MEIO_K, MEIO_K * 0.94, MEIO_K * 0.86, 1.0)
CLARO_CORPO = (1.35, 1.24, 1.09, 1.0)
VERMELHO = _hex_lin("E5383B")
VERM_NODES = []  # (lente, laminas, cabeca)
FERRO_SOMBRA = _hex_lin(kv.get("fe0", "30343F"))
FERRO_BASE = _hex_lin(kv.get("fe1", "383C47"))
FERRO_LUZ = _hex_lin(kv.get("fe2", "3E4350"))


def monta_rampa(nodes, links, bw_out, c0, c1, c2, p1=0.14, p2=0.56):
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    el = ramp.color_ramp.elements
    el[0].position, el[0].color = 0.0, c0
    el[1].position, el[1].color = p1, c1
    e3 = el.new(p2)
    e3.color = c2
    links.new(bw_out, ramp.inputs[0])
    return ramp.outputs[0]


def corrige_nor_backfacing(mat):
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


def toon(m):
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    bsdf = [n for n in nodes if n.type == "BSDF_PRINCIPLED"]
    fonte = bsdf[0].inputs["Base Color"].links[0].from_socket if bsdf and bsdf[0].inputs["Base Color"].is_linked else None
    for n in nodes:
        if n.type == "TEX_IMAGE":
            n.interpolation = "Cubic"
    em = nodes.new("ShaderNodeEmission")
    dif = nodes.new("ShaderNodeBsdfDiffuse")
    dif.inputs["Color"].default_value = (1, 1, 1, 1)
    s2r = nodes.new("ShaderNodeShaderToRGB")
    links.new(dif.outputs[0], s2r.inputs[0])
    bw = nodes.new("ShaderNodeRGBToBW")
    links.new(s2r.outputs[0], bw.inputs[0])
    luz = monta_rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO, P1_RAMPA, 0.56)
    mul = nodes.new("ShaderNodeMix")  # albedo x luz toon (para o mostrador creme)
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    if fonte is not None:
        links.new(fonte, mul.inputs[6])
    links.new(luz, mul.inputs[7])
    saida = mul.outputs[2]
    if fonte is not None:
        sep_c = nodes.new("ShaderNodeSeparateColor")
        links.new(fonte, sep_c.inputs[0])
        sep_h = nodes.new("ShaderNodeSeparateColor")
        sep_h.mode = "HSV"
        links.new(fonte, sep_h.inputs[0])
        rb = nodes.new("ShaderNodeMath")
        rb.operation = "SUBTRACT"
        links.new(sep_c.outputs[0], rb.inputs[0])
        links.new(sep_c.outputs[2], rb.inputs[1])
        mb = nodes.new("ShaderNodeMapRange")
        mb.clamp = True
        mb.inputs["From Min"].default_value = float(kv.get("lat0", "0.02"))
        mb.inputs["From Max"].default_value = float(kv.get("lat1", "0.06"))
        links.new(rb.outputs[0], mb.inputs["Value"])      # 1 = latao
        md = nodes.new("ShaderNodeMapRange")
        md.clamp = True
        md.inputs["From Min"].default_value = float(kv.get("mos0", "2.0"))
        md.inputs["From Max"].default_value = float(kv.get("mos1", "3.0"))
        links.new(sep_h.outputs[2], md.inputs["Value"])   # 1 = mostrador claro
        # ferro: 3 tons chapados + detalhe de valor da textura
        rf = monta_rampa(nodes, links, bw.outputs[0], FERRO_SOMBRA, FERRO_BASE, FERRO_LUZ, float(kv.get("fp1", "0.10")), float(kv.get("fp2", "0.70")))
        # latao oliva #8A6A2A (3 tons)
        ro = monta_rampa(nodes, links, bw.outputs[0], _hex_lin(kv.get("la0", "6B4217")), _hex_lin(kv.get("la1", "8A5C22")), _hex_lin(kv.get("la2", "A8803A")), float(kv.get("op1", "0.22")), float(kv.get("op2", "0.85")))
        mr_v = nodes.new("ShaderNodeMapRange")
        mr_v.clamp = True
        mr_v.inputs["From Min"].default_value = 0.04
        mr_v.inputs["From Max"].default_value = 0.34
        mr_v.inputs["To Min"].default_value = float(kv.get("dmin", "0.72"))
        mr_v.inputs["To Max"].default_value = float(kv.get("dmax", "1.0"))
        links.new(sep_h.outputs[2], mr_v.inputs["Value"])
        det_f = nodes.new("ShaderNodeVectorMath")
        det_f.operation = "SCALE"
        links.new(rf, det_f.inputs[0])
        links.new(mr_v.outputs[0], det_f.inputs["Scale"])
        det_o = nodes.new("ShaderNodeVectorMath")
        det_o.operation = "SCALE"
        links.new(ro, det_o.inputs[0])
        links.new(mr_v.outputs[0], det_o.inputs["Scale"])
        c_a = nodes.new("ShaderNodeMix")
        c_a.data_type, c_a.blend_type = "RGBA", "MIX"
        links.new(mb.outputs[0], c_a.inputs[0])
        links.new(det_f.outputs[0], c_a.inputs[6])
        links.new(det_o.outputs[0], c_a.inputs[7])
        c_b = nodes.new("ShaderNodeMix")
        c_b.data_type, c_b.blend_type = "RGBA", "MIX"
        links.new(md.outputs[0], c_b.inputs[0])
        links.new(c_a.outputs[2], c_b.inputs[6])
        links.new(mul.outputs[2], c_b.inputs[7])
        saida = c_b.outputs[2]
    # olhos ambar #B07A24 (G do atributo verm), 2 pontos na cabeca
    at_o = nodes.new("ShaderNodeAttribute")
    at_o.attribute_name = "verm"
    at_o.attribute_type = "GEOMETRY"
    sep_o = nodes.new("ShaderNodeSeparateColor")
    links.new(at_o.outputs["Color"], sep_o.inputs[0])
    m_o = nodes.new("ShaderNodeMix")
    m_o.data_type, m_o.blend_type = "RGBA", "MIX"
    links.new(sep_o.outputs[1], m_o.inputs[0])
    links.new(saida, m_o.inputs[6])
    m_o.inputs[7].default_value = _hex_lin(kv.get("olho_cor", "B07A24"))
    saida = m_o.outputs[2]
    m_a = nodes.new("ShaderNodeMix")      # anel de tinta ao redor de cada olho (B do atributo)
    m_a.data_type, m_a.blend_type = "RGBA", "MIX"
    links.new(sep_o.outputs[2], m_a.inputs[0])
    links.new(saida, m_a.inputs[6])
    m_a.inputs[7].default_value = _hex_lin("0B0C16")
    saida = m_a.outputs[2]
    # vermelho de perigo em 3 tons, por regiao: R = lente, G = laminas, B = cabeca
    at = nodes.new("ShaderNodeAttribute")
    at.attribute_name = "verm"
    at.attribute_type = "GEOMETRY"
    sep = nodes.new("ShaderNodeSeparateColor")
    links.new(at.outputs["Color"], sep.inputs[0])
    at2 = nodes.new("ShaderNodeAttribute")
    at2.attribute_name = "verm2"
    at2.attribute_type = "GEOMETRY"
    sep2 = nodes.new("ShaderNodeSeparateColor")
    links.new(at2.outputs["Color"], sep2.inputs[0])
    vals = []
    termos = []
    for i in range(3):
        val = nodes.new("ShaderNodeValue")
        val.outputs[0].default_value = 0.0
        mf = nodes.new("ShaderNodeMath")
        mf.operation = "MULTIPLY"
        links.new((sep.outputs[0] if i == 0 else (sep2.outputs[0] if i == 1 else sep.outputs[2])), mf.inputs[0])
        links.new(val.outputs[0], mf.inputs[1])
        vals.append(val)
        if i == 2 and fonte is not None:
            mfb = nodes.new("ShaderNodeMath")
            mfb.operation = "MULTIPLY"
            links.new(mf.outputs[0], mfb.inputs[0])
            links.new(mb.outputs[0], mfb.inputs[1])
            termos.append(mfb)
        else:
            termos.append(mf)
    mx1 = nodes.new("ShaderNodeMath")
    mx1.operation = "MAXIMUM"
    links.new(termos[0].outputs[0], mx1.inputs[0])
    links.new(termos[1].outputs[0], mx1.inputs[1])
    mx2 = nodes.new("ShaderNodeMath")
    mx2.operation = "MAXIMUM"
    links.new(mx1.outputs[0], mx2.inputs[0])
    links.new(termos[2].outputs[0], mx2.inputs[1])
    r_verm = monta_rampa(nodes, links, bw.outputs[0], _hex_lin("8E1F22"), VERMELHO, _hex_lin("FF6A5E"), P1_RAMPA, float(kv.get("verm_p2", "0.70")))
    mv = nodes.new("ShaderNodeMix")
    mv.data_type, mv.blend_type = "RGBA", "MIX"
    links.new(mx2.outputs[0], mv.inputs[0])
    links.new(saida, mv.inputs[6])
    links.new(r_verm, mv.inputs[7])
    VERM_NODES.append(vals)
    links.new(mv.outputs[2], em.inputs[0])
    outs = [n for n in nodes if n.type == "OUTPUT_MATERIAL"]
    out = outs[0] if outs else nodes.new("ShaderNodeOutputMaterial")
    links.new(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = False
    B._saidas_de_passada(m)
    corrige_nor_backfacing(m)
    out.name = "passada_toon"


mats = {s.material for o in malhas for s in o.material_slots if s.material}
for m in mats:
    toon(m)
todos = set(mats)

sun_d = bpy.data.lights.new("sol", "SUN")
sun_d.energy = math.pi
sun_d.use_shadow = False
sun = bpy.data.objects.new("sol", sun_d)
sc.collection.objects.link(sun)
L_ = (cam.matrix_world.to_3x3() @ Vector(B.LUZ_DIR)).normalized()
sun.rotation_euler = L_.to_track_quat("Z", "Y").to_euler()
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0, 0, 0)


def pontos():
    return B._vertices_mundo(malhas)


def piso_z(anim, k, pts):
    if A.chao(anim, k) == "tudo":
        return min(p.z for p in pts)
    return min(pts[i].z for i in np.where(PES)[0])


def poseia(anim, k, n, d):
    pivo.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    A.aplica(arm, anim, k, n, d)


poseia("idle", 0, SPEC["idle"], "se")
pts = pontos()
zmin = piso_z("idle", 0, pts)
pe = [pts[i] for i in np.where(PES)[0]]
CX = (min(p.x for p in pe) + max(p.x for p in pe)) / 2.0
CY = (min(p.y for p in pe) + max(p.y for p in pe)) / 2.0


def matriz(fator, d, zlow, dz=0.0):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO), 4, "Z") @ Matrix.Scale(fator, 4)
            @ Matrix.Translation((-CX, -CY, -zlow + dz)))


pivo.matrix_world = matriz(1.0, "se", zmin)
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
xs = [(inv @ p).x for p in pontos()]
larg0 = (max(xs) - min(xs)) / B.PX
FATOR = LARGURA / larg0
print(f"ESCALA fator={FATOR:.4f} largura_antes_px={larg0:.1f} alvo={LARGURA}", flush=True)
for _k, _v in kv.items():
    if _k.startswith("t_"):
        A.TUNE[_k[2:]] = float(_v)
    if _k.startswith("kf_"):
        A.KEY_FACE[_k[3:]] = float(_v)

info = {"largura_px_pedida": LARGURA, "fator": FATOR, "pivo": list(PIVO_PX), "anims": {}, "giro": GIRO}


def passada(nome, vista, filtro, amostras, caminho):
    B._passada(todos, nome)
    sc.view_settings.view_transform = vista
    sc.render.filter_size = filtro
    sc.eevee.taa_render_samples = amostras
    sc.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


def vermelho_do_quadro(anim, k, n):
    """(mandibulas, olhos, 0): mandibulas so em aviso q2 / ataque q0; olhos vermelhos em todos os quadros de aviso e ataque."""
    if GUIA:
        return (0.0, 0.0, 0.0)
    if "verm_todos" in kv:
        return (1.0, 1.0, 0.0)
    mand = 1.0 if ((anim == "aviso" and k == 2) or (anim == "ataque" and k == 0)) else 0.0
    olho = 1.0 if anim in ("aviso", "ataque") else 0.0
    return (mand, olho, 0.0)


for anim in ANIMS:
    n = SPEC[anim]
    info["anims"][anim] = {"quadros": n}
    quadros = list(KS) if KS is not None else list(range(n))
    quadros = [k for k in quadros if k < n]
    for k in quadros:
        vr = vermelho_do_quadro(anim, k, n)
        for vals in VERM_NODES:
            for i in range(3):
                vals[i].outputs[0].default_value = vr[i]
        for d in DIRS:
            afasta_olhos(float(kv.get("olho_sep", "0.025")) if (anim == "aviso" and k in (0, 1) and not GUIA) else 0.0)
            poseia(anim, k, n, d)
            _esc = float(kv.get("mand_k", "2.1")) if vr[0] > 0 else 1.0   # mandibulas 2,1x so nos quadros de mandibula vermelha
            for _nm in ("MandE", "MandD"):
                arm.pose.bones[_nm].scale = (_esc, _esc, _esc)
            bpy.context.view_layer.update()
            zlow = piso_z(anim, k, pontos())
            dz = A.params(anim, k, n, d).get("bob", 0.0) if anim in ("idle", "andar") else 0.0
            pivo.matrix_world = matriz(FATOR, d, zlow, dz)
            bpy.context.view_layer.update()
            pref = os.path.join(SAIDA, f"{anim}_{d}_{k:02d}")
            if "medir" not in kv:
                passada("toon", "Standard", 1.5, TAA, pref + "_toon.png")
                passada("nor", "Raw", 1.0, 8, pref + "_nor.png")
                if not GUIA:
                    passada("prof", "Raw", 0.0, 1, pref + "_prof.png")
            cs = [inv @ p for p in pontos()]
            info["anims"][anim].setdefault(d, {})[k] = {
                "y_min_px": round(min(c.y for c in cs) / B.PX, 1), "y_max_px": round(max(c.y for c in cs) / B.PX, 1),
                "x_min_px": round(min(c.x for c in cs) / B.PX, 1), "x_max_px": round(max(c.x for c in cs) / B.PX, 1),
            }
        print("QUADRO_OK", anim, k, flush=True)
with open(os.path.join(SAIDA, "info_tique.json"), "w", encoding="utf-8") as f:
    json.dump(info, f, indent=1)
