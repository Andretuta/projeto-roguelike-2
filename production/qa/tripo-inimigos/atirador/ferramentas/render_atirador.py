# -*- coding: utf-8 -*-
"""render_atirador.py - renderiza o Atirador (GLB com esqueleto, pesos consertados e textura retocada) em quadros 256 px
a 4x, com o mesmo toon do herÃ³i (rampa quente de 3 tons, luz do jogo), nas passadas toon / nor / prof que o acabamento
(pos_atirador.py, derivado do pos_r3 do herÃ³i) lÃª.

blender -b --factory-startup --python render_atirador.py -- ferr=<tools/blender> saida=<pasta> glb=<glb> [anims=idle,andar,...]
        [dirs=se,ne] [ss=4] [altura=133] [taa=16] [ks=0,1] [giro_se=0] [giro_ne=0]
PivÃ´ do quadro: (128, 226) (o de actor_sprites.json do atirador_ponteiros). Sem janela.
"""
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
from mathutils import Matrix, Vector  # noqa: E402
import anim_atirador as A  # noqa: E402
import pose_lib as P  # noqa: E402

SAIDA = kv["saida"]
os.makedirs(SAIDA, exist_ok=True)
SPEC = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 3, "dano": 2, "morte": 6}
ANIMS = kv.get("anims", ",".join(SPEC)).split(",")
DIRS = kv.get("dirs", "se,ne").split(",")
SS = int(kv.get("ss", "4"))
ALTURA = float(kv.get("altura", "133"))
TAA = int(kv.get("taa", "16"))
KS = [int(x) for x in kv["ks"].split(",")] if "ks" in kv else None
GIRO = {"se": float(kv.get("giro_se", "0")), "ne": float(kv.get("giro_ne", "0"))}
PIVO_PX = (128.0, float(kv.get("pivo_y", "226")))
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


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# --- toon do herÃ³i (rampa quente de 3 tons), sem mÃ¡scaras de cabelo/ciano ---------------------------------
SOMBRA_CORPO = (0.82, 0.79, 0.80, 1.0)
MEIO_CORPO = (1.16, 1.09, 1.00, 1.0)
CLARO_CORPO = (1.35, 1.24, 1.09, 1.0)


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
    mul = nodes.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    if fonte is not None:
        links.new(fonte, mul.inputs[6])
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


# --- colocaÃ§Ã£o: pÃ©s no pivÃ´, escala para a altura pedida (direÃ§Ã£o se, repouso) -----------------------------
pivo.matrix_world = Matrix.Identity(4)
P.zera(arm)
pts = pontos()
zmin = min(p.z for p in pts)
zmax = max(p.z for p in pts)
pe = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
CX = (min(p.x for p in pe) + max(p.x for p in pe)) / 2.0
CY = (min(p.y for p in pe) + max(p.y for p in pe)) / 2.0
ROT_FRENTE = Matrix.Rotation(math.radians(-90.0), 4, "Z")        # frente do modelo (+X) -> -Y (para a cÃ¢mera)


def matriz_base(fator, dz, d, dx=0.0, dy=0.0):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO[d]), 4, "Z") @ Matrix.Scale(fator, 4) @ ROT_FRENTE
            @ Matrix.Translation((-CX + dx, -CY + dy, -zmin + dz)))


pivo.matrix_world = matriz_base(1.0, 0.0, "se")
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
ys = [(inv @ p).y for p in pontos()]
alto = (max(ys) - min(ys)) / B.PX
FATOR = ALTURA / alto
print("ESCALA", FATOR, "alto_antes_px", alto, flush=True)

info = {"altura_px_pedida": ALTURA, "fator": FATOR, "pivo": list(PIVO_PX), "anims": {}, "giro": GIRO}


def passada(nome, vista, filtro, amostras, caminho):
    B._passada(todos, nome)
    sc.view_settings.view_transform = vista
    sc.render.filter_size = filtro
    sc.eevee.taa_render_samples = amostras
    sc.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


def anda_morte(k, n):
    return 0.0


def matriz_quadro(d, dx, zlow, dz):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO[d]), 4, "Z") @ Matrix.Scale(FATOR, 4)
            @ ROT_FRENTE @ Matrix.Translation((-CX + dx, -CY, -zlow + dz / FATOR)))


def prepara_quadro(anim, k, n, d=None):
    pivo.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    A.aplica(arm, anim, k, n, d)
    pts = pontos()
    zlow = min(p.z for p in pts)
    dx = 0.0
    if anim == "morte":
        xs = [p.x for p in pts]
        dx = -((min(xs) + max(xs)) / 2.0 - CX) * float(kv.get("centra_morte", "0.6"))
    return zlow, dx



SO_MED = kv.get("so_medida", "0") == "1"
A.AMP_ANDAR = float(kv.get("andar_a", A.AMP_ANDAR))
A.FLEX_ANDAR = float(kv.get("andar_flex", A.FLEX_ANDAR))
A.LEAN_ANDAR = float(kv.get("andar_lean", A.LEAN_ANDAR))
if "andar_a_ne" in kv: A.AMP_ANDAR_DIR = {"ne": float(kv["andar_a_ne"])}
A.FOOT_K_ANDAR = float(kv.get("andar_foot", A.FOOT_K_ANDAR))
A.ADD_ANDAR = {"se": float(kv.get("andar_add_se", A.ADD_ANDAR["se"])), "ne": float(kv.get("andar_add_ne", A.ADD_ANDAR["ne"]))}
CALIBRA = kv.get("calibra_andar", "1") == "1"


def altura_quadro(anim, k, n, d):
    zlow, dx = prepara_quadro(anim, k, n, d)
    pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0)
    bpy.context.view_layer.update()
    ysq = [(inv @ p).y for p in pontos()]
    return (max(ysq) - min(ysq)) / B.PX


if "andar" in ANIMS and CALIBRA:
    # altura de tela (topo da cabeca ate o ponto mais baixo) = a do idle, +-1 px: acha por direcao e quadro o agachamento extra c (graus)
    A.CORR_ANDAR.clear()
    info["andar_corr"] = {}
    info["andar_altura_antes"] = {}
    info["andar_altura_alvo"] = {}
    alvos = {}
    for d in DIRS:
        hid = [altura_quadro("idle", k, SPEC["idle"], d) for k in range(SPEC["idle"])]
        alvos[d] = None
        if ("andar_h_" + d) in kv:
            alvos[d] = float(kv["andar_h_" + d])
        elif kv.get("andar_alvo", "min") == "idle":
            alvos[d] = sum(hid) / len(hid)
        else:
            for k in range(SPEC["andar"]):
                A.CORR_ANDAR[(d, k)] = 0.0
            alvos[d] = min(altura_quadro("andar", k, SPEC["andar"], d) for k in range(SPEC["andar"])) + float(kv.get("andar_folga", "1.3"))
        info["andar_altura_alvo"][d] = round(alvos[d], 1)
        antes, corr = {}, {}
        for k in range(SPEC["andar"]):
            A.CORR_ANDAR[(d, k)] = 0.0
            h0 = altura_quadro("andar", k, SPEC["andar"], d)
            antes[k] = round(h0, 1)
            lo, hi, c = -40.0, 70.0, 0.0
            if abs(h0 - alvos[d]) > 0.7:
                A.CORR_ANDAR[(d, k)] = lo
                hlo = altura_quadro("andar", k, SPEC["andar"], d)
                A.CORR_ANDAR[(d, k)] = hi
                hhi = altura_quadro("andar", k, SPEC["andar"], d)
                print("  limites", d, k, "c=-40:", round(hlo, 1), "c=70:", round(hhi, 1), flush=True)
                if alvos[d] >= hlo:
                    c = lo
                elif alvos[d] <= hhi:
                    c = hi
                else:
                    for _ in range(14):
                        c = (lo + hi) / 2
                        A.CORR_ANDAR[(d, k)] = c
                        h = altura_quadro("andar", k, SPEC["andar"], d)
                        if abs(h - alvos[d]) < 0.3:
                            break
                        if h > alvos[d]:
                            lo = c
                        else:
                            hi = c
            A.CORR_ANDAR[(d, k)] = c
            corr[k] = round(c, 2)
        info["andar_altura_antes"][d] = antes
        info["andar_corr"][d] = corr
        print("CALIBRA_ANDAR", d, "alvo", round(alvos[d], 1), "antes", antes, "c", corr, flush=True)


for anim in ANIMS:
    n = SPEC[anim]
    info["anims"][anim] = {"quadros": n}
    quadros = list(KS) if KS is not None else list(range(n))
    # 1. pose de cada quadro e altura de chão da animação: o ponto mais baixo (todos os quadros) fica na linha do pivô
    #    (a morte usa só o quadro 0, em pé, para a queda não "afundar"); idêntico por direção
    base_z = {}
    por_quadro = (anim == "andar")      # andar: cada quadro pisa na linha do pivo (pose e altura por direcao e quadro)
    for d in DIRS:
        ymins = []
        for k in ([0] if anim == "morte" else (range(n) if KS is None else quadros)):
            zlow, dx = prepara_quadro(anim, k, n, d)
            pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0)
            bpy.context.view_layer.update()
            ymins.append(min((inv @ p).y for p in pontos()))
            if por_quadro:
                base_z[(d, k)] = (0.0 - ymins[-1]) / math.cos(B.ELEV)
        base_z[d] = (0.0 - min(ymins)) / math.cos(B.ELEV)
    for k in quadros:
        for d in DIRS:
            zlow, dx = prepara_quadro(anim, k, n, d)
            if kv.get('dbg')=='1':
                pp = pontos(); cc = [inv @ (pivo.matrix_world @ Matrix.Identity(4) @ p) if False else None for p in []]
                pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0); bpy.context.view_layer.update(); pp = pontos(); yy = [(inv @ p).y for p in pp]
                imax = max(range(len(yy)), key=lambda i: yy[i]); imin = min(range(len(yy)), key=lambda i: yy[i])
                print('DBGEXT', anim, d, k, 'topo', [round(x, 3) for x in pp[imax]], round(yy[imax] / B.PX, 1), 'baixo', [round(x, 3) for x in pp[imin]], round(yy[imin] / B.PX, 1), flush=True)
            if kv.get('dbg')=='1': print('DBG',anim,d,k,'zlow',round(zlow,4),{b:[round(x,3) for x in P.cabeca(arm,b)] for b in ('Hip','L_Foot','R_Foot','L_Calf','R_Calf','Head')},flush=True)
            pivo.matrix_world = matriz_quadro(d, dx, zlow, base_z[(d, k)] if por_quadro else base_z[d])
            bpy.context.view_layer.update()
            pref = os.path.join(SAIDA, f"{anim}_{d}_{k:02d}")
            if not SO_MED:
                passada("toon", "Standard", 1.5, TAA, pref + "_toon.png")
                passada("nor", "Raw", 1.0, 8, pref + "_nor.png")
                passada("prof", "Raw", 0.0, 1, pref + "_prof.png")
            cs = [inv @ p for p in pontos()]
            info["anims"][anim].setdefault(d, {})[k] = {
                "y_min_px": round(min(c.y for c in cs) / B.PX, 1), "y_max_px": round(max(c.y for c in cs) / B.PX, 1),
                "x_min_px": round(min(c.x for c in cs) / B.PX, 1), "x_max_px": round(max(c.x for c in cs) / B.PX, 1),
                "cabeca_osso_y_px": round((inv @ (pivo.matrix_world @ P.cabeca(arm, "Head"))).y / B.PX, 1),
                "quadril_osso_y_px": round((inv @ (pivo.matrix_world @ P.cabeca(arm, "Hip"))).y / B.PX, 1),
                "pe_L_y_px": round((inv @ (pivo.matrix_world @ P.cabeca(arm, "L_Foot"))).y / B.PX, 1),
                "pe_R_y_px": round((inv @ (pivo.matrix_world @ P.cabeca(arm, "R_Foot"))).y / B.PX, 1)}
        print("QUADRO_OK", anim, k, flush=True)
with open(os.path.join(SAIDA, "info_atirador.json"), "w", encoding="utf-8") as f:
    json.dump(info, f, indent=1)
print("RENDER_ATIRADOR_OK", SAIDA)
