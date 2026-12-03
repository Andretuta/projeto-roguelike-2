"""toon_blender3.py - heroi do Tripo, rodada 2 (sem janela, so Blender).

[2] Artista Tecnico, 01/12/2026, pedido do chefe 312e84e4. Mesmo enquadramento da
ferramenta tools/blender/boneco_3d_para_tiras.py (camera 2:1, quadro 256, pivo
128,224). Novidades sobre o toon_blender2.py:
  - PROPORCAO: escala nos ossos (heranca de escala NONE em todos, cada osso com a
    sua escala; a posicao dos filhos segue a do pai): cabeca maior, tronco, pernas
    e bracos mais curtos, maos e botas maiores. Mede quantas cabecas da.
  - POSE DE GUARDA feita a mao (anim=guarda): cada osso "mira" uma direcao no
    espaco da armadura (frente +X, esquerda +Y, cima +Z).
  - PUNHO FECHADO: as curvas dos dedos saem da acao e os dedos dobram.
  - CORRIDA MAIS ERETA (ereto=fracao): a inclinacao media do tronco (quadril ->
    cabeca) e corrigida no osso Waist, nas chaves da acao.
  - TRACO: render em ss x (1024) para reduzir depois; contorno por casco
    invertido; 3 valores so no corpo; rosto e cabelo (pesos de Head/FacialBone/
    olhos) com a textura limpa. estilo=cru: a mesma luz em degrade, sem casco.
  - ALTURA: a figura na guarda (sem espada) mede `altura` px em se; a corrida usa
    a mesma escala.

chave=valor depois do --:
  ferr esq clipe saida dirs=se quadros=8 anim=guarda|run ss=4 casco=1.5
  estilo=toon|cru rosto=1 prop=1 punho=1 ereto=0.6 altura=146 lamina=0.34 eixo=Z
  cabeca=1.65 tronco=0.85 perna=0.78 braco=0.85 mao=1.25 pe=1.25
  dedo_eixo=X dedo_ang=70 interp=Linear
"""
import sys, os, math, json
kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector, Quaternion  # noqa: E402

SAIDA = kv["saida"]
DIRS = kv.get("dirs", "se").split(",")
NQ = int(kv.get("quadros", "8"))
ANIM = kv.get("anim", "guarda")
SS = int(kv.get("ss", "4"))
CASCO_PX = float(kv.get("casco", "1.5"))
ESTILO = kv.get("estilo", "toon")
ROSTO = kv.get("rosto", "1") == "1"
PROP = kv.get("prop", "1") == "1"
PUNHO = kv.get("punho", "1") == "1"
ERETO = float(kv.get("ereto", "0.6"))
ALTURA = float(kv.get("altura", "146"))
INTERP = kv.get("interp", "Linear")
EIXO = kv.get("eixo", "Z")
F = {k: float(kv.get(k, v)) for k, v in (("cabeca", 1.65), ("tronco", 0.85), ("perna", 0.78),
                                          ("braco", 0.85), ("mao", 1.25), ("pe", 1.25))}
DEDO_EIXO = kv.get("dedo_eixo", "X")
DEDO_ANG = math.radians(float(kv.get("dedo_ang", "70")))
if ESTILO == "cru":
    CASCO_PX = 0.0

q = 256
sc = B._cena(q, SS)
cam = B._camera(sc, q, (128.0, 224.0))
pivo, arms, malhas, acoes = B._acoes_do_glb(kv["esq"])
acoes += B._acoes_de_clipes([kv["clipe"]])
arm = arms[0]
info = {"anim": ANIM, "estilo": ESTILO, "fatores": F}


def upd():
    bpy.context.view_layer.update()


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    return tuple(srgb_lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1.0,)


TINTA = hexlin("0b0c16")
luz = [srgb_lin(v / 255) for v in B.LUZ_COR]
amb = [srgb_lin(v / 255) for v in B.SOMBRA_COR]
sombra = [0.55 * (0.45 + 0.55 * a / max(amb)) for a in amb]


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


# --- mascara do rosto e cabelo (pesos dos ossos da cabeca) ------------------------
CABECA = ("Head", "FacialBone", "L_Eye", "R_Eye")
for ob in malhas:
    idx = {ob.vertex_groups[n].index for n in CABECA if n in ob.vertex_groups}
    at = ob.data.attributes.get("rosto") or ob.data.attributes.new("rosto", "FLOAT", "POINT")
    vals = [sum(g.weight for g in v.groups if g.group in idx) for v in ob.data.vertices]
    at.data.foreach_set("value", vals)


def toon(m, fonte=None, cor=None, emite=False, mascara=False):
    m.use_nodes = True
    nt = m.node_tree
    nodes, links = nt.nodes, nt.links
    bsdf = [n for n in nodes if n.type == "BSDF_PRINCIPLED"]
    if bsdf and fonte is None and bsdf[0].inputs["Base Color"].is_linked:
        fonte = bsdf[0].inputs["Base Color"].links[0].from_socket
    for n in nodes:
        if n.type == "TEX_IMAGE":
            n.interpolation = INTERP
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
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.interpolation = "LINEAR" if ESTILO == "cru" else "CONSTANT"
        el = ramp.color_ramp.elements
        el[0].position, el[0].color = 0.0, sombra + [1.0]
        el[1].position, el[1].color = 0.12, (1, 1, 1, 1)
        e3 = el.new(0.62)
        e3.color = luz + [1.0]
        links.new(bw.outputs[0], ramp.inputs[0])
        mul = nodes.new("ShaderNodeMix")
        mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
        mul.inputs[0].default_value = 1.0
        if fonte is not None:
            links.new(fonte, mul.inputs[6])
        else:
            mul.inputs[6].default_value = cor
        links.new(ramp.outputs[0], mul.inputs[7])
        final = mul.outputs[2]
        if mascara and ROSTO and fonte is not None:
            at = nodes.new("ShaderNodeAttribute")
            at.attribute_type = "GEOMETRY"
            at.attribute_name = "rosto"
            gt = nodes.new("ShaderNodeMath")
            gt.operation = "GREATER_THAN"
            gt.inputs[1].default_value = 0.5
            links.new(at.outputs["Fac"], gt.inputs[0])
            mix = nodes.new("ShaderNodeMix")
            mix.data_type, mix.blend_type = "RGBA", "MIX"
            links.new(gt.outputs[0], mix.inputs[0])
            links.new(final, mix.inputs[6])
            links.new(fonte, mix.inputs[7])
            final = mix.outputs[2]
        links.new(final, em.inputs[0])
    outs = [n for n in nodes if n.type == "OUTPUT_MATERIAL"]
    out = outs[0] if outs else nodes.new("ShaderNodeOutputMaterial")
    links.new(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = False
    B._saidas_de_passada(m)
    out.name = "passada_toon"


mats = {s.material for o in malhas for s in o.material_slots if s.material}
for m in mats:
    toon(m, mascara=True)

# --- proporcao: escala por osso -----------------------------------------------------
DEDOS = ("Index", "Mid", "Ring", "Pinky", "Thumb")


def escala_de(nome):
    c = F["cabeca"]
    if nome in CABECA:
        return (c, c, c)
    if nome.startswith("NeckTwist"):
        return (1.1, 0.6, 1.1)
    if nome in ("Waist", "Spine01", "Spine02"):
        return (1.05, F["tronco"], 1.05)
    if any(k in nome for k in ("Thigh", "Calf", "KneeShareBone")):
        return (1.1, F["perna"], 1.1)
    if nome.endswith("Foot") or nome.endswith("ToeBase"):
        return (F["pe"],) * 3
    if any(k in nome for k in ("Upperarm", "Forearm", "ElbowShareBone")):
        return (1.1, F["braco"], 1.1)
    if nome.endswith("Hand") or any(k in nome for k in DEDOS):
        return (F["mao"],) * 3
    if "Clavicle" in nome:
        return (1.0, 0.9, 1.0)
    return (1.0, 1.0, 1.0)


if PROP:
    for b in arm.data.bones:
        b.inherit_scale = "NONE"


def zera_pose():
    for b in arm.pose.bones:
        b.location = (0, 0, 0)
        b.rotation_quaternion = (1, 0, 0, 0)
        b.scale = escala_de(b.name) if PROP else (1, 1, 1)


def punho():
    if not PUNHO:
        return
    eixo = {"X": Vector((1, 0, 0)), "-X": Vector((-1, 0, 0)), "Z": Vector((0, 0, 1)), "-Z": Vector((0, 0, -1))}[DEDO_EIXO]
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            ang = DEDO_ANG * (0.45 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.0))
            sinal = float(kv.get("dedo_l", "-1")) if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


# curvas dos dedos saem da corrida (punho fechado fica parado)
run = [a for a in acoes if a.name == "run"][0]
if PUNHO:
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
    hip.matrix = Matrix.Translation((0, 0, -float(kv.get("agacha", "0.035")))) @ hip.matrix
    upd()
    mira("Waist", (0.16, 0.0, 0.99))
    mira("Spine02", (0.10, -0.03, 0.99))
    # braco da espada (direito, -Y): para baixo e para fora
    mira("R_Upperarm", (0.05, -0.42, -0.90))
    mira("R_Forearm", (0.38, -0.42, -0.82))
    mira("R_Hand", (0.45, -0.40, -0.80))
    # braco esquerdo: junto do corpo, antebraco para a frente (guarda)
    mira("L_Upperarm", (0.12, 0.22, -0.97))
    mira("L_Forearm", (0.80, 0.18, -0.40))
    mira("L_Hand", (0.85, 0.12, -0.35))
    # pernas abertas: esquerda a frente, direita atras, joelhos dobrados
    mira("L_Thigh", (0.30, 0.30, -0.90))
    mira("L_Calf", (0.02, 0.20, -0.98))
    mira("L_Foot", descanso_dir("L_Foot") + Vector((0, 0.03, 0)))
    mira("R_Thigh", (-0.14, -0.34, -0.93))
    mira("R_Calf", (-0.28, -0.20, -0.94))
    mira("R_Foot", descanso_dir("R_Foot") + Vector((0, -0.05, 0)))
    mira("Head", descanso_dir("Head") + Vector((0.0, 0.0, float(kv.get("cabeca_z", "0.0")))))


PES = ("L_Foot", "L_ToeBase", "R_Foot", "R_ToeBase", "L_CalfTwist02", "R_CalfTwist02")


def pe_z():
    upd()
    zs = []
    for n in PES:
        pb = arm.pose.bones[n]
        zs += [pb.head.z, pb.tail.z]
    return min(zs)


def cabecas():
    """Altura total / altura da cabeca (do queixo ao topo), malha avaliada."""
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


# --- espada (a mesma da rodada 1), presa ao R_Hand ---------------------------------
partes = []
import bmesh  # noqa: E402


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


m_cabo = novo_mat("espada_cabo", "4a2f1e")
m_lamina = novo_mat("espada_lamina", "2e3550")
m_ouro = novo_mat("espada_ouro", "c9962f")
m_ponta = novo_mat("espada_ponta", "3fe0e8", emite=True)
L = float(kv.get("lamina", "0.34"))
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.011, radius2=0.011, depth=0.085,
                      matrix=Matrix.Rotation(math.radians(-90), 4, "X"))
obj("espada_cabo", bm, m_cabo)
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=0.026, radius2=0.026, depth=0.012,
                      matrix=Matrix.Translation((0, 0.048, 0)) @ Matrix.Rotation(math.radians(-90), 4, "X"))
obj("espada_guarda", bm, m_ouro)
bm = bmesh.new()
y0, y1 = 0.054, 0.054 + L
LG = float(kv.get("lamina_larg", "1.0"))
w0, w1, e = 0.015 * LG, 0.006 * LG, 0.004
vs = [bm.verts.new(v) for v in [(-w0, y0, -e), (w0, y0, -e), (w1, y1, -e), (-w1, y1, -e),
                                 (-w0, y0, e), (w0, y0, e), (w1, y1, e), (-w1, y1, e)]]
for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
    bm.faces.new([vs[i] for i in f])
obj("espada_lamina", bm, m_lamina)
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.022, radius2=0.022, depth=0.008,
                      matrix=Matrix.Translation((0, y0 + 0.25 * L, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "Y"))
obj("espada_anel", bm, m_ouro)
bm = bmesh.new()
pl, pw, pe = 0.075, 0.024, 0.005
c0 = bm.verts.new((0, y1 - 0.005, 0)); c1 = bm.verts.new((pw, y1 + pl * 0.45, 0))
c2 = bm.verts.new((0, y1 + pl, 0)); c3 = bm.verts.new((-pw, y1 + pl * 0.45, 0))
tf = bm.verts.new((0, y1 + pl * 0.45, pe)); tb = bm.verts.new((0, y1 + pl * 0.45, -pe))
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
eixos = {"X": Vector((1, 0, 0)), "-X": Vector((-1, 0, 0)), "Z": Vector((0, 0, 1)), "-Z": Vector((0, 0, -1))}
dirc = (bm_.to_3x3().normalized() @ eixos[EIXO]).normalized()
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

# --- descanso com a proporcao nova: chao e centro dos pes ---------------------------
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
upd()
info["cabecas_descanso"], _ = cabecas()
z_desc = pe_z()
pts = B._vertices_mundo(malhas)
zmin = min(p.z for p in pts); zmax = max(p.z for p in pts)
pe_ = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
pivo.location = (-(min(p.x for p in pe_) + max(p.x for p in pe_)) / 2, -(min(p.y for p in pe_) + max(p.y for p in pe_)) / 2, -zmin)
upd()
base = pivo.matrix_world.copy()

# --- guarda: mede a escala (altura px em se) ----------------------------------------
loc0 = arm.location.copy()
guarda()
desce = pe_z() - z_desc
arm.location = loc0 - Vector((0, 0, desce))
upd()
info["cabecas_guarda"], _ = cabecas()
if ANIM != "run" and kv.get("espada_dir"):
    # a espada da guarda aponta para onde se pede (espaco da armadura)
    upd()
    pbh = arm.pose.bones["R_Hand"]
    meio = arm.matrix_world @ (pbh.head + (pbh.tail - pbh.head) * 0.55)
    dirc = (arm.matrix_world.to_3x3().normalized() @ Vector([float(x) for x in kv["espada_dir"].split(",")])).normalized()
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

if CASCO_PX > 0:
    tinta = bpy.data.materials.new("tinta_casco")
    tinta.use_nodes = True
    nt = tinta.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    e_ = nt.nodes.new("ShaderNodeEmission"); e_.inputs[0].default_value = TINTA
    o_ = nt.nodes.new("ShaderNodeOutputMaterial"); o_.name = "passada_toon"
    nt.links.new(e_.outputs[0], o_.inputs["Surface"])
    tinta.use_backface_culling = True
    for ob in malhas + partes:
        ob.data.materials.append(tinta)
        sol = ob.modifiers.new("casco", "SOLIDIFY")
        sol.thickness = -CASCO_PX * B.PX / fator * (1.0 if ob in malhas else 0.6)
        sol.use_flip_normals = True
        sol.use_rim = False
        sol.material_offset = len(ob.data.materials) - 1

todos = set(mats)
for ob in partes:
    todos |= {s.material for s in ob.material_slots if s.material}
if CASCO_PX > 0:
    todos.add(tinta)

# --- corrida: tronco mais ereto, chao e deriva ---------------------------------------
quadros = []
if ANIM == "run" and kv.get("espada_alvo"):
    # a espada da corrida mira um ponto atras e abaixo (preso a armadura), com a
    # forca `espada_forca`: sobra um pouco do balanco do braco, sem a lamina girar
    alvo = bpy.data.objects.new("alvo_espada", None)
    sc.collection.objects.link(alvo)
    alvo.parent = arm
    alvo.location = Vector([float(x) for x in kv["espada_alvo"].split(",")])
    for ob in partes:
        ct = ob.constraints.new("DAMPED_TRACK")
        ct.target = alvo
        ct.track_axis = "TRACK_Y"
        ct.influence = float(kv.get("espada_forca", "0.8"))
    info["espada_alvo"] = kv["espada_alvo"]
if ANIM == "run":
    zera_pose()
    punho()
    arm.location = loc0
    B._por_acao(arms, run)
    f0, f1 = run.frame_range

    def inclinacao():
        tot = 0.0
        for k in range(NQ):
            t = f0 + (f1 - f0) * k / NQ
            sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t)); upd()
            v = arm.pose.bones["Head"].head - arm.pose.bones["Hip"].head
            tot += math.atan2(v.x, v.z)
        return tot / NQ

    antes = inclinacao()
    info["inclinacao_antes_graus"] = math.degrees(antes)
    if ERETO > 0:
        wb = arm.data.bones["Waist"]
        eixo_l = (wb.matrix_local.to_3x3().inverted() @ Vector((0, 1, 0))).normalized()
        c = Quaternion(eixo_l, -ERETO * antes)
        fcs = sorted([fc for fc in curvas(run) if fc.data_path == 'pose.bones["Waist"].rotation_quaternion'],
                     key=lambda fc: fc.array_index)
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
    sc.frame_set(int(f0)); upd(); h0 = arm.pose.bones["Hip"].head.copy()
    sc.frame_set(int(f1)); upd(); h1 = arm.pose.bones["Hip"].head.copy()
    dv = Vector((h1.x - h0.x, h1.y - h0.y, 0))
    soma = Vector((0, 0, 0))
    zmin_ciclo = 1e9
    for k in range(NQ):
        t = f0 + (f1 - f0) * k / NQ
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t)); upd()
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
        B._passada(todos, "toon")
        sc.view_settings.view_transform = "Standard"
        sc.render.filepath = os.path.join(SAIDA, "%s_%s_%s_%02d.png" % (ESTILO, ANIM, d, k))
        bpy.ops.render.render(write_still=True)
with open(os.path.join(SAIDA, "info_%s_%s.json" % (ESTILO, ANIM)), "w") as fh:
    json.dump(info, fh, indent=1)
print("TOON3_OK", json.dumps(info))
