# -*- coding: utf-8 -*-
"""Prova: o defeito do casaco some so com conserto de pesos no Blender (0 creditos)?
Uso: blender -b --factory-startup --python testa_conserto_pesos.py -- <glb> <pasta_saida>
Renderiza as mesmas poses de esforco ANTES (pesos do Tripo) e DEPOIS (casaco achado pela cor da
textura e passado para a bacia, seguindo a coxa so em parte)."""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

glb, saida = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(saida, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
ob = [o for o in bpy.data.objects if o.type == "MESH" and o.visible_get() and len(o.vertex_groups) > 0][0]
if arm.animation_data:
    arm.animation_data.action = None
me = ob.data
AW = arm.matrix_world
MW = ob.matrix_world
bpy.context.view_layer.update()

co = np.array([list(MW @ v.co) for v in me.vertices])
mn, mx = co.min(0), co.max(0)
altura = mx[2] - mn[2]
lat = 0 if (mx[0] - mn[0]) >= (mx[1] - mn[1]) else 1
frente = 1 - lat
oss = {b.name: (AW @ b.head_local, AW @ b.tail_local) for b in arm.data.bones}
h, t = oss["L_Foot"]
sinal = 1.0 if (t - h)[frente] >= 0 else -1.0
vf = Vector((0, 0, 0)); vf[frente] = sinal
vl = Vector((0, 0, 0)); vl[lat] = 1.0

# ---------- ilhas da malha ----------
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
visto = np.zeros(len(bm.verts), dtype=bool)
ilhas = []
for v0 in bm.verts:
    if visto[v0.index]:
        continue
    pilha = [v0]
    visto[v0.index] = True
    n = 0
    while pilha:
        v = pilha.pop()
        n += 1
        for e in v.link_edges:
            o = e.other_vert(v)
            if not visto[o.index]:
                visto[o.index] = True
                pilha.append(o)
    ilhas.append(n)
bm.free()
ilhas.sort(reverse=True)

# ---------- cor da textura em cada vertice ----------
img = None
for m in me.materials:
    if m and m.use_nodes:
        for nd in m.node_tree.nodes:
            if nd.type == "TEX_IMAGE" and nd.image:
                img = nd.image
                break
W, H = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
uv = np.zeros((len(me.vertices), 2), dtype=np.float32)
uvl = me.uv_layers.active.data
for l in me.loops:
    uv[l.vertex_index] = uvl[l.index].uv
xi = np.clip((uv[:, 0] % 1.0) * W, 0, W - 1).astype(int)
yi = np.clip((uv[:, 1] % 1.0) * H, 0, H - 1).astype(int)
cor = px[yi, xi, :3]
r, g, b = cor[:, 0], cor[:, 1], cor[:, 2]
lum = 0.299 * r + 0.587 * g + 0.114 * b
z = (co[:, 2] - mn[2]) / altura
dl = np.abs(co[:, lat] - (mn[lat] + mx[lat]) / 2) / altura
z_cinto = (oss["Pelvis"][0].z - mn[2]) / altura + 0.03
# casaco: tecido claro (nao azul-marinho da calca, nao marrom da luva/bota), abaixo do cinto
claro = (lum > 0.30) & (b < r * 1.08) & ((r - b) < 0.28)
casaco = claro & (z < z_cinto) & (z > 0.22) & (dl < 0.22)

gi = {g_.name: g_.index for g_ in ob.vertex_groups}
BRACO = [n for n in gi if any(k in n for k in ("Hand", "Forearm", "Elbow", "Index", "Mid", "Ring", "Pinky", "Thumb", "Upperarm"))]
PERNA_E = [n for n in gi if n.startswith("L_") and any(k in n for k in ("Thigh", "Calf", "Knee", "Foot", "Toe"))]
PERNA_D = [n for n in gi if n.startswith("R_") and any(k in n for k in ("Thigh", "Calf", "Knee", "Foot", "Toe"))]
nome_de = {i: n for n, i in gi.items()}

original = {}
for v in me.vertices:
    original[v.index] = [(g_.group, g_.weight) for g_ in v.groups]

z_barra = float(z[casaco].min()) if casaco.any() else 0.3


def conserta():
    """Casaco: tira dedo/braco; segue a coxa do seu lado so em parte (k), o resto vai na bacia."""
    n = 0
    centro_lat = (mn[lat] + mx[lat]) / 2
    for v in me.vertices:
        i = v.index
        if not casaco[i]:
            # fora do casaco: so limpa dedo/braco que vazou para baixo do cinto e perto do corpo
            if z[i] < z_cinto and dl[i] < 0.13:
                ruins = [(gid, w) for gid, w in original[i] if nome_de[gid] in BRACO and w > 0]
                if ruins:
                    soma = sum(w for _, w in ruins)
                    for gid, _ in ruins:
                        ob.vertex_groups[gid].remove([i])
                    lado = "L_Thigh" if (co[i][lat] - centro_lat) * (oss["L_Thigh"][0][lat] - centro_lat) > 0 else "R_Thigh"
                    ob.vertex_groups[lado].add([i], soma, "ADD")
            continue
        n += 1
        for gid, _ in original[i]:
            ob.vertex_groups[gid].remove([i])
        # quanto a barra segue a coxa: 0,10 junto ao cinto, 0,45 na barra
        u = (z_cinto - z[i]) / max(1e-6, z_cinto - z_barra)
        k = 0.10 + 0.35 * min(1.0, max(0.0, u))
        s = (co[i][lat] - centro_lat) * (1.0 if (oss["L_Thigh"][0][lat] - centro_lat) > 0 else -1.0)
        m_e = min(1.0, max(0.0, 0.5 + s / (0.06 * altura)))      # mistura suave esquerda/direita
        ob.vertex_groups["L_Thigh"].add([i], k * m_e, "REPLACE")
        ob.vertex_groups["R_Thigh"].add([i], k * (1.0 - m_e), "REPLACE")
        ob.vertex_groups["Pelvis"].add([i], 1.0 - k, "REPLACE")
    return n


# ---------- render ----------
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y = 440, 560
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "TEXTURE"
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0.55, 0.57, 0.6)
cd = bpy.data.cameras.new("c")
cd.type = "ORTHO"
cd.ortho_scale = altura * 1.45
cam = bpy.data.objects.new("c", cd)
sc.collection.objects.link(cam)
sc.camera = cam
centro = Vector(((mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2))


def poe_camera(az):
    d = (Matrix.Rotation(math.radians(az), 3, "Z") @ vf).normalized()
    pos = centro + d * (altura * 4) + Vector((0, 0, altura * 0.9))
    cam.location = pos
    cam.rotation_euler = (centro - pos).to_track_quat("-Z", "Y").to_euler()


def gira(nome, eixo, graus):
    pb = arm.pose.bones[nome]
    M = AW @ pb.matrix
    c = M.translation.copy()
    pb.matrix = AW.inverted() @ (Matrix.Translation(c) @ Matrix.Rotation(math.radians(graus), 4, eixo) @ Matrix.Translation(-c) @ M)
    bpy.context.view_layer.update()


def gira_ate(nome, eixo, graus, teste):
    pb = arm.pose.bones[nome]
    base = pb.matrix.copy()
    gira(nome, eixo, graus)
    a = teste((AW @ pb.tail).copy())
    pb.matrix = base
    bpy.context.view_layer.update()
    gira(nome, eixo, -graus)
    if a > teste((AW @ pb.tail).copy()):
        pb.matrix = base
        bpy.context.view_layer.update()
        gira(nome, eixo, graus)


def zera():
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


Z = Vector((0, 0, 1))


def pose(tag):
    zera()
    if tag == "bracos_no_alto":
        for n in ("L_Upperarm", "R_Upperarm"):
            gira_ate(n, vf, 115, lambda p: p.z)
    elif tag == "passo_fundo":
        gira_ate("L_Thigh", vl, 65, lambda p: p.dot(vf))
        gira_ate("L_Calf", vl, 60, lambda p: -p.dot(vf))
        gira_ate("R_Thigh", vl, 35, lambda p: -p.dot(vf))
    elif tag == "corrida":
        gira_ate("L_Thigh", vl, 40, lambda p: p.dot(vf))
        gira_ate("L_Calf", vl, 35, lambda p: -p.dot(vf))
        gira_ate("R_Thigh", vl, 30, lambda p: -p.dot(vf))
        gira_ate("R_Calf", vl, 50, lambda p: -p.dot(vf))
        gira_ate("R_Upperarm", vl, 40, lambda p: p.dot(vf))
        gira_ate("L_Upperarm", vl, 40, lambda p: -p.dot(vf))
    elif tag == "torcao":
        for n in ("Waist", "Spine01", "Spine02"):
            gira(n, Z, 22)
        gira_ate("R_Upperarm", Z, 80, lambda p: p.dot(vf))
        gira_ate("R_Upperarm", vf, 35, lambda p: p.z)


POSES = ("bracos_no_alto", "passo_fundo", "corrida", "torcao")
for fase in ("antes", "depois"):
    if fase == "depois":
        n_casaco = conserta()
    for tag in POSES:
        pose(tag)
        for az, nv in ((0, "frente"), (50, "tq"), (180, "costas")):
            poe_camera(az)
            sc.render.filepath = os.path.join(saida, "%s_%s_%s.png" % (fase, tag, nv))
            bpy.ops.render.render(write_still=True)

print("PROVA", json.dumps({"ilhas": len(ilhas), "maiores_ilhas": ilhas[:6], "vertices": len(me.vertices),
                           "casaco_vertices": int(casaco.sum()), "z_cinto": round(z_cinto, 3),
                           "z_barra": round(z_barra, 3), "textura": [W, H]}))
