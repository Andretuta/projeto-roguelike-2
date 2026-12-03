#!/usr/bin/env python3
"""render_r3.py - heroi 3D do Tripo, rodada 3 (sem janela, Blender 5.2.5).

Corrige o aspecto pixelado e escuro das rodadas 1 e 2:
  - Liga anti-aliasing real no EEVEE (taa_render_samples=16, filter_size=1.5)
    e interpolacao Cubic nas texturas na passada de cor;
  - Remove o casco Solidify (que gerava sujeira/pontos pretos nas abas do casaco);
    o contorno de tinta 2 px e linhas internas limpas sao feitos a 4x por SDF +
    profundidade/normais no pos_r3.py e reduzidos com anti-aliasing real;
  - Calibra luz/albedo do toon para casar com o brilho do heroi 2D (marfim claro,
    sem triplo escurecimento no shader da Godot);
  - Ajusta angulo da cabeca na guarda e na corrida para os olhos aparecerem bem,
    e engrossa/clareia a lamina da espada para nao sumir em pixels picotados;
  - Exporta 3 passadas em 1024x1024 (4x): toon (cor AA), nor (mapa de relevo) e
    prof (profundidade 16-bit exata, sem AA) para guarda (idle) e corrida em se e ne.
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
NQ = int(kv.get("quadros", "8"))
ANIM = kv.get("anim", "guarda")
SS = int(kv.get("ss", "4"))
ALTURA = float(kv.get("altura", "146"))
ERETO = float(kv.get("ereto", "0.72"))
TAA = int(kv.get("taa", "16"))
FILTER_SIZE = float(kv.get("filter_size", "1.5"))

F = {
    k: float(kv.get(k, v))
    for k, v in (
        ("cabeca", 1.30),
        ("tronco", 0.90),
        ("perna", 0.86),
        ("braco", 0.90),
        ("mao", 1.22),
        ("pe", 1.22),
    )
}

q = 256
sc = B._cena(q, SS)
cam = B._camera(sc, q, (128.0, 224.0))
pivo, arms, malhas, acoes = B._acoes_do_glb(kv["esq"])
acoes += B._acoes_de_clipes([kv["clipe"]])
arm = arms[0]
info = {"anim": ANIM, "fatores": F, "taa": TAA, "filter_size": FILTER_SIZE}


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


# Mascara do rosto e cabelo (pesos dos ossos da cabeca)
CABECA = ("Head", "FacialBone", "L_Eye", "R_Eye")
for ob in malhas:
    idx = {ob.vertex_groups[n].index for n in CABECA if n in ob.vertex_groups}
    at = ob.data.attributes.get("rosto") or ob.data.attributes.new("rosto", "FLOAT", "POINT")
    vals = [sum(g.weight for g in v.groups if g.group in idx) for v in ob.data.vertices]
    at.data.foreach_set("value", vals)


# Materiais toon calibrados (3 valores limpos, borda dura em 4x com AA do EEVEE,
# marfim brilhante para bater o L* do heroi 2D e nao ficar escuro no shader da sala)
SOMBRA_CORPO = (0.64, 0.69, 0.86, 1.0)
MEIO_CORPO = (1.06, 1.05, 1.03, 1.0)
CLARO_CORPO = (1.22, 1.16, 1.04, 1.0)

SOMBRA_ROSTO = (0.86, 0.88, 0.96, 1.0)
MEIO_ROSTO = (1.08, 1.07, 1.05, 1.0)
CLARO_ROSTO = (1.20, 1.16, 1.08, 1.0)


def _monta_rampa(nodes, links, bw_out, c0, c1, c2, p1=0.14, p2=0.58):
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    el = ramp.color_ramp.elements
    el[0].position, el[0].color = 0.0, c0
    el[1].position, el[1].color = p1, c1
    e3 = el.new(p2)
    e3.color = c2
    links.new(bw_out, ramp.inputs[0])
    return ramp.outputs[0]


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

        r_corpo = _monta_rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO, 0.14, 0.58)
        if mascara and fonte is not None:
            r_rosto = _monta_rampa(nodes, links, bw.outputs[0], SOMBRA_ROSTO, MEIO_ROSTO, CLARO_ROSTO, 0.10, 0.62)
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


def descanso_dir(nome):
    b = arm.data.bones[nome]
    return (b.tail_local - b.head_local).normalized()


def guarda():
    upd()
    hip = arm.pose.bones["Hip"]
    hip.matrix = Matrix.Translation((0, 0, -0.025)) @ hip.matrix
    upd()
    # Tronco mais ereto que na rodada 2 e cabeca levemente erguida para os olhos lerem bem
    mira("Waist", (0.08, 0.0, 0.996))
    mira("Spine02", (0.04, -0.02, 0.999))
    mira("R_Upperarm", (0.08, -0.45, -0.89))
    mira("R_Forearm", (0.42, -0.45, -0.78))
    mira("R_Hand", (0.48, -0.42, -0.76))
    mira("L_Upperarm", (0.14, 0.24, -0.96))
    mira("L_Forearm", (0.78, 0.22, -0.42))
    mira("L_Hand", (0.84, 0.16, -0.35))
    mira("L_Thigh", (0.28, 0.26, -0.92))
    mira("L_Calf", (0.04, 0.18, -0.98))
    mira("L_Foot", descanso_dir("L_Foot") + Vector((0, 0.03, 0)))
    mira("R_Thigh", (-0.12, -0.30, -0.94))
    mira("R_Calf", (-0.24, -0.18, -0.95))
    mira("R_Foot", descanso_dir("R_Foot") + Vector((0, -0.04, 0)))
    # Levanta levemente o queixo para a franja nao cobrir os olhos na vista 30 graus
    mira("Head", descanso_dir("Head") + Vector((-0.18, 0.0, 0.12)))


PES = ("L_Foot", "L_ToeBase", "R_Foot", "R_ToeBase", "L_CalfTwist02", "R_CalfTwist02")


def pe_z():
    upd()
    zs = []
    for n in PES:
        pb = arm.pose.bones[n]
        zs += [pb.head.z, pb.tail.z]
    return min(zs)


def cabecas():
    upd()
    dg = bpy.context.evaluated_depsgraph_get()
    zt, zc, zmin = -1e9, 1e9, 1e9
    for ob in malhas:
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        at = me.attributes.get("rosto")
        vals = [0.0] * len(me.vertices)
        if at is not None:
            at.data.foreach_get("value", vals)
        for v, w in zip(me.vertices, vals):
            z = v.co.z
            zmin = min(zmin, z)
            if w > 0.6:
                zt = max(zt, z)
                zc = min(zc, z)
        ev.to_mesh_clear()
    return (zt - zmin) / max(zt - zc, 1e-6), zt - zmin


# --- espada mais legivel (lamina clara de aco-marfim, guarda de latao, ponta ciano) ---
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
m_lamina = novo_mat("espada_lamina", "9aa8c4")
m_latao = novo_mat("espada_latao", "c9962f")
m_ponta = novo_mat("espada_ponta", "3fe0e8", emite=True)

L = float(kv.get("lamina", "0.42"))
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
w0, w1, e = 0.030, 0.016, 0.015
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
pl, pw, pe = 0.088, 0.028, 0.007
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

B._por_acao(arms, None)
zera_pose()
punho()
upd()
pb = arm.pose.bones["R_Hand"]
bm_ = arm.matrix_world @ pb.matrix
meio = arm.matrix_world @ (pb.head + (pb.tail - pb.head) * 0.55)
dirc = (bm_.to_3x3().normalized() @ Vector((0, 0, 1))).normalized()
ybone = (bm_.to_3x3().normalized() @ Vector((0, 1, 0))).normalized()
zl = (ybone - dirc * ybone.dot(dirc)).normalized()
xl = dirc.cross(zl)
rot = Matrix((xl, dirc, zl)).transposed().to_4x4()
mw = Matrix.Translation(meio) @ rot
for ob in partes:
    ob.parent = arm
    ob.parent_type = "BONE"
    ob.parent_bone = "R_Hand"
    upd()
    ob.matrix_world = mw
upd()

sun_d = bpy.data.lights.new("sol", "SUN")
sun_d.energy = math.pi
sun_d.use_shadow = False
sun = bpy.data.objects.new("sol", sun_d)
sc.collection.objects.link(sun)
L_ = (cam.matrix_world.to_3x3() @ Vector(B.LUZ_DIR)).normalized()
sun.rotation_euler = L_.to_track_quat("Z", "Y").to_euler()
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0, 0, 0)

# --- descanso com a proporcao nova ---
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
upd()
info["cabecas_descanso"], _ = cabecas()
z_desc = pe_z()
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

# --- guarda para medir a escala ---
loc0 = arm.location.copy()
guarda()
desce = pe_z() - z_desc
arm.location = loc0 - Vector((0, 0, desce))
upd()
info["cabecas_guarda"], _ = cabecas()

if ANIM != "run":
    upd()
    pbh = arm.pose.bones["R_Hand"]
    meio = arm.matrix_world @ (pbh.head + (pbh.tail - pbh.head) * 0.55)
    esp_dir = [float(x) for x in kv.get("espada_dir", "0.35,-0.68,-0.62").split(",")]
    dirc = (arm.matrix_world.to_3x3().normalized() @ Vector(esp_dir)).normalized()
    up_ = Vector((0, 0, 1))
    xl = dirc.cross(up_).normalized()
    zl = xl.cross(dirc).normalized()
    mw = Matrix.Translation(meio) @ Matrix((xl, dirc, zl)).transposed().to_4x4()
    for ob in partes:
        ob.matrix_world = mw
    upd()

pivo.matrix_world = Matrix.Rotation(math.radians(45), 4, "Z") @ base
upd()
inv = cam.matrix_world.inverted()
ys = [(inv @ p).y for p in B._vertices_mundo(malhas)]
fator = ALTURA / ((max(ys) - min(ys)) / B.PX)
base = Matrix.Scale(fator, 4) @ base
info["fator"] = fator

todos = set(mats)
for ob in partes:
    todos |= {s.material for s in ob.material_slots if s.material}

quadros = []
if ANIM == "run":
    alvo = bpy.data.objects.new("alvo_espada", None)
    sc.collection.objects.link(alvo)
    alvo.parent = arm
    alvo.location = Vector([float(x) for x in kv.get("espada_alvo", "-0.65,-0.48,0.02").split(",")])
    for ob in partes:
        ct = ob.constraints.new("DAMPED_TRACK")
        ct.target = alvo
        ct.track_axis = "TRACK_Y"
        ct.influence = float(kv.get("espada_forca", "0.85"))
    zera_pose()
    punho()
    arm.location = loc0
    B._por_acao(arms, run)
    f0, f1 = run.frame_range

    def inclinacao():
        tot = 0.0
        for k in range(NQ):
            t = f0 + (f1 - f0) * k / NQ
            sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
            upd()
            v = arm.pose.bones["Head"].head - arm.pose.bones["Hip"].head
            tot += math.atan2(v.x, v.z)
        return tot / NQ

    antes = inclinacao()
    info["inclinacao_antes_graus"] = math.degrees(antes)
    if ERETO > 0:
        wb = arm.data.bones["Waist"]
        eixo_l = (wb.matrix_local.to_3x3().inverted() @ Vector((0, 1, 0))).normalized()
        c = Quaternion(eixo_l, -ERETO * antes)
        fcs = sorted(
            [fc for fc in curvas(run) if fc.data_path == 'pose.bones["Waist"].rotation_quaternion'],
            key=lambda fc: fc.array_index,
        )
        if len(fcs) == 4:
            for i in range(len(fcs[0].keyframe_points)):
                qv = Quaternion([fcs[j].keyframe_points[i].co.y for j in range(4)])
                q2 = c @ qv
                for j in range(4):
                    kp = fcs[j].keyframe_points[i]
                    dlt = q2[j] - kp.co.y
                    kp.co.y += dlt
                    kp.handle_left.y += dlt
                    kp.handle_right.y += dlt
            for fc in fcs:
                fc.update()
        info["inclinacao_depois_graus"] = math.degrees(inclinacao())

    # Levanta um pouco a cabeca na corrida para o rosto aparecer
    hb = arm.data.bones["Head"]
    eixo_h = (hb.matrix_local.to_3x3().inverted() @ Vector((0, 1, 0))).normalized()
    ch = Quaternion(eixo_h, math.radians(-14.0))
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

    sc.frame_set(int(f0)); upd(); h0 = arm.pose.bones["Hip"].head.copy()
    sc.frame_set(int(f1)); upd(); h1 = arm.pose.bones["Hip"].head.copy()
    dv = Vector((h1.x - h0.x, h1.y - h0.y, 0))
    soma = Vector((0, 0, 0))
    zmin_ciclo = 1e9
    for k in range(NQ):
        t = f0 + (f1 - f0) * k / NQ
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        h = arm.pose.bones["Hip"].head
        soma += Vector((h.x, h.y, 0)) - dv * ((t - f0) / (f1 - f0))
        zmin_ciclo = min(zmin_ciclo, pe_z())
    r = arm.data.bones["Hip"].head_local
    centro = soma / NQ - Vector((r.x, r.y, 0))
    desce_run = zmin_ciclo - z_desc
    info["desce_corrida"] = desce_run
    for k in range(NQ):
        t = f0 + (f1 - f0) * k / NQ
        quadros.append((t, loc0 - dv * ((t - f0) / max(f1 - f0, 1e-6)) - centro - Vector((0, 0, desce_run))))
else:
    quadros.append((1.0, arm.location.copy()))

os.makedirs(SAIDA, exist_ok=True)
for d in DIRS:
    nome_d, _, giro = d.partition("@")
    pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES[nome_d] + float(giro or 0)), 4, "Z") @ base
    for k, (t, loc) in enumerate(quadros):
        arm.location = loc
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        # Passada 1: toon COM anti-aliasing real (TAA + filter_size=1.5)
        B._passada(todos, "toon")
        sc.view_settings.view_transform = "Standard"
        sc.render.filter_size = FILTER_SIZE
        sc.eevee.taa_render_samples = TAA
        sc.render.filepath = os.path.join(SAIDA, "%s_%s_%02d_toon.png" % (ANIM, nome_d, k))
        bpy.ops.render.render(write_still=True)

        # Passada 2: normal suave (para relevo das lanternas no jogo)
        B._passada(todos, "nor")
        sc.view_settings.view_transform = "Raw"
        sc.render.filter_size = 1.0
        sc.eevee.taa_render_samples = 8
        sc.render.filepath = os.path.join(SAIDA, "%s_%s_%02d_nor.png" % (ANIM, nome_d, k))
        bpy.ops.render.render(write_still=True)

        # Passada 3: profundidade 16-bit (filter_size=0 e TAA=1 para nao corromper R+G/255)
        B._passada(todos, "prof")
        sc.view_settings.view_transform = "Raw"
        sc.render.filter_size = 0.0
        sc.eevee.taa_render_samples = 1
        sc.render.filepath = os.path.join(SAIDA, "%s_%s_%02d_prof.png" % (ANIM, nome_d, k))
        bpy.ops.render.render(write_still=True)

with open(os.path.join(SAIDA, "info_%s.json" % ANIM), "w", encoding="utf-8") as fh:
    json.dump(info, fh, indent=1)
print("R3_RENDER_OK", ANIM, DIRS, len(quadros))
