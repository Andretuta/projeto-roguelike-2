# -*- coding: utf-8 -*-
"""render_cordacurta.py - renderiza o Corda-Curta (GLB com o rig proprio de 9 ossos, ver rig_cordacurta.py) em quadros 256 px a 4x,
com o mesmo toon do heroi (rampa quente de 3 tons, luz do jogo), nas passadas toon / nor / prof que o acabamento (pos_cordacurta.py) le.
Derivado de render_atirador.py ([2] Animador Tecnico 3D); mudam: SPEC, frente do modelo (+Y), piso pelos pes (a garra desce abaixo deles),
vermelho de aviso/golpe (olho e garras) por atributo de vertice.

blender -b --factory-startup --python render_cordacurta.py -- ferr=<tools/blender> saida=<pasta> glb=<glb> [anims=idle,andar,...]
        [dirs=se,ne] [ss=4] [altura=110] [taa=16] [ks=0,1] [giro_se=0] [giro_ne=0] [pivo_y=240] [lean0=<graus>]
Pivo do quadro: (128, 238) no JSON; os pes ficam na linha pivo_y=240, como o desenho de hoje (pes em 240 a 241). Sem janela."""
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
import anim_cordacurta as A  # noqa: E402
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
GIRO = {"se": float(kv.get("giro_se", "0")), "ne": float(kv.get("giro_ne", "0"))}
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


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# --- mascaras no repouso: pes (piso), olho ambar e garras (vermelho de aviso) --------------------------------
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
for v in me.vertices:
    for g in v.groups:
        if vg[g.group] in ("PernaR", "PernaL"):
            pesoperna[v.index] += g.weight
PES = (pesoperna > 0.5) & (REST[:, 2] < 0.125)
r_, g_, b_ = col[:, 0], col[:, 1], col[:, 2]
OLHO = (r_ > 0.75) & (g_ > 0.38) & (g_ < 0.78) & (b_ < 0.30) & (REST[:, 1] > 0.15) & (REST[:, 2] > 0.3) & (REST[:, 2] < 0.6)
GARRA = (REST[:, 0] > float(kv.get("garra_x", "0.20"))) & (REST[:, 2] < float(kv.get("garra_z", "0.13"))) & (pesoperna < 0.5)
print("MASCARAS pes", int(PES.sum()), "olho", int(OLHO.sum()), "garra", int(GARRA.sum()), flush=True)
ca = me.color_attributes.new("verm", "FLOAT_COLOR", "POINT")
for i in range(len(REST)):
    ca.data[i].color = (1.0 if (OLHO[i] or GARRA[i]) else 0.0, 0.0, 0.0, 1.0)

# --- toon do heroi (rampa quente de 3 tons) ---------------------------------------------------------------
SOMBRA_CORPO = (0.82, 0.79, 0.80, 1.0)
MEIO_CORPO = (1.16, 1.09, 1.00, 1.0)
CLARO_CORPO = (1.35, 1.24, 1.09, 1.0)
VERMELHO = (srgb_lin(229 / 255), srgb_lin(56 / 255), srgb_lin(59 / 255), 1.0)     # #E5383B
VERM_NODES = []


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
    luz = monta_rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO, 0.14, 0.56)
    # vermelho de aviso: mistura a cor da textura com #E5383B onde o atributo "verm" vale 1, vezes o valor VERM do quadro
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
    if fonte is not None:
        links.new(fonte, mv.inputs[6])
    mv.inputs[7].default_value = VERMELHO
    VERM_NODES.append(val)
    mul = nodes.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    links.new(mv.outputs[2], mul.inputs[6])
    links.new(luz, mul.inputs[7])
    links.new(mul.outputs[2], em.inputs[0])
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


def prepara_pose(anim, k, n):
    pivo.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    A.aplica(arm, anim, k, n, LEAN0)


def piso_z(anim, k, pts):
    if A.chao(anim, k) == "tudo":
        return min(p.z for p in pts)
    return min(pts[i].z for i in np.where(PES)[0])


# --- colocacao: centro dos pes, escala para a altura pedida (idle, quadro 0) -------------------------------
prepara_pose("idle", 0, SPEC["idle"])
pts = pontos()
zmin = piso_z("idle", 0, pts)
pe = [pts[i] for i in np.where(PES)[0]]
CX = (min(p.x for p in pe) + max(p.x for p in pe)) / 2.0
CY = (min(p.y for p in pe) + max(p.y for p in pe)) / 2.0
ROT_FRENTE = Matrix.Rotation(math.radians(180.0), 4, "Z")        # frente do Corda-Curta (+Y) -> -Y (para a camera)


def matriz_base(fator, dz, d, dx=0.0, dy=0.0):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO[d]), 4, "Z") @ Matrix.Scale(fator, 4) @ ROT_FRENTE
            @ Matrix.Translation((-CX + dx, -CY + dy, -zmin + dz)))


pivo.matrix_world = matriz_base(1.0, 0.0, "se")
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
_ps = pontos()
ys = [(inv @ p).y for p in _ps]
ys_pe = [(inv @ _ps[i]).y for i in np.where(PES)[0]]
alto = (max(ys) - min(ys_pe)) / B.PX        # do chao (solas) ate o topo da chave: 108 px no desenho de hoje (133 a 241)
FATOR = ALTURA / alto
print("ESCALA", FATOR, "alto_antes_px", alto, flush=True)

info = {"altura_px_pedida": ALTURA, "fator": FATOR, "pivo": list(PIVO_PX), "anims": {}, "giro": GIRO, "lean0": LEAN0}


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


def prepara_quadro(anim, k, n):
    prepara_pose(anim, k, n)
    pts = pontos()
    zlow = piso_z(anim, k, pts)
    dx = 0.0
    if anim == "morte":
        xs = [p.x for p in pts]
        dx = -((min(xs) + max(xs)) / 2.0 - CX) * float(kv.get("centra_morte", "0.0"))
    return zlow, dx


def vermelho_do_quadro(anim, k):
    return 1.0 if (anim, k) in (("aviso", 3), ("ataque", 0)) else 0.0


for anim in ANIMS:
    n = SPEC[anim]
    info["anims"][anim] = {"quadros": n}
    quadros = list(KS) if KS is not None else list(range(n))
    # o piso da animacao: a sola mais baixa (todos os quadros) fica na linha do pivo, igual nas duas direcoes
    base_z = {}
    for d in DIRS:
        ymins = []
        for k in ([0] if anim == "morte" else (range(n) if KS is None else quadros)):
            zlow, dx = prepara_quadro(anim, k, n)
            pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0)
            bpy.context.view_layer.update()
            ps = pontos()
            if A.chao(anim, k) == "tudo":
                ymins.append(min((inv @ p).y for p in ps))
            else:
                ymins.append(min((inv @ ps[i]).y for i in np.where(PES)[0]))
        base_z[d] = (0.0 - min(ymins)) / math.cos(B.ELEV)
    for k in quadros:
        zlow, dx = prepara_quadro(anim, k, n)
        for nv in VERM_NODES:
            nv.outputs[0].default_value = vermelho_do_quadro(anim, k)
        for d in DIRS:
            dz = base_z[d]
            if A.chao(anim, k) == "tudo" and anim == "morte":
                # corpo deitado: o ponto mais baixo toca o piso (a pose em pe usa so as solas)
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
                "y_min_px": round(min(c.y for c in cs) / B.PX, 1), "y_max_px": round(max(c.y for c in cs) / B.PX, 1),
                "x_min_px": round(min(c.x for c in cs) / B.PX, 1), "x_max_px": round(max(c.x for c in cs) / B.PX, 1)}
        print("QUADRO_OK", anim, k, flush=True)
with open(os.path.join(SAIDA, "info_cordacurta.json"), "w", encoding="utf-8") as f:
    json.dump(info, f, indent=1)
print("RENDER_CORDACURTA_OK", SAIDA)
