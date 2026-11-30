"""engrenagens.py - engrenagens do Salao modeladas e renderizadas no Blender, sem janela.

Do [2] Artista Tecnico (30/11/2026), pedido do chefe: giro 3D de verdade nas
engrenagens de parede, no lugar do sprite que gira num no inclinado.

Rodar (na raiz do projeto; sempre -b, escondido, com tempo limite):
  blender.exe -b --factory-startup --python tools/blender/engrenagens.py -- \
      --gear G --out production/qa/evidence/engrenagens-blender/quadros [--per-tooth 12] [--scale 2]
  --gear: G, M, P ou all.  --test: so o quadro 0 (conferir a camera).

O que sai, por engrenagem, em <out>/<id>/:
  cor_0000.png ...    quadros com fundo transparente, toon + contorno (Freestyle)
  normal_0000.png ... passe de normais no espaco da camera (OpenGL: R direita,
                      G cima, B para a camera), fundo (128,128,255)
  info.json           tamanho, pivo (centro do eixo no quadro), periodo e quadros
Tudo em <scale>x; tools/blender/montar_previa.py reduz para 1x com filtro.

Projecao (production/TIME.md, "Chao, mundo e camera"): camera ortografica com
elevacao de 30 graus e giro de 45 graus, o que da o chao 2:1 do jogo
(1 U = 64 px; ao longo de +gx: (0,7071; 0,3536) px por px). Na Godot a altura
nao encolhe (1 px de altura = 1 px de tela); a camera de 30 graus encolheria
por cos 30, entao o mundo e esticado em Z por 1/cos 30 antes do render.
Mundo do Blender: X = gx, Y = -gy, Z = altura; 1 BU = 100 px do jogo.
A parede e a do fundo ao longo de +gx (gy = 0, desce para a direita na tela),
com a engrenagem virada para a sala. A outra parede usa o quadro espelhado.

Laco: o quadro k mostra a engrenagem girada k * periodo / quadros. O periodo e a
menor rotacao que leva a engrenagem nela mesma (360 / mdc de dentes, raios,
parafusos e rebites): o laco fecha sem emenda. Ver o relatorio sobre o motivo
de nao ser "um dente" quando ha raios.
"""

from __future__ import annotations

import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PX = 0.01  # BU por px do jogo
STRETCH_Z = 1.0 / math.cos(math.radians(30.0))

# Medidas em px do jogo (sprites atuais: coroa G 256, M 192, P 128; cubo 80/64/56;
# eixo 48/48/32; espessura 14 do kit). Dentes ajustados para o laco fechar
# (G 24/6 raios, M 18/6 furos, P 12/4 raios): o passo dos dentes fica igual
# nas tres (cerca de 31 px), entao elas continuam engrenando.
GEARS = {
    "G": {"teeth": 24, "tip": 124.0, "root": 106.0, "rim_in": 86.0, "thick": 14.0,
          "spokes": 6, "spoke_w": 20.0, "spoke_t": 10.0, "web": False,
          "hub": 40.0, "hub_t": 22.0, "bolts": 6, "bolt_r": 4.5, "bolt_at": 30.0,
          "nut": 22.0, "nut_sides": 6, "nut_t": 30.0, "rivets": 12, "rivet_at": 96.0, "rivet_r": 2.6,
          "canvas": (256, 384)},
    "M": {"teeth": 18, "tip": 92.0, "root": 78.0, "rim_in": 64.0, "thick": 14.0,
          "spokes": 0, "web": True, "web_t": 8.0, "holes": 6, "hole_r": 15.0, "hole_at": 46.0,
          "hub": 32.0, "hub_t": 22.0, "bolts": 6, "bolt_r": 3.6, "bolt_at": 24.0,
          "nut": 18.0, "nut_sides": 6, "nut_t": 30.0, "rivets": 0,
          "canvas": (192, 288)},
    "P": {"teeth": 12, "tip": 62.0, "root": 50.0, "rim_in": 39.0, "thick": 14.0,
          "spokes": 4, "spoke_w": 12.0, "spoke_t": 10.0, "web": False,
          "hub": 26.0, "hub_t": 22.0, "bolts": 4, "bolt_r": 3.0, "bolt_at": 18.0,
          "nut": 14.0, "nut_sides": 4, "nut_t": 30.0, "rivets": 0,
          "canvas": (128, 192)},
}

# Cores em sRGB, tiradas dos sprites atuais (faixas de luminancia da coroa e do eixo).
BRASS = ["#2e1c0b", "#5a3a16", "#8f5c22", "#b07a32", "#e0b466"]
BRASS_AT = [0.0, 0.18, 0.42, 0.70, 0.93]
STEEL = ["#151314", "#2f2b2b", "#544d4b", "#6f6865", "#a39b95"]
INK = "#080604"
# Degradê da pintura (por BU de posição no mundo): mais claro em cima e à esquerda.
PAINT_DIR = (-0.07, 0.0, 0.16)
LINE_PX = 2.5  # espessura do contorno a 1x (o contorno do cenario mede 2 a 3 px)


def srgb(hex_color: str) -> tuple[float, float, float, float]:
    h = hex_color.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (out[0], out[1], out[2], 1.0)


def args() -> dict:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opts = {"gear": "all", "out": "production/qa/evidence/engrenagens-blender/quadros",
            "per_tooth": 12, "scale": 2, "test": False}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--gear":
            opts["gear"] = argv[i + 1]; i += 1
        elif a == "--out":
            opts["out"] = argv[i + 1]; i += 1
        elif a == "--per-tooth":
            opts["per_tooth"] = int(argv[i + 1]); i += 1
        elif a == "--scale":
            opts["scale"] = int(argv[i + 1]); i += 1
        elif a == "--test":
            opts["test"] = True
        i += 1
    return opts


# ---------------------------------------------------------------- materiais

def toon_material(name: str, colors: list[str], stops: list[float]) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    diffuse = nt.nodes.new("ShaderNodeBsdfDiffuse")
    diffuse.inputs["Color"].default_value = (1, 1, 1, 1)
    to_rgb = nt.nodes.new("ShaderNodeShaderToRGB")
    bw = nt.nodes.new("ShaderNodeRGBToBW")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    elems = ramp.color_ramp.elements
    while len(elems) < len(colors):
        elems.new(0.5)
    for e, c, s in zip(elems, colors, stops):
        e.position = s
        e.color = srgb(c)
    emit = nt.nodes.new("ShaderNodeEmission")
    # Degradê de pintura preso ao MUNDO (não gira com a engrenagem): a face plana
    # passa por duas ou três faixas, mais clara do lado da luz, como na arte à mão.
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    paint = nt.nodes.new("ShaderNodeVectorMath")
    paint.operation = "DOT_PRODUCT"
    paint.inputs[1].default_value = PAINT_DIR
    add = nt.nodes.new("ShaderNodeMath")
    add.operation = "ADD"
    nt.links.new(diffuse.outputs[0], to_rgb.inputs[0])
    nt.links.new(to_rgb.outputs["Color"], bw.inputs[0])
    nt.links.new(geo.outputs["Position"], paint.inputs[0])
    nt.links.new(bw.outputs[0], add.inputs[0])
    nt.links.new(paint.outputs["Value"], add.inputs[1])
    nt.links.new(add.outputs[0], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], emit.inputs["Color"])
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return mat


def normal_material() -> bpy.types.Material:
    mat = bpy.data.materials.new("passe_normal")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    vt = nt.nodes.new("ShaderNodeVectorTransform")
    vt.vector_type = "NORMAL"
    vt.convert_from = "WORLD"
    vt.convert_to = "CAMERA"
    norm = nt.nodes.new("ShaderNodeVectorMath")
    norm.operation = "NORMALIZE"
    # O espaço de câmera do Blender tem +Z para DENTRO da cena; o jogo quer +Z
    # para a câmera (OpenGL). Inverte z.
    flip = nt.nodes.new("ShaderNodeVectorMath")
    flip.operation = "MULTIPLY"
    flip.inputs[1].default_value = (1.0, 1.0, -1.0)
    mad = nt.nodes.new("ShaderNodeVectorMath")
    mad.operation = "MULTIPLY_ADD"
    mad.inputs[1].default_value = (0.5, 0.5, 0.5)
    mad.inputs[2].default_value = (0.5, 0.5, 0.5)
    emit = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(geo.outputs["Normal"], vt.inputs[0])
    nt.links.new(vt.outputs[0], norm.inputs[0])
    nt.links.new(norm.outputs[0], flip.inputs[0])
    nt.links.new(flip.outputs[0], mad.inputs[0])
    nt.links.new(mad.outputs[0], emit.inputs["Color"])
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return mat


# ---------------------------------------------------------------- geometria
# Tudo no plano XY local da engrenagem, eixo em +Z (a face da frente em z = espessura).

def mesh_object(name: str, bm: bmesh.types.BMesh, mat, parent) -> bpy.types.Object:
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    ob.parent = parent
    return ob


def extrude_loop(bm, outer: list[Vector], inner: list[Vector] | None, z0: float, z1: float) -> None:
    """Prisma de z0 a z1 com o contorno outer e, se houver, o furo inner (mesmo numero de pontos)."""
    def ring(points, z):
        return [bm.verts.new((p.x, p.y, z)) for p in points]
    o0, o1 = ring(outer, z0), ring(outer, z1)
    n = len(outer)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((o0[i], o0[j], o1[j], o1[i]))
    if inner is None:
        bm.faces.new(o1)
        bm.faces.new(list(reversed(o0)))
        return
    i0, i1 = ring(inner, z0), ring(inner, z1)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((i0[j], i0[i], i1[i], i1[j]))
        bm.faces.new((o1[i], o1[j], i1[j], i1[i]))
        bm.faces.new((o0[j], o0[i], i0[i], i0[j]))


def circle(r: float, n: int, phase: float = 0.0) -> list[Vector]:
    return [Vector((r * math.cos(phase + math.tau * i / n), r * math.sin(phase + math.tau * i / n), 0)) for i in range(n)]


def crown_profile(g: dict) -> tuple[list[Vector], list[Vector]]:
    """Contorno dos dentes (raio por angulo) e o circulo de dentro, com os mesmos angulos."""
    teeth = g["teeth"]
    tip, root = g["tip"] * PX, g["root"] * PX
    pitch = math.tau / teeth
    # Fases do dente (fracao do passo): base +-0,29, topo +-0,16, com 2 pontos no fundo.
    phases = [-0.5, -0.36, -0.29, -0.16, 0.0, 0.16, 0.29, 0.36]
    radii = [root, root, root, tip, tip, tip, root, root]
    outer, angles = [], []
    for k in range(teeth):
        for ph, r in zip(phases, radii):
            a = (k + ph) * pitch
            angles.append(a)
            outer.append(Vector((r * math.cos(a), r * math.sin(a), 0)))
    rin = g["rim_in"] * PX
    inner = [Vector((rin * math.cos(a), rin * math.sin(a), 0)) for a in angles]
    return outer, inner


def build_gear(gid: str, g: dict, brass, steel, parent) -> list[bpy.types.Object]:
    objs = []
    t = g["thick"] * PX
    # Coroa (aro com dentes).
    bm = bmesh.new()
    outer, inner = crown_profile(g)
    extrude_loop(bm, outer, inner, 0.0, t)
    objs.append(mesh_object(f"{gid}_coroa", bm, brass, parent))
    # Raios ou disco com furos.
    if g.get("web"):
        bm = bmesh.new()
        n = 96
        web_t = g["web_t"] * PX
        z0 = (t - web_t) * 0.5
        extrude_loop(bm, circle(g["rim_in"] * PX + 0.02, n), circle(g["hub"] * PX - 0.02, n), z0, z0 + web_t)
        web = mesh_object(f"{gid}_disco", bm, brass, parent)
        # Furos: cilindros subtraidos por boolean.
        for h in range(g["holes"]):
            a = math.tau * h / g["holes"]
            bm2 = bmesh.new()
            c = circle(g["hole_r"] * PX, 32)
            off = Vector((g["hole_at"] * PX * math.cos(a), g["hole_at"] * PX * math.sin(a), 0))
            extrude_loop(bm2, [p + off for p in c], None, -0.5, 0.5)
            cutter = mesh_object(f"{gid}_furo{h}", bm2, brass, parent)
            mod = web.modifiers.new(f"furo{h}", "BOOLEAN")
            mod.operation = "DIFFERENCE"
            mod.solver = "EXACT"
            mod.object = cutter
            cutter.hide_render = True
            cutter.hide_viewport = True
        objs.append(web)
    for s in range(g.get("spokes", 0)):
        a = math.tau * s / g["spokes"]
        w = g["spoke_w"] * PX * 0.5
        r0, r1 = g["hub"] * PX * 0.8, g["rim_in"] * PX + 0.03
        st = g["spoke_t"] * PX
        z0 = (t - st) * 0.5
        d = Vector((math.cos(a), math.sin(a), 0))
        nrm = Vector((-d.y, d.x, 0))
        quad = [d * r0 - nrm * w * 1.25, d * r1 - nrm * w, d * r1 + nrm * w, d * r0 + nrm * w * 1.25]
        bm = bmesh.new()
        extrude_loop(bm, quad, None, z0, z0 + st)
        objs.append(mesh_object(f"{gid}_raio{s}", bm, brass, parent))
    # Cubo (latao), mais alto que a coroa.
    bm = bmesh.new()
    extrude_loop(bm, circle(g["hub"] * PX, 48), None, -0.01, g["hub_t"] * PX)
    objs.append(mesh_object(f"{gid}_cubo", bm, brass, parent))
    for b in range(g["bolts"]):
        a = math.tau * b / g["bolts"] + math.pi / g["bolts"]
        off = Vector((g["bolt_at"] * PX * math.cos(a), g["bolt_at"] * PX * math.sin(a), 0))
        bm = bmesh.new()
        extrude_loop(bm, [p + off for p in circle(g["bolt_r"] * PX, 12)], None, g["hub_t"] * PX - 0.01,
                     (g["hub_t"] + 2.5) * PX)
        objs.append(mesh_object(f"{gid}_parafuso{b}", bm, steel, parent))
    # Porca do eixo (aco).
    bm = bmesh.new()
    extrude_loop(bm, circle(g["nut"] * PX, g["nut_sides"], math.pi / g["nut_sides"]), None,
                 g["hub_t"] * PX - 0.01, g["nut_t"] * PX)
    objs.append(mesh_object(f"{gid}_porca", bm, steel, parent))
    bm = bmesh.new()
    extrude_loop(bm, circle(g["nut"] * PX * 0.45, 24), None, g["nut_t"] * PX - 0.01, (g["nut_t"] + 2.0) * PX)
    objs.append(mesh_object(f"{gid}_ponta", bm, steel, parent))
    # Rebites no aro.
    for r in range(g.get("rivets", 0)):
        a = math.tau * r / g["rivets"] + math.pi / g["rivets"]
        off = Vector((g["rivet_at"] * PX * math.cos(a), g["rivet_at"] * PX * math.sin(a), 0))
        bm = bmesh.new()
        extrude_loop(bm, [p + off for p in circle(g["rivet_r"] * PX, 10)], None, t - 0.01, t + 1.0 * PX)
        objs.append(mesh_object(f"{gid}_rebite{r}", bm, brass, parent))
    return objs


def symmetry(g: dict) -> int:
    n = g["teeth"]
    for k in ("spokes", "holes", "bolts", "rivets"):
        v = g.get(k, 0)
        if v:
            n = math.gcd(n, v)
    n = math.gcd(n, g["nut_sides"])
    return n


# ---------------------------------------------------------------- cena

def setup_scene(canvas: tuple[int, int], scale: int):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = canvas[0] * scale
    sc.render.resolution_y = canvas[1] * scale
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    try:
        sc.eevee.taa_render_samples = 16
    except AttributeError:
        pass
    world = bpy.data.worlds.new("mundo")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = srgb("#3a4a8a")
    bg.inputs["Strength"].default_value = 0.35
    sc.world = world
    # Camera: elevacao 30, giro 45; o observador fica do lado +gx +gy (Blender: +X -Y).
    cam_data = bpy.data.cameras.new("camera")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(canvas) * PX
    cam_data.clip_start = 0.1
    cam_data.clip_end = 200.0
    cam = bpy.data.objects.new("camera", cam_data)
    sc.collection.objects.link(cam)
    e = math.radians(30.0)
    view = Vector((math.cos(e) * math.cos(math.radians(45)), -math.cos(e) * math.sin(math.radians(45)), math.sin(e)))
    cam.location = view * 50.0
    cam.rotation_euler = (-view).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    # Sol: a luz do kit vem da frente-esquerda (TIME.md); quente e baixa a ambiente azul.
    sun_data = bpy.data.lights.new("sol", "SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.92, 0.80)
    sun = bpy.data.objects.new("sol", sun_data)
    sc.collection.objects.link(sun)
    to_light = Vector((-0.35, -1.0, 1.0)).normalized()  # gy = sala (Blender -Y), um pouco para a esquerda
    sun.rotation_euler = (-to_light).to_track_quat("-Z", "Y").to_euler()
    # Contorno: Freestyle, silhueta, borda e vincos.
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = "ABSOLUTE"
    sc.render.line_thickness = 1.0
    vl = sc.view_layers[0]
    fs = vl.freestyle_settings
    fs.crease_angle = math.radians(140.0)
    ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("contorno")
    ls.select_by_visibility = True
    ls.visibility = "VISIBLE"
    ls.select_by_edge_types = True
    ls.select_silhouette = True
    ls.select_border = True
    ls.select_crease = True
    ls.select_external_contour = True
    lst = ls.linestyle
    if lst is None:
        lst = bpy.data.linestyles.new("tinta")
        ls.linestyle = lst
    lst.color = srgb(INK)[:3]
    lst.thickness = LINE_PX * scale
    lst.thickness_position = "CENTER"
    lst.caps = "ROUND"
    return sc, cam, vl


def render_gear(gid: str, opts: dict) -> None:
    g = GEARS[gid]
    scale = opts["scale"]
    sc, cam, vl = setup_scene(g["canvas"], scale)
    brass = toon_material("latao", BRASS, BRASS_AT)
    steel = toon_material("aco", STEEL, BRASS_AT)
    stretch = bpy.data.objects.new("altura_1px", None)
    sc.collection.objects.link(stretch)
    stretch.scale = (1.0, 1.0, STRETCH_Z)
    wall = bpy.data.objects.new("parede_gx", None)
    sc.collection.objects.link(wall)
    wall.parent = stretch
    wall.rotation_euler = (math.radians(90.0), 0.0, 0.0)  # eixo local Z -> -Y (para a sala)
    spin = bpy.data.objects.new("giro", None)
    sc.collection.objects.link(spin)
    spin.parent = wall
    build_gear(gid, g, brass, steel, spin)
    # A camera mira o centro da face da frente do aro (pivo do quadro).
    sym = symmetry(g)
    period = 360.0 / sym
    teeth_in_period = g["teeth"] // sym
    frames = opts["per_tooth"] * teeth_in_period
    if opts["test"]:
        frames = 1
    out_dir = os.path.abspath(os.path.join(opts["out"], gid))
    os.makedirs(out_dir, exist_ok=True)
    nmat = normal_material()
    for k in range(frames):
        spin.rotation_euler = (0.0, 0.0, -math.radians(period * k / frames))
        bpy.context.view_layer.update()
        vl.material_override = None
        sc.render.use_freestyle = True
        sc.view_settings.view_transform = "Standard"
        sc.render.filepath = os.path.join(out_dir, f"cor_{k:04d}.png")
        bpy.ops.render.render(write_still=True)
        vl.material_override = nmat
        sc.render.use_freestyle = False
        try:
            sc.view_settings.view_transform = "Raw"
        except TypeError:
            pass
        sc.render.filepath = os.path.join(out_dir, f"normal_{k:04d}.png")
        bpy.ops.render.render(write_still=True)
        print(f"ENGRENAGEM {gid} quadro {k + 1}/{frames}", flush=True)
    # Pivo: o centro do eixo, na face de tras (z local 0), projetado no quadro.
    from bpy_extras.object_utils import world_to_camera_view
    center = spin.matrix_world @ Vector((0, 0, 0))
    uv = world_to_camera_view(sc, cam, center)
    # Conferencia contra o piso do jogo: 1 U (64 px) em gx deve andar (45,25; 22,63)
    # px na tela, 1 U em gy (-22... para a esquerda) (-45,25; 22,63), e 64 px de
    # altura, (0; -64).
    def to_px(p: Vector) -> Vector:
        q = world_to_camera_view(sc, cam, p)
        return Vector((q.x * g["canvas"][0], (1.0 - q.y) * g["canvas"][1]))
    o = to_px(Vector((0, 0, 0)))
    check = {
        "gx_1u": list(to_px(Vector((64 * PX, 0, 0))) - o),
        "gy_1u": list(to_px(Vector((0, -64 * PX, 0))) - o),
        "altura_64px": list(to_px(stretch.matrix_world @ Vector((0, 0, 64 * PX))) - o),
    }
    print("CONFERE_PISO", json.dumps(check), flush=True)
    info = {
        "projection_check_px": check,
        "gear": gid, "teeth": g["teeth"], "symmetry": sym, "period_deg": period,
        "teeth_per_loop": teeth_in_period, "frames": frames, "frames_per_tooth": opts["per_tooth"],
        "scale": scale, "canvas_1x": list(g["canvas"]),
        "pivot_1x": [uv.x * g["canvas"][0], (1.0 - uv.y) * g["canvas"][1]],
        "view_transform_normal": sc.view_settings.view_transform,
        "line_px_1x": LINE_PX, "blender": bpy.app.version_string,
    }
    with open(os.path.join(out_dir, "info.json"), "w", encoding="utf-8") as f:
        json.dump(info, f, indent=2)
    print("ENGRENAGEM", gid, "pronto", json.dumps(info), flush=True)


def main() -> None:
    opts = args()
    ids = list(GEARS) if opts["gear"] == "all" else [opts["gear"]]
    for gid in ids:
        render_gear(gid, opts)


main()
