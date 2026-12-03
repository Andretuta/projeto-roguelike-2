# -*- coding: utf-8 -*-
"""rig_cordacurta.py - refaz o esqueleto e os pesos do Corda-Curta (o rig de gente do Tripo nao serve a um barril com um braco enorme).
Blender -b: importa o GLB do Tripo, joga fora esqueleto e grupos, cria ossos proprios (pecas rigidas, juntas macias so no ombro e no cotovelo)
e grava o GLB novo. Frente do modelo = +Y, direita do robo = +X, cima = +Z.
Uso: blender -b --factory-startup --python este.py -- <glb_tripo> <glb_saida> <relatorio.json> [debug=<pasta>] [geo=<json>]"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
GLB, SAIDA, REL = [os.path.abspath(x) for x in a[:3]]
kv = dict(x.split("=", 1) for x in a[3:])

# ------------------------------------------------------------------ geometria medida nas fotos (U do Blender, descanso do Tripo)
G = dict(
    corpo_c=(-0.115, 0.09, 0.40), corpo_r=(0.205, 0.205, 0.245),
    ombroG=(0.09, 0.04, 0.50), cotG=(0.235, 0.09, 0.36), garraG=(0.36, 0.14, 0.20), pontaG=(0.44, 0.16, 0.01), raioG=0.115,
    ombroP=(-0.30, 0.08, 0.47), cotP=(-0.40, 0.12, 0.31), punhoP=(-0.445, 0.15, 0.17), raioP=0.07,
    quadrilR=(0.02, 0.10, 0.22), quadrilL=(-0.21, 0.10, 0.22), pe_z=0.205, perna_x=-0.115,
)
if "geo" in kv:
    G.update({k: (tuple(v) if isinstance(v, list) else v) for k, v in json.load(open(kv["geo"])).items()})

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
    col[l.vertex_index] += px[int(u.y * (Hd - 1)) % Hd, int(u.x * (Wd - 1)) % Wd, :3]; cnt[l.vertex_index] += 1
col /= np.maximum(cnt, 1)[:, None]
r, g, b = col[:, 0], col[:, 1], col[:, 2]
latao = (r > 0.5) & (g > 0.35) & (b < 0.35) & (r - b > 0.3) & (g / np.maximum(r, 1e-3) > 0.62)


def seg_dist(P, A, B):
    A = np.array(A); B = np.array(B); d = B - A
    t = np.clip(((P - A) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(P - (A + t[:, None] * d), axis=1), t


# ------------------------------------------------------------------ classificacao por regiao
corpo_n = np.linalg.norm((P - np.array(G["corpo_c"])) / np.array(G["corpo_r"]), axis=1)   # <1 dentro do barril
rot = np.full(N, "Corpo", dtype=object)

# chave: latao atras do barril. Como numa chave de relogio de verdade, a "asa" (a placa em 8) fica num plano que CONTEM a haste:
# o giro e em torno da haste (colar -> centro da placa), nao da normal da placa.
# vertices coincidentes (costura de UV) tem de ter o mesmo peso, senao a malha rasga: ids por posicao soldada
_ch = {}
gid = np.array([_ch.setdefault(tuple(np.round(p, 4)), len(_ch)) for p in P])
NG = len(_ch)
_adj = [set() for _ in range(NG)]
for e in me.edges:
    a_, b_ = gid[e.vertices[0]], gid[e.vertices[1]]
    if a_ != b_:
        _adj[a_].add(b_); _adj[b_].add(a_)
K0 = latao & (P[:, 1] < -0.04) & (P[:, 2] > 0.45)
Kg = np.bincount(gid, weights=K0.astype(float), minlength=NG) > 0
c_colar = P[K0 & (P[:, 2] < 0.56)].mean(0)
c_placa = P[K0 & (P[:, 2] > 0.66)].mean(0)
eixo_chave = (c_placa - c_colar); eixo_chave = eixo_chave / np.linalg.norm(eixo_chave)    # sobe e um pouco para tras
ck = c_colar
# a chave inteira = o que se alcanca do latao por arestas sem entrar no barril (colar, haste, placa e o que a textura escureceu)
pode = (corpo_n > G.get("chave_fora", 1.07)) & (P[:, 1] < -0.02) & (P[:, 2] > 0.44)
podeg = np.bincount(gid, weights=pode.astype(float), minlength=NG) > 0
vis = Kg.copy(); fila = list(np.where(Kg)[0])
while fila:
    x_ = fila.pop()
    for y_ in _adj[x_]:
        if not vis[y_] and podeg[y_]:
            vis[y_] = True; fila.append(y_)
chave = vis[gid]
K = chave
_cz = K0 & (P[:, 2] < 0.56)
_u, _s, _vt = np.linalg.svd(P[_cz] - c_colar, full_matrices=False)
a_c = _vt[2] if _vt[2][2] > 0 else -_vt[2]
_tc = (P - c_colar) @ a_c
_dc = np.linalg.norm((P - c_colar) - np.outer(_tc, a_c), axis=1)
colar = chave & (_tc < G.get("colar_topo", 0.035)) & (_dc < G.get("colar_r", 0.115))
chave_gira = chave & ~colar
_t = (P - ck) @ eixo_chave
_d = np.linalg.norm((P - ck) - np.outer(_t, eixo_chave), axis=1)
perfil = []
for t0 in np.arange(-0.12, 0.30, 0.02):
    s_ = chave & (_t >= t0) & (_t < t0 + 0.02)
    if s_.sum():
        perfil.append([round(float(t0), 2), int(s_.sum()), round(float(np.percentile(_d[s_], 50)), 3), round(float(np.percentile(_d[s_], 95)), 3)])

# braco grande (+X)
dG, tG = seg_dist(P, G["ombroG"], G["pontaG"])
bracoG = (((dG < G["raioG"]) & (corpo_n > 0.97) & (P[:, 0] > 0.0)) | ((P[:, 0] > G.get("x_ombroG", 0.105)) & (corpo_n > 1.0))) & ~chave
# braco pequeno (-X)
dP, tP = seg_dist(P, G["ombroP"], G["punhoP"])
bracoP = (((dP < G["raioP"]) & (corpo_n > 0.95)) | ((P[:, 0] < G.get("x_ombroP", -0.30)) & (corpo_n > 1.0))) & (P[:, 0] < -0.27) & ~chave
# pernas: abaixo do cinto
pernas = (P[:, 2] < G["pe_z"]) & ~bracoG & ~bracoP & ~chave
rot[pernas & (P[:, 0] >= G["perna_x"])] = "PernaR"
rot[pernas & (P[:, 0] < G["perna_x"])] = "PernaL"
rot[bracoP] = "BracoP"
rot[bracoG] = "BracoG"
rot[chave_gira] = "Chave"


def sstep(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


BONES = ["Root", "Corpo", "Chave", "BracoG_U", "BracoG_L", "BracoP_U", "BracoP_L", "PernaR", "PernaL"]
W = {b: np.zeros(N) for b in BONES}
W["Corpo"][rot == "Corpo"] = 1.0
_ic = rot == "Chave"
_w = sstep((_tc - G.get("colar_topo", 0.035)) / G.get("colar_banda", 0.05))
W["Chave"][_ic] = _w[_ic]
W["Corpo"][_ic] = 1.0 - _w[_ic]
W["PernaR"][rot == "PernaR"] = 1.0
W["PernaL"][rot == "PernaL"] = 1.0
ib = rot == "BracoG"
L_G = np.linalg.norm(np.array(G["pontaG"]) - np.array(G["ombroG"]))
tt = ((P - np.array(G["ombroG"])) @ (np.array(G["pontaG"]) - np.array(G["ombroG"]))) / (L_G ** 2)
t_cot = G.get("t_cotG", 0.45); banda_c = G.get("banda_cotG", 0.10); banda_o = G.get("banda_ombroG", 0.12)
w_ombro = sstep((P[:, 0] - G.get("x_ombroG", 0.105) + 0.03) / banda_o)
w_forte = sstep((tt - t_cot) / banda_c + 0.5)
W["Corpo"][ib] = 1 - w_ombro[ib]
W["BracoG_U"][ib] = w_ombro[ib] * (1 - w_forte[ib])
W["BracoG_L"][ib] = w_ombro[ib] * w_forte[ib]
ip = rot == "BracoP"
L_P = np.linalg.norm(np.array(G["punhoP"]) - np.array(G["ombroP"]))
tq = ((P - np.array(G["ombroP"])) @ (np.array(G["punhoP"]) - np.array(G["ombroP"]))) / (L_P ** 2)
wo = sstep(tq / 0.20); wc = sstep((tq - 0.5) / 0.2 + 0.5)
W["Corpo"][ip] = 1 - wo[ip]
W["BracoP_U"][ip] = wo[ip] * (1 - wc[ip])
W["BracoP_L"][ip] = wo[ip] * wc[ip]
S = sum(W.values()); S[S == 0] = 1
for b_ in BONES:
    W[b_] = W[b_] / S

rel = {"geo": {k: (list(v) if isinstance(v, tuple) else v) for k, v in G.items()},
       "contagem": {str(n): int((rot == n).sum()) for n in set(rot)},
       "chave": {"centro": ck.round(4).tolist(), "eixo": eixo_chave.round(4).tolist(), "perfil_t_n_p50_p95": perfil, "eixo_colar": a_c.round(3).tolist(), "n_colar": int(colar.sum()), "n_latao": int(K0.sum()),
                 "n_chave": int(chave.sum())}}

# ------------------------------------------------------------------ depuracao: pinta por osso dominante e fotografa
if "debug" in kv:
    pasta = os.path.abspath(kv["debug"]); os.makedirs(pasta, exist_ok=True)
    cores = {"Corpo": (0.55, 0.55, 0.6), "Chave": (1, 0.9, 0.1), "BracoG_U": (1, 0.2, 0.2), "BracoG_L": (1, 0.6, 0.1),
             "BracoP_U": (0.2, 0.9, 0.2), "BracoP_L": (0.1, 0.9, 0.9), "PernaR": (0.2, 0.3, 1), "PernaL": (0.8, 0.2, 1),
             "Root": (1, 1, 1)}
    ca = me.color_attributes.new("dbg", "FLOAT_COLOR", "POINT")
    for i in range(N):
        c = np.zeros(3)
        for b_ in BONES:
            c += np.array(cores[b_]) * W[b_][i]
        ca.data[i].color = (c[0], c[1], c[2], 1)
    for o in bpy.data.objects:
        if (o.type == "MESH" and o is not m) or o.type == "ARMATURE":
            o.hide_render = True
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light = "FLAT"; sh.color_type = "VERTEX"
    sc.render.resolution_x = sc.render.resolution_y = 700
    sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.2, 0.2, 0.25); sc.view_settings.view_transform = "Standard"
    cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = 1.25
    cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam
    alvo = Vector((0, 0, 0.4))
    for nome, d in {"frenteY": (0, 1, 0), "costasY": (0, -1, 0), "ladoXp": (1, 0, 0), "topo": (0, 0.01, 1)}.items():
        d = Vector(d).normalized(); cam.location = alvo + d * 4
        cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(pasta, f"rot_{nome}.png"); bpy.ops.render.render(write_still=True)
    json.dump(rel, open(REL, "w"), indent=1)
    print("DEBUG_OK"); sys.exit(0)

# ------------------------------------------------------------------ constroi o esqueleto e grava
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
osso("Chave", tuple(ck), tuple(ck + Vector(eixo_chave) * 0.06), "Corpo")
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
mod = m.modifiers.new("Armature", "ARMATURE"); mod.object = arm
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_skins=True, export_animations=False)
json.dump(rel, open(REL, "w"), indent=1)
print("RIG_OK", SAIDA)
