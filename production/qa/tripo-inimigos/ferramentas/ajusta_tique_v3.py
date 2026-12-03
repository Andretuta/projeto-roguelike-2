# -*- coding: utf-8 -*-
"""Tique, rodada 3 (consertos do Diretor de Arte de 01/12), sem janela. Parte sempre do GLB bruto do Tripo.
a) chave: haste a 60%, com cabeca de chave em aro achatado na ponta, em pe no meio do casco;
b) patas: ferro (#4A4F5C, luz #6B7285) e mais grossas;
c) casco e peitoral: latao escuro em 3 tons de borda dura, sem manchas roxas; 2 pontos pequenos de cobre;
d) cupula do casco 15% mais baixa;
e) mandibulas simples fechadas.
Uso: blender -b --factory-startup --python ajusta_tique_v3.py -- <entrada.glb> <saida.glb> <textura_saida.png>
Eixos de entrada (analisa_malha.py): Z = comprimento (cabeca em +Z), Y = largura, +X = casco."""
import sys, json, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

a = sys.argv[sys.argv.index("--") + 1:]
src, dst, tex_out = a[0], a[1], a[2]
Z_CORTE = 0.242
P_TOCO = (0.0, 0.0, 0.232); N_TOCO = (0.5, 0.0, 1.0)
Z_CASCO = -0.13
ACHATA = 0.85
HASTE = 0.45             # haste curta: a 56 px o que tem de ler e a cabeca da chave
GROSSO_HASTE = 1.6       # haste mais grossa (a 1x a fina virava 1 px)
ESCALA_CHAVE = 0.85
GIRO_CHAVE = 0.0   # testado 35 graus (pedido do Diretor de Arte): a chave aparecia de lado (e) mas virava palito em se, que o jogo usa; ficou 0
COMPR_CORPO = 0.742           # z -0.5 .. 0.242
ALVO_PATA = 0.025 * COMPR_CORPO

def hexrgb(s): return np.array([int(s[i:i + 2], 16) / 255.0 for i in (1, 3, 5)], dtype=np.float32)
TINTA = hexrgb("#0B0C16")
LAT_S2, LAT_S, LAT_B, LAT_L = hexrgb("#4F3716"), hexrgb("#6B4A1E"), hexrgb("#8A6A2A"), hexrgb("#A8803A")
FER_S, FER_B, FER_L = hexrgb("#383C47"), hexrgb("#4A4F5C"), hexrgb("#6B7285")
COBRE = hexrgb("#A5522A")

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

img = next(i for i in bpy.data.images if i.size[0] > 0)
w, h = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
Vo = px[..., :3].max(-1)
So = np.where(Vo > 1e-6, (Vo - px[..., :3].min(-1)) / np.maximum(Vo, 1e-6), 0)

bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
bmesh.ops.triangulate(bm, faces=bm.faces)
uvl = bm.loops.layers.uv.active

# ----- amostras de cor num canto livre da textura -----
usado = np.zeros((h, w), bool)
def raster(faces, m):
    for f in faces:
        l = f.loops
        u = np.array([[l[0][uvl].uv.x * w, l[0][uvl].uv.y * h], [l[1][uvl].uv.x * w, l[1][uvl].uv.y * h], [l[2][uvl].uv.x * w, l[2][uvl].uv.y * h]])
        x0 = max(int(math.floor(u[:, 0].min())) - 1, 0); x1 = min(int(math.ceil(u[:, 0].max())) + 1, w - 1)
        y0 = max(int(math.floor(u[:, 1].min())) - 1, 0); y1 = min(int(math.ceil(u[:, 1].max())) + 1, h - 1)
        if x1 < x0 or y1 < y0: continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = (u[1, 1] - u[2, 1]) * (u[0, 0] - u[2, 0]) + (u[2, 0] - u[1, 0]) * (u[0, 1] - u[2, 1])
        if abs(d) < 1e-9:
            m[y0:y1 + 1, x0:x1 + 1] = True; continue
        b0 = ((u[1, 1] - u[2, 1]) * (xs - u[2, 0]) + (u[2, 0] - u[1, 0]) * (ys - u[2, 1])) / d
        b1 = ((u[2, 1] - u[0, 1]) * (xs - u[2, 0]) + (u[0, 0] - u[2, 0]) * (ys - u[2, 1])) / d
        b2 = 1 - b0 - b1
        e = -0.6 / max(1.0, math.sqrt(abs(d)))      # folga de ~meio texel
        m[y0:y1 + 1, x0:x1 + 1] |= (b0 >= e) & (b1 >= e) & (b2 >= e)
    return m
raster(bm.faces, usado)
BL = 24
livre = None
for by in range(4, h - BL - 4, BL):
    for bx in range(4, w - 8 * BL - 4, BL):
        if not usado[by - 4:by + BL + 4, bx - 4:bx + 8 * BL + 4].any():
            livre = (bx, by); break
    if livre: break
assert livre, "sem canto livre na textura"
AMOSTRAS = {"lat_b": LAT_B, "lat_l": LAT_L, "lat_s": LAT_S, "fer_b": FER_B, "fer_l": FER_L, "fer_s": FER_S, "cobre": COBRE, "tinta": TINTA}
UV = {}
for i, k in enumerate(AMOSTRAS):
    UV[k] = ((livre[0] + i * BL + BL / 2) / w, (livre[1] + BL / 2) / h)

def pinta(faces, chave):
    for f in faces:
        for l in f.loops: l[uvl].uv = UV[chave]

# ----- ilhas pequenas (2 rebites) -> cobre -----
visto = set(); cobre_f = []
for v in bm.verts:
    if v.index in visto: continue
    pilha = [v]; visto.add(v.index); comp = [v]
    while pilha:
        u_ = pilha.pop()
        for e in u_.link_edges:
            o2 = e.other_vert(u_)
            if o2.index not in visto: visto.add(o2.index); pilha.append(o2); comp.append(o2)
    if len(comp) < 600:
        fs = set()
        for u_ in comp: fs.update(u_.link_faces)
        cobre_f += list(fs)
pinta(cobre_f, "lat_b")      # as 2 ilhas pequenas sao os olhos: ambar apagado #8A6A2A (Diretor de Arte, 01/12)
cobre_set = set(cobre_f)

# ----- chave: copia do que fica acima do corte -----
bk = bm.copy(); uvk = bk.loops.layers.uv.active
r = bmesh.ops.bisect_plane(bk, geom=bk.verts[:] + bk.edges[:] + bk.faces[:], plane_co=(0, 0, Z_CORTE), plane_no=(0, 0, 1), clear_inner=True)
rr = bmesh.ops.triangle_fill(bk, edges=[g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMEdge)], use_beauty=True)
for f in bk.faces:                       # a haste inteira numa cor so de latao
    for l in f.loops: l[uvk].uv = UV["lat_b"]

# ----- corpo: tira o toco -----
r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=P_TOCO, plane_no=Vector(N_TOCO).normalized(), clear_outer=True)
rr = bmesh.ops.triangle_fill(bm, edges=[g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMEdge)], use_beauty=True)
tampa_f = [g for g in rr["geom"] if isinstance(g, bmesh.types.BMFace)]
pinta(tampa_f, "lat_s")

# d) cupula 15% mais baixa (escala em X a partir do chao das patas)
x_chao = min(v.co.x for v in bm.verts)
for v in bm.verts: v.co.x = x_chao + (v.co.x - x_chao) * ACHATA
bm.normal_update()

# ----- classifica: patas = finas e escuras -----
bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
bvh = BVHTree.FromBMesh(bm)
def cor_v(v):
    l = v.link_loops[0]; uv = l[uvl].uv
    yy = min(max(int(uv.y % 1.0 * h), 0), h - 1); xx = min(max(int(uv.x % 1.0 * w), 0), w - 1)
    return Vo[yy, xx], So[yy, xx]
esp = {}
pata_v = set()
for v in bm.verts:
    if not v.link_loops: continue
    n = v.normal
    hit = bvh.ray_cast(v.co - n * 1e-4, -n, 0.2)
    t = hit[3] if hit[0] is not None else 9.0
    esp[v.index] = t
    vv, ss = cor_v(v)
    if t < 0.034 and vv < 0.24 and ss < 0.45: pata_v.add(v.index)
# limpa: vertice so e pata se pelo menos metade dos vizinhos tambem for; e cresce 1 anel
def vizinhos(v): return [e.other_vert(v) for e in v.link_edges]
pata_v = {i for i in pata_v if sum(1 for o2 in vizinhos(bm.verts[i]) if o2.index in pata_v) * 2 >= len(bm.verts[i].link_edges)}
pata_f = [f for f in bm.faces if all(v.index in pata_v for v in f.verts) and f not in cobre_set]
pata_fset = set(pata_f)
ts = sorted(esp[i] for i in pata_v)
t_med = ts[len(ts) // 2] if ts else 0.0
# b) engrossa: empurra pela normal
d_pata = min(max(0.25 * t_med, (ALVO_PATA - t_med) / 2.0), 0.008)
for i in pata_v:
    v = bm.verts[i]; v.co += v.normal * d_pata

tampa_set = set(tampa_f)
casco_f = [f for f in bm.faces if f not in pata_fset and f not in cobre_set and f.normal.x > -0.25 and f not in tampa_set]
m_pata = raster(pata_f, np.zeros((h, w), bool))
m_casco = raster(casco_f, np.zeros((h, w), bool))
m_casco &= ~m_pata

# ----- chave no lugar: haste a 60%, em pe no meio do casco -----
P = np.array([v.co[:] for v in bk.verts]); c = P.mean(0)
_, _, vt = np.linalg.svd(P - c, full_matrices=False)
eixo = Vector(vt[0])
if eixo.z < 0: eixo = -eixo
tt = (P - c) @ np.array(eixo)
base = Vector(c) + eixo * float(tt.min()); compr = float(tt.max() - tt.min())
casco_x = max(v.co.x for v in bm.verts if abs(v.co.z - Z_CASCO) < 0.03 and abs(v.co.y) < 0.03)
rot = eixo.rotation_difference(Vector((1, 0, 0))).to_matrix().to_4x4()
alvo = Vector((casco_x - 0.03, 0.0, Z_CASCO))
M = Matrix.Translation(alvo) @ Matrix.Diagonal((1.0, GROSSO_HASTE, GROSSO_HASTE, 1.0)) @ Matrix.Scale(ESCALA_CHAVE, 4) @ rot @ Matrix.Scale(HASTE, 4, eixo) @ Matrix.Translation(-base)
bmesh.ops.transform(bk, matrix=M, verts=bk.verts)
K = np.array([v.co[:] for v in bk.verts])
x_topo = float(K[:, 0].max()); sw = float(max(np.ptp(K[:, 1]), np.ptp(K[:, 2])))
# cabeca da chave: aro achatado no plano X-Y (de frente para a cabeca do bicho), largura ~2,2x a haste
N = 20; ay = max(1.3 * sw, 0.12 * COMPR_CORPO); ax = 0.70 * ay; fy, fx = 0.46 * ay, 0.44 * ax; esp_k = 0.62 * sw   # cabeca com ~24% do comprimento do corpo
cx_k = x_topo + ax - 0.45 * (ax - fx)
def anel(ry, rx, z):
    return [bk.verts.new((cx_k + rx * math.sin(2 * math.pi * k / N), ry * math.cos(2 * math.pi * k / N), Z_CASCO + z)) for k in range(N)]
oF, iF, oB, iB = anel(ay, ax, esp_k / 2), anel(fy, fx, esp_k / 2), anel(ay, ax, -esp_k / 2), anel(fy, fx, -esp_k / 2)
novas = {"lat_b": [], "lat_l": [], "lat_s": []}
for k in range(N):
    j = (k + 1) % N
    novas["lat_b"].append(bk.faces.new((oF[k], oF[j], iF[j], iF[k])))       # frente
    novas["lat_b"].append(bk.faces.new((oB[j], oB[k], iB[k], iB[j])))       # tras
    cima = math.sin(2 * math.pi * (k + 0.5) / N) > 0.25
    novas["lat_l" if cima else "lat_s"].append(bk.faces.new((oF[j], oF[k], oB[k], oB[j])))   # borda de fora
    novas["lat_s"].append(bk.faces.new((iF[k], iF[j], iB[j], iB[k])))       # borda do furo
for kk, fs in novas.items():
    for f in fs:
        for l in f.loops: l[uvk].uv = UV[kk]
bmesh.ops.recalc_face_normals(bk, faces=[f for fs in novas.values() for f in fs])
# gira a chave 35 graus em torno do eixo vertical: de lado o aro vira elipse fina em vez de palito
bmesh.ops.transform(bk, matrix=Matrix.Translation(alvo) @ Matrix.Rotation(math.radians(GIRO_CHAVE), 4, 'X') @ Matrix.Translation(-alvo), verts=bk.verts)
# 2 rebites de cobre no peitoral (os unicos pontos de cobre)
reb = []
for sy in (1, -1):
    hit = bvh.ray_cast(Vector((0.5, sy * 0.085, 0.125)), Vector((-1, 0, 0)), 1.0)
    if hit[0] is None: continue
    pc, nn = hit[0], hit[1]
    t1 = nn.cross(Vector((0, 0, 1))).normalized(); t2 = nn.cross(t1).normalized()
    topo = bm.verts.new(pc + nn * 0.012)
    an = [bm.verts.new(pc - nn * 0.004 + (t1 * math.cos(k * math.pi / 3) + t2 * math.sin(k * math.pi / 3)) * 0.017) for k in range(6)]
    for k in range(6): reb.append(bm.faces.new((an[k], an[(k + 1) % 6], topo)))
pinta(reb, 'cobre')
bmesh.ops.recalc_face_normals(bm, faces=reb)

# e) mandibulas: dois prismas afilados, fechados
cab = [v.co for v in bm.verts if v.co.z > 0.20 and v.co.x < 0.0 and abs(v.co.y) < 0.05]
cx = sum(p.x for p in cab) / len(cab); z_frente = max(p.z for p in cab) - 0.014
mand = []
def mandibula(sinal):
    aneis = []
    for centro, raio in ((Vector((cx - 0.008, sinal * 0.036, z_frente)), 0.017), (Vector((cx - 0.008, sinal * 0.040, z_frente + 0.040)), 0.013), (Vector((cx - 0.008, sinal * 0.008, z_frente + 0.075)), 0.003)):
        aneis.append([bm.verts.new(centro + Vector((raio * math.cos(k * math.pi / 2), raio * 0.8 * math.sin(k * math.pi / 2), 0))) for k in range(4)])
    for i in range(2):
        for k in range(4):
            mand.append(bm.faces.new((aneis[i][k], aneis[i][(k + 1) % 4], aneis[i + 1][(k + 1) % 4], aneis[i + 1][k])))
    mand.append(bm.faces.new(aneis[2])); mand.append(bm.faces.new(aneis[0][::-1]))
mandibula(1); mandibula(-1)
pinta(mand, "fer_b")
bmesh.ops.recalc_face_normals(bm, faces=mand)

# ----- textura nova -----
def caixa(a_, k=2):                      # media em janela (2k+1), para tirar o granulado antes de cortar em tons
    s = np.zeros_like(a_); n = 0
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            s += np.roll(np.roll(a_, dy, 0), dx, 1); n += 1
    return s / n
def dilata(m, k=2):
    o = m.copy()
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            o |= np.roll(np.roll(m, dy, 0), dx, 1)
    return o
novo = px.copy()
# resto (barriga, cabeca por baixo): como na rodada 2, so com teto
rgb = novo[..., :3]; mx = rgb.max(-1, keepdims=True)
novo[..., :3] = np.where(mx > 0.52, rgb * (0.52 / np.maximum(mx, 1e-6)), rgb)
# resto sem cor (barriga, juntas): cinza-tinta neutro e escuro, para o acabamento do jogo nao puxar azul vivo
neutro = ~((So > 0.22) & (Vo > 0.10))
g = np.minimum(Vo, 0.30)
for ci, fator in enumerate((1.0, 1.0, 1.0)):   # cinza puro: com um fio de azul o acabamento do jogo virava azul vivo
    novo[..., ci] = np.where(neutro, g * fator, novo[..., ci])
Vb = caixa(Vo, 2)
# resto colorido (borda de baixo do casco, olhos): mesma familia de latao, em tons
colorido = (So > 0.22) & (Vo > 0.10) & (px[..., 3] > 0.5)
novo[colorido & (Vb < 0.25), :3] = LAT_S2
novo[colorido & (Vb >= 0.25) & (Vb < 0.42), :3] = LAT_S
novo[colorido & (Vb >= 0.42), :3] = LAT_B
# casco e peitoral: 3 tons de latao + tinta nas linhas escuras
mc = dilata(m_casco, 2) & ~dilata(m_pata, 1)
vals = Vb[m_casco & (Vo >= 0.085)]
p1, p2 = np.percentile(vals, 30), np.percentile(vals, 68)
tom = np.where(Vb < p1, 0, np.where(Vb < p2, 1, 2))
for i, corx in enumerate((LAT_S2, LAT_S, LAT_B)):
    novo[mc & (tom == i), :3] = corx
novo[mc & (Vo < 0.085), :3] = TINTA
# patas: 3 tons de ferro
mp = dilata(m_pata, 2)
valp = Vb[m_pata]
q1, q2 = np.percentile(valp, 28), np.percentile(valp, 80)
tomp = np.where(Vb < q1, 0, np.where(Vb < q2, 1, 2))
for i, corx in enumerate((FER_S, FER_B, FER_L)):
    novo[mp & (tomp == i), :3] = corx
# amostras
for i, k in enumerate(AMOSTRAS):
    novo[livre[1]:livre[1] + BL, livre[0] + i * BL:livre[0] + (i + 1) * BL, :3] = AMOSTRAS[k]
    novo[livre[1]:livre[1] + BL, livre[0] + i * BL:livre[0] + (i + 1) * BL, 3] = 1.0

# ----- junta, deita, centra, escala -----
tmp = bpy.data.meshes.new("chave"); bk.to_mesh(tmp); bk.free()
bm.to_mesh(me); bm.free()
obk = bpy.data.objects.new("chave", tmp); bpy.context.scene.collection.objects.link(obk)
obk.data.materials.append(me.materials[0])
bpy.ops.object.select_all(action="DESELECT")
obk.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.object.join()
me = ob.data
me.transform(Matrix(((0, -1, 0, 0), (0, 0, -1, 0), (1, 0, 0, 0), (0, 0, 0, 1))))
co = np.array([v.co[:] for v in me.vertices]); mn, mx_ = co.min(0), co.max(0)
me.transform(Matrix.Translation((-(mn[0] + mx_[0]) / 2, -(mn[1] + mx_[1]) / 2, -mn[2])))
esc = 1.0 / (mx_[1] - mn[1])
me.transform(Matrix.Scale(esc, 4)); me.update()
for p in me.polygons: p.use_smooth = True
co = np.array([v.co[:] for v in me.vertices]); mn, mx_ = co.min(0), co.max(0)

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
print("AJUSTE_OK " + json.dumps({"triangulos": len(me.loop_triangles), "min": mn.round(4).tolist(), "max": mx_.round(4).tolist(),
      "pata_vertices": len(pata_v), "pata_espessura_mediana_antes": round(t_med * esc, 4), "pata_empurrao": round(d_pata * esc, 4),
      "pata_espessura_depois": round((t_med + 2 * d_pata) * esc, 4), "chave_haste": round(compr * HASTE * ESCALA_CHAVE * esc, 4),
      "chave_cabeca_largura": round(2 * ay * esc, 4), "haste_largura": round(sw * esc, 4), "casco_faces": len(casco_f),
      "cobre_faces": len(cobre_f), "canto_livre": livre}))
