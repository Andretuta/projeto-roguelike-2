# -*- coding: utf-8 -*-
"""render_vigia.py - renderiza o Vigia (rig v2, 17 ossos, peca rigida por osso) em quadro de 512 px a 4x (2048),
toon do heroi (rampa quente de 3 tons, luz do jogo), passadas toon/nor/prof. Pivo [256,468], corpo de 300 px.

blender -b --factory-startup --python render_vigia.py -- ferr=<tools/blender> saida=<pasta> glb=<glb>
        [anims=idle,andar,...] [dirs=se,ne] [ss=4] [altura=300] [taa=16] [ks=0,1] [pivo_y=468] [giro=270] [medir=1]"""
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
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
import anim_vigia as A  # noqa: E402
import pose_lib as P  # noqa: E402

SAIDA = kv["saida"]
os.makedirs(SAIDA, exist_ok=True)
SPEC = dict(A.QUADROS)
ANIMS = kv.get("anims", ",".join(SPEC)).split(",")
DIRS = kv.get("dirs", "se,ne").split(",")
SS = int(kv.get("ss", "4"))
ALTURA = float(kv.get("altura", "300"))
TAA = int(kv.get("taa", "16"))
KS = [int(x) for x in kv["ks"].split(",")] if "ks" in kv else None
GIRO = float(kv.get("giro", "270"))
PIVO_PX = (256.0, float(kv.get("pivo_y", "468")))
q = 512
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
MALHA = malhas[0]
for mod in MALHA.modifiers:
    if mod.type == "ARMATURE":
        mod.use_deform_preserve_volume = False


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _hex_lin(h):
    return (srgb_lin(int(h[0:2], 16) / 255), srgb_lin(int(h[2:4], 16) / 255), srgb_lin(int(h[4:6], 16) / 255), 1.0)


# --- mascaras no repouso ---
pivo.matrix_world = Matrix.Identity(4)
P.zera(arm)
bpy.context.view_layer.update()
REST = np.array([p[:] for p in B._vertices_mundo(malhas)])
me = MALHA.data
vg = {g_.index: g_.name for g_ in MALHA.vertex_groups}
osso_de = np.empty(len(REST), dtype=object)
for v in me.vertices:
    best = max(v.groups, key=lambda x: x.weight)
    osso_de[v.index] = vg[best.group]
PES = np.isin(osso_de, ["Pe_D", "Pe_E"])
LENTE = (osso_de == "Pendulo") & (REST[:, 2] < -0.23) & (np.abs(REST[:, 1] + 0.42) < 0.09)
LAMINAS = np.isin(osso_de, ["Lamina_hora", "Lamina_minuto"])
CAB = osso_de == "Cabeca"
print(f"MASCARAS pes={int(PES.sum())} lente={int(LENTE.sum())} laminas={int(LAMINAS.sum())} cabeca={int(CAB.sum())}", flush=True)
# atributo verm: R = lente, G = laminas, B = cabeca (aro e ponteiros)
ca = me.color_attributes.new("verm", "FLOAT_COLOR", "POINT")
for i in range(len(REST)):
    ca.data[i].color = (1.0 if LENTE[i] else 0.0, 1.0 if LAMINAS[i] else 0.0, 1.0 if CAB[i] else 0.0, 1.0 if (CAB[i] and abs(me.vertices[i].normal.x) < float(kv.get("nx", "0.55"))) else 0.0)

# --- mostrador (face da cabeca) em coordenadas de OBJETO, para o vidro trincado ---
_inv = MALHA.matrix_world.inverted()
_R_obj = np.array([tuple(_inv @ Vector(p_)) for p_ in REST])
_cabi = np.where(CAB)[0]
_xmax = _R_obj[_cabi, 0].max()
_ax = 0
for _a in range(3):
    pass
_frente = _cabi[_R_obj[_cabi, 0] > _xmax - 0.02 / max(MALHA.matrix_world.to_scale()[0], 1e-6)]
DIAL_C = tuple(_R_obj[_frente].mean(0))
DIAL_R = float(np.linalg.norm(_R_obj[_frente][:, 1:] - np.array(DIAL_C[1:]), axis=1).max())
DIAL_X = float(_xmax)
# laminas mais grossas nos quadros de vermelho (A e D): shape key inflada ao longo da normal
LAM_K = float(kv.get("lam_k", "0.0055"))
MALHA.shape_key_add(name="Basis", from_mix=False)
SK_LAM = MALHA.shape_key_add(name="lam_grossa", from_mix=False)
for _i in np.where(LAMINAS)[0]:
    SK_LAM.data[_i].co = me.vertices[_i].co + me.vertices[_i].normal * LAM_K
SK_LAM.value = 0.0
TRINCA = kv.get("trinca", "0") == "1"
print(f"DIAL centro={tuple(round(v, 3) for v in DIAL_C)} raio={DIAL_R:.3f} xmax={DIAL_X:.3f} frente_n={len(_frente)}", flush=True)

# --- toon do heroi (rampa quente de 3 tons) ---
SOMBRA_K = float(kv.get("sombra", "0.70"))
MEIO_K = float(kv.get("meio", "1.20"))
P1_RAMPA = float(kv.get("p1", "0.20"))
SOMBRA_CORPO = (SOMBRA_K, SOMBRA_K * 0.96, SOMBRA_K * 0.98, 1.0)
MEIO_CORPO = (MEIO_K, MEIO_K * 0.94, MEIO_K * 0.86, 1.0)
CLARO_CORPO = (1.35, 1.24, 1.09, 1.0)
VERMELHO = _hex_lin("E5383B")
VERM_NODES = []  # (lente, laminas, cabeca)
FERRO_SOMBRA = _hex_lin("383C47")
FERRO_BASE = _hex_lin("4A4F5C")
FERRO_LUZ = _hex_lin("6B7285")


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
    luz = monta_rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO, P1_RAMPA, 0.56)
    mul = nodes.new("ShaderNodeMix")  # albedo x luz toon (para o mostrador creme)
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    if fonte is not None:
        links.new(fonte, mul.inputs[6])
    links.new(luz, mul.inputs[7])
    saida = mul.outputs[2]
    if fonte is not None:
        sep_c = nodes.new("ShaderNodeSeparateColor")
        links.new(fonte, sep_c.inputs[0])
        sep_h = nodes.new("ShaderNodeSeparateColor")
        sep_h.mode = "HSV"
        links.new(fonte, sep_h.inputs[0])
        rb = nodes.new("ShaderNodeMath")
        rb.operation = "SUBTRACT"
        links.new(sep_c.outputs[0], rb.inputs[0])
        links.new(sep_c.outputs[2], rb.inputs[1])
        mb = nodes.new("ShaderNodeMapRange")
        mb.clamp = True
        mb.inputs["From Min"].default_value = float(kv.get("lat0", "0.10"))
        mb.inputs["From Max"].default_value = float(kv.get("lat1", "0.18"))
        links.new(rb.outputs[0], mb.inputs["Value"])      # 1 = latao
        # lateral da caixa da cabeca em ferro: latao so no aro da frente (X de objeto >= DIAL_X - rim)
        at_c = nodes.new("ShaderNodeAttribute")
        at_c.attribute_name = "verm"
        at_c.attribute_type = "GEOMETRY"
        lat_cab = nodes.new("ShaderNodeMath")
        lat_cab.operation = "GREATER_THAN"
        links.new(at_c.outputs["Alpha"], lat_cab.inputs[0])
        lat_cab.inputs[1].default_value = 0.5
        inv_ = nodes.new("ShaderNodeMath")
        inv_.operation = "SUBTRACT"
        inv_.inputs[0].default_value = 1.0
        links.new(lat_cab.outputs[0], inv_.inputs[1])
        mbe = nodes.new("ShaderNodeMath")
        mbe.operation = "MULTIPLY"
        links.new(mb.outputs[0], mbe.inputs[0])
        links.new(inv_.outputs[0], mbe.inputs[1])
        mb = mbe
        md = nodes.new("ShaderNodeMapRange")
        md.clamp = True
        md.inputs["From Min"].default_value = float(kv.get("mos0", "0.26"))
        md.inputs["From Max"].default_value = float(kv.get("mos1", "0.34"))
        links.new(sep_h.outputs[2], md.inputs["Value"])   # 1 = mostrador claro
        # ferro: 3 tons chapados + detalhe de valor da textura
        rf = monta_rampa(nodes, links, bw.outputs[0], FERRO_SOMBRA, FERRO_BASE, FERRO_LUZ, float(kv.get("fp1", "0.10")), float(kv.get("fp2", "0.94")))
        # latao oliva #8A6A2A (3 tons)
        ro = monta_rampa(nodes, links, bw.outputs[0], _hex_lin("54421A"), _hex_lin("8A6A2A"), _hex_lin("9D7D35"), float(kv.get("op1", "0.04")), float(kv.get("op2", "0.80")))
        mr_v = nodes.new("ShaderNodeMapRange")
        mr_v.clamp = True
        mr_v.inputs["From Min"].default_value = 0.04
        mr_v.inputs["From Max"].default_value = 0.34
        mr_v.inputs["To Min"].default_value = float(kv.get("dmin", "1.1"))
        mr_v.inputs["To Max"].default_value = float(kv.get("dmax", "1.4"))
        links.new(sep_h.outputs[2], mr_v.inputs["Value"])
        det_f = nodes.new("ShaderNodeVectorMath")
        det_f.operation = "SCALE"
        links.new(rf, det_f.inputs[0])
        links.new(mr_v.outputs[0], det_f.inputs["Scale"])
        c_a = nodes.new("ShaderNodeMix")
        c_a.data_type, c_a.blend_type = "RGBA", "MIX"
        links.new(mb.outputs[0], c_a.inputs[0])
        links.new(det_f.outputs[0], c_a.inputs[6])
        links.new(ro, c_a.inputs[7])
        c_b = nodes.new("ShaderNodeMix")
        c_b.data_type, c_b.blend_type = "RGBA", "MIX"
        links.new(md.outputs[0], c_b.inputs[0])
        links.new(c_a.outputs[2], c_b.inputs[6])
        # mostrador: marfim envelhecido #AEA793 em 3 tons chapados (sombra #8C8672, luz #B5AE9B; nada acima de #B9B2A0)
        rm = monta_rampa(nodes, links, bw.outputs[0], _hex_lin(kv.get("mar0", "807B68")), _hex_lin(kv.get("mar1", "A39D89")), _hex_lin(kv.get("mar2", "AEA793")),
                         float(kv.get("mp1", "0.10")), float(kv.get("mp2", "0.70")))
        links.new(rm, c_b.inputs[7])
        saida = c_b.outputs[2]
    if TRINCA:
        tc2 = nodes.new("ShaderNodeTexCoord")
        sub = nodes.new("ShaderNodeVectorMath")
        sub.operation = "SUBTRACT"
        links.new(tc2.outputs["Object"], sub.inputs[0])
        sub.inputs[1].default_value = (DIAL_C[0], DIAL_C[1], DIAL_C[2])
        pl = nodes.new("ShaderNodeVectorMath")      # so o plano da face (y,z)
        pl.operation = "MULTIPLY"
        links.new(sub.outputs[0], pl.inputs[0])
        pl.inputs[1].default_value = (0.0, 1.0, 1.0)
        vor = nodes.new("ShaderNodeTexVoronoi")
        vor.voronoi_dimensions = "3D"
        vor.feature = "DISTANCE_TO_EDGE"
        vor.inputs["Scale"].default_value = float(kv.get("trinca_escala", "3.5")) / DIAL_R
        links.new(pl.outputs[0], vor.inputs["Vector"])
        linha = nodes.new("ShaderNodeMath")
        linha.operation = "LESS_THAN"
        links.new(vor.outputs["Distance"], linha.inputs[0])
        linha.inputs[1].default_value = float(kv.get("trinca_larg", "0.045"))
        rad = nodes.new("ShaderNodeVectorMath")
        rad.operation = "LENGTH"
        links.new(pl.outputs[0], rad.inputs[0])
        m_rad = nodes.new("ShaderNodeMath")
        m_rad.operation = "LESS_THAN"
        links.new(rad.outputs["Value"], m_rad.inputs[0])
        m_rad.inputs[1].default_value = DIAL_R * float(kv.get("trinca_raio", "0.78"))
        imp = nodes.new("ShaderNodeVectorMath")      # distancia ao ponto de impacto
        imp.operation = "DISTANCE"
        links.new(pl.outputs[0], imp.inputs[0])
        imp.inputs[1].default_value = (0.0, DIAL_R * 0.22, DIAL_R * 0.18)
        m_imp = nodes.new("ShaderNodeMath")
        m_imp.operation = "LESS_THAN"
        links.new(imp.outputs["Value"], m_imp.inputs[0])
        m_imp.inputs[1].default_value = DIAL_R * float(kv.get("trinca_alcance", "0.85"))
        sx = nodes.new("ShaderNodeSeparateXYZ")
        links.new(tc2.outputs["Object"], sx.inputs[0])
        m_fr = nodes.new("ShaderNodeMath")
        m_fr.operation = "GREATER_THAN"
        links.new(sx.outputs[0], m_fr.inputs[0])
        m_fr.inputs[1].default_value = DIAL_X - 0.012 / max(MALHA.matrix_world.to_scale()[0], 1e-6)
        t1 = nodes.new("ShaderNodeMath")
        t1.operation = "MULTIPLY"
        links.new(linha.outputs[0], t1.inputs[0])
        links.new(m_rad.outputs[0], t1.inputs[1])
        t2 = nodes.new("ShaderNodeMath")
        t2.operation = "MULTIPLY"
        links.new(t1.outputs[0], t2.inputs[0])
        links.new(m_imp.outputs[0], t2.inputs[1])
        t3 = nodes.new("ShaderNodeMath")
        t3.operation = "MULTIPLY"
        links.new(t2.outputs[0], t3.inputs[0])
        links.new(m_fr.outputs[0], t3.inputs[1])
        ctr = nodes.new("ShaderNodeMix")
        ctr.data_type, ctr.blend_type = "RGBA", "MIX"
        links.new(t3.outputs[0], ctr.inputs[0])
        links.new(saida, ctr.inputs[6])
        ctr.inputs[7].default_value = _hex_lin("0B0C16")
        saida = ctr.outputs[2]
    # vermelho de perigo em 3 tons, por regiao: R = lente, G = laminas, B = cabeca
    at = nodes.new("ShaderNodeAttribute")
    at.attribute_name = "verm"
    at.attribute_type = "GEOMETRY"
    sep = nodes.new("ShaderNodeSeparateColor")
    links.new(at.outputs["Color"], sep.inputs[0])
    vals = []
    termos = []
    for i in range(3):
        val = nodes.new("ShaderNodeValue")
        val.outputs[0].default_value = 0.0
        mf = nodes.new("ShaderNodeMath")
        mf.operation = "MULTIPLY"
        links.new(sep.outputs[i], mf.inputs[0])
        links.new(val.outputs[0], mf.inputs[1])
        vals.append(val)
        if i == 2 and fonte is not None:
            mfb = nodes.new("ShaderNodeMath")
            mfb.operation = "MULTIPLY"
            links.new(mf.outputs[0], mfb.inputs[0])
            links.new(mb.outputs[0], mfb.inputs[1])
            # vermelho da cabeca SO no aro de latao: tira o mostrador (md = 1 no marfim)
            sem_mos = nodes.new("ShaderNodeMath")
            sem_mos.operation = "SUBTRACT"
            sem_mos.inputs[0].default_value = 1.0
            links.new(md.outputs[0], sem_mos.inputs[1])
            mfc = nodes.new("ShaderNodeMath")
            mfc.operation = "MULTIPLY"
            links.new(mfb.outputs[0], mfc.inputs[0])
            links.new(sem_mos.outputs[0], mfc.inputs[1])
            termos.append(mfc)
        else:
            termos.append(mf)
    mx1 = nodes.new("ShaderNodeMath")
    mx1.operation = "MAXIMUM"
    links.new(termos[0].outputs[0], mx1.inputs[0])
    links.new(termos[1].outputs[0], mx1.inputs[1])
    mx2 = nodes.new("ShaderNodeMath")
    mx2.operation = "MAXIMUM"
    links.new(mx1.outputs[0], mx2.inputs[0])
    links.new(termos[2].outputs[0], mx2.inputs[1])
    r_verm = monta_rampa(nodes, links, bw.outputs[0], _hex_lin("8E1F22"), VERMELHO, _hex_lin("FF6A5E"), P1_RAMPA, float(kv.get("verm_p2", "0.70")))
    mv = nodes.new("ShaderNodeMix")
    mv.data_type, mv.blend_type = "RGBA", "MIX"
    links.new(mx2.outputs[0], mv.inputs[0])
    links.new(saida, mv.inputs[6])
    links.new(r_verm, mv.inputs[7])
    VERM_NODES.append(vals)
    links.new(mv.outputs[2], em.inputs[0])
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


def prepara_pose(anim, k, n, d="se"):
    pivo.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    A.aplica(arm, anim, k, n, d)


def piso_z(anim, k, pts):
    if A.chao(anim, k) == "tudo":
        return min(p.z for p in pts)
    return min(pts[i].z for i in np.where(PES)[0])


prepara_pose("idle", 0, SPEC["idle"])
pts = pontos()
zmin = piso_z("idle", 0, pts)
pe = [pts[i] for i in np.where(PES)[0]]
CX = (min(p.x for p in pe) + max(p.x for p in pe)) / 2.0
CY = (min(p.y for p in pe) + max(p.y for p in pe)) / 2.0


def matriz_base(fator, dz, d, dx=0.0, dy=0.0):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO), 4, "Z") @ Matrix.Scale(fator, 4)
            @ Matrix.Translation((-CX + dx, -CY + dy, -zmin + dz)))


pivo.matrix_world = matriz_base(1.0, 0.0, "se")
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted()
_ps = pontos()
ys = [(inv @ p).y for p in _ps]
alto = (max(ys) - min(ys)) / B.PX
FATOR = ALTURA / alto
print(f"ESCALA fator={FATOR:.4f} alto_antes_px={alto:.1f} alvo={ALTURA}", flush=True)

for _k, _v in kv.items():
    if _k.startswith("t_"):
        A.TUNE[_k[2:]] = float(_v)

info = {"altura_px_pedida": ALTURA, "fator": FATOR, "pivo": list(PIVO_PX), "anims": {}, "giro": GIRO}


def passada(nome, vista, filtro, amostras, caminho):
    B._passada(todos, nome)
    sc.view_settings.view_transform = vista
    sc.render.filter_size = filtro
    sc.eevee.taa_render_samples = amostras
    sc.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


def matriz_quadro(d, dx, zlow, dz):
    return (Matrix.Rotation(math.radians(B.DIRECOES[d] + GIRO), 4, "Z") @ Matrix.Scale(FATOR, 4)
            @ Matrix.Translation((-CX + dx, -CY, -zlow + dz / FATOR)))


def vermelho_do_quadro(anim, k, n):
    """(lente, laminas, cabeca): vermelho so no quadro de trava (ultimo do aviso_x) e nos quadros de acerto."""
    z = (0.0, 0.0, 0.0)
    if "verm_todos" in kv:
        return (1.0, 1.0, 1.0)
    if anim == "aviso_a" and k == n - 1:
        return (0.0, 1.0, 0.0)
    if anim == "ataque_a" and k == 0:
        return (0.0, 1.0, 0.0)
    if anim == "aviso_b" and k == n - 1:
        return (1.0, 0.0, 0.0)
    if anim == "ataque_b" and k in (0, n - 1):
        return (1.0, 0.0, 0.0)
    if anim == "aviso_c" and k == n - 1:
        return (1.0, 0.0, 1.0)
    if anim == "ataque_c" and k == 0:
        return (1.0, 0.0, 1.0)
    if anim == "aviso_d" and k == n - 1:
        return (0.0, 1.0, 0.0)
    if anim == "ataque_d" and k in (0, 2, 4):
        return (0.0, 1.0, 0.0)
    return z


for anim in ANIMS:
    n = SPEC[anim]
    info["anims"][anim] = {"quadros": n}
    quadros = list(KS) if KS is not None else list(range(n))
    quadros = [k for k in quadros if k < n]
    base_z = {}
    for d in DIRS:
        ymins = []
        for k in ([0] if anim == "morte" else (range(n) if KS is None else quadros)):
            pivo.matrix_world = Matrix.Identity(4)
            bpy.context.view_layer.update()
            A.aplica(arm, anim, k, n, d)
            pts_ = pontos()
            zlow = piso_z(anim, k, pts_)
            pivo.matrix_world = matriz_quadro(d, 0.0, zlow, 0.0)
            bpy.context.view_layer.update()
            ps = pontos()
            if A.chao(anim, k) == "tudo":
                ymins.append(min((inv @ p).y for p in ps))
            else:
                ymins.append(min((inv @ ps[i]).y for i in np.where(PES)[0]))
        base_z[d] = (0.0 - min(ymins)) / math.cos(B.ELEV)
    for k in quadros:
        vr = vermelho_do_quadro(anim, k, n)
        SK_LAM.value = 1.0 if (vr[1] > 0 and anim in ("aviso_a", "ataque_a", "aviso_d", "ataque_d")) else 0.0
        for vals in VERM_NODES:
            for i in range(3):
                vals[i].outputs[0].default_value = vr[i]
        for d in DIRS:
            pivo.matrix_world = Matrix.Identity(4)
            bpy.context.view_layer.update()
            A.aplica(arm, anim, k, n, d)
            pts_ = pontos()
            zlow = piso_z(anim, k, pts_)
            dz = base_z[d]
            if A.chao(anim, k) == "tudo" and anim == "morte":
                pivo.matrix_world = matriz_quadro(d, 0.0, zlow, 0.0)
                bpy.context.view_layer.update()
                ps = pontos()
                dz = (0.0 - min((inv @ p).y for p in ps)) / math.cos(B.ELEV)
            pivo.matrix_world = matriz_quadro(d, 0.0, zlow, dz)
            bpy.context.view_layer.update()
            pref = os.path.join(SAIDA, f"{anim}_{d}_{k:02d}")
            if hasattr(A, "info_pes"):   # folhas-guia: pes pelo osso (nao pela imagem)
                info["anims"][anim].setdefault(d, {})[f"pes_{k}"] = A.info_pes(arm, inv, B.PX)
            if "medir" not in kv:
                passada("toon", "Standard", 1.5, TAA, pref + "_toon.png")
                passada("nor", "Raw", 1.0, 8, pref + "_nor.png")
                passada("prof", "Raw", 0.0, 1, pref + "_prof.png")
            cs = [inv @ p for p in pontos()]
            info["anims"][anim].setdefault(d, {})[k] = {
                "y_min_px": round(min(c.y for c in cs) / B.PX, 1), "y_max_px": round(max(c.y for c in cs) / B.PX, 1),
                "x_min_px": round(min(c.x for c in cs) / B.PX, 1), "x_max_px": round(max(c.x for c in cs) / B.PX, 1),
            }
        print("QUADRO_OK", anim, k, flush=True)
with open(os.path.join(SAIDA, "info_vigia.json"), "w", encoding="utf-8") as f:
    json.dump(info, f, indent=1)





