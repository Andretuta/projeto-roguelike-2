"""engrenagens_pintadas.py - 2ª tentativa das engrenagens: a forma 3D sai da pintura.

Do [2] Artista Tecnico (30/11/2026). Pedido do [2] Diretor de Arte depois da 1ª
prova: "projetar a pintura de hoje na face 3D, chanfro nas bordas, contorno de
2 px em #0B0C16". Aqui cada peca do kit (coroa, cubo, eixo, suporte da G) vira
um solido: o contorno do alfa da pintura (tools/blender/contorno_pintura.py) e
extrudado na espessura do kit, com chanfro de 45 graus; a pintura cai na face
por projecao plana (os mesmos 22 dentes, raios e rebites de hoje). As laterais
e o chanfro sao latao escuro; a luz e em faixas (toon) pelo lado do sol do kit.

Rodar (raiz do projeto; sempre -b, escondido, com tempo limite):
  blender.exe -b --factory-startup --python tools/blender/engrenagens_pintadas.py -- \
      --contornos <pasta dos json> --out <pasta> [--scale 2] [--frames 8]
O que sai em <out>:
  iso_cor_0000.png ...   vista do jogo (30/45 graus), um dente de giro, fundo transparente
  iso_normal_0000.png    passe de normais da vista do jogo (OpenGL)
  frente_<peca>_n.png    mapa de normais de frente de cada peca, no mesmo tamanho
                         da pintura (para o WallRelief do jogo, que gira liso)
  info.json
"""

from __future__ import annotations

import json
import math
import os
import sys

import bpy
from mathutils import Vector

PX = 0.01
STRETCH_Z = 1.0 / math.cos(math.radians(30.0))
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART = os.path.join(ROOT, "assets", "art", "environment")
INK = "#0B0C16"
LINE_PX = 2.0
SIDE = "#3a2810"
# Luz do kit: de frente e da esquerda, de cima (direcao PARA a luz, mundo do Blender).
TO_LIGHT = Vector((-0.35, -1.0, 1.0)).normalized()
# Pecas da G no kit (scenery_kits.json, mecanismo de 3 engrenagens): profundidade
# da face ate a parede e espessura, em px; "spin": gira com a coroa.
PARTS = [
    {"name": "g_suporte_160", "depth": 4.0, "thick": 4.0, "bevel": 1.0, "spin": False},
    {"name": "g_coroa_256", "depth": 36.0, "thick": 14.0, "bevel": 2.0, "spin": True},
    {"name": "g_cubo_80", "depth": 44.0, "thick": 8.0, "bevel": 1.5, "spin": True},
    {"name": "g_eixo_48", "depth": 50.0, "thick": 6.0, "bevel": 1.0, "spin": True},
]
AXLE_PX = 11.0
TEETH = 22
CANVAS = (256, 384)


def srgb(hex_color: str) -> tuple[float, float, float, float]:
    h = hex_color.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return (lin[0], lin[1], lin[2], 1.0)


def args() -> dict:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opts = {"contornos": "", "out": "", "scale": 2, "frames": 8}
    i = 0
    while i < len(argv):
        key = argv[i].lstrip("-")
        if key in opts:
            value = argv[i + 1]
            opts[key] = int(value) if key in ("scale", "frames") else value
            i += 1
        i += 1
    return opts


def paint_material(part: str) -> bpy.types.Material:
    """Pintura projetada na face + latao escuro nas laterais + luz em faixas."""
    image = bpy.data.images.load(os.path.join(ART, f"env_torre01_mec_engrenagem_{part}.png"))
    image.colorspace_settings.name = "sRGB"
    w, h = image.size
    mat = bpy.data.materials.new(f"pintura_{part}")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    coords = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0 / (w * PX), 1.0 / (h * PX), 1.0)
    mapping.inputs["Location"].default_value = (0.5, 0.5, 0.0)
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.interpolation = "Linear"
    tex.extension = "EXTEND"
    nt.links.new(coords.outputs["Object"], mapping.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], tex.inputs["Vector"])
    # Lateral: 1 - |normal z do objeto| (a face e o fundo tem z = +-1).
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(coords.outputs["Normal"], sep.inputs[0])
    absz = nt.nodes.new("ShaderNodeMath")
    absz.operation = "ABSOLUTE"
    nt.links.new(sep.outputs["Z"], absz.inputs[0])
    side = nt.nodes.new("ShaderNodeMapRange")
    side.inputs["From Min"].default_value = 0.95
    side.inputs["From Max"].default_value = 0.6
    nt.links.new(absz.outputs[0], side.inputs["Value"])
    mix_side = nt.nodes.new("ShaderNodeMix")
    mix_side.data_type = "RGBA"
    mix_side.inputs["B"].default_value = srgb(SIDE)
    nt.links.new(side.outputs["Result"], mix_side.inputs["Factor"])
    nt.links.new(tex.outputs["Color"], mix_side.inputs["A"])
    # Luz em faixas pela normal do MUNDO (a luz nao gira com a engrenagem).
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    ndl = nt.nodes.new("ShaderNodeVectorMath")
    ndl.operation = "DOT_PRODUCT"
    ndl.inputs[1].default_value = tuple(TO_LIGHT)
    nt.links.new(geo.outputs["Normal"], ndl.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    stops = [(0.0, 0.55), (0.2, 0.78), (0.55, 1.0), (0.8, 1.18)]
    elems = ramp.color_ramp.elements
    while len(elems) < len(stops):
        elems.new(0.5)
    for e, (pos, val) in zip(elems, stops):
        e.position = pos
        e.color = (val, val, val, 1.0)
    nt.links.new(ndl.outputs["Value"], ramp.inputs["Fac"])
    shade = nt.nodes.new("ShaderNodeMix")
    shade.data_type = "RGBA"
    shade.blend_type = "MULTIPLY"
    shade.inputs["Factor"].default_value = 1.0
    nt.links.new(mix_side.outputs["Result"], shade.inputs["A"])
    nt.links.new(ramp.outputs["Color"], shade.inputs["B"])
    emit = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(shade.outputs["Result"], emit.inputs["Color"])
    # Alfa da pintura: corta o que sobra fora do contorno (borda de 1 px).
    mix_shader = nt.nodes.new("ShaderNodeMixShader")
    transparent = nt.nodes.new("ShaderNodeBsdfTransparent")
    alpha_gate = nt.nodes.new("ShaderNodeMath")
    alpha_gate.operation = "MAXIMUM"
    nt.links.new(tex.outputs["Alpha"], alpha_gate.inputs[0])
    nt.links.new(side.outputs["Result"], alpha_gate.inputs[1])
    nt.links.new(alpha_gate.outputs[0], mix_shader.inputs["Fac"])
    nt.links.new(transparent.outputs[0], mix_shader.inputs[1])
    nt.links.new(emit.outputs[0], mix_shader.inputs[2])
    nt.links.new(mix_shader.outputs[0], out.inputs["Surface"])
    try:
        mat.surface_render_method = "DITHERED"
    except AttributeError:
        pass
    return mat


def steel_material() -> bpy.types.Material:
    mat = bpy.data.materials.new("aco_eixo")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = srgb("#2f2b2b")
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return mat


def normal_material() -> bpy.types.Material:
    """Normal no espaco da camera, convencao OpenGL (R direita, G cima, B para a camera)."""
    mat = bpy.data.materials.new("normais")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    xf = nt.nodes.new("ShaderNodeVectorTransform")
    xf.vector_type = "NORMAL"
    xf.convert_from = "WORLD"
    xf.convert_to = "CAMERA"
    norm = nt.nodes.new("ShaderNodeVectorMath")
    norm.operation = "NORMALIZE"
    flip = nt.nodes.new("ShaderNodeVectorMath")
    flip.operation = "MULTIPLY"
    flip.inputs[1].default_value = (1.0, 1.0, -1.0)
    mad = nt.nodes.new("ShaderNodeVectorMath")
    mad.operation = "MULTIPLY_ADD"
    mad.inputs[1].default_value = (0.5, 0.5, 0.5)
    mad.inputs[2].default_value = (0.5, 0.5, 0.5)
    emit = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(geo.outputs["Normal"], xf.inputs[0])
    nt.links.new(xf.outputs[0], norm.inputs[0])
    nt.links.new(norm.outputs[0], flip.inputs[0])
    nt.links.new(flip.outputs[0], mad.inputs[0])
    nt.links.new(mad.outputs[0], emit.inputs["Color"])
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return mat


def solid_from_loops(name: str, loops: list, size: tuple, thick: float, bevel: float, mat) -> bpy.types.Object:
    w, h = size
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "2D"
    curve.fill_mode = "BOTH"
    curve.extrude = max(thick * 0.5 - bevel, 0.2) * PX
    curve.bevel_depth = bevel * PX
    curve.bevel_resolution = 0
    curve.offset = -bevel * PX
    for loop in loops:
        spline = curve.splines.new("POLY")
        spline.points.add(len(loop) - 1)
        for p, (x, y) in zip(spline.points, loop):
            p.co = ((x - w * 0.5) * PX, -(y - h * 0.5) * PX, 0.0, 1.0)
        spline.use_cyclic_u = True
    obj = bpy.data.objects.new(name + "_curva", curve)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(deps))
    bpy.data.objects.remove(obj)
    solid = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(solid)
    mesh.materials.append(mat)
    return solid


def cylinder(name: str, radius: float, z0: float, z1: float, mat) -> bpy.types.Object:
    import bmesh
    bm = bmesh.new()
    n = 32
    ring0 = [bm.verts.new((radius * math.cos(math.tau * k / n), radius * math.sin(math.tau * k / n), z0)) for k in range(n)]
    ring1 = [bm.verts.new((v.co.x, v.co.y, z1)) for v in ring0]
    for k in range(n):
        bm.faces.new((ring0[k], ring0[(k + 1) % n], ring1[(k + 1) % n], ring1[k]))
    bm.faces.new(list(reversed(ring0)))
    bm.faces.new(ring1)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    mesh.materials.append(mat)
    return obj


def freestyle(sc, scale: int) -> None:
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = "ABSOLUTE"
    vl = sc.view_layers[0]
    fs = vl.freestyle_settings
    fs.crease_angle = math.radians(120.0)
    ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("contorno")
    ls.select_by_visibility = True
    ls.visibility = "VISIBLE"
    ls.select_by_edge_types = True
    ls.select_silhouette = True
    ls.select_border = True
    ls.select_crease = False
    ls.select_external_contour = True
    lst = ls.linestyle or bpy.data.linestyles.new("tinta")
    ls.linestyle = lst
    lst.color = srgb(INK)[:3]
    lst.thickness = LINE_PX * scale
    lst.thickness_position = "INSIDE"
    lst.caps = "ROUND"


def base_scene(res: tuple, scale: int):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = res[0] * scale
    sc.render.resolution_y = res[1] * scale
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    try:
        sc.eevee.taa_render_samples = 16
    except AttributeError:
        pass
    return sc


def build(contornos: str, stretch_z: float):
    """Monta as pecas na parede do fundo ao longo de +gx. Devolve (raiz, giro, pecas)."""
    stretch = bpy.data.objects.new("altura_1px", None)
    bpy.context.scene.collection.objects.link(stretch)
    stretch.scale = (1.0, 1.0, stretch_z)
    wall = bpy.data.objects.new("parede_gx", None)
    bpy.context.scene.collection.objects.link(wall)
    wall.parent = stretch
    wall.rotation_euler = (math.radians(90.0), 0.0, 0.0)  # local Z -> -Y (para a sala)
    spin = bpy.data.objects.new("giro", None)
    bpy.context.scene.collection.objects.link(spin)
    spin.parent = wall
    solids = {}
    for part in PARTS:
        with open(os.path.join(contornos, part["name"] + ".json"), encoding="utf-8") as f:
            shape = json.load(f)
        mat = paint_material(part["name"])
        solid = solid_from_loops(part["name"], shape["loops"], tuple(shape["size"]), part["thick"], part["bevel"], mat)
        solid.parent = spin if part["spin"] else wall
        solid.location = (0.0, 0.0, (part["depth"] - part["thick"] * 0.5) * PX)
        solids[part["name"]] = solid
    axle = cylinder("eixo_parede", AXLE_PX * PX, 0.0, 22.0 * PX, steel_material())
    axle.parent = wall
    return stretch, spin, solids


def render_iso(opts: dict) -> dict:
    scale = opts["scale"]
    sc = base_scene(CANVAS, scale)
    freestyle(sc, scale)
    cam_data = bpy.data.cameras.new("camera")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(CANVAS) * PX
    cam = bpy.data.objects.new("camera", cam_data)
    sc.collection.objects.link(cam)
    e = math.radians(30.0)
    view = Vector((math.cos(e) * math.cos(math.radians(45)), -math.cos(e) * math.sin(math.radians(45)), math.sin(e)))
    stretch, spin, solids = build(opts["contornos"], STRETCH_Z)
    # Mira o centro da face da coroa.
    bpy.context.view_layer.update()
    target = solids["g_coroa_256"].matrix_world @ Vector((0, 0, 7.0 * PX))
    cam.location = target + view * 50.0
    cam.rotation_euler = (-view).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    nmat = normal_material()
    frames = max(1, opts["frames"])
    out_dir = opts["out"]
    tooth = 360.0 / TEETH
    for k in range(frames):
        spin.rotation_euler = (0.0, 0.0, -math.radians(tooth * k / frames))
        bpy.context.view_layer.update()
        sc.view_layers[0].material_override = None
        sc.render.use_freestyle = True
        sc.view_settings.view_transform = "Standard"
        sc.render.filepath = os.path.join(out_dir, f"iso_cor_{k:04d}.png")
        bpy.ops.render.render(write_still=True)
        if k == 0:
            sc.view_layers[0].material_override = nmat
            sc.render.use_freestyle = False
            sc.view_settings.view_transform = "Raw"
            sc.render.filepath = os.path.join(out_dir, "iso_normal_0000.png")
            bpy.ops.render.render(write_still=True)
        print(f"PINTADA iso {k + 1}/{frames}", flush=True)
    from bpy_extras.object_utils import world_to_camera_view
    pivot = world_to_camera_view(sc, cam, spin.matrix_world @ Vector((0, 0, 0)))
    return {"canvas_1x": list(CANVAS), "pivot_1x": [pivot.x * CANVAS[0], (1.0 - pivot.y) * CANVAS[1]],
            "frames_per_tooth_preview": frames, "teeth": TEETH, "scale": scale}


def render_front(opts: dict) -> list:
    """Mapa de normais de frente de cada peca, no tamanho da pintura (1x e 4x de amostra)."""
    made = []
    for part in PARTS:
        with open(os.path.join(opts["contornos"], part["name"] + ".json"), encoding="utf-8") as f:
            size = tuple(json.load(f)["size"])
        sc = base_scene(size, 4)
        sc.render.use_freestyle = False
        sc.view_settings.view_transform = "Raw"
        mat = paint_material(part["name"])
        with open(os.path.join(opts["contornos"], part["name"] + ".json"), encoding="utf-8") as f:
            shape = json.load(f)
        solid = solid_from_loops(part["name"], shape["loops"], size, part["thick"], part["bevel"], mat)
        cam_data = bpy.data.cameras.new("frente")
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = max(size) * PX
        cam = bpy.data.objects.new("frente", cam_data)
        sc.collection.objects.link(cam)
        cam.location = (0.0, 0.0, 10.0)
        cam.rotation_euler = (0.0, 0.0, 0.0)  # olhando -Z: a face (+Z) para a camera
        sc.camera = cam
        sc.view_layers[0].material_override = normal_material()
        path = os.path.join(opts["out"], f"frente_{part['name']}_n_4x.png")
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        made.append(path)
        print("PINTADA frente", part["name"], flush=True)
    return made


def main() -> None:
    opts = args()
    opts["out"] = os.path.abspath(opts["out"])
    opts["contornos"] = os.path.abspath(opts["contornos"])
    os.makedirs(opts["out"], exist_ok=True)
    info = render_iso(opts)
    info["front_maps"] = render_front(opts)
    info["blender"] = bpy.app.version_string
    info["line_px_1x"] = LINE_PX
    info["ink"] = INK
    with open(os.path.join(opts["out"], "info.json"), "w", encoding="utf-8") as f:
        json.dump(info, f, indent=2)
    print("PINTADA pronto", json.dumps(info), flush=True)


main()
