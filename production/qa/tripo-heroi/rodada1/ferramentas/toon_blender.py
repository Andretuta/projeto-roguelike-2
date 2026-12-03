"""Teste do caminho "simples" pedido pelo chefe: toon por material no Blender
(3 valores com borda dura por ColorRamp constante) + contorno por casco
invertido (Solidify com normais viradas) ou por Freestyle. Render direto a 1x
(256), sem acabamento em Python. Mesma camera, escala e pivo da ferramenta
tools/blender/boneco_3d_para_tiras.py (importa as funcoes dela).

blender -b --factory-startup --python toon_blender.py -- <ferramenta_dir> <esqueleto.glb> <clipe.glb> <saida_dir> <modo: casco|freestyle> <direcoes> <quadros>
"""
import sys, os, math
argv = sys.argv[sys.argv.index("--") + 1:]
ferr, esq, clipe, saida, modo, dirs, nq = argv[:7]
INTERP = argv[7] if len(argv) > 7 else "Closest"
CLARO = float(argv[8]) if len(argv) > 8 else 1.15
CASCO_PX = float(argv[9]) if len(argv) > 9 else 1.5
sys.path.insert(0, ferr)
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

q, ss = 256, 1
pv = (128.0, 224.0)
sc = B._cena(q, ss)
cam = B._camera(sc, q, pv)
pivo, arms, malhas, acoes = B._acoes_do_glb(esq)
acoes += B._acoes_de_clipes([clipe])
run = [a for a in acoes if a.name == "run"][0]

# --- material toon -------------------------------------------------------------
def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
TINTA = (srgb_lin(11 / 255), srgb_lin(12 / 255), srgb_lin(22 / 255), 1.0)  # linear
luz = [srgb_lin(v / 255) for v in B.LUZ_COR]
amb = [srgb_lin(v / 255) for v in B.SOMBRA_COR]
mamb = max(amb)
sombra = [0.55 * (0.45 + 0.55 * a / mamb) for a in amb]
claro = [CLARO * v for v in luz]
for m in {s.material for o in malhas for s in o.material_slots if s.material}:
    nt = m.node_tree
    nodes, links = nt.nodes, nt.links
    bsdf = [n for n in nodes if n.type == "BSDF_PRINCIPLED"][0]
    tex = bsdf.inputs["Base Color"].links[0].from_socket
    for n in nodes:
        if n.type == "TEX_IMAGE":
            n.interpolation = INTERP
    dif = nodes.new("ShaderNodeBsdfDiffuse")
    dif.inputs["Color"].default_value = (1, 1, 1, 1)
    s2r = nodes.new("ShaderNodeShaderToRGB")
    links.new(dif.outputs[0], s2r.inputs[0])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    el = ramp.color_ramp.elements
    el[0].position = 0.0
    el[0].color = sombra + [1.0]
    el[1].position = 0.12
    el[1].color = (1, 1, 1, 1)
    e3 = el.new(0.62)
    e3.color = claro + [1.0]
    bw = nodes.new("ShaderNodeRGBToBW")
    links.new(s2r.outputs[0], bw.inputs[0])
    links.new(bw.outputs[0], ramp.inputs[0])
    mul = nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    links.new(tex, mul.inputs[6])
    links.new(ramp.outputs[0], mul.inputs[7])
    em = nodes.new("ShaderNodeEmission")
    links.new(mul.outputs[2], em.inputs[0])
    out = [n for n in nodes if n.type == "OUTPUT_MATERIAL"][0]
    links.new(em.outputs[0], out.inputs["Surface"])
    m.use_backface_culling = False  # o avesso do casaco aparece (senao o casco vaza por dentro)

# Sol na direcao da luz do jogo (LUZ_DIR esta no espaco da camera)
sun_d = bpy.data.lights.new("sol", "SUN")
sun_d.energy = 3.14159
sun_d.use_shadow = False  # toon so pela normal (o casco nao pode fazer sombra)
sun = bpy.data.objects.new("sol", sun_d)
sc.collection.objects.link(sun)
L = (cam.matrix_world.to_3x3() @ Vector(B.LUZ_DIR)).normalized()
sun.rotation_euler = L.to_track_quat("Z", "Y").to_euler()
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0, 0, 0)

# --- escala e pivo como a ferramenta (pose de descanso, direcao se) ---------------
B._por_acao(arms, None)
for a in arms:
    for b in a.pose.bones:
        b.location = (0, 0, 0); b.rotation_quaternion = (1, 0, 0, 0); b.scale = (1, 1, 1)
sc.frame_set(1)
pivo.rotation_euler = (0, 0, math.radians(-90))
bpy.context.view_layer.update()
pts = B._vertices_mundo(malhas)
zmin = min(p.z for p in pts); zmax = max(p.z for p in pts)
pe = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
pivo.location = (-(min(p.x for p in pe) + max(p.x for p in pe)) / 2, -(min(p.y for p in pe) + max(p.y for p in pe)) / 2, -zmin)
bpy.context.view_layer.update()
base = pivo.matrix_world.copy()
pivo.matrix_world = Matrix.Rotation(math.radians(45), 4, "Z") @ base
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
ys = [(inv @ p).y for p in B._vertices_mundo(malhas)]
fator = 144.0 / ((max(ys) - min(ys)) / B.PX)
base = Matrix.Scale(fator, 4) @ base

# --- contorno -------------------------------------------------------------------
if modo == "casco":
    tinta = bpy.data.materials.new("tinta_casco")
    tinta.use_nodes = True
    nt = tinta.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = TINTA
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(e.outputs[0], o.inputs["Surface"])
    tinta.use_backface_culling = True
    for ob in malhas:
        ob.data.materials.append(tinta)
        sol = ob.modifiers.new("casco", "SOLIDIFY")
        # 1,5 px de 1x no mundo, dividido pela escala do boneco (o casco cresce
        # para fora; com o meio px de cada lado da borda fica ~2 px na tela)
        sol.thickness = -CASCO_PX * B.PX / fator
        sol.use_flip_normals = True
        sol.use_rim = False
        sol.material_offset = len(ob.data.materials) - 1
        sol.use_quality_normals = True
elif modo == "freestyle":
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = "ABSOLUTE"
    vl = bpy.context.view_layer
    vl.use_freestyle = True
    fs = vl.freestyle_settings
    ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("tinta")
    ls.select_by_visibility = True
    ls.select_silhouette = True; ls.select_border = True; ls.select_crease = True
    fs.crease_angle = math.radians(120)
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new("tinta")
    ls.linestyle.color = TINTA[:3]
    ls.linestyle.thickness = 2.0

# --- render ---------------------------------------------------------------------
B._por_acao(arms, run)
f0, f1 = run.frame_range
# deriva da corrida (como --osso-raiz Hip)
a = arms[0]
loc0 = a.location.copy()
sc.frame_set(int(f0)); bpy.context.view_layer.update(); h0 = a.pose.bones["Hip"].head.copy()
sc.frame_set(int(f1)); bpy.context.view_layer.update(); h1 = a.pose.bones["Hip"].head.copy()
dv = Vector((h1.x - h0.x, h1.y - h0.y, 0))
n = int(nq)
soma = Vector((0, 0, 0))
for k in range(n):
    t = f0 + (f1 - f0) * k / n
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t)); bpy.context.view_layer.update()
    h = a.pose.bones["Hip"].head
    soma += Vector((h.x, h.y, 0)) - dv * ((t - f0) / (f1 - f0))
r = a.data.bones["Hip"].head_local
centro = soma / n - Vector((r.x, r.y, 0))
sc.view_settings.view_transform = "Standard"
os.makedirs(saida, exist_ok=True)
for d in dirs.split(","):
    pivo.matrix_world = Matrix.Rotation(math.radians(B.DIRECOES[d]), 4, "Z") @ base
    for k in range(n):
        t = f0 + (f1 - f0) * k / n
        a.location = loc0 - dv * ((t - f0) / (f1 - f0)) - centro
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        sc.render.filepath = os.path.join(saida, "%s_%s_%02d.png" % (modo, d, k))
        bpy.ops.render.render(write_still=True)
print("TOON_OK", modo)
