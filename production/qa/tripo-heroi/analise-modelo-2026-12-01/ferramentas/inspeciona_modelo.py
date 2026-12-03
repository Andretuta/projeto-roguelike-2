# -*- coding: utf-8 -*-
"""Exame do boneco 3D do heroi (GLB com esqueleto do Tripo), sem janela.
Uso: blender -b --factory-startup --python inspeciona_modelo.py -- <glb> <pasta_saida>
Mede malha, esqueleto, proporcoes e pesos; renderiza a pose de descanso e 3 poses de esforco
com os pesos como vieram do Tripo (sem a limpeza que o time fez depois)."""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

glb, saida = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(saida, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
malhas = [o for o in bpy.data.objects if o.type == "MESH" and o.visible_get() and len(o.vertex_groups) > 0]
if arm.animation_data:
    arm.animation_data.action = None
bpy.context.view_layer.update()

R = {"malhas": [], "ossos": []}

# ---------- malha ----------
pts = []
for ob in malhas:
    me = ob.data
    me.calc_loop_triangles()
    R["malhas"].append({"nome": ob.name, "vertices": len(me.vertices), "triangulos": len(me.loop_triangles),
                        "grupos": len(ob.vertex_groups), "materiais": len(me.materials)})
    pts += [ob.matrix_world @ v.co for v in me.vertices]
mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
ext = mx - mn
altura = ext.z
lat = 0 if ext.x >= ext.y else 1          # eixo lateral = o mais largo (bracos abertos)
frente = 1 - lat
R["caixa"] = {"min": list(mn), "max": list(mx), "altura": altura, "eixo_lateral": "xy"[lat]}

# ---------- esqueleto ----------
AW = arm.matrix_world
ossos = {}
for b in arm.data.bones:
    h = AW @ b.head_local
    t = AW @ b.tail_local
    ossos[b.name] = (h, t)
    R["ossos"].append({"nome": b.name, "pai": b.parent.name if b.parent else None,
                       "cabeca": [round(c, 4) for c in h], "comprimento": round((t - h).length, 4)})
R["n_ossos"] = len(ossos)


def acha(*pedacos):
    for n in ossos:
        if all(p.lower() in n.lower() for p in pedacos):
            return n
    return None


nomes = {k: acha(*v) for k, v in {
    "cabeca": ("Head",), "braco_e": ("L_", "Upperarm"), "braco_d": ("R_", "Upperarm"),
    "antebraco_e": ("L_", "Forearm"), "mao_e": ("L_", "Hand"), "mao_d": ("R_", "Hand"),
    "coxa_e": ("L_", "Thigh"), "coxa_d": ("R_", "Thigh"), "canela_e": ("L_", "Calf"),
    "canela_d": ("R_", "Calf"), "pe_e": ("L_", "Foot"), "pe_d": ("R_", "Foot"),
    "pelve": ("Pelvis",)}.items()}
R["nomes_chave"] = nomes


def z(n):
    return ossos[n][0].z - mn.z


prop = {}
if nomes["cabeca"]:
    zc = z(nomes["cabeca"])
    prop["pescoco_ate_topo"] = altura - zc
    prop["cabecas_de_altura_aprox"] = altura / max(1e-6, (altura - zc))
if nomes["coxa_e"]:
    prop["perna_sobre_altura"] = z(nomes["coxa_e"]) / altura
if nomes["braco_e"] and nomes["mao_e"]:
    a, m = ossos[nomes["braco_e"]][0], ossos[nomes["mao_e"]][0]
    d = m - a
    horiz = math.hypot(d.x, d.y)
    prop["angulo_braco_abaixo_da_horizontal"] = math.degrees(math.atan2(-d.z, horiz))
    prop["braco_sobre_altura"] = d.length / altura
if nomes["braco_e"] and nomes["braco_d"]:
    prop["ombros_sobre_altura"] = (ossos[nomes["braco_e"]][0] - ossos[nomes["braco_d"]][0]).length / altura
R["proporcoes"] = prop

# ---------- pesos ----------
def dist_seg(p, a, b):
    ab = b - a
    l2 = ab.length_squared
    if l2 < 1e-12:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / l2))
    return (p - (a + ab * t)).length


LIM = 0.20 * altura
tot = 0
sem_peso = 0
mais4 = 0
longe = 0
longe_por_osso = {}
casaco = {}
casaco_n = 0
z_quadril = (ossos[nomes["coxa_e"]][0].z if nomes["coxa_e"] else mn.z + 0.5 * altura)
z_joelho = (ossos[nomes["canela_e"]][0].z if nomes["canela_e"] else mn.z + 0.28 * altura)
for ob in malhas:
    gn = {g.index: g.name for g in ob.vertex_groups}
    for v in ob.data.vertices:
        tot += 1
        p = ob.matrix_world @ v.co
        gs = [(gn[g.group], g.weight) for g in v.groups if g.weight > 0.02 and gn[g.group] in ossos]
        if not gs:
            sem_peso += 1
            continue
        if len(gs) > 4:
            mais4 += 1
        ruim = False
        for n, w in gs:
            if w > 0.10 and dist_seg(p, *ossos[n]) > LIM:
                ruim = True
                longe_por_osso[n] = longe_por_osso.get(n, 0) + 1
        if ruim:
            longe += 1
        # barra do casaco: entre o joelho e o quadril, perto do centro do corpo
        if z_joelho < p.z < z_quadril and abs(p[lat] - (mn[lat] + mx[lat]) / 2) < 0.16 * altura:
            casaco_n += 1
            dono = max(gs, key=lambda t: t[1])[0]
            casaco[dono] = casaco.get(dono, 0) + 1
R["pesos"] = {"vertices": tot, "sem_peso": sem_peso, "mais_de_4_ossos": mais4,
              "com_osso_longe_demais": longe, "limite_longe": LIM,
              "longe_por_osso": dict(sorted(longe_por_osso.items(), key=lambda t: -t[1])[:15]),
              "faixa_quadril_joelho_vertices": casaco_n,
              "faixa_quadril_joelho_osso_dono": dict(sorted(casaco.items(), key=lambda t: -t[1])[:10])}

with open(os.path.join(saida, "exame.json"), "w", encoding="utf-8") as f:
    json.dump(R, f, ensure_ascii=False, indent=1)
print("EXAME", json.dumps({k: R[k] for k in ("malhas", "n_ossos", "caixa", "proporcoes", "pesos", "nomes_chave")},
                          ensure_ascii=False))
print("OSSOS", ", ".join(o["nome"] for o in R["ossos"]))

# ---------- renders ----------
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y = 520, 640
sc.render.film_transparent = False
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "TEXTURE"
sc.display.shading.show_object_outline = True
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0.55, 0.57, 0.6)
cam_d = bpy.data.cameras.new("c")
cam_d.type = "ORTHO"
cam_d.ortho_scale = altura * 1.45
cam = bpy.data.objects.new("c", cam_d)
sc.collection.objects.link(cam)
sc.camera = cam
centro = (mn + mx) / 2
# para onde o boneco olha: do calcanhar para a ponta do pe
sinal = 1.0
if nomes["pe_e"]:
    h, t = ossos[nomes["pe_e"]]
    sinal = 1.0 if (t - h)[frente] >= 0 else -1.0
vf = Vector((0, 0, 0))
vf[frente] = sinal
vl = Vector((0, 0, 0))
vl[lat] = 1.0


def poe_camera(az_graus):
    d = (Matrix.Rotation(math.radians(az_graus), 3, "Z") @ vf).normalized()
    pos = centro + d * (altura * 4) + Vector((0, 0, altura * 0.9))
    cam.location = pos
    cam.rotation_euler = (centro - pos).to_track_quat("-Z", "Y").to_euler()


def gira(nome, eixo, graus):
    if not nome:
        return
    pb = arm.pose.bones[nome]
    M = AW @ pb.matrix
    c = M.translation.copy()
    Mn = Matrix.Translation(c) @ Matrix.Rotation(math.radians(graus), 4, eixo) @ Matrix.Translation(-c) @ M
    pb.matrix = AW.inverted() @ Mn
    bpy.context.view_layer.update()


def cabeca_do_filho(nome):
    pb = arm.pose.bones[nome]
    return (AW @ pb.tail).copy()


def gira_ate(nome, eixo, graus, teste):
    """Gira no sentido em que `teste` (funcao da ponta do osso) cresce."""
    if not nome:
        return
    pb = arm.pose.bones[nome]
    base = pb.matrix.copy()
    gira(nome, eixo, graus)
    a = teste(cabeca_do_filho(nome))
    pb.matrix = base
    bpy.context.view_layer.update()
    gira(nome, eixo, -graus)
    b = teste(cabeca_do_filho(nome))
    if a > b:
        pb.matrix = base
        bpy.context.view_layer.update()
        gira(nome, eixo, graus)


def zera():
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def foto(tag):
    for az, nome_v in ((0, "frente"), (50, "tres_quartos")):
        poe_camera(az)
        sc.render.filepath = os.path.join(saida, "%s_%s.png" % (tag, nome_v))
        bpy.ops.render.render(write_still=True)


zera()
foto("1_descanso")

# bracos para cima (golpe de cima)
zera()
for lado in ("e", "d"):
    gira_ate(nomes["braco_" + lado], vf, 115, lambda p: p.z)
foto("2_bracos_no_alto")

# passo fundo (avanco do golpe): coxa esquerda a frente, joelho dobrado, direita atras
zera()
gira_ate(nomes["coxa_e"], vl, 65, lambda p: p.dot(vf))
gira_ate(nomes["canela_e"], vl, 60, lambda p: -p.dot(vf))
gira_ate(nomes["coxa_d"], vl, 35, lambda p: -p.dot(vf))
foto("3_passo_fundo")

# torcao do tronco + braco cruzando o peito (corte horizontal)
zera()
for n in [o for o in ossos if "spine" in o.lower() or "waist" in o.lower()]:
    gira(n, Vector((0, 0, 1)), 22)
gira_ate(nomes["braco_d"], Vector((0, 0, 1)), 80, lambda p: p.dot(vf))
gira_ate(nomes["braco_d"], vf, 35, lambda p: p.z)
foto("4_torcao_braco_cruzado")
print("FIM")
