# -*- coding: utf-8 -*-
"""conserta_pesos_atirador.py - conserto reproduzível dos pesos do casaco comprido e da besta do Atirador (Tripo, 78 ossos).

blender -b --factory-startup --python conserta_pesos_atirador.py -- <glb_entrada> <glb_saida> [relatorio.json]

Problema do esqueleto automático (visto no mapa de pesos): R_Thigh manda em TODO o casaco (frente, costas, abas) e em 11.570 vértices;
L_Thigh quase não pesa no casaco; besta presa a 5 ossos de dedo.
O que faz:
  1. Solda virtual (posição) para atravessar costuras de UV: pesos idênticos nas costuras.
  2. Dedos (L/R) viram L_Hand/R_Hand: a besta fica rígida na mão (ninguém anima dedos).
  3. Casaco = vértices de perna/bacia fora do "tubo" das pernas. Peso novo = bacia + parte da coxa DO LADO do vértice,
     crescendo com a descida da barra (0 -> MAX_COXA); no centro (frente/costas) as duas coxas dividem. A transição
     entre perna e casaco é suave (smoothstep da distância ao osso da perna). Sem máscara dura, sem buraco.
  4. Suaviza os pesos (Laplaciano na malha soldada), no máximo 4 ossos por vértice, soma 1.
"""
import json, os, sys, math
import bpy, numpy as np

arg = sys.argv[sys.argv.index("--") + 1:]
ENTRADA, SAIDA = arg[0], arg[1]
REL = arg[2] if len(arg) > 2 else ""
kv = dict(a.split("=", 1) for a in arg[3:])
MAX_COXA = float(kv.get("max_coxa", 0.4))
Z_BARRA_TOPO = float(kv.get("z_topo", 0.62))
Z_BARRA_FUNDO = float(kv.get("z_fundo", 0.12))
D0, D1 = float(kv.get("d0", 0.04)), float(kv.get("d1", 0.09))
ITERS = int(kv.get("iters", 14)); ALFA = float(kv.get("alfa", 0.45))


def ss(e0, e1, x):
    t = np.clip((x - e0) / max(1e-9, e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
ob = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
if arm.animation_data:
    arm.animation_data.action = None
me = ob.data
n = len(me.vertices)
names = [g.name for g in ob.vertex_groups]
col = {nm: i for i, nm in enumerate(names)}
W = np.zeros((n, len(names)), np.float32)
for v in me.vertices:
    for g in v.groups:
        W[v.index, g.group] += g.weight
V = np.array([(ob.matrix_world @ v.co)[:] for v in me.vertices])
key = np.round(V * 1e4).astype(np.int64)
_, uid = np.unique(key, axis=0, return_inverse=True)
uid = uid.reshape(-1)
nu = uid.max() + 1
cnt = np.bincount(uid, minlength=nu).astype(np.float32)
Wu = np.zeros((nu, W.shape[1]), np.float32)
np.add.at(Wu, uid, W)
Wu /= cnt[:, None]
Vu = np.zeros((nu, 3)); np.add.at(Vu, uid, V); Vu /= cnt[:, None]
E = np.array([[uid[e.vertices[0]], uid[e.vertices[1]]] for e in me.edges]); E = E[E[:, 0] != E[:, 1]]

# 2. dedos -> mão
def idx(pref, chaves):
    return [col[k] for k in names if k.startswith(pref) and any(c in k for c in chaves)]
rel = {"verts": n, "unicos": int(nu)}
for lado in ("L_", "R_"):
    dedos = idx(lado, ("Pinky", "Ring", "Mid", "Index", "Thumb"))
    Wu[:, col[lado + "Hand"]] += Wu[:, dedos].sum(1)
    Wu[:, dedos] = 0
# 3. casaco
perna_nomes = [k for k in names if any(s in k for s in ("Thigh", "Calf", "KneeShare")) or k == "Pelvis"]
braco_nomes = [k for k in names if any(s in k for s in ("Upperarm", "Forearm", "Hand", "Clavicle", "Elbow"))]
Lw = Wu[:, [col[k] for k in perna_nomes]].sum(1)
Aw = Wu[:, [col[k] for k in braco_nomes]].sum(1)
z = Vu[:, 2]; y = Vu[:, 1]
b = arm.data.bones
def seg(a, c): return np.array(b[a].head_local), np.array(b[c].head_local)
segs = [seg("L_Thigh", "L_Calf"), seg("L_Calf", "L_Foot"), seg("R_Thigh", "R_Calf"), seg("R_Calf", "R_Foot")]
def dseg(p, a, c):
    ab = c - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)
D = np.min([dseg(Vu, a, c) for a, c in segs], axis=0)
zona = (z > Z_BARRA_FUNDO - 0.04) & (z < 0.70)
cand = (Lw >= 0.5) & (Aw < 0.3) & zona
c = ss(D0, D1, D) * cand
t = np.clip((Z_BARRA_TOPO - z) / (Z_BARRA_TOPO - Z_BARRA_FUNDO), 0, 1)
s = ss(0.05, 0.95, t) * MAX_COXA
a = np.clip(y / 0.06, -1, 1)            # +1 lado esquerdo (+Y), -1 lado direito
sL = s * (0.5 + 0.5 * a); sR = s * (0.5 - 0.5 * a)
Wc = np.zeros_like(Wu)
Wc[:, col["Pelvis"]] = 1 - s
Wc[:, col["L_Thigh"]] = sL
Wc[:, col["R_Thigh"]] = sR
Wn = Wu * (1 - c[:, None]) + Wc * c[:, None]
rel["casaco_vertices"] = int((c > 0.5).sum())
# 4. suavização na zona do casaco (dilatada 2 anéis)
zona_s = c > 0
for _ in range(2):
    nb = np.zeros(nu, bool); nb[E[:, 0][zona_s[E[:, 1]]]] = True; nb[E[:, 1][zona_s[E[:, 0]]]] = True; zona_s = zona_s | nb
deg = np.bincount(E.ravel(), minlength=nu).astype(np.float32); deg[deg == 0] = 1
for _ in range(ITERS):
    acc = np.zeros_like(Wn)
    np.add.at(acc, E[:, 0], Wn[E[:, 1]]); np.add.at(acc, E[:, 1], Wn[E[:, 0]])
    nova = Wn * (1 - ALFA) + (acc / deg[:, None]) * ALFA
    Wn = np.where(zona_s[:, None], nova, Wn)
# top 4 + normaliza
top = np.argsort(-Wn, axis=1)[:, 4:]
np.put_along_axis(Wn, top, 0, axis=1)
Wn /= np.maximum(Wn.sum(1, keepdims=True), 1e-9)
# escreve
Wv = Wn[uid]
for vg in ob.vertex_groups:
    vg.remove(list(range(n)))
for j, nm in enumerate(names):
    col_j = Wv[:, j]
    for i in np.where(col_j > 1e-4)[0]:
        ob.vertex_groups[nm].add([int(i)], float(col_j[i]), "REPLACE")
dom = {}
for j in np.argmax(Wv, axis=1): dom[names[j]] = dom.get(names[j], 0) + 1
rel["dominante_depois"] = dict(sorted(dom.items(), key=lambda kv: -kv[1])[:12])
rel["parametros"] = {"max_coxa": MAX_COXA, "z_topo": Z_BARRA_TOPO, "z_fundo": Z_BARRA_FUNDO, "d0": D0, "d1": D1, "iters": ITERS, "alfa": ALFA}
for pb in arm.pose.bones: pb.matrix_basis.identity()
bpy.context.view_layer.update()
os.makedirs(os.path.dirname(os.path.abspath(SAIDA)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_animations=False, export_skins=True,
                          export_all_influences=False, export_meshopt_compression_enable=True,
                          export_meshopt_extension="EXT_meshopt_compression")
rel["tamanho_mb"] = round(os.path.getsize(SAIDA) / 1048576, 2)
if REL: json.dump(rel, open(REL, "w"), indent=1)
print("CONSERTO_ATIRADOR_OK", rel)
