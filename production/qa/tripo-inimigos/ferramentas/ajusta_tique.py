# -*- coding: utf-8 -*-
"""Ajusta o Tique que saiu do Tripo por texto, sem janela.
1. corta a chave de corda (que saiu inclinada na cabeca) e a recoloca em pe no meio do casco;
2. poe duas mandibulas pequenas fechadas na frente da cabeca;
3. deita o bicho (casco para +Z, cabeca para -Y, pes em Z=0, centrado);
4. leva a cor para a paleta de inimigo (latao escuro, sem ouro, teto de valor).
Uso: blender -b --factory-startup --python ajusta_tique.py -- <entrada.glb> <saida.glb> <textura_saida.png>
Eixos de entrada (medidos com analisa_malha.py): Z = comprimento (cabeca em +Z), Y = largura, +X = casco."""
import sys, json, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
src, dst, tex_out = a[0], a[1], a[2]
Z_CORTE = 0.242      # acima disto so existe a chave (a cabeca acaba em z 0.24)
P_TOCO = (0.0, 0.0, 0.232); N_TOCO = (0.5, 0.0, 1.0)   # plano inclinado que tira o toco da chave sem raspar cabeca nem peitoral
Z_CASCO = -0.13      # meio do casco, onde a chave fica em pe
ESCALA_CHAVE = 0.85

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obs = [o for o in bpy.data.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]
if len(obs) > 1: bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
for nome in ("custom_normal", "sharp_face"):
    at = me.attributes.get(nome)
    if at: me.attributes.remove(at)

# ---------- textura ----------
img = next(i for i in bpy.data.images if i.size[0] > 0)
w, h = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)

def rgb_to_hsv(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    mx = c.max(-1); mn = c.min(-1); d = mx - mn
    hh = np.zeros_like(mx)
    m = d > 1e-6
    rm = m & (mx == r); gm = m & (mx == g) & ~rm; bm_ = m & ~rm & ~gm
    hh[rm] = ((g - b)[rm] / d[rm]) % 6
    hh[gm] = (b - r)[gm] / d[gm] + 2
    hh[bm_] = (r - g)[bm_] / d[bm_] + 4
    hh = hh / 6.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return hh, s, mx

def hsv_to_rgb(hh, s, v):
    i = np.floor(hh * 6).astype(int) % 6
    f = hh * 6 - np.floor(hh * 6)
    p = v * (1 - s); q = v * (1 - f * s); t = v * (1 - (1 - f) * s)
    out = np.zeros(hh.shape + (3,), dtype=np.float32)
    for k, (rr, gg, bb) in enumerate(((v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q))):
        m = i == k
        out[m, 0] = rr[m]; out[m, 1] = gg[m]; out[m, 2] = bb[m]
    return out

# a imagem do glTF esta em sRGB na tela; os pixels do Blender vem lineares so para "Non-Color": aqui e sRGB direto
H, S, V = rgb_to_hsv(px[..., :3])
cor = (S > 0.22) & (V > 0.10)
vermelho = cor & ((H < 0.055) | (H > 0.92))      # casco castanho-avermelhado
quente = cor & ~vermelho & (H < 0.20)            # peitoral e chave (cobre, latao, ouro)
H2, S2, V2 = H.copy(), S.copy(), V.copy()
# casco: latao escuro #6B4A1E (H 0.095)
H2[vermelho] = 0.095; S2[vermelho] = np.clip(S[vermelho], 0.55, 0.74); V2[vermelho] = np.minimum(V[vermelho] * 1.05, 0.46)
# peitoral e chave: latao #8A6A2A (H 0.111), sem ouro
H2[quente] = 0.111; S2[quente] = np.clip(S[quente], 0.56, 0.72); V2[quente] = np.minimum(V[quente] * 0.80, 0.56)
# resto (patas, ferro): ferro frio, com teto
resto = ~cor
V2[resto] = np.minimum(V[resto], 0.52)
novo = px.copy(); novo[..., :3] = hsv_to_rgb(H2, S2, V2)

def texel(mask_fn):
    """UV de um texel que satisfaz a mascara, longe de borda de ilha (janela 9x9 toda dentro)."""
    m = mask_fn()
    from numpy.lib.stride_tricks import sliding_window_view
    k = 9
    ok = sliding_window_view(m, (k, k)).all(axis=(2, 3))
    ys, xs = np.nonzero(ok)
    if len(ys) == 0:
        ys, xs = np.nonzero(m); off = 0
    else:
        off = k // 2
    i = len(ys) // 2
    return ((xs[i] + off + 0.5) / w, (ys[i] + off + 0.5) / h)

uv_latao = texel(lambda: quente & (V2 > 0.42))
uv_ferro = texel(lambda: resto & (V > 0.05) & (V < 0.16) & (px[..., 3] > 0.5))

# ---------- malha ----------
bm = bmesh.new(); bm.from_mesh(me)
uvl = bm.loops.layers.uv.active

def tampa(bmx, arestas, uv):
    r = bmesh.ops.triangle_fill(bmx, edges=arestas, use_beauty=True)
    for f in [g for g in r["geom"] if isinstance(g, bmesh.types.BMFace)]:
        for l in f.loops: l[uvl].uv = uv

# chave = copia do que fica acima do corte
bk = bm.copy(); uvk = bk.loops.layers.uv.active
r = bmesh.ops.bisect_plane(bk, geom=bk.verts[:] + bk.edges[:] + bk.faces[:], plane_co=(0, 0, Z_CORTE), plane_no=(0, 0, 1), clear_inner=True)
ar = [g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
rr = bmesh.ops.triangle_fill(bk, edges=ar, use_beauty=True)
for f in [g for g in rr["geom"] if isinstance(g, bmesh.types.BMFace)]:
    for l in f.loops: l[uvk].uv = uv_latao
# corpo = o que fica abaixo
r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=P_TOCO, plane_no=Vector(N_TOCO).normalized(), clear_outer=True)
tampa(bm, [g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMEdge)], uv_latao)

# eixo da chave por PCA
P = np.array([v.co[:] for v in bk.verts])
c = P.mean(0)
u, s_, vt = np.linalg.svd(P - c, full_matrices=False)
eixo = Vector(vt[0]);
if eixo.z < 0: eixo = -eixo
t = (P - c) @ np.array(eixo)
base = Vector(c) + eixo * float(t.min())
compr = float(t.max() - t.min())
# altura do casco no ponto de apoio
casco_x = max(v.co.x for v in bm.verts if abs(v.co.z - Z_CASCO) < 0.03 and abs(v.co.y) < 0.03)
rot = eixo.rotation_difference(Vector((1, 0, 0))).to_matrix().to_4x4()
alvo = Vector((casco_x - 0.035, 0.0, Z_CASCO))
M = Matrix.Translation(alvo) @ Matrix.Scale(ESCALA_CHAVE, 4) @ rot @ Matrix.Translation(-base)
bmesh.ops.transform(bk, matrix=M, verts=bk.verts)

# mandibulas: dois prismas afilados, fechados, na frente da cabeca
cab = [v.co for v in bm.verts if v.co.z > 0.20 and v.co.x < 0.0 and abs(v.co.y) < 0.05]
cx = sum(p.x for p in cab) / len(cab)
z_frente = max(p.z for p in cab) - 0.014
def mandibula(sinal):
    b0 = Vector((cx - 0.012, sinal * 0.036, z_frente)); tip = Vector((cx - 0.012, sinal * 0.008, z_frente + 0.075))
    meio = Vector((cx - 0.012, sinal * 0.040, z_frente + 0.040))
    aneis = []
    for centro, raio in ((b0, 0.016), (meio, 0.012), (tip, 0.003)):
        aneis.append([bm.verts.new(centro + Vector((raio * math.cos(k * math.pi / 2), raio * 0.8 * math.sin(k * math.pi / 2) * 1.0, 0)).xyz) for k in range(4)])
    fs = []
    for i in range(2):
        for k in range(4):
            fs.append(bm.faces.new((aneis[i][k], aneis[i][(k + 1) % 4], aneis[i + 1][(k + 1) % 4], aneis[i + 1][k])))
    fs.append(bm.faces.new(aneis[2])); fs.append(bm.faces.new(aneis[0][::-1]))
    for f in fs:
        for l in f.loops: l[uvl].uv = uv_ferro
mandibula(1); mandibula(-1)
bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if all(v.co.z > z_frente - 0.02 for v in f.verts)])

# junta a chave ao corpo
tmp = bpy.data.meshes.new("chave"); bk.to_mesh(tmp); bk.free()
bm.to_mesh(me); bm.free()
obk = bpy.data.objects.new("chave", tmp); bpy.context.scene.collection.objects.link(obk)
obk.data.materials.append(me.materials[0])
bpy.ops.object.select_all(action="DESELECT")
obk.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.object.join()
me = ob.data

# deita: X' = -y, Y' = -z, Z' = x
R = Matrix(((0, -1, 0, 0), (0, 0, -1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))
me.transform(R)
co = np.array([v.co[:] for v in me.vertices])
mn, mx = co.min(0), co.max(0)
# centra pelo corpo (sem a chave), pes no chao
me.transform(Matrix.Translation((-(mn[0] + mx[0]) / 2, -(mn[1] + mx[1]) / 2, -mn[2])))
co = np.array([v.co[:] for v in me.vertices]); mn, mx = co.min(0), co.max(0)
esc = 1.0 / (mx[1] - mn[1])           # comprimento = 1
me.transform(Matrix.Scale(esc, 4)); me.update()
for p in me.polygons: p.use_smooth = True
co = np.array([v.co[:] for v in me.vertices]); mn, mx = co.min(0), co.max(0)

# ---------- grava a textura numa imagem nova e troca no material ----------
nova = bpy.data.images.new(img.name + "_ajustada", w, h, alpha=True)
nova.pixels.foreach_set(novo.reshape(-1))
nova.filepath_raw = tex_out; nova.file_format = "PNG"; nova.save()
for mat in bpy.data.materials:
    if mat.node_tree:
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image == img:
                node.image = nova
bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="AUTO", use_selection=True)
me.calc_loop_triangles()
print("AJUSTE_OK " + json.dumps({"triangulos": len(me.loop_triangles), "min": mn.round(4).tolist(), "max": mx.round(4).tolist(),
      "chave_comprimento": round(compr * ESCALA_CHAVE * esc, 4), "eixo_chave_original": [round(x, 3) for x in eixo],
      "v_max_textura": round(float(V2[px[..., 3] > 0.5].max()), 3)}))
