# -*- coding: utf-8 -*-
"""rig_cordacurta_v2.py - esqueleto proprio de 9 ossos do Corda-Curta com correcao do eixo/colar da chave
(colar 100% rigido no Corpo, corte exato no pescoco cilindrico fino do pino) e junta limpa do ombro grande.
Blender -b --factory-startup --python rig_cordacurta_v2.py -- <glb_tripo> <glb_saida> <relatorio.json> [teste_chave=<pasta>]"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
GLB, SAIDA, REL = [os.path.abspath(x) for x in a[:3]]
kv = dict(x.split("=", 1) for x in a[3:])

G = dict(
    corpo_c=(-0.115, 0.09, 0.40), corpo_r=(0.205, 0.205, 0.245),
    ombroG=(0.110, 0.055, 0.485), cotG=(0.235, 0.09, 0.36), garraG=(0.36, 0.14, 0.20), pontaG=(0.44, 0.16, 0.01), raioG=0.115,
    ombroP=(-0.30, 0.08, 0.47), cotP=(-0.40, 0.12, 0.31), punhoP=(-0.445, 0.15, 0.17), raioP=0.07,
    quadrilR=(0.02, 0.10, 0.205), quadrilL=(-0.21, 0.10, 0.205), pe_z=0.205, perna_x=-0.115,
    x_ombroG=0.110, banda_ombroG=0.085, t_cotG=0.46, banda_cotG=0.12,
)

bpy.ops.import_scene.gltf(filepath=GLB)
m = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
me = m.data
P = np.array([(m.matrix_world @ v.co)[:] for v in me.vertices])
N = len(P)

# cor por vertice (textura) para achar o latao da chave
img = [i for i in bpy.data.images if i.size[0] > 100][0]
Wd, Hd = img.size
px = np.array(img.pixels[:]).reshape(Hd, Wd, 4)
uv = me.uv_layers.active.data
col = np.zeros((N, 3)); cnt = np.zeros(N)
for l in me.loops:
    u = uv[l.index].uv
    col[l.vertex_index] += px[int(u.y * (Hd - 1)) % Hd, int(u.x * (Wd - 1)) % Wd, :3]
    cnt[l.vertex_index] += 1
col /= np.maximum(cnt, 1)[:, None]
r, g, b = col[:, 0], col[:, 1], col[:, 2]
latao = (r > 0.45) & (g > 0.30) & (b < 0.32) & (r - b > 0.24) & (g / np.maximum(r, 1e-3) > 0.58)


def seg_dist(Pts, A, B):
    A = np.array(A); B = np.array(B); d = B - A
    t = np.clip(((Pts - A) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(Pts - (A + t[:, None] * d), axis=1), t


def sstep(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


# --- solda virtual por posicao para nunca abrir costura de UV ---
_ch = {}
gid = np.array([_ch.setdefault(tuple(np.round(p, 4)), len(_ch)) for p in P])
NG = len(_ch)
_adj = [set() for _ in range(NG)]
for e in me.edges:
    a_, b_ = gid[e.vertices[0]], gid[e.vertices[1]]
    if a_ != b_:
        _adj[a_].add(b_); _adj[b_].add(a_)

corpo_n = np.linalg.norm((P - np.array(G["corpo_c"])) / np.array(G["corpo_r"]), axis=1)
rot = np.full(N, "Corpo", dtype=object)

# --- CHAVE: flood fill fora do barril + busca do eixo 3D exato do pino cilindrico fino ---
K0 = latao & (P[:, 1] < -0.04) & (P[:, 2] > 0.45)
Kg = np.bincount(gid, weights=K0.astype(float), minlength=NG) > 0
pode = (corpo_n > 1.05) & (P[:, 1] < -0.01) & (P[:, 2] > 0.44)
podeg = np.bincount(gid, weights=pode.astype(float), minlength=NG) > 0
vis = Kg.copy(); fila = list(np.where(Kg)[0])
while fila:
    x_ = fila.pop()
    for y_ in _adj[x_]:
        if not vis[y_] and podeg[y_]:
            vis[y_] = True; fila.append(y_)
chave = vis[gid]
PK = P[chave]

# Busca em grade 2D (inclinacao em Y para tras e em X) o eixo que minimiza o raio da secao mais estreita (o pino!)
best = None
c_ref = PK.mean(0)
for ay_deg in range(26, 52, 2):
    for ax_deg in range(-10, 26, 2):
        # vetor apontando para cima (+Z), inclinado para tras (-Y) por ay_deg e para +X por ax_deg
        ay = math.radians(ay_deg); ax = math.radians(ax_deg)
        v = np.array([math.sin(ax) * math.cos(ay), -math.sin(ay), math.cos(ax) * math.cos(ay)])
        v /= np.linalg.norm(v)
        t = (PK - c_ref) @ v
        # busca o pescoco fino na faixa intermediaria (entre colar e placa)
        for t0 in np.arange(t.min() + 0.055, t.max() - 0.13, 0.008):
            sl = (t >= t0) & (t < t0 + 0.016)
            if sl.sum() < 80:
                continue
            pts = PK[sl]
            perp = pts - np.outer((pts - c_ref) @ v, v)
            med = perp.mean(0)
            r95 = float(np.percentile(np.linalg.norm(perp - med, axis=1), 95))
            if best is None or r95 < best[0]:
                best = (r95, ay_deg, ax_deg, v.copy(), float(t0 + 0.008), pts.mean(0).copy(), int(sl.sum()))

r95_best, ay_b, ax_b, eixo_chave, t_neck, c_neck, n_neck = best
print(f"CHAVE_EIXO best r95={r95_best:.4f} ay={ay_b} ax={ax_b} eixo={eixo_chave.round(4)} c_neck={c_neck.round(4)} n={n_neck}", flush=True)

# Corte limpo: tudo abaixo de t_cut no pino = colar 100% Corpo; tudo acima = Chave (haste superior + placa em 8).
# Usamos o proprio plano do pescoco c_neck, deslocado +0.004 para cima (acima do rebordo do colar!)
t_all = (P - c_neck) @ eixo_chave
# Garante que nenhum vertice do colar (largo) vaze: so entra em chave_gira o que e chave AND t_all >= 0.002
chave_gira = chave & (t_all >= 0.002)
# Flood-fill conectado em chave_gira a partir do topo da placa (z > 0.70) para nao pegar ilhas soltas do colar!
topo_seed = chave_gira & (P[:, 2] > 0.70)
tsg = np.bincount(gid, weights=topo_seed.astype(float), minlength=NG) > 0
cgg = np.bincount(gid, weights=chave_gira.astype(float), minlength=NG) > 0
vis2 = tsg.copy(); fila2 = list(np.where(tsg)[0])
while fila2:
    x_ = fila2.pop()
    for y_ in _adj[x_]:
        if not vis2[y_] and cgg[y_]:
            vis2[y_] = True; fila2.append(y_)
chave_gira = vis2[gid]
colar = chave & ~chave_gira
print(f"CHAVE_SPLIT total={int(chave.sum())} colar={int(colar.sum())} gira={int(chave_gira.sum())}", flush=True)

# braco grande (+X)
dG, tG = seg_dist(P, G["ombroG"], G["pontaG"])
bracoG = (((dG < G["raioG"]) & (corpo_n > 0.97) & (P[:, 0] > 0.0)) | ((P[:, 0] > G["x_ombroG"]) & (corpo_n > 1.0))) & ~chave
# braco pequeno (-X)
dP, tP = seg_dist(P, G["ombroP"], G["punhoP"])
bracoP = (((dP < G["raioP"]) & (corpo_n > 0.95)) | ((P[:, 0] < -0.30) & (corpo_n > 1.0))) & (P[:, 0] < -0.27) & ~chave
# pernas: abaixo do cinto
pernas = (P[:, 2] < G["pe_z"]) & ~bracoG & ~bracoP & ~chave
rot[pernas & (P[:, 0] >= G["perna_x"])] = "PernaR"
rot[pernas & (P[:, 0] < G["perna_x"])] = "PernaL"
rot[bracoP] = "BracoP"
rot[bracoG] = "BracoG"
rot[chave_gira] = "Chave"

BONES = ["Root", "Corpo", "Chave", "BracoG_U", "BracoG_L", "BracoP_U", "BracoP_L", "PernaR", "PernaL"]
W = {b: np.zeros(N) for b in BONES}
W["Corpo"][rot == "Corpo"] = 1.0

# Chave: transicao curtissima (0.012 m) estritamente dentro do cilindro fino do pino, acima do colar
_ic = rot == "Chave"
_w_ch = sstep((t_all - 0.002) / 0.012)
W["Chave"][_ic] = _w_ch[_ic]
W["Corpo"][_ic] = 1.0 - _w_ch[_ic]

W["PernaR"][rot == "PernaR"] = 1.0
W["PernaL"][rot == "PernaL"] = 1.0
# Transicao suave de 3,5 cm na junta do quadril (entre PernaR/PernaL e Corpo) para evitar rasgo no passo e inclinacao
for pnome in ("PernaR", "PernaL"):
    ipn = rot == pnome
    wp = sstep((G["pe_z"] + 0.005 - P[:, 2]) / 0.038)
    W[pnome][ipn] = wp[ipn]
    W["Corpo"][ipn] = 1.0 - wp[ipn]

# Braco grande: junta limpa no ombro e cotovelo
ib = rot == "BracoG"
L_G = np.linalg.norm(np.array(G["pontaG"]) - np.array(G["ombroG"]))
tt = ((P - np.array(G["ombroG"])) @ (np.array(G["pontaG"]) - np.array(G["ombroG"]))) / (L_G ** 2)
w_ombro = sstep((P[:, 0] - G["x_ombroG"] + 0.025) / G["banda_ombroG"])
w_forte = sstep((tt - G["t_cotG"]) / G["banda_cotG"] + 0.5)
W["Corpo"][ib] = 1 - w_ombro[ib]
W["BracoG_U"][ib] = w_ombro[ib] * (1 - w_forte[ib])
W["BracoG_L"][ib] = w_ombro[ib] * w_forte[ib]

# Braco pequeno
ip = rot == "BracoP"
L_P = np.linalg.norm(np.array(G["punhoP"]) - np.array(G["ombroP"]))
tq = ((P - np.array(G["ombroP"])) @ (np.array(G["punhoP"]) - np.array(G["ombroP"]))) / (L_P ** 2)
wo = sstep(tq / 0.20); wc = sstep((tq - 0.5) / 0.2 + 0.5)
W["Corpo"][ip] = 1 - wo[ip]
W["BracoP_U"][ip] = wo[ip] * (1 - wc[ip])
W["BracoP_L"][ip] = wo[ip] * wc[ip]

# Garante pesos identicos em vertices soldados (costuras UV)
Wg = {}
cnt_g = np.maximum(np.bincount(gid, minlength=NG), 1)
for b_ in BONES:
    Wg[b_] = np.bincount(gid, weights=W[b_], minlength=NG) / cnt_g

# Suavizacao laplaciana (8 passadas) APENAS nos aneis de junta (ombro, quadril, bracos; NUNCA na chave!)
chave_g = np.bincount(gid, weights=chave.astype(float), minlength=NG) > 0
# Marca vertices de fronteira (onde o peso de algum osso nao e 0 nem 1, ou vizinhos de outra regiao)
junta_g = np.zeros(NG, dtype=bool)
for b_ in ("BracoG_U", "BracoP_U", "PernaR", "PernaL"):
    junta_g |= (Wg[b_] > 0.01) & (Wg[b_] < 0.99)
# Expande 3 aneis ao redor das fronteiras (exceto chave)
for _ in range(3):
    nxt = junta_g.copy()
    for u_ in np.where(junta_g)[0]:
        for v_ in _adj[u_]:
            if not chave_g[v_]:
                nxt[v_] = True
    junta_g = nxt
junta_g &= ~chave_g

idx_j = np.where(junta_g)[0]
for _ in range(8):
    novo = {b_: Wg[b_].copy() for b_ in BONES}
    for u_ in idx_j:
        vz = [v_ for v_ in _adj[u_] if not chave_g[v_]]
        if not vz:
            continue
        for b_ in BONES:
            if b_ == "Chave":
                continue
            novo[b_][u_] = 0.5 * Wg[b_][u_] + 0.5 * (sum(Wg[b_][v_] for v_ in vz) / len(vz))
    Wg = novo

# Limita a 4 ossos por vertice e normaliza soma 1
mat_w = np.stack([Wg[b_] for b_ in BONES], axis=1)
if mat_w.shape[1] > 4:
    order = np.argsort(-mat_w, axis=1)
    keep = np.zeros_like(mat_w, dtype=bool)
    rows = np.arange(NG)[:, None]
    keep[rows, order[:, :4]] = True
    mat_w = np.where(keep, mat_w, 0.0)
s_row = mat_w.sum(axis=1, keepdims=True)
s_row[s_row == 0] = 1.0
mat_w /= s_row
for j_, b_ in enumerate(BONES):
    W[b_] = mat_w[gid, j_]

rel = {
    "geo": {k: (list(v) if isinstance(v, tuple) else v) for k, v in G.items()},
    "contagem": {str(n): int((rot == n).sum()) for n in set(rot)},
    "chave": {
        "centro_pescoco": c_neck.round(4).tolist(),
        "eixo": eixo_chave.round(4).tolist(),
        "ay_deg": ay_b, "ax_deg": ax_b, "r95_pescoco": round(r95_best, 4),
        "n_chave_total": int(chave.sum()), "n_colar_fixo": int(colar.sum()), "n_chave_gira": int(chave_gira.sum()),
    },
}

# --- constroi o esqueleto e grava ---
for o in list(bpy.data.objects):
    if o.type == "ARMATURE" or (o.type == "MESH" and o is not m):
        bpy.data.objects.remove(o, do_unlink=True)
for vg in list(m.vertex_groups):
    m.vertex_groups.remove(vg)
for mod in list(m.modifiers):
    m.modifiers.remove(mod)
m.parent = None; m.matrix_world = Matrix.Identity(4)

arm_d = bpy.data.armatures.new("RigCordaCurta"); arm = bpy.data.objects.new("RigCordaCurta", arm_d)
bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
cc = Vector(G["corpo_c"])


def osso(nome, h, t, pai=None):
    e = arm_d.edit_bones.new(nome); e.head = Vector(h); e.tail = Vector(t)
    if (e.tail - e.head).length < 0.01:
        e.tail = e.head + Vector((0, 0, 0.02))
    if pai:
        e.parent = arm_d.edit_bones[pai]
    return e


osso("Root", (cc.x, cc.y, 0.0), (cc.x, cc.y, 0.08))
osso("Corpo", (cc.x, cc.y, 0.22), (cc.x, cc.y, 0.50), "Root")
osso("Chave", tuple(c_neck), tuple(c_neck + eixo_chave * 0.08), "Corpo")
osso("BracoG_U", G["ombroG"], G["cotG"], "Corpo")
osso("BracoG_L", G["cotG"], G["pontaG"], "BracoG_U")
osso("BracoP_U", G["ombroP"], G["cotP"], "Corpo")
osso("BracoP_L", G["cotP"], G["punhoP"], "BracoP_U")
osso("PernaR", G["quadrilR"], (G["quadrilR"][0], G["quadrilR"][1], 0.09), "Root")
osso("PernaL", G["quadrilL"], (G["quadrilL"][0], G["quadrilL"][1], 0.09), "Root")
bpy.ops.object.mode_set(mode="OBJECT")

for b_ in BONES:
    if b_ == "Root" or W[b_].sum() == 0:
        continue
    vg = m.vertex_groups.new(name=b_)
    for i in np.where(W[b_] > 1e-4)[0]:
        vg.add([int(i)], float(W[b_][i]), "REPLACE")
m.parent = arm
mod = m.modifiers.new("Armature", "ARMATURE")
mod.object = arm
mod.use_deform_preserve_volume = True

bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_skins=True, export_animations=False)
json.dump(rel, open(REL, "w"), indent=1)
print("RIG_V2_OK", SAIDA, flush=True)
