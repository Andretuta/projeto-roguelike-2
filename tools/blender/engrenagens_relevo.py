"""engrenagens_relevo.py - chanfro (mapa de normais) e cor da lateral das engrenagens.

Do [2] Artista Tecnico (30/11/2026), 3a tentativa, decisao do chefe: o giro
continua liso na engine (WallRelief); o Blender so gera
  1. o mapa de normais de frente de cada peca que gira (coroa e cubo de G, M e
     P), com chanfro de 45 graus, tirado do contorno da pintura de hoje
     (tools/blender/contorno_pintura.py): a luz da sala pega no chanfro;
  2. a faixa de cor da lateral (latao escuro com desgaste), que o shader usa
     nas copias empilhadas da silhueta (espessura).

Rodar (raiz do projeto; sempre -b, escondido, com tempo limite):
  blender.exe -b --factory-startup --python tools/blender/engrenagens_relevo.py -- \
      --contornos <pasta dos json> --out <pasta> [--chanfro 3]
Saida em <out>: frente_<peca>_n_4x.png (RGBA, fundo transparente; reduzir com
tools/blender/normais_1x.py), lateral_latao.png e lateral_ferro.png (512 x 32: x = volta da peca,
emenda sem costura; y = de tras (linha 31) para a frente (linha 0)) e info.json.
"""

from __future__ import annotations

import json
import math
import os
import sys

import bpy

PX = 0.01
# Pecas que giram e tem mapa de normais no kit (scenery_kits.json): espessura e
# chanfro em px da pintura.
PARTS = [
    {"name": "g_coroa_256", "thick": 14.0, "bevel": 2.0},
    {"name": "m_coroa_192", "thick": 14.0, "bevel": 2.0},
    {"name": "p_coroa_128", "thick": 14.0, "bevel": 2.0},
    {"name": "g_cubo_80", "thick": 8.0, "bevel": 1.5},
    {"name": "m_cubo_64", "thick": 8.0, "bevel": 1.5},
    {"name": "p_cubo_56", "thick": 8.0, "bevel": 1.5},
]
BAND = (512, 32)
# Cor da lateral por material: fundo (junto da parede), meio e desgaste.
# Latao nas engrenagens e pecas de latao; ferro frio (azulado) no contrapeso,
# suportes, eixos e ponteiros (pedido do [2] Diretor de Arte).
MATERIALS = {
    "latao": ("#24180a", "#4a3214", "#8a6428"),
    "ferro": ("#121319", "#2e303a", "#6f7280"),
}


def srgb(hex_color: str) -> tuple[float, float, float, float]:
    h = hex_color.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return (lin[0], lin[1], lin[2], 1.0)


def args() -> dict:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opts = {"contornos": "", "out": "", "chanfro": "2"}
    for i in range(0, len(argv) - 1):
        key = argv[i].lstrip("-")
        if key in opts:
            opts[key] = argv[i + 1]
    return opts


def base_scene(res: tuple, raw: bool):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Raw" if raw else "Standard"
    try:
        sc.eevee.taa_render_samples = 16
    except AttributeError:
        pass
    return sc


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


def solid_from_loops(name: str, loops: list, size: tuple, thick: float, bevel: float, mat):
    """Contorno da pintura extrudado na espessura, com chanfro de 45 graus para dentro."""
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


def render_front(opts: dict) -> list:
    made = []
    for part in PARTS:
        with open(os.path.join(opts["contornos"], part["name"] + ".json"), encoding="utf-8") as f:
            shape = json.load(f)
        size = tuple(shape["size"])
        sc = base_scene((size[0] * 4, size[1] * 4), True)
        bevel = min(float(opts["chanfro"]), part["thick"] * 0.5 - 0.5)
        solid_from_loops(part["name"], shape["loops"], size, part["thick"], bevel, normal_material())
        cam_data = bpy.data.cameras.new("frente")
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = max(size) * PX
        cam = bpy.data.objects.new("frente", cam_data)
        sc.collection.objects.link(cam)
        cam.location = (0.0, 0.0, 10.0)
        sc.camera = cam
        path = os.path.join(opts["out"], f"frente_{part['name']}_n_4x.png")
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        made.append(path)
        print("RELEVO frente", part["name"], flush=True)
    return made


def band_material(colors: tuple) -> bpy.types.Material:
    """Latao escuro com desgaste. UV.x = volta (emenda sem costura: o ruido e lido
    num circulo), UV.y = de tras (0) para a frente (1)."""
    dark_hex, mid_hex, worn_hex = colors
    mat = bpy.data.materials.new("lateral")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    coords = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(coords.outputs["UV"], sep.inputs[0])

    def math_node(op: str, a, b=None):
        node = nt.nodes.new("ShaderNodeMath")
        node.operation = op
        for idx, value in enumerate((a, b)):
            if value is None:
                continue
            if isinstance(value, (int, float)):
                node.inputs[idx].default_value = float(value)
            else:
                nt.links.new(value, node.inputs[idx])
        return node.outputs[0]

    turn = math_node("MULTIPLY", sep.outputs["X"], math.tau)
    radius = 6.0
    cx = math_node("MULTIPLY", math_node("COSINE", turn), radius)
    cy = math_node("MULTIPLY", math_node("SINE", turn), radius)
    v = sep.outputs["Y"]

    def noise(scale_xy: float, scale_z: float, detail: float, rough: float):
        comb = nt.nodes.new("ShaderNodeCombineXYZ")
        nt.links.new(math_node("MULTIPLY", cx, scale_xy), comb.inputs["X"])
        nt.links.new(math_node("MULTIPLY", cy, scale_xy), comb.inputs["Y"])
        nt.links.new(math_node("MULTIPLY", v, scale_z), comb.inputs["Z"])
        tex = nt.nodes.new("ShaderNodeTexNoise")
        tex.noise_dimensions = "3D"
        tex.inputs["Scale"].default_value = 1.0
        tex.inputs["Detail"].default_value = detail
        tex.inputs["Roughness"].default_value = rough
        nt.links.new(comb.outputs[0], tex.inputs["Vector"])
        return tex.outputs["Fac"]

    # Manchas largas de oxido/sujeira e riscos finos ao longo da volta (o roce da
    # engrenagem vizinha risca a lateral no sentido do giro).
    blotch = noise(0.35, 1.2, 4.0, 0.6)
    scratch = noise(0.2, 9.0, 2.0, 0.4)
    # Base: escuro atras, latao no meio, manchado.
    depth_ramp = nt.nodes.new("ShaderNodeValToRGB")
    depth_ramp.color_ramp.elements[0].position = 0.0
    depth_ramp.color_ramp.elements[0].color = srgb(dark_hex)
    depth_ramp.color_ramp.elements[1].position = 0.75
    depth_ramp.color_ramp.elements[1].color = srgb(mid_hex)
    nt.links.new(v, depth_ramp.inputs["Fac"])
    dirt = nt.nodes.new("ShaderNodeMix")
    dirt.data_type = "RGBA"
    dirt.blend_type = "MULTIPLY"
    nt.links.new(depth_ramp.outputs["Color"], dirt.inputs["A"])
    dirt_ramp = nt.nodes.new("ShaderNodeValToRGB")
    dirt_ramp.color_ramp.elements[0].position = 0.35
    dirt_ramp.color_ramp.elements[0].color = (0.55, 0.55, 0.55, 1.0)
    dirt_ramp.color_ramp.elements[1].position = 0.65
    dirt_ramp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(blotch, dirt_ramp.inputs["Fac"])
    nt.links.new(dirt_ramp.outputs["Color"], dirt.inputs["B"])
    dirt.inputs["Factor"].default_value = 1.0
    # Desgaste: latao claro nos riscos e no fio da frente (o chanfro pega luz).
    worn_amount = nt.nodes.new("ShaderNodeMapRange")
    worn_amount.inputs["From Min"].default_value = 0.56
    worn_amount.inputs["From Max"].default_value = 0.68
    nt.links.new(scratch, worn_amount.inputs["Value"])
    lip = nt.nodes.new("ShaderNodeMapRange")
    lip.inputs["From Min"].default_value = 0.8
    lip.inputs["From Max"].default_value = 1.0
    nt.links.new(v, lip.inputs["Value"])
    worn = math_node("MAXIMUM", math_node("MULTIPLY", worn_amount.outputs["Result"], 0.6),
                     math_node("MULTIPLY", lip.outputs["Result"], 0.75))
    # Desgaste so onde nao esta muito fundo (a parte junto da parede nao se gasta).
    reach = nt.nodes.new("ShaderNodeMapRange")
    reach.inputs["From Min"].default_value = 0.15
    reach.inputs["From Max"].default_value = 0.55
    nt.links.new(v, reach.inputs["Value"])
    worn = math_node("MULTIPLY", worn, reach.outputs["Result"])
    mix_worn = nt.nodes.new("ShaderNodeMix")
    mix_worn.data_type = "RGBA"
    nt.links.new(worn, mix_worn.inputs["Factor"])
    nt.links.new(dirt.outputs["Result"], mix_worn.inputs["A"])
    mix_worn.inputs["B"].default_value = srgb(worn_hex)
    emit = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(mix_worn.outputs["Result"], emit.inputs["Color"])
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return mat


def render_band(opts: dict, name: str, colors: tuple) -> str:
    sc = base_scene(BAND, False)
    sc.render.film_transparent = False
    w, h = BAND[0] * PX, BAND[1] * PX
    mesh = bpy.data.meshes.new("faixa")
    mesh.from_pydata([(0, 0, 0), (w, 0, 0), (w, h, 0), (0, h, 0)], [], [(0, 1, 2, 3)])
    uv = mesh.uv_layers.new(name="UVMap")
    for loop, co in zip(uv.data, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        loop.uv = co
    obj = bpy.data.objects.new("faixa", mesh)
    sc.collection.objects.link(obj)
    mesh.materials.append(band_material(colors))
    cam_data = bpy.data.cameras.new("faixa")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = w
    cam = bpy.data.objects.new("faixa", cam_data)
    sc.collection.objects.link(cam)
    cam.location = (w * 0.5, h * 0.5, 10.0)
    sc.camera = cam
    path = os.path.join(opts["out"], f"lateral_{name}.png")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("RELEVO faixa", path, flush=True)
    return path


def main() -> None:
    opts = args()
    opts["out"] = os.path.abspath(opts["out"])
    opts["contornos"] = os.path.abspath(opts["contornos"])
    os.makedirs(opts["out"], exist_ok=True)
    bands = [render_band(opts, name, colors) for name, colors in MATERIALS.items()]
    info = {"bands": bands, "front_maps": render_front(opts), "bevel_px": float(opts["chanfro"]),
            "blender": bpy.app.version_string, "parts": PARTS}
    with open(os.path.join(opts["out"], "info.json"), "w", encoding="utf-8") as f:
        json.dump(info, f, indent=2)
    print("RELEVO pronto", flush=True)


main()
