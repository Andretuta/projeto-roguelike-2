#!/usr/bin/env python3
"""render_r4.py - conjunto completo do heroi 3D (Tripo) calibrado para o jogo.

Carrega o GLB uma unica vez no Blender 5.2.5 (sem janela) e renderiza as 7
animacoes oficiais do heroi em `se` e `ne` (3 passadas 1024x1024: toon AA,
nor com correcao de Backfacing, prof 16-bit sem AA):
  - idle    (6 quadros, guarda viva com respiracao)
  - corrida (8 quadros, clipe run do Tripo ereto + espada limpa no flanco)
  - ataque1 (4 quadros, corte horizontal forehand - phases [1,1,2])
  - ataque2 (4 quadros, retorno diagonal backhand - phases [1,1,2])
  - ataque3 (6 quadros, golpe pesado overhead/estocada - phases [2,1,3]; serve a Badalada)
  - esquiva (4 quadros, dash rasante aerodinamico)
  - morte   (6 quadros, queda no chao com a espada)

Correcoes da Rodada 4 sobre a Rodada 3:
  1. Albedo/toon quente-luminoso (marfim #F4EAD5 sem azul duplo com o shader da sala);
  2. Pes ancorados exatamente no pivo y=224 px (em espaco de camera!) e altura
     calibrada (~142 px -> 144 px com contorno), cabeca sempre dentro de head_px;
  3. Normais `_n_` corrigidas com Backfacing (sem triangulos invertidos nas abas do casaco);
  4. Espada limpa na corrida (acompanha o flanco direito sem cruzar o corpo).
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
DIRS = kv.get("dirs", "se,ne").split(",")
ANIMS = kv.get("anims", "idle,corrida,ataque1,ataque2,ataque3,esquiva,morte").split(",")
SS = int(kv.get("ss", "4"))
ALTURA = float(kv.get("altura", "141"))
ERETO = float(kv.get("ereto", "0.84"))
TAA = int(kv.get("taa", "16"))
FILTER_SIZE = float(kv.get("filter_size", "1.5"))

F = {
    k: float(kv.get(k, v))
    for k, v in (
        ("cabeca", 1.32),
        ("tronco", 0.90),
        ("perna", 0.86),
        ("braco", 0.90),
        ("mao", 1.22),
        ("pe", 1.20),
    )
}

q = 256
sc = B._cena(q, SS)
cam = B._camera(sc, q, (128.0, 224.0))
pivo, arms, malhas, acoes = B._acoes_do_glb(kv["esq"])
acoes += B._acoes_de_clipes([kv["clipe"]])
arm = arms[0]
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


# Mascara do rosto e cabelo
CABECA = ("Head", "FacialBone", "L_Eye", "R_Eye")
for ob in malhas:
    idx = {ob.vertex_groups[n].index for n in CABECA if n in ob.vertex_groups}
    at = ob.data.attributes.get("rosto") or ob.data.attributes.new("rosto", "FLOAT", "POINT")
    vals = [sum(g.weight for g in v.groups if g.group in idx) for v in ob.data.vertices]
    at.data.foreach_set("value", vals)


# Toon quente-luminoso calibrado para entrar NO shader da sala (actor_sprite.gdshader)
# sem duplo escurecimento azulado: o shader da Godot ja aplica ambient #566cb2!
SOMBRA_CORPO = (0.80, 0.77, 0.80, 1.0)
MEIO_CORPO = (1.16, 1.08, 0.99, 1.0)
CLARO_CORPO = (1.36, 1.24, 1.08, 1.0)

SOMBRA_ROSTO = (0.94, 0.90, 0.88, 1.0)
MEIO_ROSTO = (1.16, 1.11, 1.04, 1.0)
CLARO_ROSTO = (1.30, 1.22, 1.10, 1.0)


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
    """Substitui a passada_nor para inverter normais em faces traseiras (abas do casaco)."""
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
            r_rosto = _monta_rampa(nodes, links, bw.outputs[0], SOMBRA_ROSTO, MEIO_ROSTO, CLARO_ROSTO, 0.10, 0.60)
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

# --- proporcao por osso ---
DEDOS = ("Index", "Mid", "Ring", "Pinky", "Thumb")


def escala_de(nome):
    c = F["cabeca"]
    if nome in CABECA:
        return (c, c, c)
    if nome.startswith("NeckTwist"):
        return (1.08, 0.65, 1.08)
    if nome in ("Waist", "Spine01", "Spine02"):
        return (1.05, F["tronco"], 1.05)
    if any(k in nome for k in ("Thigh", "Calf", "KneeShareBone")):
        return (1.08, F["perna"], 1.08)
    if nome.endswith("Foot") or nome.endswith("ToeBase"):
        return (F["pe"],) * 3
    if any(k in nome for k in ("Upperarm", "Forearm", "ElbowShareBone")):
        return (1.08, F["braco"], 1.08)
    if nome.endswith("Hand") or any(k in nome for k in DEDOS):
        return (F["mao"],) * 3
    if "Clavicle" in nome:
        return (1.0, 0.92, 1.0)
    return (1.0, 1.0, 1.0)


for b in arm.data.bones:
    b.inherit_scale = "NONE"


def zera_pose():
    for b in arm.pose.bones:
        b.location = (0, 0, 0)
        b.rotation_quaternion = (1, 0, 0, 0)
        b.scale = escala_de(b.name)


def punho():
    eixo = Vector((1, 0, 0))
    ang_base = math.radians(70.0)
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            ang = ang_base * (0.45 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.0))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


run = [a for a in acoes if a.name == "run"][0]
for fc in curvas(run):
    if any(k in fc.data_path for k in DEDOS):
        tira_curva(run, fc)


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


# --- espada de ponteiro (aco claro + latao + ponta ciano emissiva) ---
partes = []


def novo_mat(nome, hexcor, emite=False):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    toon(m, cor=hexlin(hexcor), emite=emite)
    return m


def obj(nome, bm, mat):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(nome, me)
    sc.collection.objects.link(ob)
    partes.append(ob)
    return ob


m_cabo = novo_mat("espada_cabo", "5c3b24")
m_lamina = novo_mat("espada_lamina", "aeb9cf")
m_latao = novo_mat("espada_latao", "cfa038")
m_ponta = novo_mat("espada_ponta", "3fe0e8", emite=True)

L = float(kv.get("lamina", "0.43"))
bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=10, radius1=0.013, radius2=0.013, depth=0.095,
    matrix=Matrix.Rotation(math.radians(-90), 4, "X"),
)
obj("espada_cabo", bm, m_cabo)

bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=16, radius1=0.036, radius2=0.036, depth=0.016,
    matrix=Matrix.Translation((0, 0.052, 0)) @ Matrix.Rotation(math.radians(-90), 4, "X"),
)
obj("espada_guarda", bm, m_latao)

bm = bmesh.new()
y0, y1 = 0.060, 0.060 + L
w0, w1, e = 0.032, 0.017, 0.015
vs = [
    bm.verts.new(v)
    for v in [
        (-w0, y0, -e), (w0, y0, -e), (w1, y1, -e), (-w1, y1, -e),
        (-w0, y0, e), (w0, y0, e), (w1, y1, e), (-w1, y1, e),
    ]
]
for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
    bm.faces.new([vs[i] for i in f])
obj("espada_lamina", bm, m_lamina)

bm = bmesh.new()
bmesh.ops.create_cone(
    bm, cap_ends=True, segments=14, radius1=0.025, radius2=0.025, depth=0.012,
    matrix=Matrix.Translation((0, y0 + 0.22 * L, 0))
    @ Matrix.Rotation(math.radians(90), 4, "Z")
    @ Matrix.Rotation(math.radians(90), 4, "Y"),
)
obj("espada_anel", bm, m_latao)

bm = bmesh.new()
pl, pw, pe = 0.092, 0.030, 0.008
c0 = bm.verts.new((0, y1 - 0.006, 0))
c1 = bm.verts.new((pw, y1 + pl * 0.45, 0))
c2 = bm.verts.new((0, y1 + pl, 0))
c3 = bm.verts.new((-pw, y1 + pl * 0.45, 0))
tf = bm.verts.new((0, y1 + pl * 0.45, pe))
tb = bm.verts.new((0, y1 + pl * 0.45, -pe))
for a_, b_ in ((c0, c1), (c1, c2), (c2, c3), (c3, c0)):
    bm.faces.new((a_, b_, tf))
    bm.faces.new((b_, a_, tb))
obj("espada_ponta", bm, m_ponta)


def posiciona_espada(dir_arm, desloc_mao=(0.0, 0.0, 0.0)):
    """Coloca a espada na mao direita apontando em dir_arm (espaco da armadura)."""
    upd()
    pbh = arm.pose.bones["R_Hand"]
    meio_local = pbh.head + (pbh.tail - pbh.head) * 0.55 + Vector(desloc_mao)
    meio = arm.matrix_world @ meio_local
    dirc = (arm.matrix_world.to_3x3().normalized() @ Vector(dir_arm)).normalized()
    up_ = Vector((0, 0, 1))
    if abs(dirc.dot(up_)) > 0.96:
        up_ = Vector((1, 0, 0))
    xl = dirc.cross(up_).normalized()
    zl = xl.cross(dirc).normalized()
    # Garante a escala uniforme da espada acompanhando a escala do pivo
    esc = arm.matrix_world.to_scale()
    s = (esc.x + esc.y + esc.z) / 3.0
    mw = Matrix.Translation(meio) @ Matrix((xl, dirc, zl)).transposed().to_4x4() @ Matrix.Scale(s, 4)
    for ob in partes:
        ob.parent = None
        ob.matrix_world = mw
    upd()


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

# --- poses procedurais (espaco da armadura: +X frente, +Y esquerda, -Y direita, +Z cima) ---
def pose_guarda(s=0.0, extra_hip=(0.0, 0.0, 0.0)):
    """Guarda viva com respiracao s in [-1, 1]."""
    B._por_acao(arms, None)
    zera_pose()
    punho()
    upd()
    hip = arm.pose.bones["Hip"]
    dz = -0.020 + 0.010 * s
    hip.matrix = Matrix.Translation((extra_hip[0], extra_hip[1], dz + extra_hip[2])) @ hip.matrix
    upd()
    mira("Waist", (0.06 + 0.015 * s, 0.0, 0.997))
    mira("Spine02", (0.04 + 0.015 * s, -0.02, 0.998))
    mira("R_Upperarm", (0.08, -0.44 - 0.02 * s, -0.89))
    mira("R_Forearm", (0.44, -0.45, -0.77 + 0.03 * s))
    mira("R_Hand", (0.48, -0.42, -0.76 + 0.03 * s))
    mira("L_Upperarm", (0.15, 0.25 + 0.02 * s, -0.95))
    mira("L_Forearm", (0.78, 0.22, -0.40 + 0.04 * s))
    mira("L_Hand", (0.84, 0.16, -0.34 + 0.04 * s))
    mira("L_Thigh", (0.26, 0.25, -0.93))
    mira("L_Calf", (0.03, 0.17, -0.98))
    mira("L_Foot", descanso_dir("L_Foot") + Vector((0, 0.02, 0)))
    mira("R_Thigh", (-0.12, -0.28, -0.95))
    mira("R_Calf", (-0.22, -0.17, -0.96))
    mira("R_Foot", descanso_dir("R_Foot") + Vector((0, -0.03, 0)))
    mira("Head", descanso_dir("Head") + Vector((-0.18, 0.0, 0.12 + 0.015 * s)))
    return (0.36, -0.68, -0.60 + 0.04 * s)


def pose_ataque1(k):
    """4 quadros: corte horizontal forehand (direita->esquerda). phases [1, 1, 2]."""
    B._por_acao(arms, None)
    zera_pose()
    punho()
    upd()
    hip = arm.pose.bones["Hip"]
    if k == 0:
        # Preparo: torce para a direita, ergue espada atras-direita
        hip.matrix = Matrix.Translation((-0.04, -0.02, -0.03)) @ hip.matrix
        upd()
        mira("Waist", (0.02, -0.06, 0.99))
        gira_osso("Waist", (0, 0, 1), -28)
        mira("Spine02", (0.0, -0.05, 0.99))
        gira_osso("Spine02", (0, 0, 1), -22)
        mira("R_Upperarm", (-0.25, -0.78, 0.58))
        mira("R_Forearm", (-0.38, -0.74, 0.55))
        mira("R_Hand", (-0.40, -0.70, 0.58))
        mira("L_Upperarm", (0.55, 0.45, -0.70))
        mira("L_Forearm", (0.88, 0.12, -0.45))
        mira("L_Thigh", (0.32, 0.25, -0.91))
        mira("L_Calf", (0.05, 0.15, -0.98))
        mira("R_Thigh", (-0.22, -0.32, -0.92))
        mira("R_Calf", (-0.32, -0.18, -0.93))
        mira("Head", descanso_dir("Head") + Vector((-0.16, 0.05, 0.12)))
        return (-0.24, -0.66, 0.72)
    elif k == 1:
        # ATIVO: estocada/corte largo a frente, braco estendido, silhueta dramatica!
        hip.matrix = Matrix.Translation((0.08, 0.02, -0.05)) @ hip.matrix
        upd()
        mira("Waist", (0.24, 0.04, 0.97))
        gira_osso("Waist", (0, 0, 1), 24)
        mira("Spine02", (0.26, 0.05, 0.96))
        gira_osso("Spine02", (0, 0, 1), 22)
        mira("R_Upperarm", (0.86, 0.15, -0.10))
        mira("R_Forearm", (0.92, 0.32, -0.06))
        mira("R_Hand", (0.92, 0.36, -0.04))
        mira("L_Upperarm", (-0.42, 0.72, -0.55))
        mira("L_Forearm", (-0.65, 0.65, -0.38))
        mira("L_Thigh", (0.48, 0.24, -0.84))
        mira("L_Calf", (-0.05, 0.15, -0.98))
        mira("R_Thigh", (-0.38, -0.28, -0.88))
        mira("R_Calf", (-0.52, -0.16, -0.84))
        mira("Head", descanso_dir("Head") + Vector((-0.24, -0.05, 0.18)))
        return (0.94, 0.30, -0.06)
    elif k == 2:
        # Recuperacao 1: lamina atravessa para a esquerda
        hip.matrix = Matrix.Translation((0.05, 0.02, -0.04)) @ hip.matrix
        upd()
        mira("Waist", (0.16, 0.04, 0.98))
        gira_osso("Waist", (0, 0, 1), 32)
        mira("Spine02", (0.16, 0.04, 0.98))
        gira_osso("Spine02", (0, 0, 1), 20)
        mira("R_Upperarm", (0.52, 0.62, -0.58))
        mira("R_Forearm", (0.35, 0.85, -0.38))
        mira("R_Hand", (0.25, 0.90, -0.32))
        mira("L_Upperarm", (-0.28, 0.55, -0.78))
        mira("L_Forearm", (-0.20, 0.60, -0.76))
        mira("L_Thigh", (0.38, 0.24, -0.89))
        mira("L_Calf", (0.02, 0.16, -0.98))
        mira("R_Thigh", (-0.26, -0.28, -0.92))
        mira("R_Calf", (-0.36, -0.16, -0.92))
        mira("Head", descanso_dir("Head") + Vector((-0.20, -0.04, 0.15)))
        return (0.28, 0.92, -0.22)
    else:
        return pose_guarda(0.3)


def pose_ataque2(k):
    """4 quadros: corte de retorno diagonal (esquerda-baixo -> direita-cima). phases [1, 1, 2]."""
    B._por_acao(arms, None)
    zera_pose()
    punho()
    upd()
    hip = arm.pose.bones["Hip"]
    if k == 0:
        # Preparo: encolhido a esquerda-baixo
        hip.matrix = Matrix.Translation((-0.02, 0.03, -0.05)) @ hip.matrix
        upd()
        mira("Waist", (0.18, 0.06, 0.98))
        gira_osso("Waist", (0, 0, 1), 34)
        mira("Spine02", (0.18, 0.06, 0.98))
        gira_osso("Spine02", (0, 0, 1), 22)
        mira("R_Upperarm", (0.35, 0.60, -0.72))
        mira("R_Forearm", (0.20, 0.78, -0.58))
        mira("R_Hand", (0.12, 0.80, -0.58))
        mira("L_Upperarm", (-0.32, 0.55, -0.77))
        mira("L_Forearm", (-0.45, 0.52, -0.72))
        mira("L_Thigh", (0.30, 0.26, -0.92))
        mira("L_Calf", (0.0, 0.16, -0.98))
        mira("R_Thigh", (-0.18, -0.26, -0.95))
        mira("R_Calf", (-0.28, -0.16, -0.94))
        mira("Head", descanso_dir("Head") + Vector((-0.20, -0.04, 0.14)))
        return (-0.15, 0.85, -0.50)
    elif k == 1:
        # ATIVO: chicote diagonal de volta para frente-direita-cima
        hip.matrix = Matrix.Translation((0.07, -0.02, -0.02)) @ hip.matrix
        upd()
        mira("Waist", (0.14, -0.05, 0.99))
        gira_osso("Waist", (0, 0, 1), -24)
        mira("Spine02", (0.14, -0.05, 0.99))
        gira_osso("Spine02", (0, 0, 1), -24)
        mira("R_Upperarm", (0.48, -0.75, 0.45))
        mira("R_Forearm", (0.56, -0.72, 0.40))
        mira("R_Hand", (0.58, -0.70, 0.42))
        mira("L_Upperarm", (0.22, 0.65, -0.72))
        mira("L_Forearm", (0.55, 0.68, -0.48))
        mira("L_Thigh", (0.44, 0.22, -0.87))
        mira("L_Calf", (0.04, 0.15, -0.98))
        mira("R_Thigh", (-0.34, -0.32, -0.88))
        mira("R_Calf", (-0.46, -0.16, -0.87))
        mira("Head", descanso_dir("Head") + Vector((-0.20, 0.04, 0.16)))
        return (0.44, -0.78, 0.44)
    elif k == 2:
        # Recuperacao 1: espada alta na direita
        hip.matrix = Matrix.Translation((0.03, -0.01, -0.02)) @ hip.matrix
        upd()
        mira("Waist", (0.08, -0.04, 0.99))
        gira_osso("Waist", (0, 0, 1), -16)
        mira("Spine02", (0.06, -0.04, 0.99))
        mira("R_Upperarm", (0.32, -0.74, 0.58))
        mira("R_Forearm", (0.35, -0.72, 0.60))
        mira("R_Hand", (0.30, -0.70, 0.64))
        mira("L_Upperarm", (0.18, 0.38, -0.90))
        mira("L_Forearm", (0.72, 0.30, -0.55))
        mira("L_Thigh", (0.32, 0.24, -0.91))
        mira("L_Calf", (0.04, 0.16, -0.98))
        mira("R_Thigh", (-0.18, -0.30, -0.94))
        mira("R_Calf", (-0.28, -0.18, -0.94))
        mira("Head", descanso_dir("Head") + Vector((-0.18, 0.02, 0.14)))
        return (0.22, -0.76, 0.60)
    else:
        return pose_guarda(-0.3)


def pose_ataque3(k):
    """6 quadros: golpe pesado overhead -> mergulho potente (serve a Badalada). phases [2, 1, 3]."""
    B._por_acao(arms, None)
    zera_pose()
    punho()
    upd()
    hip = arm.pose.bones["Hip"]
    if k == 0:
        # Preparo 1: erguendo a espada
        hip.matrix = Matrix.Translation((-0.03, 0.0, -0.02)) @ hip.matrix
        upd()
        mira("Waist", (-0.04, -0.02, 0.998))
        mira("Spine02", (-0.06, -0.02, 0.997))
        mira("R_Upperarm", (0.25, -0.55, 0.79))
        mira("R_Forearm", (0.10, -0.40, 0.91))
        mira("R_Hand", (0.0, -0.35, 0.93))
        mira("L_Upperarm", (0.38, 0.40, 0.83))
        mira("L_Forearm", (0.45, 0.10, 0.88))
        mira("L_Thigh", (0.28, 0.24, -0.93))
        mira("L_Calf", (0.04, 0.16, -0.98))
        mira("R_Thigh", (-0.18, -0.28, -0.94))
        mira("R_Calf", (-0.26, -0.16, -0.95))
        mira("Head", descanso_dir("Head") + Vector((-0.14, 0.0, 0.10)))
        return (-0.15, -0.35, 0.92)
    elif k == 1:
        # Preparo 2: pico overhead carregado!
        hip.matrix = Matrix.Translation((-0.06, 0.0, 0.0)) @ hip.matrix
        upd()
        mira("Waist", (-0.12, -0.03, 0.992))
        gira_osso("Waist", (0, 0, 1), -15)
        mira("Spine02", (-0.14, -0.03, 0.989))
        mira("R_Upperarm", (-0.15, -0.35, 0.92))
        mira("R_Forearm", (-0.38, -0.25, 0.89))
        mira("R_Hand", (-0.45, -0.20, 0.87))
        mira("L_Upperarm", (0.32, 0.35, 0.88))
        mira("L_Forearm", (0.15, 0.05, 0.98))
        mira("L_Thigh", (0.34, 0.22, -0.91))
        mira("L_Calf", (0.08, 0.14, -0.98))
        mira("R_Thigh", (-0.28, -0.28, -0.91))
        mira("R_Calf", (-0.35, -0.16, -0.92))
        mira("Head", descanso_dir("Head") + Vector((-0.12, 0.0, 0.12)))
        return (-0.52, -0.22, 0.82)
    elif k == 2:
        # ATIVO: golpe pesado avanca e rasga para frente-baixo!
        hip.matrix = Matrix.Translation((0.12, 0.0, -0.08)) @ hip.matrix
        upd()
        mira("Waist", (0.36, 0.02, 0.93))
        gira_osso("Waist", (0, 0, 1), 18)
        mira("Spine02", (0.40, 0.03, 0.91))
        gira_osso("Spine02", (0, 0, 1), 16)
        mira("R_Upperarm", (0.88, -0.25, -0.40))
        mira("R_Forearm", (0.92, -0.15, -0.36))
        mira("R_Hand", (0.94, -0.12, -0.32))
        mira("L_Upperarm", (-0.58, 0.65, -0.48))
        mira("L_Forearm", (-0.75, 0.58, -0.32))
        mira("L_Thigh", (0.56, 0.22, -0.80))
        mira("L_Calf", (-0.08, 0.14, -0.98))
        mira("R_Thigh", (-0.48, -0.26, -0.84))
        mira("R_Calf", (-0.62, -0.15, -0.77))
        mira("Head", descanso_dir("Head") + Vector((-0.34, 0.0, 0.24)))
        return (0.92, -0.08, -0.38)
    elif k == 3:
        # Recuperacao 1: impacto no baixo
        hip.matrix = Matrix.Translation((0.10, 0.0, -0.09)) @ hip.matrix
        upd()
        mira("Waist", (0.34, 0.02, 0.94))
        gira_osso("Waist", (0, 0, 1), 22)
        mira("Spine02", (0.36, 0.03, 0.93))
        mira("R_Upperarm", (0.70, 0.05, -0.71))
        mira("R_Forearm", (0.72, 0.18, -0.67))
        mira("R_Hand", (0.70, 0.20, -0.68))
        mira("L_Upperarm", (-0.48, 0.60, -0.64))
        mira("L_Forearm", (-0.62, 0.55, -0.56))
        mira("L_Thigh", (0.52, 0.22, -0.82))
        mira("L_Calf", (-0.06, 0.14, -0.98))
        mira("R_Thigh", (-0.44, -0.26, -0.86))
        mira("R_Calf", (-0.56, -0.15, -0.81))
        mira("Head", descanso_dir("Head") + Vector((-0.30, 0.0, 0.22)))
        return (0.72, 0.22, -0.65)
    elif k == 4:
        # Recuperacao 2: recolhendo o corpo e a espada
        hip.matrix = Matrix.Translation((0.04, 0.0, -0.04)) @ hip.matrix
        upd()
        mira("Waist", (0.18, 0.0, 0.98))
        mira("Spine02", (0.15, 0.0, 0.99))
        mira("R_Upperarm", (0.32, -0.38, -0.87))
        mira("R_Forearm", (0.55, -0.35, -0.76))
        mira("R_Hand", (0.58, -0.35, -0.73))
        mira("L_Upperarm", (0.05, 0.35, -0.93))
        mira("L_Forearm", (0.62, 0.28, -0.73))
        mira("L_Thigh", (0.36, 0.24, -0.90))
        mira("L_Calf", (0.02, 0.16, -0.98))
        mira("R_Thigh", (-0.24, -0.28, -0.93))
        mira("R_Calf", (-0.34, -0.16, -0.92))
        mira("Head", descanso_dir("Head") + Vector((-0.22, 0.0, 0.16)))
        return (0.52, -0.50, -0.68)
    else:
        return pose_guarda(0.0)


def pose_esquiva(k):
    """4 quadros: dash rasante veloz com a espada para tras."""
    B._por_acao(arms, None)
    zera_pose()
    punho()
    upd()
    hip = arm.pose.bones["Hip"]
    if k == 0:
        # Impulso agachado
        hip.matrix = Matrix.Translation((-0.02, 0.0, -0.09)) @ hip.matrix
        upd()
        mira("Waist", (0.38, 0.0, 0.92))
        mira("Spine02", (0.42, 0.0, 0.91))
        mira("R_Upperarm", (-0.42, -0.50, -0.75))
        mira("R_Forearm", (-0.62, -0.55, -0.56))
        mira("R_Hand", (-0.65, -0.55, -0.52))
        mira("L_Upperarm", (0.45, 0.35, -0.82))
        mira("L_Forearm", (0.85, 0.20, -0.48))
        mira("L_Thigh", (0.56, 0.22, -0.80))
        mira("L_Calf", (-0.18, 0.14, -0.97))
        mira("R_Thigh", (-0.38, -0.24, -0.89))
        mira("R_Calf", (-0.65, -0.14, -0.75))
        mira("Head", descanso_dir("Head") + Vector((-0.34, 0.0, 0.25)))
        return (-0.75, -0.52, -0.40)
    elif k in (1, 2):
        # Deslize aerodinamico (k=2 um pouco mais esticado)
        fwd = 0.06 if k == 1 else 0.10
        hip.matrix = Matrix.Translation((fwd, 0.0, -0.10)) @ hip.matrix
        upd()
        mira("Waist", (0.52, 0.0, 0.85))
        mira("Spine02", (0.56, 0.0, 0.83))
        mira("R_Upperarm", (-0.62, -0.46, -0.63))
        mira("R_Forearm", (-0.82, -0.42, -0.38))
        mira("R_Hand", (-0.85, -0.40, -0.34))
        mira("L_Upperarm", (0.58, 0.32, -0.75))
        mira("L_Forearm", (0.90, 0.15, -0.40))
        mira("L_Thigh", (0.64, 0.20, -0.74))
        mira("L_Calf", (-0.12, 0.14, -0.98))
        mira("R_Thigh", (-0.58, -0.22, -0.78))
        mira("R_Calf", (-0.78, -0.12, -0.61))
        mira("Head", descanso_dir("Head") + Vector((-0.42, 0.0, 0.32)))
        return (-0.88, -0.40, -0.25)
    else:
        # Freio retomando a guarda
        hip.matrix = Matrix.Translation((0.04, 0.0, -0.04)) @ hip.matrix
        upd()
        mira("Waist", (0.20, 0.0, 0.98))
        mira("Spine02", (0.18, 0.0, 0.98))
        mira("R_Upperarm", (-0.05, -0.48, -0.88))
        mira("R_Forearm", (0.25, -0.48, -0.84))
        mira("R_Hand", (0.30, -0.46, -0.83))
        mira("L_Upperarm", (0.28, 0.28, -0.92))
        mira("L_Forearm", (0.82, 0.22, -0.52))
        mira("L_Thigh", (0.40, 0.24, -0.88))
        mira("L_Calf", (0.04, 0.16, -0.98))
        mira("R_Thigh", (-0.26, -0.26, -0.93))
        mira("R_Calf", (-0.36, -0.16, -0.92))
        mira("Head", descanso_dir("Head") + Vector((-0.24, 0.0, 0.18)))
        return (0.12, -0.68, -0.72)


def pose_morte(k):
    """6 quadros: cambaleia, cai de joelhos e desaba no piso com a espada."""
    B._por_acao(arms, None)
    zera_pose()
    punho()
    upd()
    hip = arm.pose.bones["Hip"]
    if k == 0:
        # Impacto recuando
        hip.matrix = Matrix.Translation((-0.05, 0.0, -0.02)) @ hip.matrix
        upd()
        mira("Waist", (-0.18, 0.0, 0.98))
        mira("Spine02", (-0.22, 0.0, 0.97))
        mira("R_Upperarm", (-0.25, -0.72, -0.64))
        mira("R_Forearm", (-0.15, -0.85, -0.50))
        mira("L_Upperarm", (0.15, 0.65, -0.74))
        mira("L_Forearm", (0.50, 0.55, -0.66))
        mira("L_Thigh", (0.20, 0.25, -0.95))
        mira("L_Calf", (-0.05, 0.15, -0.98))
        mira("R_Thigh", (-0.25, -0.25, -0.93))
        mira("R_Calf", (-0.35, -0.15, -0.92))
        mira("Head", descanso_dir("Head") + Vector((-0.30, 0.0, 0.20)))
        return (0.10, -0.82, -0.56)
    elif k == 1:
        # Dobrando os joelhos
        hip.matrix = Matrix.Translation((-0.03, 0.0, -0.12)) @ hip.matrix
        upd()
        mira("Waist", (0.28, 0.0, 0.96))
        mira("Spine02", (0.35, 0.0, 0.94))
        mira("R_Upperarm", (0.15, -0.52, -0.84))
        mira("R_Forearm", (0.22, -0.48, -0.85))
        mira("L_Upperarm", (0.35, 0.35, -0.87))
        mira("L_Forearm", (0.60, 0.10, -0.79))
        mira("L_Thigh", (0.55, 0.22, -0.80))
        mira("L_Calf", (-0.28, 0.14, -0.95))
        mira("R_Thigh", (0.25, -0.24, -0.94))
        mira("R_Calf", (-0.52, -0.14, -0.84))
        mira("Head", descanso_dir("Head") + Vector((0.20, 0.0, -0.18)))
        return (0.30, -0.55, -0.78)
    elif k == 2:
        # De joelhos
        hip.matrix = Matrix.Translation((0.0, 0.0, -0.26)) @ hip.matrix
        upd()
        mira("Waist", (0.38, 0.0, 0.92))
        mira("Spine02", (0.48, 0.0, 0.88))
        mira("R_Upperarm", (0.22, -0.55, -0.80))
        mira("R_Forearm", (0.32, -0.52, -0.79))
        mira("L_Upperarm", (0.48, 0.28, -0.83))
        mira("L_Forearm", (0.45, 0.18, -0.87))
        mira("L_Thigh", (0.72, 0.20, -0.66))
        mira("L_Calf", (-0.65, 0.12, -0.75))
        mira("R_Thigh", (0.40, -0.22, -0.89))
        mira("R_Calf", (-0.82, -0.10, -0.56))
        mira("Head", descanso_dir("Head") + Vector((0.35, 0.0, -0.30)))
        return (0.55, -0.60, -0.58)
    elif k == 3:
        # Tombando para a frente-lado
        hip.matrix = Matrix.Translation((0.04, -0.02, -0.34)) @ hip.matrix
        upd()
        mira("Waist", (0.72, -0.18, 0.67))
        mira("Spine02", (0.78, -0.22, 0.58))
        mira("R_Upperarm", (0.45, -0.75, -0.48))
        mira("R_Forearm", (0.60, -0.72, -0.34))
        mira("L_Upperarm", (0.65, 0.35, -0.67))
        mira("L_Forearm", (0.72, 0.25, -0.64))
        mira("L_Thigh", (0.45, 0.22, -0.86))
        mira("L_Calf", (-0.75, 0.12, -0.65))
        mira("R_Thigh", (0.15, -0.25, -0.95))
        mira("R_Calf", (-0.85, -0.10, -0.52))
        mira("Head", descanso_dir("Head") + Vector((0.45, -0.15, -0.35)))
        return (0.75, -0.62, -0.22)
    else:
        # Caido no chao (k=4 e k=5 acomodando)
        settle = 0.0 if k == 4 else -0.03
        hip.matrix = Matrix.Translation((0.08, -0.04, -0.42 + settle)) @ hip.matrix
        upd()
        mira("Waist", (0.94, -0.22, 0.25))
        mira("Spine02", (0.96, -0.24, 0.14))
        mira("R_Upperarm", (0.52, -0.84, -0.12))
        mira("R_Forearm", (0.72, -0.68, -0.08))
        mira("L_Upperarm", (0.75, 0.55, -0.36))
        mira("L_Forearm", (0.86, 0.45, -0.22))
        mira("L_Thigh", (-0.78, 0.28, -0.56))
        mira("L_Calf", (-0.92, 0.22, -0.32))
        mira("R_Thigh", (-0.82, -0.22, -0.52))
        mira("R_Calf", (-0.94, -0.18, -0.28))
        mira("Head", descanso_dir("Head") + Vector((0.60, -0.20, -0.25)))
        return (0.86, -0.50, -0.04)


# --- calibracao de pivo e escala na pose de guarda ---
B._por_acao(arms, None)
zera_pose()
punho()
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
upd()
pts = B._vertices_mundo(malhas)
zmin = min(p.z for p in pts)
zmax = max(p.z for p in pts)
pe_ = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
pivo.location = (
    -(min(p.x for p in pe_) + max(p.x for p in pe_)) / 2,
    -(min(p.y for p in pe_) + max(p.y for p in pe_)) / 2,
    -zmin,
)
upd()
base = pivo.matrix_world.copy()
loc0 = arm.location.copy()

# Mede altura na guarda em `se` para bater 141 px (143..145 px com contorno de 2 px)
esp_g = pose_guarda(0.0)
pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES["se"] - 18.0), 4, "Z") @ base
upd()
inv = cam.matrix_world.inverted()
cs_g = [inv @ p for p in B._vertices_mundo(malhas)]
alto_g = (max(c.y for c in cs_g) - min(c.y for c in cs_g)) / B.PX
fator = ALTURA / max(alto_g, 1e-6)
base = Matrix.Scale(fator, 4) @ base
info["fator"] = fator
info["alto_guarda_raw_px"] = alto_g

# Prepara a acao `run` (ereto + queixo erguido)
B._por_acao(arms, run)
f0, f1 = run.frame_range
NQ_RUN = 8


def _inclinacao_run():
    tot = 0.0
    for k in range(NQ_RUN):
        t = f0 + (f1 - f0) * k / NQ_RUN
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        v = arm.pose.bones["Head"].head - arm.pose.bones["Hip"].head
        tot += math.atan2(v.x, v.z)
    return tot / NQ_RUN


antes = _inclinacao_run()
if ERETO > 0:
    wb = arm.data.bones["Waist"]
    eixo_l = (wb.matrix_local.to_3x3().inverted() @ Vector((0, 1, 0))).normalized()
    c_q = Quaternion(eixo_l, -ERETO * antes)
    fcs = sorted(
        [fc for fc in curvas(run) if fc.data_path == 'pose.bones["Waist"].rotation_quaternion'],
        key=lambda fc: fc.array_index,
    )
    if len(fcs) == 4:
        for i in range(len(fcs[0].keyframe_points)):
            qv = Quaternion([fcs[j].keyframe_points[i].co.y for j in range(4)])
            q2 = c_q @ qv
            for j in range(4):
                kp = fcs[j].keyframe_points[i]
                dlt = q2[j] - kp.co.y
                kp.co.y += dlt
                kp.handle_left.y += dlt
                kp.handle_right.y += dlt
        for fc in fcs:
            fc.update()

hb = arm.data.bones["Head"]
eixo_h = (hb.matrix_local.to_3x3().inverted() @ Vector((0, 1, 0))).normalized()
ch = Quaternion(eixo_h, math.radians(-16.0))
fcs_h = sorted(
    [fc for fc in curvas(run) if fc.data_path == 'pose.bones["Head"].rotation_quaternion'],
    key=lambda fc: fc.array_index,
)
if len(fcs_h) == 4:
    for i in range(len(fcs_h[0].keyframe_points)):
        qv = Quaternion([fcs_h[j].keyframe_points[i].co.y for j in range(4)])
        q2 = ch @ qv
        for j in range(4):
            kp = fcs_h[j].keyframe_points[i]
            dlt = q2[j] - kp.co.y
            kp.co.y += dlt
            kp.handle_left.y += dlt
            kp.handle_right.y += dlt
    for fc in fcs_h:
        fc.update()

# Calcula deriva da corrida no chao (X, Y)
sc.frame_set(int(f0)); upd(); h0 = arm.pose.bones["Hip"].head.copy()
sc.frame_set(int(f1)); upd(); h1 = arm.pose.bones["Hip"].head.copy()
run_dv = Vector((h1.x - h0.x, h1.y - h0.y, 0))
soma = Vector((0, 0, 0))
for k in range(NQ_RUN):
    t = f0 + (f1 - f0) * k / NQ_RUN
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    h = arm.pose.bones["Hip"].head
    soma += Vector((h.x, h.y, 0)) - run_dv * ((t - f0) / (f1 - f0))
rest_hip = arm.data.bones["Hip"].head_local
run_centro = soma / NQ_RUN - Vector((rest_hip.x, rest_hip.y, 0))

todos = set(mats)
for ob in partes:
    todos |= {s.material for s in ob.material_slots if s.material}


def mede_cam_y_min_e_centro_x():
    """Mede (min_y_cam, mid_x_cam, max_y_cam) dos vertices da malha do corpo na camera."""
    upd()
    inv_c = cam.matrix_world.inverted()
    cs = [inv_c @ p for p in B._vertices_mundo(malhas)]
    ys = [c.y for c in cs]
    xs = [c.x for c in cs]
    # Centro horizontal ponderado pelos 10% mais baixos (pes) + torso
    ymin, ymax = min(ys), max(ys)
    xmid = (min(xs) + max(xs)) * 0.5
    return ymin, xmid, ymax


def ajusta_ancora_tela(alvo_y_cam=0.0):
    """Move pivo no mundo (Z e X/Y da tela) para que o pe mais baixo bata em alvo_y_cam
    (0.0 = exatamente y=224 px antes do contorno -> bot_y=226..227 px!)."""
    ymin, _, _ = mede_cam_y_min_e_centro_x()
    dz = (alvo_y_cam - ymin) / math.cos(B.ELEV)
    pivo.matrix_world = Matrix.Translation((0.0, 0.0, dz)) @ pivo.matrix_world
    upd()
    return dz


def render_passadas(anim_nome, dir_nome, k):
    # Passada 1: toon AA real
    B._passada(todos, "toon")
    sc.view_settings.view_transform = "Standard"
    sc.render.filter_size = FILTER_SIZE
    sc.eevee.taa_render_samples = TAA
    sc.render.filepath = os.path.join(SAIDA, "%s_%s_%02d_toon.png" % (anim_nome, dir_nome, k))
    bpy.ops.render.render(write_still=True)

    # Passada 2: normal suave (com Backfacing corrigido)
    B._passada(todos, "nor")
    sc.view_settings.view_transform = "Raw"
    sc.render.filter_size = 1.0
    sc.eevee.taa_render_samples = 8
    sc.render.filepath = os.path.join(SAIDA, "%s_%s_%02d_nor.png" % (anim_nome, dir_nome, k))
    bpy.ops.render.render(write_still=True)

    # Passada 3: profundidade 16-bit exata (sem AA!)
    B._passada(todos, "prof")
    sc.view_settings.view_transform = "Raw"
    sc.render.filter_size = 0.0
    sc.eevee.taa_render_samples = 1
    sc.render.filepath = os.path.join(SAIDA, "%s_%s_%02d_prof.png" % (anim_nome, dir_nome, k))
    bpy.ops.render.render(write_still=True)


# Configuracao de cada animacao: (quadros, giro_extra_se, giro_extra_ne, escala_extra)
SPEC = {
    "idle":    (6, -16.0, 0.0, 1.00),
    "corrida": (8,   0.0, 0.0, 1.05),  # leve compensacao porque a passada inclinada abaixa ~5%
    "ataque1": (4, -10.0, 0.0, 1.00),
    "ataque2": (4, -10.0, 0.0, 1.00),
    "ataque3": (6, -10.0, 0.0, 1.00),
    "esquiva": (4,   0.0, 0.0, 1.02),
    "morte":   (6, -12.0, 0.0, 1.00),
}

os.makedirs(SAIDA, exist_ok=True)

# Ancora de referencia da guarda em cada direcao (para manter o chao consistente na morte)
ancora_guarda = {}
for d in DIRS:
    ang = B.DIRECOES[d] + (SPEC["idle"][1] if d == "se" else SPEC["idle"][2])
    pivo.matrix_world = Matrix.Rotation(math.radians(ang), 4, "Z") @ base
    arm.location = loc0
    pose_guarda(0.0)
    ancora_guarda[d] = ajusta_ancora_tela(0.0)

for anim in ANIMS:
    nq, g_se, g_ne, esc_extra = SPEC[anim]
    info["anims"][anim] = {"quadros": nq, "dirs": {}}
    base_anim = Matrix.Scale(esc_extra, 4) @ base

    for d in DIRS:
        ang = B.DIRECOES[d] + (g_se if d == "se" else g_ne)
        mat_dir = Matrix.Rotation(math.radians(ang), 4, "Z") @ base_anim

        # Primeiro mede o deslocamento vertical de chao para a animacao inteira
        # (evita que os pes subam/descam artificialmente quando o corpo salta ou cai)
        if anim == "corrida":
            B._por_acao(arms, run)
            zera_pose()
            punho()
            ymins = []
            for k in range(nq):
                t = f0 + (f1 - f0) * k / nq
                pivo.matrix_world = mat_dir
                arm.location = loc0 - run_dv * ((t - f0) / max(f1 - f0, 1e-6)) - run_centro
                sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
                ymin, _, _ = mede_cam_y_min_e_centro_x()
                ymins.append(ymin)
            # Ancora pelo pe mais baixo do ciclo de corrida -> bot_y=226..227 no apoio!
            dz_anim = (0.0 - min(ymins)) / math.cos(B.ELEV)
        elif anim == "morte":
            # Na morte, ancora pelo quadro 0 (em pe) para o corpo cair ate o chao
            pivo.matrix_world = mat_dir
            arm.location = loc0
            pose_morte(0)
            ymin0, _, _ = mede_cam_y_min_e_centro_x()
            dz_anim = (0.0 - ymin0) / math.cos(B.ELEV)
        else:
            # idle, ataque1, ataque2, ataque3, esquiva: ancora pelo menor y de apoio da animacao
            ymins = []
            for k in range(nq):
                pivo.matrix_world = mat_dir
                arm.location = loc0
                if anim == "idle":
                    pose_guarda(math.sin(2.0 * math.pi * k / nq))
                elif anim == "ataque1":
                    pose_ataque1(k)
                elif anim == "ataque2":
                    pose_ataque2(k)
                elif anim == "ataque3":
                    pose_ataque3(k)
                elif anim == "esquiva":
                    pose_esquiva(k)
                ymin, _, _ = mede_cam_y_min_e_centro_x()
                ymins.append(ymin)
            dz_anim = (0.0 - min(ymins)) / math.cos(B.ELEV)

        mat_anc = Matrix.Translation((0.0, 0.0, dz_anim)) @ mat_dir
        alturas = []
        for k in range(nq):
            pivo.matrix_world = mat_anc
            if anim == "corrida":
                B._por_acao(arms, run)
                zera_pose()
                punho()
                t = f0 + (f1 - f0) * k / nq
                arm.location = loc0 - run_dv * ((t - f0) / max(f1 - f0, 1e-6)) - run_centro
                sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
                upd()
                # Espada acompanha o flanco direito (para tras-direita-baixo, sem cortar a frente do corpo)
                bal = math.sin(2.0 * math.pi * k / nq)
                esp_dir = (-0.36 + 0.10 * bal, -0.78, -0.52 + 0.06 * bal)
            else:
                arm.location = loc0
                sc.frame_set(1)
                if anim == "idle":
                    esp_dir = pose_guarda(math.sin(2.0 * math.pi * k / nq))
                elif anim == "ataque1":
                    esp_dir = pose_ataque1(k)
                elif anim == "ataque2":
                    esp_dir = pose_ataque2(k)
                elif anim == "ataque3":
                    esp_dir = pose_ataque3(k)
                elif anim == "esquiva":
                    esp_dir = pose_esquiva(k)
                elif anim == "morte":
                    esp_dir = pose_morte(k)
                else:
                    esp_dir = pose_guarda(0.0)

            posiciona_espada(esp_dir)
            ymin, xmid, ymax = mede_cam_y_min_e_centro_x()
            alturas.append(round((ymax - ymin) / B.PX, 1))
            render_passadas(anim, d, k)

        info["anims"][anim]["dirs"][d] = {"dz": round(dz_anim, 4), "alturas_px": alturas}
        print("R4_ANIM_OK", anim, d, nq, "alturas_px=", alturas, flush=True)

with open(os.path.join(SAIDA, "info_r4.json"), "w", encoding="utf-8") as fh:
    json.dump(info, fh, indent=1)
print("R4_RENDER_ALL_OK", ANIMS, DIRS, flush=True)
