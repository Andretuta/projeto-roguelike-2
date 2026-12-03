# -*- coding: utf-8 -*-
"""render_ponteiro.py - Ponteiro de Besta (tiro do Atirador) em 16 direções, no toon do herói, câmera do jogo (2:1, 30°).

blender -b --factory-startup --python render_ponteiro.py -- ferr=<tools/blender> glb=<ponteiro.glb> saida=<pasta>
        [comprimento_px=72] [ss=4] [taa=16] [larga=1.0] [n=16]

Direção i = direção do CHÃO (U) com ângulo i*22,5° medido de +x do chão para +y do chão (Iso: +x do chão = para baixo-direita na tela,
+y do chão = para baixo-esquerda). A ponta do modelo (lado -Y) aponta nessa direção. A face larga (eixo X do modelo, fina em Z)
é virada para a câmera do jogo por um giro em torno do próprio eixo (roll); quando o eixo aponta quase para a câmera o giro
é arbitrário e a peça vira agulha (veja medidas por direção em info_ponteiro.json).
Quadro 256 px, pivô no CENTRO do ponteiro (128,128) — o centro do corpo é a posição de voo. Passadas: toon / nor / prof (4x).
`larga=1.3` alarga a cabeça no eixo fino (Z) em 30% (condição do Diretor de Arte, só se a cabeça sumir).
"""
import json
import math
import os
import sys

kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

SAIDA = kv["saida"]
os.makedirs(SAIDA, exist_ok=True)
NDIR = int(kv.get("n", "16"))
SS = int(kv.get("ss", "4"))
TAA = int(kv.get("taa", "16"))
COMP = float(kv.get("comprimento_px", "72"))
LARGA = float(kv.get("larga", "1.0"))
q = 256
sc = B._cena(q, SS)
cam = B._camera(sc, q, (128.0, 128.0))
antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=kv["glb"])
novos = [o for o in bpy.data.objects if o not in antes]
malhas = [o for o in novos if o.type == "MESH" and len(o.data.vertices) > 100]
for o in novos:
    if o.type == "MESH" and o not in malhas:
        o.hide_render = True
pivo = bpy.data.objects.new("pivo", None)
sc.collection.objects.link(pivo)
for o in novos:
    if o.parent is None:
        o.parent = pivo
if LARGA != 1.0:
    for o in malhas:
        for v in o.data.vertices:          # só no eixo fino (Z do modelo), sem mexer no resto
            v.co.z *= LARGA

SOMBRA_CORPO = (0.82, 0.79, 0.80, 1.0)
MEIO_CORPO = (1.16, 1.09, 1.00, 1.0)
CLARO_CORPO = (1.35, 1.24, 1.09, 1.0)


def rampa(nodes, links, bw_out, c0, c1, c2, p1=0.14, p2=0.56):
    r = nodes.new("ShaderNodeValToRGB")
    r.color_ramp.interpolation = "CONSTANT"
    el = r.color_ramp.elements
    el[0].position, el[0].color = 0.0, c0
    el[1].position, el[1].color = p1, c1
    e3 = el.new(p2)
    e3.color = c2
    links.new(bw_out, r.inputs[0])
    return r.outputs[0]


def corrige_nor(mat):
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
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
    va = next(s for s in mix.inputs if s.name == "A" and s.type == "VECTOR")
    vb = next(s for s in mix.inputs if s.name == "B" and s.type == "VECTOR")
    vo = next(s for s in mix.outputs if s.type == "VECTOR")
    links.new(geo.outputs["Backfacing"], mix.inputs["Factor"])
    links.new(geo.outputs["Normal"], va)
    links.new(neg.outputs["Vector"], vb)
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
    e = nodes.new("ShaderNodeEmission")
    links.new(vo, xf.inputs[0])
    links.new(xf.outputs[0], norm.inputs[0])
    links.new(norm.outputs[0], flip.inputs[0])
    links.new(flip.outputs[0], mad.inputs[0])
    links.new(mad.outputs[0], e.inputs["Color"])
    for lk in list(o_nor.inputs["Surface"].links):
        links.remove(lk)
    links.new(e.outputs[0], o_nor.inputs["Surface"])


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
    luz = rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO)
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
    corrige_nor(m)
    out.name = "passada_toon"


mats = {s.material for o in malhas for s in o.material_slots if s.material}
for m in mats:
    toon(m)
sun_d = bpy.data.lights.new("sol", "SUN")
sun_d.energy = math.pi
sun_d.use_shadow = False
sun = bpy.data.objects.new("sol", sun_d)
sc.collection.objects.link(sun)
L_ = (cam.matrix_world.to_3x3() @ Vector(B.LUZ_DIR)).normalized()
sun.rotation_euler = L_.to_track_quat("Z", "Y").to_euler()
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0, 0, 0)

FATOR = COMP / 100.0                       # modelo de comprimento 1,0 = 100 px na escala PX; COMP px de comprimento
CAM_DIR = Vector((0.0, -math.cos(B.ELEV), math.sin(B.ELEV)))   # do objeto para a câmera
info = {"comprimento_px": COMP, "larga": LARGA, "direcoes": {}, "convencao": "ground_yaw_deg: 0 = +x do chao (tela: baixo-direita), 90 = +y do chao (tela: baixo-esquerda)"}
for i in range(NDIR):
    phi = math.radians(i * 360.0 / NDIR)
    gx, gy = math.cos(phi), math.sin(phi)
    wx, wy = (gx - gy) / math.sqrt(2), -(gx + gy) / math.sqrt(2)          # chão do jogo -> mundo do Blender
    psi = math.atan2(wx, -wy)                                              # a ponta (-Y do modelo) aponta para (wx, wy)
    eixo = Vector((wx, wy, 0.0)).normalized()
    cp = CAM_DIR - eixo * CAM_DIR.dot(eixo)
    roll = 0.0
    if cp.length > 0.05:
        cp.normalize()
        roll = math.atan2(eixo.dot(Vector((0, 0, 1)).cross(cp)), Vector((0, 0, 1)).dot(cp))   # de Z até cp em torno do eixo
    pivo.matrix_world = (Matrix.Rotation(roll, 4, eixo) @ Matrix.Rotation(psi, 4, "Z") @ Matrix.Scale(FATOR, 4))
    bpy.context.view_layer.update()
    pref = os.path.join(SAIDA, f"voo_d{i:02d}_00")
    for nome, vista, filtro, am in (("toon", "Standard", 1.5, TAA), ("nor", "Raw", 1.0, 8), ("prof", "Raw", 0.0, 1)):
        B._passada(mats, nome)
        sc.view_settings.view_transform = vista
        sc.render.filter_size = filtro
        sc.eevee.taa_render_samples = am
        sc.render.filepath = f"{pref}_{nome}.png"
        bpy.ops.render.render(write_still=True)
    inv = cam.matrix_world.inverted()
    pts = B._vertices_mundo(malhas)
    cs = [inv @ p for p in pts]
    info["direcoes"][f"d{i:02d}"] = {"ground_yaw_deg": i * 360.0 / NDIR, "roll_deg": round(math.degrees(roll), 1),
                                     "largura_px": round((max(c.x for c in cs) - min(c.x for c in cs)) / B.PX, 1),
                                     "altura_px": round((max(c.y for c in cs) - min(c.y for c in cs)) / B.PX, 1)}
    print("DIR_OK", i, flush=True)
with open(os.path.join(SAIDA, "info_ponteiro.json"), "w", encoding="utf-8") as f:
    json.dump(info, f, indent=1)
print("RENDER_PONTEIRO_OK")
