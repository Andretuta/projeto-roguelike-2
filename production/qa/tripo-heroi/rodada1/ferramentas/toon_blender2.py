"""toon_blender2.py - heroi do Tripo em toon por material no Blender (sem janela).

Rodada 1 do herói 3D ([2] Artista Tecnico, 01/12/2026). Mesmo enquadramento da
ferramenta tools/blender/boneco_3d_para_tiras.py (camera 2:1, quadro 256, pivo
128,224, altura 144 px na pose de descanso, direcao se), importando as funcoes
dela. Diferenca: a luz e feita no proprio material (Diffuse -> Shader to RGB ->
ColorRamp constante de 3 valores x textura), render direto a 1x, e ainda uma
passada de normal (camera, OpenGL) para o mapa _n.

Opcoes (chave=valor depois do --):
  ferr=<tools/blender> esq=<glb com esqueleto> clipe=<glb so animacao> saida=<pasta>
  dirs=se,ne quadros=8 interp=Closest claro=1.0 casco=0 (px; 0 = sem casco)
  espada=1 eixo=X (eixo do osso R_Hand ao longo do cabo) anim=run|-
"""
import sys, os, math
kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

SAIDA = kv["saida"]
DIRS = kv.get("dirs", "se,ne").split(",")
NQ = int(kv.get("quadros", "8"))
INTERP = kv.get("interp", "Closest")
CLARO = float(kv.get("claro", "1.0"))
CASCO_PX = float(kv.get("casco", "0"))
ESPADA = kv.get("espada", "1") == "1"
EIXO = kv.get("eixo", "X")
ANIM = kv.get("anim", "run")

q = 256
sc = B._cena(q, 1)
cam = B._camera(sc, q, (128.0, 224.0))
pivo, arms, malhas, acoes = B._acoes_do_glb(kv["esq"])
if kv.get("clipe"):
    acoes += B._acoes_de_clipes([kv["clipe"]])
arm = arms[0]


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexlin(h):
    return tuple(srgb_lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1.0,)


TINTA = hexlin("0b0c16")
luz = [srgb_lin(v / 255) for v in B.LUZ_COR]
amb = [srgb_lin(v / 255) for v in B.SOMBRA_COR]
sombra = [0.55 * (0.45 + 0.55 * a / max(amb)) for a in amb]
claro = [CLARO * v for v in luz]


def toon(m, fonte=None, cor=None, emite=False):
    """Material toon: 3 valores de luz com borda dura vezes a cor da superficie."""
    m.use_nodes = True
    nt = m.node_tree
    nodes, links = nt.nodes, nt.links
    bsdf = [n for n in nodes if n.type == "BSDF_PRINCIPLED"]
    if bsdf and fonte is None and bsdf[0].inputs["Base Color"].is_linked:
        fonte = bsdf[0].inputs["Base Color"].links[0].from_socket
    if cor is not None and bsdf:
        bsdf[0].inputs["Base Color"].default_value = cor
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
        ramp.color_ramp.interpolation = "CONSTANT"
        el = ramp.color_ramp.elements
        el[0].position, el[0].color = 0.0, sombra + [1.0]
        el[1].position, el[1].color = 0.12, (1, 1, 1, 1)
        e3 = el.new(0.62)
        e3.color = claro + [1.0]
        links.new(bw.outputs[0], ramp.inputs[0])
        mul = nodes.new("ShaderNodeMix")
        mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
        mul.inputs[0].default_value = 1.0
        if fonte is not None:
            links.new(fonte, mul.inputs[6])
        else:
            mul.inputs[6].default_value = cor
        links.new(ramp.outputs[0], mul.inputs[7])
        links.new(mul.outputs[2], em.inputs[0])
    outs = [n for n in nodes if n.type == "OUTPUT_MATERIAL"]
    out = outs[0] if outs else nodes.new("ShaderNodeOutputMaterial")
    links.new(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = False
    # passadas de normal (e cor/prof, nao usadas) da ferramenta; a toon vira "passada_toon"
    B._saidas_de_passada(m)
    out.name = "passada_toon"


mats = {s.material for o in malhas for s in o.material_slots if s.material}
for m in mats:
    toon(m)

# --- espada: ponteiro de relogio, ponta ciano, presa ao osso R_Hand ------------------
partes = []
if ESPADA:
    import bmesh

    def novo_mat(nome, hexcor, emite=False):
        m = bpy.data.materials.new(nome)
        m.use_nodes = True
        toon(m, cor=hexlin(hexcor), emite=emite)
        return m

    m_cabo = novo_mat("espada_cabo", "4a2f1e")
    m_lamina = novo_mat("espada_lamina", "2e3550")
    m_ouro = novo_mat("espada_ouro", "c9962f")
    m_ponta = novo_mat("espada_ponta", "3fe0e8", emite=True)

    def obj(nome, bm, mat):
        me = bpy.data.meshes.new(nome)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat)
        ob = bpy.data.objects.new(nome, me)
        sc.collection.objects.link(ob)
        partes.append(ob)
        return ob

    # comprimentos em unidades do modelo (o boneco tem ~1,0 de altura)
    L = float(kv.get("lamina", "0.46"))  # lamina, do guarda-mao a base da ponta
    # cabo: cilindro ao longo de +Y local (depois girado para o eixo do osso)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.011, radius2=0.011, depth=0.085,
                          matrix=Matrix.Translation((0, -0.0, 0)) @ Matrix.Rotation(math.radians(-90), 4, "X"))
    obj("espada_cabo", bm, m_cabo)
    # guarda: disco de engrenagem simples (8 lados) no fim do cabo
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=0.026, radius2=0.026, depth=0.012,
                          matrix=Matrix.Translation((0, 0.048, 0)) @ Matrix.Rotation(math.radians(-90), 4, "X"))
    obj("espada_guarda", bm, m_ouro)
    # lamina: ponteiro achatado que afina (largura 0,022 -> 0,008), espessura 0,006
    bm = bmesh.new()
    y0, y1 = 0.054, 0.054 + L
    w0, w1, e = 0.015, 0.006, 0.004
    vs = [bm.verts.new(v) for v in [(-w0, y0, -e), (w0, y0, -e), (w1, y1, -e), (-w1, y1, -e),
                                     (-w0, y0, e), (w0, y0, e), (w1, y1, e), (-w1, y1, e)]]
    for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
        bm.faces.new([vs[i] for i in f])
    obj("espada_lamina", bm, m_lamina)
    # o anel do contrapeso do ponteiro (ouro), a 1/4 da lamina
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.022, radius2=0.022, depth=0.008,
                          matrix=Matrix.Translation((0, y0 + 0.25 * L, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "Y"))
    obj("espada_anel", bm, m_ouro)
    # ponta ciano: losango achatado
    bm = bmesh.new()
    pl, pw, pe = 0.075, 0.024, 0.005
    c0 = bm.verts.new((0, y1 - 0.005, 0)); c1 = bm.verts.new((pw, y1 + pl * 0.45, 0))
    c2 = bm.verts.new((0, y1 + pl, 0)); c3 = bm.verts.new((-pw, y1 + pl * 0.45, 0))
    tf = bm.verts.new((0, y1 + pl * 0.45, pe)); tb = bm.verts.new((0, y1 + pl * 0.45, -pe))
    for a_, b_ in ((c0, c1), (c1, c2), (c2, c3), (c3, c0)):
        bm.faces.new((a_, b_, tf))
        bm.faces.new((b_, a_, tb))
    obj("espada_ponta", bm, m_ponta)

    # prende ao osso: a origem da espada (meio do cabo) no meio da mao, cabo ao longo
    # do eixo EIXO do osso, na pose de descanso
    B._por_acao(arms, None)
    bpy.context.view_layer.update()
    pb = arm.pose.bones["R_Hand"]
    bm_ = arm.matrix_world @ pb.matrix
    meio = arm.matrix_world @ (pb.head + (pb.tail - pb.head) * 0.55)
    eixos = {"X": Vector((1, 0, 0)), "-X": Vector((-1, 0, 0)), "Z": Vector((0, 0, 1)), "-Z": Vector((0, 0, -1))}
    dirc = (bm_.to_3x3() @ eixos[EIXO]).normalized()
    ybone = (bm_.to_3x3() @ Vector((0, 1, 0))).normalized()
    # base ortonormal: Y local da espada = dirc; Z local ~ ao longo dos dedos
    zl = (ybone - dirc * ybone.dot(dirc)).normalized()
    xl = dirc.cross(zl)
    rot = Matrix((xl, dirc, zl)).transposed().to_4x4()
    mw = Matrix.Translation(meio) @ rot
    for ob in partes:
        ob.parent = arm
        ob.parent_type = "BONE"
        ob.parent_bone = "R_Hand"
        bpy.context.view_layer.update()
        ob.matrix_world = mw
    bpy.context.view_layer.update()

sun_d = bpy.data.lights.new("sol", "SUN")
sun_d.energy = math.pi
sun_d.use_shadow = False
sun = bpy.data.objects.new("sol", sun_d)
sc.collection.objects.link(sun)
L_ = (cam.matrix_world.to_3x3() @ Vector(B.LUZ_DIR)).normalized()
sun.rotation_euler = L_.to_track_quat("Z", "Y").to_euler()
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0, 0, 0)

# --- escala e pivo (descanso, direcao se), so o corpo entra na medida -------------
B._por_acao(arms, None)
for b in arm.pose.bones:
    b.location = (0, 0, 0); b.rotation_quaternion = (1, 0, 0, 0); b.scale = (1, 1, 1)
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
bpy.context.view_layer.update()
pts = B._vertices_mundo(malhas)
zmin = min(p.z for p in pts); zmax = max(p.z for p in pts)
pe_ = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
pivo.location = (-(min(p.x for p in pe_) + max(p.x for p in pe_)) / 2, -(min(p.y for p in pe_) + max(p.y for p in pe_)) / 2, -zmin)
bpy.context.view_layer.update()
base = pivo.matrix_world.copy()
pivo.matrix_world = Matrix.Rotation(math.radians(45), 4, "Z") @ base
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
ys = [(inv @ p).y for p in B._vertices_mundo(malhas)]
fator = 144.0 / ((max(ys) - min(ys)) / B.PX)
base = Matrix.Scale(fator, 4) @ base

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
    for ob in malhas:
        ob.data.materials.append(tinta)
        sol = ob.modifiers.new("casco", "SOLIDIFY")
        sol.thickness = -CASCO_PX * B.PX / fator
        sol.use_flip_normals = True
        sol.use_rim = False
        sol.material_offset = len(ob.data.materials) - 1

todos = set(mats)
for ob in partes:
    todos |= {s.material for s in ob.material_slots if s.material}

# --- animacao e deriva ----------------------------------------------------------
loc0 = arm.location.copy()
if ANIM != "-":
    acao = [a for a in acoes if a.name == ANIM][0]
    B._por_acao(arms, acao)
    f0, f1 = acao.frame_range
    sc.frame_set(int(f0)); bpy.context.view_layer.update(); h0 = arm.pose.bones["Hip"].head.copy()
    sc.frame_set(int(f1)); bpy.context.view_layer.update(); h1 = arm.pose.bones["Hip"].head.copy()
    dv = Vector((h1.x - h0.x, h1.y - h0.y, 0))
    soma = Vector((0, 0, 0))
    for k in range(NQ):
        t = f0 + (f1 - f0) * k / NQ
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t)); bpy.context.view_layer.update()
        h = arm.pose.bones["Hip"].head
        soma += Vector((h.x, h.y, 0)) - dv * ((t - f0) / (f1 - f0))
    r = arm.data.bones["Hip"].head_local
    centro = soma / NQ - Vector((r.x, r.y, 0))
else:
    f0 = f1 = 1.0
    dv = centro = Vector((0, 0, 0))
    NQ = 1

os.makedirs(SAIDA, exist_ok=True)
for d in DIRS:
    pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES[d]), 4, "Z") @ base
    for k in range(NQ):
        t = f0 + (f1 - f0) * k / NQ
        arm.location = loc0 - dv * ((t - f0) / max(f1 - f0, 1e-6)) - centro
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        for passada, vista in (("toon", "Standard"), ("nor", "Raw")):
            B._passada(todos, passada)
            sc.view_settings.view_transform = vista
            sc.render.filepath = os.path.join(SAIDA, "%s_%s_%02d.png" % (passada, d, k))
            bpy.ops.render.render(write_still=True)
print("TOON2_OK", fator)
