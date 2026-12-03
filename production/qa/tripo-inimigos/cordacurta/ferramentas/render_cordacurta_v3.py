# -*- coding: utf-8 -*-
"""render_cordacurta_v2.py - renderiza o Corda-Curta (rig v2, 9 ossos, preserve_volume=True) em 256 px a 4x,
com o mesmo toon do heroi (rampa quente de 3 tons, luz do jogo), passadas toon/nor/prof.
Melhorias v2:
 - Dual Quaternion (use_deform_preserve_volume=True) elimina candy-wrapper no ombro e na chave;
 - Mascara exata do OLHO ambar + 3 pontas da GARRA acendendo em vermelho #E5383B em aviso q3 e ataque q0;
 - Latao da chave escurecido 8% no shader (pedido do Diretor de Arte);
 - Escala pela altura real completa da silhueta no idle se (~110 px), com pes ancorados em pivo_y=240.

blender -b --factory-startup --python render_cordacurta_v2.py -- ferr=<tools/blender> saida=<pasta> glb=<glb>
        [anims=idle,andar,...] [dirs=se,ne] [ss=4] [altura=110] [taa=16] [ks=0,1] [pivo_y=240] [lean0=<graus>] [medir=1]"""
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
import anim_cordacurta_v3 as A  # noqa: E402
import pose_lib as P  # noqa: E402

SAIDA = kv["saida"]
os.makedirs(SAIDA, exist_ok=True)
SPEC = dict(A.QUADROS)
ANIMS = kv.get("anims", ",".join(SPEC)).split(",")
DIRS = kv.get("dirs", "se,ne").split(",")
SS = int(kv.get("ss", "4"))
ALTURA = float(kv.get("altura", "110"))
TAA = int(kv.get("taa", "16"))
KS = [int(x) for x in kv["ks"].split(",")] if "ks" in kv else None
GIRO = {"se": float(kv.get("giro_se", "0")), "ne": float(kv.get("giro_ne", "45"))}
PIVO_PX = (128.0, float(kv.get("pivo_y", "240")))
LEAN0 = float(kv["lean0"]) if "lean0" in kv else None
q = 256
sc = B._cena(q, SS)
cam = B._camera(sc, q, PIVO_PX)
pivo, arms, malhas, acoes = B._acoes_do_glb(kv["glb"])
arm = arms[0]
for o in list(bpy.data.objects):
    if o.type == "MESH" and len(o.data.vertices) < 100:
        o.hide_render = True
malhas = [o for o in malhas if len(o.data.vertices) > 1000]
if arm.animation_data:
    arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_mode = "QUATERNION"
MALHA = malhas[0]
for mod in MALHA.modifiers:
    if mod.type == "ARMATURE":
        mod.use_deform_preserve_volume = kv.get("dqs", "0") == "1"


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# --- mascaras no repouso: pes (piso), olho ambar, pontas da garra, e latao da chave (-8%) ---
pivo.matrix_world = Matrix.Identity(4)
P.zera(arm)
bpy.context.view_layer.update()
REST = np.array([p[:] for p in B._vertices_mundo(malhas)])
me = MALHA.data
img = [i for i in bpy.data.images if i.size[0] > 100][0]
Wd, Hd = img.size
px = np.array(img.pixels[:]).reshape(Hd, Wd, 4)
uv = me.uv_layers.active.data
col = np.zeros((len(REST), 3))
cnt = np.zeros(len(REST))
for l in me.loops:
    u = uv[l.index].uv
    col[l.vertex_index] += px[int(u.y * (Hd - 1)) % Hd, int(u.x * (Wd - 1)) % Wd, :3]
    cnt[l.vertex_index] += 1
col /= np.maximum(cnt, 1)[:, None]

vg = {g.index: g.name for g in MALHA.vertex_groups}
pesoperna = np.zeros(len(REST))
pesochave = np.zeros(len(REST))
for v in me.vertices:
    for g in v.groups:
        gn = vg[g.group]
        if gn in ("PernaR", "PernaL"):
            pesoperna[v.index] += g.weight
        elif gn == "Chave":
            pesochave[v.index] += g.weight

PES = (pesoperna > 0.5) & (REST[:, 2] < 0.125)
r_, g_, b_ = col[:, 0], col[:, 1], col[:, 2]
# Olho ambar medido em diag_detalhes.py: centro [-0.0702, 0.2707, 0.4139], RGB p50 [0.518, 0.294, 0.118], max [0.737, 0.471, 0.173]
dist_olho = np.linalg.norm(REST - np.array([-0.0702, 0.2707, 0.4139]), axis=1)
OLHO = (dist_olho < 0.044) & (REST[:, 1] > 0.252) & (r_ > 0.34) & (r_ - b_ > 0.15)
# 3 pontas da garra grande
GARRA = (REST[:, 0] > float(kv.get("garra_x", "0.22"))) & (REST[:, 2] < float(kv.get("garra_z", "0.20"))) & (pesoperna < 0.5)
# Latao da chave + colar (atras do barril): escurecer 8% (pedido Diretor de Arte)
LATAO_CHAVE = ((pesochave > 0.05) | ((r_ > 0.42) & (g_ > 0.28) & (b_ < 0.30) & (r_ - b_ > 0.22) & (REST[:, 1] < -0.04) & (REST[:, 2] > 0.45)))


# --- massas para medir o eixo do tronco na tela ---
pesocorpo = np.zeros(len(REST))
for v in me.vertices:
    for g in v.groups:
        if vg[g.group] == "Corpo":
            pesocorpo[v.index] += g.weight
_cm = pesocorpo > 0.95
IDX_BASE = np.where(_cm & (REST[:, 2] > 0.22) & (REST[:, 2] < 0.27))[0]
IDX_TOPO = np.where(_cm & (REST[:, 2] > 0.56) & (REST[:, 2] < 0.62))[0]
_ck = np.where(pesochave > 0.5)[0]
IDX_PONTA = _ck[np.argsort(-REST[_ck, 2])[:max(20, len(_ck) // 50)]]

print(f"MASCARAS pes={int(PES.sum())} olho={int(OLHO.sum())} garra={int(GARRA.sum())} latao_chave={int(LATAO_CHAVE.sum())}", flush=True)
ca = me.color_attributes.new("verm", "FLOAT_COLOR", "POINT")
ca_l = me.color_attributes.new("latao_esc", "FLOAT_COLOR", "POINT")
for i in range(len(REST)):
    ca.data[i].color = (1.0 if GARRA[i] else 0.0, 0.0, 0.0, 1.0)
    ca_l.data[i].color = (1.0 if LATAO_CHAVE[i] else 0.0, 0.0, 0.0, 1.0)

# --- toon do heroi (rampa quente de 3 tons) ---
SOMBRA_K = float(kv.get("sombra", "0.70"))
MEIO_K = float(kv.get("meio", "1.20"))
P1_RAMPA = float(kv.get("p1", "0.20"))
SOMBRA_CORPO = (SOMBRA_K, SOMBRA_K * 0.96, SOMBRA_K * 0.98, 1.0)
MEIO_CORPO = (MEIO_K, MEIO_K * 0.94, MEIO_K * 0.86, 1.0)
CLARO_CORPO = (1.35, 1.24, 1.09, 1.0)
VERMELHO = (srgb_lin(229 / 255), srgb_lin(56 / 255), srgb_lin(59 / 255), 1.0)  # #E5383B
VERM_NODES = []
_EC = Vector((-0.0702, 0.2707, 0.4139))
EYE_OBJ = tuple(MALHA.matrix_world.inverted() @ _EC)
_ESC = sum(MALHA.matrix_world.to_scale()) / 3.0
RL_OBJ = float(kv.get("olho_r", "0.056")) / _ESC     # lente ambar (1,5x a de antes)
RR_OBJ = float(kv.get("olho_aro", "0.076")) / _ESC   # aro de latao
FERRO_S0 = float(kv.get("ferro_s0", "0.60"))
FERRO_S1 = float(kv.get("ferro_s1", "0.76"))


def _hex_lin(h):
    return (srgb_lin(int(h[0:2], 16) / 255), srgb_lin(int(h[2:4], 16) / 255), srgb_lin(int(h[4:6], 16) / 255), 1.0)


FERRO_SOMBRA = _hex_lin("383C47")
FERRO_BASE = _hex_lin("4A4F5C")
FERRO_LUZ = _hex_lin("6B7285")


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

    # Escurece latao da chave em 8% (0.92 em sRGB -> ~0.83 em linear)
    at_l = nodes.new("ShaderNodeAttribute")
    at_l.attribute_name = "latao_esc"
    at_l.attribute_type = "GEOMETRY"
    sep_l = nodes.new("ShaderNodeSeparateColor")
    links.new(at_l.outputs["Color"], sep_l.inputs[0])
    esc_l = nodes.new("ShaderNodeMix")
    esc_l.data_type, esc_l.blend_type = "RGBA", "MULTIPLY"
    links.new(sep_l.outputs[0], esc_l.inputs[0])
    if fonte is not None:
        links.new(fonte, esc_l.inputs[6])
    esc_l.inputs[7].default_value = (0.83, 0.83, 0.83, 1.0)

    # Multiplica albedo pela luz toon 3 tons
    mul = nodes.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    links.new(esc_l.outputs[2], mul.inputs[6])
    links.new(luz, mul.inputs[7])

    # Vermelho de aviso (#E5383B emissivo direto, sem escurecer na sombra, so em aviso q3 e ataque q0)
    at = nodes.new("ShaderNodeAttribute")
    at.attribute_name = "verm"
    at.attribute_type = "GEOMETRY"
    val = nodes.new("ShaderNodeValue")
    val.outputs[0].default_value = 0.0
    mf = nodes.new("ShaderNodeMath")
    mf.operation = "MULTIPLY"
    sep = nodes.new("ShaderNodeSeparateColor")
    links.new(at.outputs["Color"], sep.inputs[0])
    links.new(sep.outputs[0], mf.inputs[0])
    links.new(val.outputs[0], mf.inputs[1])
    mv = nodes.new("ShaderNodeMix")
    mv.data_type, mv.blend_type = "RGBA", "MIX"
    links.new(mf.outputs[0], mv.inputs[0])
    # FERRO: cintas, garras e pes saem em ferro (#383C47 sombra, #4A4F5C base, #6B7285 luz) em 3 tons de borda dura
    ferro_sai = mul.outputs[2]
    if fonte is not None:
        sep_h = nodes.new("ShaderNodeSeparateColor")
        sep_h.mode = "HSV"
        links.new(fonte, sep_h.inputs[0])
        mr_s = nodes.new("ShaderNodeMapRange")
        mr_s.clamp = True
        mr_s.inputs["From Min"].default_value = FERRO_S0
        mr_s.inputs["From Max"].default_value = FERRO_S1
        mr_s.inputs["To Min"].default_value = 1.0
        mr_s.inputs["To Max"].default_value = 0.0
        links.new(sep_h.outputs[1], mr_s.inputs["Value"])
        rf = nodes.new("ShaderNodeValToRGB")
        rf.color_ramp.interpolation = "CONSTANT"
        elf = rf.color_ramp.elements
        elf[0].position, elf[0].color = 0.0, FERRO_SOMBRA
        elf[1].position, elf[1].color = float(kv.get("fp1", "0.22")), FERRO_BASE
        e3f = elf.new(float(kv.get("fp2", "0.84")))
        e3f.color = FERRO_LUZ
        links.new(bw.outputs[0], rf.inputs[0])
        mr_v = nodes.new("ShaderNodeMapRange")
        mr_v.clamp = True
        mr_v.inputs["From Min"].default_value = 0.03
        mr_v.inputs["From Max"].default_value = 0.30
        mr_v.inputs["To Min"].default_value = 0.82
        mr_v.inputs["To Max"].default_value = 1.22
        links.new(sep_h.outputs[2], mr_v.inputs["Value"])
        det = nodes.new("ShaderNodeVectorMath")
        det.operation = "SCALE"
        links.new(rf.outputs[0], det.inputs[0])
        links.new(mr_v.outputs[0], det.inputs["Scale"])
        mfe = nodes.new("ShaderNodeMix")
        mfe.data_type, mfe.blend_type = "RGBA", "MIX"
        links.new(mr_s.outputs[0], mfe.inputs[0])
        links.new(mul.outputs[2], mfe.inputs[6])
        links.new(det.outputs[0], mfe.inputs[7])
        ferro_sai = mfe.outputs[2]
    # olho procedural: aro de latao #8A6A2A + lente ambar apagada (<= #B07A24), em coordenadas de objeto (sem depender da malha)
    tc = nodes.new("ShaderNodeTexCoord")
    dist = nodes.new("ShaderNodeVectorMath")
    dist.operation = "DISTANCE"
    links.new(tc.outputs["Object"], dist.inputs[0])
    dist.inputs[1].default_value = EYE_OBJ
    lens = nodes.new("ShaderNodeMath")
    lens.operation = "LESS_THAN"
    links.new(dist.outputs["Value"], lens.inputs[0])
    lens.inputs[1].default_value = RL_OBJ
    ringm = nodes.new("ShaderNodeMath")
    ringm.operation = "LESS_THAN"
    links.new(dist.outputs["Value"], ringm.inputs[0])
    ringm.inputs[1].default_value = RR_OBJ
    r_aro = monta_rampa(nodes, links, bw.outputs[0], _hex_lin("5C4719"), _hex_lin("8A6A2A"), _hex_lin("A5873C"), P1_RAMPA, 0.56)
    r_amb = monta_rampa(nodes, links, bw.outputs[0], _hex_lin("5E3F14"), _hex_lin("8F6420"), _hex_lin("B07A24"), P1_RAMPA, 0.56)
    c1 = nodes.new("ShaderNodeMix")
    c1.data_type, c1.blend_type = "RGBA", "MIX"
    links.new(ringm.outputs[0], c1.inputs[0])
    links.new(ferro_sai, c1.inputs[6])
    links.new(r_aro, c1.inputs[7])
    c2 = nodes.new("ShaderNodeMix")
    c2.data_type, c2.blend_type = "RGBA", "MIX"
    links.new(lens.outputs[0], c2.inputs[0])
    links.new(c1.outputs[2], c2.inputs[6])
    links.new(r_amb, c2.inputs[7])
    lf = nodes.new("ShaderNodeMath")
    lf.operation = "MULTIPLY"
    links.new(lens.outputs[0], lf.inputs[0])
    links.new(val.outputs[0], lf.inputs[1])
    rmax = nodes.new("ShaderNodeMath")
    rmax.operation = "MAXIMUM"
    links.new(mf.outputs[0], rmax.inputs[0])
    links.new(lf.outputs[0], rmax.inputs[1])
    links.new(rmax.outputs[0], mv.inputs[0])
    # vermelho de perigo em 3 tons (sombra #8E1F22, base #E5383B, luz #FF6A5E so no topo), nao chapado
    r_verm = monta_rampa(nodes, links, bw.outputs[0], _hex_lin("8E1F22"), VERMELHO, _hex_lin("FF6A5E"), P1_RAMPA, float(kv.get("verm_p2", "0.70")))
    links.new(c2.outputs[2], mv.inputs[6])
    links.new(r_verm, mv.inputs[7])
    VERM_NODES.append(val)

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


def prepara_pose(anim, k, n, d="se"):
    pivo.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    A.aplica(arm, anim, k, n, LEAN0, d)


def piso_z(anim, k, pts):
    if A.chao(anim, k) == "tudo":
        return min(p.z for p in pts)
    return min(pts[i].z for i in np.where(PES)[0])


# --- colocacao: centro dos pes, escala para a altura pedida (idle se q0, figura inteira) ---
prepara_pose("idle", 0, SPEC["idle"])
pts = pontos()
zmin = piso_z("idle", 0, pts)
pe = [pts[i] for i in np.where(PES)[0]]
CX = (min(p.x for p in pe) + max(p.x for p in pe)) / 2.0
CY = (min(p.y for p in pe) + max(p.y for p in pe)) / 2.0
ROT_FRENTE = Matrix.Rotation(math.radians(180.0), 4, "Z")


def matriz_base(fator, dz, d, dx=0.0, dy=0.0):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO[d]), 4, "Z") @ Matrix.Scale(fator, 4) @ ROT_FRENTE
            @ Matrix.Translation((-CX + dx, -CY + dy, -zmin + dz)))


pivo.matrix_world = matriz_base(1.0, 0.0, "se")
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
_ps = pontos()
ys = [(inv @ p).y for p in _ps]
alto = (max(ys) - min(ys)) / B.PX  # silhueta completa (ponta mais baixa ate topo da chave)
FATOR = ALTURA / alto
print(f"ESCALA fator={FATOR:.4f} alto_antes_px={alto:.1f} alvo={ALTURA}", flush=True)

def eixos_tela(ps):
    cs = [inv @ q_ for q_ in ps]

    def med(idx):
        return Vector((sum(cs[i].x for i in idx) / len(idx), sum(cs[i].y for i in idx) / len(idx), 0.0))
    b, t_, k = med(IDX_BASE), med(IDX_TOPO), med(IDX_PONTA)
    pe_ = [cs[i] for i in np.where(PES)[0]]
    pm = Vector((sum(c.x for c in pe_) / len(pe_), sum(c.y for c in pe_) / len(pe_), 0.0))

    def ang(a, c):
        return round(math.degrees(math.atan2(c.x - a.x, c.y - a.y)), 1)
    return {"tronco_graus": ang(b, t_), "pes_a_chave_graus": ang(pm, k), "pes_a_topo_graus": ang(pm, t_)}


for _k, _v in kv.items():
    if _k.startswith("t_"):
        A.TUNE[_k[2:]] = float(_v)
IDX_CHAVE = np.where(pesochave > 0.5)[0]


def _area_hull(pts):
    pts = sorted(set(pts))
    if len(pts) < 3:
        return 0.0

    def cr(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo = []
    for q_ in pts:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], q_) <= 0:
            lo.pop()
        lo.append(q_)
    up = []
    for q_ in reversed(pts):
        while len(up) >= 2 and cr(up[-2], up[-1], q_) <= 0:
            up.pop()
        up.append(q_)
    h = lo[:-1] + up[:-1]
    return abs(sum(h[i][0] * h[(i + 1) % len(h)][1] - h[(i + 1) % len(h)][0] * h[i][1] for i in range(len(h)))) / 2


def acha_frente_chave(d):
    pivo.matrix_world = matriz_base(FATOR, 0.0, d)
    melhor = None
    for ang in range(-180, 180, 10):
        pivo.matrix_world = Matrix.Identity(4)
        bpy.context.view_layer.update()
        A.pose(arm, chave=float(ang))
        pivo.matrix_world = matriz_base(FATOR, 0.0, d)
        bpy.context.view_layer.update()
        ps = pontos()
        pts2 = [(round((inv @ ps[i]).x / B.PX, 1), round((inv @ ps[i]).y / B.PX, 1)) for i in IDX_CHAVE[::3]]
        ar = _area_hull(pts2)
        if melhor is None or ar > melhor[0]:
            melhor = (ar, ang)
    return float(melhor[1]), melhor[0]


KF = {}
for _d in DIRS:
    KF[_d] = acha_frente_chave(_d)
    A.KEY_FACE[_d] = KF[_d][0]
    print(f"CHAVE_FRENTE {_d} ang={KF[_d][0]} area_px2={KF[_d][1]:.0f}", flush=True)

info = {"altura_px_pedida": ALTURA, "fator": FATOR, "pivo": list(PIVO_PX), "anims": {}, "giro": GIRO, "lean0": LEAN0, "key_face": {k_: v_[0] for k_, v_ in KF.items()}, "tune": A.TUNE}


def passada(nome, vista, filtro, amostras, caminho):
    B._passada(todos, nome)
    sc.view_settings.view_transform = vista
    sc.render.filter_size = filtro
    sc.eevee.taa_render_samples = amostras
    sc.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


def matriz_quadro(d, dx, zlow, dz):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO[d]), 4, "Z") @ Matrix.Scale(FATOR, 4)
            @ ROT_FRENTE @ Matrix.Translation((-CX + dx, -CY, -zlow + dz / FATOR)))


def prepara_quadro(anim, k, n, d="se"):
    prepara_pose(anim, k, n, d)
    pts = pontos()
    zlow = piso_z(anim, k, pts)
    dx = 0.0
    if anim == "morte":
        xs = [p.x for p in pts]
        dx = -((min(xs) + max(xs)) / 2.0 - CX) * float(kv.get("centra_morte", "0.0"))
    return zlow, dx


def vermelho_do_quadro(anim, k):
    if "verm_todos" in kv:
        return 1.0
    return {("aviso", 3): 1.0, ("ataque", 0): 1.0, ("ataque", 1): float(kv.get("verm_q1", "0.45"))}.get((anim, k), 0.0)


for anim in ANIMS:
    n = SPEC[anim]
    info["anims"][anim] = {"quadros": n}
    quadros = list(KS) if KS is not None else list(range(n))
    base_z = {}
    for d in DIRS:
        ymins = []
        ymins_tudo = []
        for k in ([0] if anim == "morte" else (range(n) if KS is None else quadros)):
            zlow, dx = prepara_quadro(anim, k, n, d)
            pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0)
            bpy.context.view_layer.update()
            ps = pontos()
            y_all = min((inv @ p).y for p in ps)
            ymins_tudo.append(y_all)
            if A.chao(anim, k) == "tudo":
                ymins.append(y_all)
            else:
                ymins.append(min((inv @ ps[i]).y for i in np.where(PES)[0]))
        dz_pe = (0.0 - min(ymins)) / math.cos(B.ELEV)
        # Margem de seguranca inferior: garante que nenhum ponto da garra passe de y=250 (6 px de margem p/ contorno 2px)
        folga_y_max = (250.0 - PIVO_PX[1]) * B.PX  # ex.: se pivo_y=236, permite ate -14 px abaixo do pivo
        y_pior = min(ymins_tudo) + dz_pe * math.cos(B.ELEV)
        if y_pior < -folga_y_max:
            dz_pe += (-folga_y_max - y_pior) / math.cos(B.ELEV)
        base_z[d] = dz_pe
    for k in quadros:
        for nv in VERM_NODES:
            nv.outputs[0].default_value = vermelho_do_quadro(anim, k)
        for d in DIRS:
            zlow, dx = prepara_quadro(anim, k, n, d)
            dz = base_z[d]
            if A.chao(anim, k) == "tudo" and anim == "morte":
                pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0)
                bpy.context.view_layer.update()
                ps = pontos()
                dz = (0.0 - min((inv @ p).y for p in ps)) / math.cos(B.ELEV)
            pivo.matrix_world = matriz_quadro(d, dx, zlow, dz)
            bpy.context.view_layer.update()
            pref = os.path.join(SAIDA, f"{anim}_{d}_{k:02d}")
            if "medir" not in kv:
                passada("toon", "Standard", 1.5, TAA, pref + "_toon.png")
                passada("nor", "Raw", 1.0, 8, pref + "_nor.png")
                passada("prof", "Raw", 0.0, 1, pref + "_prof.png")
            cs = [inv @ p for p in pontos()]
            info["anims"][anim].setdefault(d, {})[k] = {
                "y_min_px": round(min(c.y for c in cs) / B.PX, 1),
                "y_max_px": round(max(c.y for c in cs) / B.PX, 1),
                "x_min_px": round(min(c.x for c in cs) / B.PX, 1),
                "x_max_px": round(max(c.x for c in cs) / B.PX, 1),
                **eixos_tela(pontos()),
            }
        print("QUADRO_OK", anim, k, flush=True)
with open(os.path.join(SAIDA, "info_cordacurta.json"), "w", encoding="utf-8") as f:
    json.dump(info, f, indent=1)
print("RENDER_CORDACURTA_V2_OK", SAIDA)



