# -*- coding: utf-8 -*-
"""ajusta_vigia.py - Conserta o modelo 3D bruto do Vigia (Tripo texto v2) no Blender sem janela.

Uso:
  blender.exe -b --factory-startup --python ajusta_vigia.py -- <entrada.glb> <saida.glb> <patches.png> <tex_saida.png> <medidas.json>

Consertos aplicados (ordem do Diretor de Arte):
  a) Braco direito (y < 0, a esquerda de quem olha de frente): corta braco/escudo/lamina abaixo da ombreira
     sem tocar na perna nem no pe, e instala o PENDULO (junta de latao sob o ombro + haste longa e fina
     caindo ~20 deg para fora SEM tocar o corpo + peso em forma de lente com aro de latao escuro #8A6A2A).
  b) Braco esquerdo (y > 0): corta o cotovelo/punho/laminas antigas e instala um CUBO mecanico
     com EXATAMENTE DOIS ponteiros-lamina bem separados em V para baixo e para fora: hora curto e grosso,
     minuto longo e fino (ferro #4A4F5C / #6B7285, encaixe #8A6A2A).
  c) Cabeca: remove 100% do arco-halo de latao (sem deixar chifrinhos), cresce a cabeca (~1,65x;
     1/4 a 1/3 da altura total), alinha para a frente e encaixa aro de latao #8A6A2A + mostrador com vidro
     (#AEA793, so 12 marcas, sem algarismo nem hora legivel).
  d) Costas: remove a ilha solta da haste que sobe nas costas e instala uma CHAVE DE CORDA GIGANTE de latao
     (#8A6A2A / #6B4A1E) no meio das costas, maior que a cabeca e escondida atras do torso na vista de frente.
  e) Cor: leva o azul-marinho saturado para ferro #4A4F5C com luz #6B7285, latao #8A6A2A / #6B4A1E,
     mostrador #AEA793; nada mais claro que #B9B2A0, sem ouro, sem ciano, sem vermelho.
"""
import sys
import os
import json
import math
import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
src_glb, dst_glb, patches_png, tex_out, med_out = args[0], args[1], args[2], args[3], args[4]

# ------------------------------------------------------------------
# Helpers de UV para a tira 2048x256 colada embaixo (v in [0.0, 0.125])
# A textura original recolorida ocupa v in [0.125, 1.0].
# ------------------------------------------------------------------
def uv_swatch(idx):
    px = 512.0 + idx * 128.0 + 64.0
    py = 128.0
    return (px / 2048.0, (256.0 - py) / 2048.0)

UV_LATAO       = uv_swatch(0)
UV_LATAO_ESC   = uv_swatch(1)
UV_FERRO       = uv_swatch(2)
UV_FERRO_CLARO = uv_swatch(3)
UV_FERRO_ESC   = uv_swatch(4)
UV_FERRO_MED   = uv_swatch(5)
UV_LATAO_LUZ   = uv_swatch(6)

def uv_patch_disc(x0_px, u_norm, v_norm):
    px = x0_px + (0.5 + 0.48 * u_norm) * 256.0
    py = (0.5 - 0.48 * v_norm) * 256.0
    return (px / 2048.0, (256.0 - py) / 2048.0)

# ------------------------------------------------------------------
# 1. Importar GLB e unir malha
# ------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src_glb)
obs = [o for o in bpy.data.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in obs:
    o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]
if len(obs) > 1:
    bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
for nome in ("custom_normal", "sharp_face"):
    at = me.attributes.get(nome)
    if at:
        me.attributes.remove(at)

# ------------------------------------------------------------------
# 2. Recolorir a textura original (item e) e compor 2048x2048 com patches
# ------------------------------------------------------------------
img_orig = next(i for i in bpy.data.images if i.size[0] > 0)
w0, h0 = img_orig.size
px_raw = np.array(img_orig.pixels[:], dtype=np.float32).reshape(h0, w0, 4)
rgb = px_raw[..., :3].copy()

def rgb_to_hsv(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    mx = c.max(-1); mn = c.min(-1); d = mx - mn
    hh = np.zeros_like(mx)
    m = d > 1e-6
    rm = m & (mx == r)
    gm = m & (mx == g) & ~rm
    bm = m & ~rm & ~gm
    hh[rm] = ((g - b)[rm] / d[rm]) % 6.0
    hh[gm] = (b - r)[gm] / d[gm] + 2.0
    hh[bm] = (r - g)[bm] / d[bm] + 4.0
    hh = hh / 6.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0.0)
    return hh, s, mx

def hsv_to_rgb(hh, s, v):
    i = np.floor(hh * 6.0).astype(int) % 6
    f = hh * 6.0 - np.floor(hh * 6.0)
    p = v * (1.0 - s); q = v * (1.0 - f * s); t = v * (1.0 - (1.0 - f) * s)
    out = np.zeros(hh.shape + (3,), dtype=np.float32)
    for k, (rr, gg, bb) in enumerate(((v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q))):
        m = (i == k)
        out[m, 0] = rr[m]; out[m, 1] = gg[m]; out[m, 2] = bb[m]
    return out

H, S, V = rgb_to_hsv(rgb)
H2, S2, V2 = H.copy(), S.copy(), V.copy()

is_brass = (S > 0.18) & (V > 0.12) & (H >= 0.045) & (H <= 0.19)
is_rust = (S > 0.18) & (V > 0.08) & ((H < 0.045) | (H > 0.90))
is_old_dial = (V > 0.56) & (H >= 0.07) & (H <= 0.19) & (S <= 0.45)
is_brass = is_brass & ~is_old_dial
is_iron = ~is_brass & ~is_rust & ~is_old_dial

# 2a) Ferro: azul saturado -> ferro #4A4F5C (H=0.620, S=0.195, V=0.36) .. luz #6B7285 (V=0.52)
v_ir = V[is_iron]
v_ir_new = np.clip(0.11 + 0.52 * np.power(np.clip(v_ir, 0.0, 1.0), 0.62), 0.10, 0.55)
H2[is_iron] = 0.620
S2[is_iron] = np.clip(0.10 + 0.18 * S[is_iron], 0.11, 0.20)
V2[is_iron] = v_ir_new

# 2b) Latao: #8A6A2A / #6B4A1E (sem ouro)
H2[is_brass] = 0.106
S2[is_brass] = np.clip(0.50 + 0.26 * S[is_brass], 0.50, 0.68)
V2[is_brass] = np.clip(V[is_brass] * 0.86 + 0.06, 0.20, 0.53)

# 2c) Ferrugem/vermelho/roxo -> latao escuro #6B4A1E (sem vermelho)
H2[is_rust] = 0.095
S2[is_rust] = np.clip(S[is_rust] * 0.72, 0.18, 0.50)
V2[is_rust] = np.clip(V[is_rust] * 0.88 + 0.08, 0.16, 0.41)

# 2d) Resto de mostrador antigo -> marfim acinzentado #AEA793
H2[is_old_dial] = 0.123
S2[is_old_dial] = np.clip(S[is_old_dial], 0.12, 0.18)
V2[is_old_dial] = np.clip(V[is_old_dial] * 0.85, 0.52, 0.68)

rgb_new = np.clip(hsv_to_rgb(H2, S2, V2), 0.0, 1.0)
mx_new = rgb_new.max(-1, keepdims=True)
scale_cap = np.where(mx_new > 0.715, 0.715 / np.maximum(mx_new, 1e-6), 1.0)
rgb_new = rgb_new * scale_cap

px_top_full = np.ones((h0, w0, 4), dtype=np.float32)
px_top_full[..., :3] = rgb_new
tmp_top = bpy.data.images.new("tmp_top", w0, h0, alpha=True)
tmp_top.pixels.foreach_set(px_top_full.reshape(-1))
tmp_top.scale(2048, 1792)
top_arr = np.array(tmp_top.pixels[:], dtype=np.float32).reshape(1792, 2048, 4)

img_pat = bpy.data.images.load(patches_png)
pat_arr = np.array(img_pat.pixels[:], dtype=np.float32).reshape(256, 2048, 4)

final_arr = np.concatenate([pat_arr, top_arr], axis=0)
# Teto rigido global pos-composicao/resize: garante 0.000% pixels acima de #B9B2A0 (L=72.7)
mx_fin = final_arr[..., :3].max(-1, keepdims=True)
cap_fin = np.where(mx_fin > 0.710, 0.710 / np.maximum(mx_fin, 1e-6), 1.0)
final_arr[..., :3] = np.clip(final_arr[..., :3] * cap_fin, 0.0, 0.710)
os.makedirs(os.path.dirname(os.path.abspath(tex_out)), exist_ok=True)
nova_img = bpy.data.images.new("Vigia_Textura_Ajustada", 2048, 2048, alpha=True)
nova_img.pixels.foreach_set(final_arr.reshape(-1))
nova_img.filepath_raw = tex_out
nova_img.file_format = "PNG"
nova_img.save()

# ------------------------------------------------------------------
# 3. Malha base: remove_doubles, remapeia UVs para [0.125, 1.0], tira ilha da haste
# ------------------------------------------------------------------
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
bm.verts.ensure_lookup_table()
bm.faces.ensure_lookup_table()

uvl = bm.loops.layers.uv.active
for f in bm.faces:
    for l in f.loops:
        l[uvl].uv.y = 0.125 + 0.875 * l[uvl].uv.y

def keep_largest_island(bmx):
    bmx.verts.ensure_lookup_table()
    vis = set()
    ilhas = []
    for v in bmx.verts:
        if v.index in vis:
            continue
        q = [v]; vis.add(v.index); comp = []
        while q:
            u = q.pop(); comp.append(u)
            for e in u.link_edges:
                w = e.other_vert(u)
                if w.index not in vis:
                    vis.add(w.index); q.append(w)
        ilhas.append(comp)
    ilhas.sort(key=len, reverse=True)
    if len(ilhas) > 1:
        apagar = [v for comp in ilhas[1:] for v in comp]
        bmesh.ops.delete(bmx, geom=apagar, context="VERTS")
    return [len(c) for c in ilhas]

ilhas_ini = keep_largest_island(bm)
print("ILHAS_INICIAIS", ilhas_ini)

def fill_open_loops(bmx, uv_fill, cond_fn):
    bmx.edges.ensure_lookup_table()
    open_edges = [e for e in bmx.edges if e.is_boundary and all(cond_fn(v.co) for v in e.verts)]
    if open_edges:
        r = bmesh.ops.triangle_fill(bmx, edges=open_edges, use_beauty=True)
        for g in r["geom"]:
            if isinstance(g, bmesh.types.BMFace):
                for l in g.loops:
                    l[uvl].uv = uv_fill
        return len(open_edges)
    return 0

# ------------------------------------------------------------------
# 4. Cortes cirurgicos (preservando 100% das pernas/pes e sem sobrar chifrinhos/lascas):
#   4a) Braco direito (y < 0): corta SO o gargalo logo abaixo da ombreira (z in [-0.04, 0.028], y < -0.21, x < 0.02)
#       + qualquer parte do escudo em z > -0.25 e x > 0.08 -> keep_largest_island remove o resto sem tocar nos pes!
#   4b) Braco esquerdo (y > 0): corta o braco superior limpo em z in [-0.08, -0.002], y > 0.24
#       -> keep_largest_island remove cotovelo/punho/laminas antigas sem deixar lasca!
#   4c) Halo no topo da cabeca: a esfera da cabeca original tem centro (-0.130, +0.015, 0.280) e raio ~0.082.
#       Os pes do arco-halo saem da lateral/topo da cabeca acima de z = 0.312 onde r_yz > 0.068 ou z > 0.352!
# ------------------------------------------------------------------
# 4a) Corte braco direito (gargalo abaixo da ombreira + garantia no escudo, sempre z > -0.28 -> pes 100% intactos!)
v_cut_R = [v for v in bm.verts if (
    (v.co.y < -0.205 and -0.045 < v.co.z < 0.028 and v.co.x < 0.03) or
    (v.co.y < -0.15 and v.co.x > 0.08 and -0.26 < v.co.z < 0.12)
)]
bmesh.ops.delete(bm, geom=v_cut_R, context="VERTS")
ilhas_R = keep_largest_island(bm)
fill_open_loops(bm, UV_FERRO_ESC, lambda p: p.y < -0.18 and -0.02 < p.z < 0.06)

# 4b) Corte braco esquerdo (corta no cilindro limpo do braco superior, acima da junta antiga!)
v_cut_L = [v for v in bm.verts if (v.co.y > 0.245 and -0.16 < v.co.z < -0.002)]
bmesh.ops.delete(bm, geom=v_cut_L, context="VERTS")
ilhas_L = keep_largest_island(bm)
fill_open_loops(bm, UV_FERRO_ESC, lambda p: p.y > 0.22 and -0.03 < p.z < 0.03)

# 4c) Remove 100% da cabeca antiga acima do pescoco (z > 0.202, |y| < 0.145) para construir caixa de relogio fechada
#     (elimina halo, chifrinhos, buraco no topo e qualquer vestigio do mostrador antigo 12:10)
v_cut_head = [v for v in bm.verts if (v.co.z > 0.202 and abs(v.co.y) < 0.145)]
bmesh.ops.delete(bm, geom=v_cut_head, context="VERTS")
ilhas_H = keep_largest_island(bm)
fill_open_loops(bm, UV_FERRO_ESC, lambda p: p.z > 0.18 and abs(p.y) < 0.14)

print("ILHAS_POS_CORTES", {"R": ilhas_R, "L": ilhas_L, "H": ilhas_H})

# ------------------------------------------------------------------
# 5. Item (c): CABECA = CAIXA DE RELOGIO GRANDE E FECHADA (~1.7x; 1/4 a 1/3 da altura)
# ------------------------------------------------------------------
# Posicao alinhada sobre o centro do torso (x ~ -0.095, y = 0.0)
h_cx = -0.092
h_z0 = 0.200
dial_R_outer = 0.132
dial_R_inner = 0.106
dial_cz = h_z0 + 0.128  # centro em z = 0.328 -> cabeca vai de z=0.196 ate z=0.460 (diametro 0.264 = 28% da altura!)
dial_cy = 0.0
dial_x_front = -0.008   # face frontal do mostrador bem alinhada acima do peito
print("CABECA_NOVA", {"cx": h_cx, "dial_x": dial_x_front, "dial_cz": dial_cz, "diam": round(dial_R_outer * 2.0, 4)})

# ------------------------------------------------------------------
# Helpers de geometria solida
# ------------------------------------------------------------------
def set_uv_faces(faces, uv):
    for f in faces:
        for l in f.loops:
            l[uvl].uv = uv

def add_cylinder(bmx, p0, p1, r0, r1, segs, uv, cap0=True, cap1=True):
    p0 = Vector(p0); p1 = Vector(p1)
    axis = p1 - p0
    if axis.length < 1e-6:
        return []
    z = axis.normalized()
    ref = Vector((1, 0, 0)) if abs(z.x) < 0.8 else Vector((0, 1, 0))
    x = z.cross(ref).normalized()
    y = z.cross(x).normalized()
    ring0, ring1 = [], []
    for k in range(segs):
        a = 2.0 * math.pi * k / segs
        d = x * math.cos(a) + y * math.sin(a)
        ring0.append(bmx.verts.new(p0 + d * r0))
        ring1.append(bmx.verts.new(p1 + d * r1))
    fs = []
    for k in range(segs):
        kn = (k + 1) % segs
        fs.append(bmx.faces.new((ring0[k], ring0[kn], ring1[kn], ring1[k])))
    if cap0:
        fs.append(bmx.faces.new(ring0[::-1]))
    if cap1:
        fs.append(bmx.faces.new(ring1))
    set_uv_faces(fs, uv)
    return fs

def add_revolved_profile(bmx, origin, axis_dir, profile_rz, segs, uv_list=None, uv_default=UV_LATAO):
    origin = Vector(origin)
    z = Vector(axis_dir).normalized()
    ref = Vector((0, 0, 1)) if abs(z.z) < 0.8 else Vector((0, 1, 0))
    x = z.cross(ref).normalized()
    y = z.cross(x).normalized()
    rings = []
    for r, zz in profile_rz:
        if r <= 1e-6:
            rings.append([bmx.verts.new(origin + z * zz)])
        else:
            ring = []
            for k in range(segs):
                a = 2.0 * math.pi * k / segs
                ring.append(bmx.verts.new(origin + z * zz + (x * math.cos(a) + y * math.sin(a)) * r))
            rings.append(ring)
    fs = []
    for i in range(len(rings) - 1):
        rA, rB = rings[i], rings[i + 1]
        uv = uv_list[i] if (uv_list and i < len(uv_list)) else uv_default
        seg_fs = []
        if len(rA) == 1 and len(rB) > 1:
            for k in range(segs):
                kn = (k + 1) % segs
                seg_fs.append(bmx.faces.new((rA[0], rB[k], rB[kn])))
        elif len(rA) > 1 and len(rB) == 1:
            for k in range(segs):
                kn = (k + 1) % segs
                seg_fs.append(bmx.faces.new((rA[k], rB[0], rA[kn])))
        elif len(rA) > 1 and len(rB) > 1:
            for k in range(segs):
                kn = (k + 1) % segs
                seg_fs.append(bmx.faces.new((rA[k], rA[kn], rB[kn], rB[k])))
        set_uv_faces(seg_fs, uv)
        fs.extend(seg_fs)
    return fs

def add_box(bmx, center, mat_rot, sx, sy, sz, uv, bevel_w=0.0):
    antes = set(bmx.faces[:])
    M = Matrix.Translation(Vector(center)) @ mat_rot.to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bmx, size=1.0, matrix=M)
    verts = ret["verts"]
    if bevel_w > 0.0:
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(bmx, geom=edges, offset=bevel_w, segments=2, affect="EDGES", clamp_overlap=True)
    faces = [f for f in bmx.faces if f not in antes]
    set_uv_faces(faces, uv)
    return faces

def add_planar_disc_x(bmx, x_base, cy, cz, radius, bulge_x, segs, patch_x0, rings=4, face_sign=1):
    center_v = bmx.verts.new(Vector((x_base + face_sign * bulge_x, cy, cz)))
    ring_vs = []
    for ir in range(1, rings + 1):
        frac = ir / float(rings)
        rr = radius * frac
        bx = bulge_x * math.sqrt(max(0.0, 1.0 - frac * frac * 0.92))
        ring = []
        for k in range(segs):
            a = 2.0 * math.pi * k / segs
            py = cy + rr * math.cos(a)
            pz = cz + rr * math.sin(a)
            ring.append(bmx.verts.new(Vector((x_base + face_sign * bx, py, pz))))
        ring_vs.append(ring)
    fs = []
    for k in range(segs):
        kn = (k + 1) % segs
        verts_f = (center_v, ring_vs[0][k], ring_vs[0][kn]) if face_sign > 0 else (center_v, ring_vs[0][kn], ring_vs[0][k])
        fs.append(bmx.faces.new(verts_f))
    for ir in range(rings - 1):
        rA, rB = ring_vs[ir], ring_vs[ir + 1]
        for k in range(segs):
            kn = (k + 1) % segs
            verts_f = (rA[k], rB[k], rB[kn], rA[kn]) if face_sign > 0 else (rA[k], rA[kn], rB[kn], rB[k])
            fs.append(bmx.faces.new(verts_f))
    for f in fs:
        for l in f.loops:
            co = l.vert.co
            u_n = ((co.y - cy) / radius) * face_sign
            v_n = (co.z - cz) / radius
            l[uvl].uv = uv_patch_disc(patch_x0, u_n, v_n)
    return fs

# ------------------------------------------------------------------
# 5b. Caixa de Relogio Fechada + Aro de Latao + Mostrador com Vidro + Pescoco (item c)
# ------------------------------------------------------------------
# Carcaca fechada do relogio (revolucao em torno de +X a partir de dial_x_front):
# Vai da cupula traseira fechada (dx = -0.208) ate o encaixe sob o aro frontal (dx = -0.020), estanque!
prof_caixa = [
    (0.0,                 -0.212),
    (dial_R_outer * 0.42, -0.208),
    (dial_R_outer * 0.68, -0.195),
    (dial_R_outer * 0.88, -0.172),
    (dial_R_outer * 0.98, -0.140),
    (dial_R_outer * 1.00, -0.095),
    (dial_R_outer * 1.02, -0.088),
    (dial_R_outer * 1.02, -0.072),
    (dial_R_outer * 0.99, -0.066),
    (dial_R_outer * 0.98, -0.025),
    (dial_R_inner * 0.94, -0.025),
]
uvs_caixa = [
    UV_FERRO_ESC,   # centro tampa traseira
    UV_FERRO,       # placa traseira
    UV_FERRO_ESC,   # chanfro traseiro
    UV_FERRO,       # curva traseira
    UV_FERRO_MED,   # tambor principal
    UV_FERRO_ESC,   # friso central (borda)
    UV_FERRO_CLARO, # crista do friso
    UV_FERRO_ESC,   # borda do friso
    UV_FERRO_MED,   # tambor frontal
    UV_FERRO_ESC,   # encaixe do aro
]
add_revolved_profile(bm, (dial_x_front, dial_cy, dial_cz), (1, 0, 0), prof_caixa, 40, uv_list=uvs_caixa)

# Detalhe na nuca/tampa traseira da cabeca: anel de latao escuro + 4 rebites (le bem de costas e 3/4 costas!)
add_cylinder(bm, (dial_x_front - 0.192, dial_cy, dial_cz), (dial_x_front - 0.216, dial_cy, dial_cz), 0.068, 0.062, 24, UV_LATAO_ESC)
add_cylinder(bm, (dial_x_front - 0.210, dial_cy, dial_cz), (dial_x_front - 0.220, dial_cy, dial_cz), 0.048, 0.046, 24, UV_FERRO_ESC)
for k in range(4):
    a = math.radians(k * 90.0 + 45.0)
    py = dial_cy + 0.056 * math.cos(a)
    pz = dial_cz + 0.056 * math.sin(a)
    add_cylinder(bm, (dial_x_front - 0.210, py, pz), (dial_x_front - 0.222, py, pz), 0.006, 0.005, 8, UV_LATAO)

# Tambores / "orelhas" laterais de caixa de relogio (iguais ao estilo do bruto, em y = +/- dial_R_outer)
for sg in (-1.0, 1.0):
    x_ear = dial_x_front - 0.095
    add_cylinder(bm, (x_ear, sg * (dial_R_outer * 0.88), dial_cz), (x_ear, sg * (dial_R_outer + 0.022), dial_cz), 0.050, 0.044, 20, UV_FERRO_ESC)
    add_cylinder(bm, (x_ear, sg * (dial_R_outer + 0.014), dial_cz), (x_ear, sg * (dial_R_outer + 0.030), dial_cz), 0.034, 0.030, 18, UV_FERRO_MED)
    add_cylinder(bm, (x_ear, sg * (dial_R_outer + 0.024), dial_cz), (x_ear, sg * (dial_R_outer + 0.034), dial_cz), 0.018, 0.014, 14, UV_LATAO_ESC)

# Aro frontal chanfrado de latao #8A6A2A envolvendo o mostrador
prof_aro = [
    (dial_R_inner * 0.94, -0.040),
    (dial_R_outer * 1.00, -0.040),
    (dial_R_outer * 1.04, -0.016),
    (dial_R_outer * 1.02, +0.018),
    (dial_R_outer * 0.95, +0.026),
    (dial_R_inner * 1.01, +0.026),
    (dial_R_inner * 0.99, +0.008),
    (dial_R_inner * 0.94, +0.004),
]
uvs_aro = [UV_FERRO_ESC, UV_LATAO_ESC, UV_LATAO, UV_LATAO_LUZ, UV_LATAO, UV_LATAO_ESC, UV_LATAO_ESC]
add_revolved_profile(bm, (dial_x_front, dial_cy, dial_cz), (1, 0, 0), prof_aro, 40, uv_list=uvs_aro)

for k in range(8):
    a = math.radians(k * 45.0 + 22.5)
    rm = 0.5 * (dial_R_inner + dial_R_outer)
    py = dial_cy + rm * math.cos(a)
    pz = dial_cz + rm * math.sin(a)
    add_cylinder(bm, (dial_x_front + 0.022, py, pz), (dial_x_front + 0.030, py, pz), 0.0065, 0.0045, 8, UV_LATAO_ESC)

add_planar_disc_x(bm, dial_x_front + 0.006, dial_cy, dial_cz, dial_R_inner * 1.01, 0.014, 40, patch_x0=0, rings=4, face_sign=1)

# Colar/pescoco robusto ligando o topo do torso (z=0.175) a base da caixa da cabeca (z=0.225)
x_neck = dial_x_front - 0.090
add_cylinder(bm, (x_neck, 0.0, 0.165), (x_neck, 0.0, 0.228), 0.072, 0.064, 24, UV_FERRO_ESC)
add_cylinder(bm, (x_neck, 0.0, 0.184), (x_neck, 0.0, 0.204), 0.080, 0.078, 24, UV_LATAO_ESC)

# ------------------------------------------------------------------
# 6. Item (a): BRACO DIREITO = PENDULO (haste longa ~20 deg para fora + peso em lente)
# ------------------------------------------------------------------
P_sh_R = Vector((-0.120, -0.268, 0.048))
ang_pend = math.radians(20.0)
dir_pend = Vector((0.0, -math.sin(ang_pend), -math.cos(ang_pend))).normalized()
L_haste = 0.425
P_lens_C = P_sh_R + dir_pend * L_haste

# Soquete / junta de ombro sob a ombreira direita
add_cylinder(bm, P_sh_R - dir_pend * 0.032, P_sh_R + dir_pend * 0.022, 0.040, 0.034, 18, UV_FERRO_ESC)
add_cylinder(bm, P_sh_R + dir_pend * 0.014, P_sh_R + dir_pend * 0.044, 0.029, 0.022, 18, UV_LATAO)
add_cylinder(bm, P_sh_R + dir_pend * 0.044, P_sh_R + dir_pend * 0.060, 0.024, 0.014, 16, UV_LATAO_ESC)

# Haste longa e fina de ferro (#4A4F5C/#575D6D) com dois aneis de latao
add_cylinder(bm, P_sh_R + dir_pend * 0.052, P_lens_C - dir_pend * 0.068, 0.0120, 0.0105, 16, UV_FERRO_MED)
for t_ring in (0.17, 0.305):
    pr = P_sh_R + dir_pend * t_ring
    add_cylinder(bm, pr - dir_pend * 0.010, pr + dir_pend * 0.010, 0.017, 0.017, 16, UV_LATAO)
add_cylinder(bm, P_lens_C - dir_pend * 0.095, P_lens_C - dir_pend * 0.065, 0.016, 0.022, 16, UV_LATAO)

# Peso em forma de lente biconvexa (aro latao escuro #8A6A2A)
R_lens = 0.088
prof_lens_rim = [
    (R_lens * 0.80, -0.020),
    (R_lens * 0.96, -0.015),
    (R_lens * 1.02, -0.006),
    (R_lens * 1.02, +0.006),
    (R_lens * 0.96, +0.015),
    (R_lens * 0.80, +0.020),
]
uvs_lens = [UV_LATAO_ESC, UV_LATAO, UV_LATAO_LUZ, UV_LATAO, UV_LATAO_ESC]
add_revolved_profile(bm, P_lens_C, (1, 0, 0), prof_lens_rim, 36, uv_list=uvs_lens)
add_planar_disc_x(bm, P_lens_C.x + 0.014, P_lens_C.y, P_lens_C.z, R_lens * 0.92, 0.020, 36, patch_x0=256, rings=4, face_sign=1)
add_planar_disc_x(bm, P_lens_C.x - 0.014, P_lens_C.y, P_lens_C.z, R_lens * 0.92, 0.020, 36, patch_x0=256, rings=4, face_sign=-1)
add_cylinder(bm, P_lens_C + dir_pend * (R_lens * 0.88), P_lens_C + dir_pend * (R_lens + 0.034), 0.013, 0.004, 12, UV_LATAO)

# ------------------------------------------------------------------
# 7. Item (b): BRACO ESQUERDO = CUBO + DOIS PONTEIROS-LAMINA EM V ABERTO
# ------------------------------------------------------------------
P_elb_L = Vector((-0.095, 0.340, -0.004))
dir_arm_L = Vector((0.06, 0.48, -0.875)).normalized()
P_cube_C = P_elb_L + dir_arm_L * 0.100

# Junta de cotovelo/punho limpa (cobre 100% o corte do braco superior)
add_cylinder(bm, P_elb_L - dir_arm_L * 0.036, P_elb_L + dir_arm_L * 0.024, 0.038, 0.034, 18, UV_FERRO_ESC)
add_cylinder(bm, P_elb_L + dir_arm_L * 0.012, P_elb_L + dir_arm_L * 0.050, 0.041, 0.037, 18, UV_LATAO)

z_c = dir_arm_L
x_c = Vector((1, 0, 0))
x_c = (x_c - z_c * x_c.dot(z_c)).normalized()
y_c = z_c.cross(x_c).normalized()
M_cube = Matrix((x_c, y_c, z_c)).transposed()

# Cubo mecanico (0.118 x 0.128 x 0.118) bem definido
add_box(bm, P_cube_C, M_cube, 0.114, 0.130, 0.116, UV_FERRO, bevel_w=0.012)
add_box(bm, P_cube_C - z_c * 0.034, M_cube, 0.120, 0.136, 0.022, UV_LATAO_ESC, bevel_w=0.004)
add_box(bm, P_cube_C, M_cube, 0.120, 0.074, 0.070, UV_FERRO_MED, bevel_w=0.005)
add_cylinder(bm, P_cube_C - x_c * 0.063, P_cube_C + x_c * 0.063, 0.024, 0.024, 16, UV_LATAO)

def add_clock_hand_blade(bmx, origin, dir_vec, face_normal, length, w_base, w_max, thick, is_hour=False):
    """Ponteiro-lamina de relogio com espinha central nitida (metade #6B7285, metade #4A4F5C) e guarda #8A6A2A."""
    d = Vector(dir_vec).normalized()
    fn = Vector(face_normal).normalized()
    w_dir = fn.cross(d).normalized()
    fn = d.cross(w_dir).normalized()

    # Guarda/colar de latao na raiz da lamina (distingue claramente a raiz de cada ponteiro)
    add_cylinder(bmx, origin - d * 0.022, origin + d * 0.022, w_base * 0.52, w_base * 0.44, 12, UV_LATAO)
    add_box(bmx, origin + d * 0.016, Matrix((fn, w_dir, d)).transposed(), thick * 1.45, w_base * 1.15, 0.018, UV_LATAO_ESC, bevel_w=0.003)

    if is_hour:
        # HORA: curto e grosso (formato folha/espada curta larga, ponteiro de hora classico)
        secs = [
            (0.04, w_base * 0.44, thick * 0.48),
            (0.24, w_base * 0.56, thick * 0.52),
            (0.50, w_max  * 0.52, thick * 0.55),
            (0.72, w_max  * 0.40, thick * 0.44),
            (0.89, w_max  * 0.16, thick * 0.22),
        ]
    else:
        # MINUTO: longo e fino (formato ponteiro-espada afilado)
        secs = [
            (0.03, w_base * 0.42, thick * 0.48),
            (0.16, w_max  * 0.50, thick * 0.50),
            (0.48, w_max  * 0.36, thick * 0.42),
            (0.78, w_max  * 0.19, thick * 0.26),
            (0.93, w_max  * 0.07, thick * 0.12),
        ]
    rings = []
    for frac, hw, ht in secs:
        c = origin + d * (frac * length)
        # 0: crista frente (+fn), 1: gume dir (+w_dir), 2: crista tras (-fn), 3: gume esq (-w_dir)
        rings.append([
            bmx.verts.new(c + fn * ht),
            bmx.verts.new(c + w_dir * hw),
            bmx.verts.new(c - fn * ht),
            bmx.verts.new(c - w_dir * hw),
        ])
    tip = bmx.verts.new(origin + d * length)
    base_c = bmx.verts.new(origin)

    # Alternar claro (#6B7285) e base (#4A4F5C) entre os 2 lados da crista!
    # k=0 (entre +fn e +w_dir) -> CLARO; k=3 (entre -w_dir e +fn) -> BASE -> espinha central super legivel de frente!
    # k=1 (entre +w_dir e -fn) -> BASE;  k=2 (entre -fn e -w_dir) -> CLARO -> espinha central super legivel de costas!
    fs_light, fs_dark = [], []
    for k in range(4):
        kn = (k + 1) % 4
        fs_dark.append(bmx.faces.new((base_c, rings[0][kn], rings[0][k])))
    for i in range(len(rings) - 1):
        rA, rB = rings[i], rings[i + 1]
        for k in range(4):
            kn = (k + 1) % 4
            f = bmx.faces.new((rA[k], rA[kn], rB[kn], rB[k]))
            if k in (0, 2):
                fs_light.append(f)
            else:
                fs_dark.append(f)
    r_last = rings[-1]
    for k in range(4):
        kn = (k + 1) % 4
        f = bmx.faces.new((r_last[k], r_last[kn], tip))
        if k in (0, 2):
            fs_light.append(f)
        else:
            fs_dark.append(f)
    set_uv_faces(fs_light, UV_FERRO_CLARO)
    set_uv_faces(fs_dark, UV_FERRO)

# Raizes bem separadas na face inferior do cubo -> dois ponteiros em V ABERTO (sem cruzar!)
# Nota: x_c ~ (+1,0,0), z_c ~ (0,+0.48,-0.875) => y_c = z_c x x_c aponta para (-Y, -Z) (INTERNO).
# Portanto lado EXTERNO (+Y) e -y_c, e lado INTERNO (-Y) e +y_c!
out_c = -y_c  # aponta para fora (+Y) e ligeiramente para cima (+Z)
P_blade_root = P_cube_C + z_c * 0.056

# Ponteiro de MINUTO (externo): LONGO E FINO, saindo do canto externo do cubo para fora e para baixo (~50 deg do vertical)
dir_min = Vector((0.06, 0.76, -0.65)).normalized()
add_clock_hand_blade(
    bm, P_blade_root + out_c * 0.036, dir_min, Vector((0.94, -0.34, 0.0)),
    length=0.340, w_base=0.032, w_max=0.042, thick=0.017, is_hour=False
)

# Ponteiro de HORA (interno/baixo): CURTO E GROSSO, saindo do canto interno do cubo para baixo e levemente para fora (~8 deg do vertical)
dir_hour = Vector((-0.03, 0.14, -0.990)).normalized()
add_clock_hand_blade(
    bm, P_blade_root - out_c * 0.034, dir_hour, Vector((0.96, 0.28, 0.0)),
    length=0.195, w_base=0.046, w_max=0.076, thick=0.022, is_hour=True
)

# Angulo exato entre os dois ponteiros
ang_v_deg = math.degrees(math.acos(max(-1.0, min(1.0, dir_min.dot(dir_hour)))))

# ------------------------------------------------------------------
# 8. Item (d): CHAVE DE CORDA GIGANTE DE LATAO NO MEIO DAS COSTAS
# ------------------------------------------------------------------
P_back = Vector((-0.252, 0.0, 0.052))
add_cylinder(bm, P_back + Vector((0.025, 0, 0)), P_back + Vector((-0.022, 0, 0)), 0.072, 0.062, 24, UV_LATAO_ESC)
add_cylinder(bm, P_back + Vector((-0.018, 0, 0)), P_back + Vector((-0.036, 0, 0)), 0.050, 0.040, 20, UV_LATAO)
X_key = P_back.x - 0.138
add_cylinder(bm, P_back + Vector((-0.025, 0, 0)), Vector((X_key, 0.0, P_back.z)), 0.025, 0.025, 20, UV_LATAO)
add_cylinder(bm, P_back + Vector((-0.075, 0, 0)), P_back + Vector((-0.095, 0, 0)), 0.034, 0.034, 20, UV_LATAO_ESC)

def add_key_ring_yz(bmx, x_c, y_c, z_c, ry_out, rz_out, tube_ryz, tube_x, seg_maj=28, seg_min=12, uv=UV_LATAO):
    rings = []
    for i in range(seg_maj):
        a = 2.0 * math.pi * i / seg_maj
        ca, sa = math.cos(a), math.sin(a)
        cy = y_c + ry_out * ca
        cz = z_c + rz_out * sa
        ny, nz = ca / max(ry_out, 1e-4), sa / max(rz_out, 1e-4)
        nl = math.hypot(ny, nz)
        ny /= nl; nz /= nl
        ring = []
        for j in range(seg_min):
            b = 2.0 * math.pi * j / seg_min
            cb, sb = math.cos(b), math.sin(b)
            vx = x_c + tube_x * sb
            vy = cy + tube_ryz * cb * ny
            vz = cz + tube_ryz * cb * nz
            ring.append(bmx.verts.new(Vector((vx, vy, vz))))
        rings.append(ring)
    fs = []
    for i in range(seg_maj):
        inext = (i + 1) % seg_maj
        for j in range(seg_min):
            jnext = (j + 1) % seg_min
            f = bmx.faces.new((rings[i][j], rings[inext][j], rings[inext][jnext], rings[i][jnext]))
            if seg_min // 3 <= j <= (2 * seg_min) // 3:
                set_uv_faces([f], UV_LATAO_ESC)
            else:
                set_uv_faces([f], uv)
            fs.append(f)
    return fs

# Largura total Y = (0.079 + 0.063 + 0.019)*2 = 0.322 (> cabeca 0.264, 1.22x; some atras do torso de frente!)
# Altura total Z = (0.082 + 0.019)*2 = 0.202 (z de -0.049 a +0.153, 100% atras do torso)
add_key_ring_yz(bm, X_key, -0.079, P_back.z, ry_out=0.063, rz_out=0.082, tube_ryz=0.019, tube_x=0.017, uv=UV_LATAO)
add_key_ring_yz(bm, X_key, +0.079, P_back.z, ry_out=0.063, rz_out=0.082, tube_ryz=0.019, tube_x=0.017, uv=UV_LATAO)
add_box(bm, (X_key, 0.0, P_back.z), Matrix.Identity(3), 0.036, 0.052, 0.168, UV_LATAO, bevel_w=0.008)
add_cylinder(bm, (X_key + 0.022, 0.0, P_back.z), (X_key - 0.026, 0.0, P_back.z), 0.032, 0.025, 20, UV_LATAO_ESC)
add_cylinder(bm, (X_key, 0.0, P_back.z + 0.076), (X_key, 0.0, P_back.z + 0.110), 0.022, 0.009, 14, UV_LATAO_LUZ)
add_cylinder(bm, (X_key, 0.0, P_back.z - 0.076), (X_key, 0.0, P_back.z - 0.110), 0.022, 0.009, 14, UV_LATAO_LUZ)

bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])

# ------------------------------------------------------------------
# 9. Escrever malha, pes em Z=0, altura total = 1.0
# ------------------------------------------------------------------
bm.to_mesh(me)
bm.free()

co = np.array([v.co[:] for v in me.vertices])
z_min_raw = float(co[:, 2].min())
z_max_raw = float(co[:, 2].max())
alt_raw = z_max_raw - z_min_raw

me.transform(Matrix.Translation((0.0, 0.0, -z_min_raw)))
esc = 1.0 / alt_raw
me.transform(Matrix.Scale(esc, 4))
me.update()
for p in me.polygons:
    p.use_smooth = True

co2 = np.array([v.co[:] for v in me.vertices])
mn = co2.min(0)
mx = co2.max(0)

head_diam_final = (dial_R_outer * 2.0) * esc
key_w_final = ((0.079 + 0.063 + 0.019) * 2.0) * esc
key_h_final = ((0.082 + 0.019) * 2.0) * esc
pend_len_final = L_haste * esc
pend_lens_diam_final = (R_lens * 2.0) * esc
min_blade_len_final = 0.340 * esc
hour_blade_len_final = 0.195 * esc

perna_R = co2[(co2[:, 2] < 0.42) & (co2[:, 1] > -0.30) & (co2[:, 1] < -0.02)]
lens_c_final = (P_lens_C + Vector((0, 0, -z_min_raw))) * esc
lens_y_inner = lens_c_final.y + R_lens * esc
perna_y_min = float(perna_R[:, 1].min()) if len(perna_R) else -0.25
folga_pendulo_perna = perna_y_min - lens_y_inner

# ------------------------------------------------------------------
# 10. Trocar a imagem no material pela nova imagem ja salva e exportar GLB
# ------------------------------------------------------------------
nova_img_disk = bpy.data.images.load(tex_out)
nova_img_disk.name = "Vigia_Textura_Final"
nova_img_disk.pack()
for mat in bpy.data.materials:
    if mat.node_tree:
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE":
                node.image = nova_img_disk

bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True)
os.makedirs(os.path.dirname(os.path.abspath(dst_glb)), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=dst_glb,
    export_format="GLB",
    export_image_format="AUTO",
    use_selection=True,
)

me.calc_loop_triangles()
med = {
    "triangulos": len(me.loop_triangles),
    "vertices": len(me.vertices),
    "min": mn.round(4).tolist(),
    "max": mx.round(4).tolist(),
    "tamanho": (mx - mn).round(4).tolist(),
    "cabeca_diam_altura_ratio": round(head_diam_final, 4),
    "chave_largura": round(key_w_final, 4),
    "chave_altura": round(key_h_final, 4),
    "chave_vs_cabeca": round(key_w_final / head_diam_final, 3),
    "pendulo_comp_haste": round(pend_len_final, 4),
    "pendulo_diam_lente": round(pend_lens_diam_final, 4),
    "pendulo_angulo_graus": 20.0,
    "pendulo_lente_z_min": round(float(lens_c_final.z - R_lens * esc), 4),
    "pendulo_folga_perna_y": round(float(folga_pendulo_perna), 4),
    "lamina_minuto_comp": round(min_blade_len_final, 4),
    "lamina_hora_comp": round(hour_blade_len_final, 4),
    "lamina_razao_hora_minuto": round(hour_blade_len_final / min_blade_len_final, 3),
    "laminas_abertura_V_graus": round(ang_v_deg, 1),
    "escala_aplicada": round(esc, 4),
}
json.dump(med, open(med_out, "w"), indent=2)
print("AJUSTA_VIGIA_OK", json.dumps(med))
