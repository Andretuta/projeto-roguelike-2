# -*- coding: utf-8 -*-
"""poses_esforco_cc.py - prova de pesos ANTES (Tripo 78 ossos) x DEPOIS (rig proprio v2 9 ossos) do Corda-Curta.
Gera folhas 3 vistas (frente, 3/4, costas) e mede esticamento de arestas do barril (JSON).
blender -b --factory-startup --python poses_esforco_cc.py -- <glb_antes> <glb_depois> <pasta_provas>"""
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
import numpy as np
from mathutils import Vector, Matrix
import pose_lib as P

glb_antes, glb_depois, pasta_provas = [os.path.abspath(x) for x in sys.argv[sys.argv.index("--") + 1:][:3]]
os.makedirs(pasta_provas, exist_ok=True)
tmp_dir = os.path.join(pasta_provas, "_tmp_esforco")
os.makedirs(tmp_dir, exist_ok=True)


def limpa_cena():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def carrega_glb(path, preserve_vol=False):
    limpa_cena()
    bpy.ops.import_scene.gltf(filepath=path)
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    m = max(meshes, key=lambda o: len(o.data.vertices))
    for o in meshes:
        if o is not m:
            o.hide_render = True
    arm = arms[0]
    if arm.animation_data:
        arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    if preserve_vol:
        for mod in m.modifiers:
            if mod.type == "ARMATURE":
                mod.use_deform_preserve_volume = True
    return arm, m


def verts_mundo(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    eo = ob.evaluated_get(dg)
    me = eo.to_mesh()
    mw = eo.matrix_world
    pts = np.array([(mw @ v.co)[:] for v in me.vertices], dtype=np.float64)
    eo.to_mesh_clear()
    return pts


def mede_esticamento(m, rest_pts, arestas_corpo, rest_len):
    cur = verts_mundo(m)
    cur_len = np.linalg.norm(cur[arestas_corpo[:, 0]] - cur[arestas_corpo[:, 1]], axis=1)
    raz = cur_len / np.maximum(rest_len, 1e-6)
    return {
        "n_arestas": int(len(raz)),
        "p95": round(float(np.percentile(raz, 95)), 3),
        "p99": round(float(np.percentile(raz, 99)), 3),
        "max": round(float(raz.max()), 3),
        "acima_1_5x": int((raz > 1.5).sum()),
        "acima_2_0x": int((raz > 2.0).sum()),
    }


def prepara_cam(sc):
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = sc.render.resolution_y = 420
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = (0.22, 0.23, 0.28)
    sc.view_settings.view_transform = "Standard"
    cd = bpy.data.cameras.new("c")
    cd.type = "ORTHO"
    cd.ortho_scale = 1.35
    cam = bpy.data.objects.new("c", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def aponta(cam, alvo, az_deg, el_deg=15):
    az, el = math.radians(az_deg), math.radians(el_deg)
    # frente do modelo e +Y -> az=0 olha de +Y para o centro
    d = Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))
    cam.location = alvo + d * 4.0
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()


def roda_conjunto(glb, tag, eh_novo):
    arm, m = carrega_glb(glb, preserve_vol=eh_novo)
    sc = bpy.context.scene
    cam = prepara_cam(sc)
    P.zera(arm)
    bpy.context.view_layer.update()
    rest = verts_mundo(m)
    # Arestas do barril/corpo (fora das extremidades das garras, comprimento > 4 mm)
    corpo_n = np.linalg.norm((rest - np.array((-0.115, 0.09, 0.40))) / np.array((0.23, 0.23, 0.27)), axis=1)
    eh_corpo = corpo_n < 1.12
    edges = np.array([[e.vertices[0], e.vertices[1]] for e in m.data.edges], dtype=np.int32)
    mask_e = eh_corpo[edges[:, 0]] & eh_corpo[edges[:, 1]]
    edges_c = edges[mask_e]
    rest_len = np.linalg.norm(rest[edges_c[:, 0]] - rest[edges_c[:, 1]], axis=1)
    keep = rest_len > 0.004
    edges_c = edges_c[keep]
    rest_len = rest_len[keep]

    poses = ["descanso", "braco_alto", "passo_fundo", "tronco_tras_chave"]
    medidas = {}
    alvo = Vector((-0.05, 0.04, 0.44))

    for pnome in poses:
        P.zera(arm)
        if pnome == "braco_alto":
            if eh_novo:
                P.gira(arm, "Corpo", P.VX, 12)
                P.gira(arm, "BracoG_U", P.VX, -145)
                P.gira(arm, "BracoG_U", P.VY, -25)
                P.gira(arm, "BracoG_L", P.VX, -30)
            else:
                for bn in ("R_Upperarm", "L_Upperarm"):
                    if bn in arm.pose.bones:
                        # tenta levantar o braco grande (lado +X no modelo; checa qual osso tem head.x > 0)
                        if P.cabeca(arm, bn).x > 0:
                            P.gira(arm, bn, P.VX, -145)
                            P.gira(arm, bn, P.VY, -25)
                            fa = bn.replace("Upperarm", "Forearm")
                            if fa in arm.pose.bones:
                                P.gira(arm, fa, P.VX, -30)
        elif pnome == "passo_fundo":
            if eh_novo:
                P.gira(arm, "PernaR", P.VX, -35)
                P.gira(arm, "PernaL", P.VX, 35)
            else:
                for bn in ("R_Thigh", "L_Thigh"):
                    if bn in arm.pose.bones:
                        s = -35 if P.cabeca(arm, bn).x > -0.115 else 35
                        P.gira(arm, bn, P.VX, s)
        elif pnome == "tronco_tras_chave":
            if eh_novo:
                P.gira(arm, "Corpo", P.VX, 22)
                ax = (P.ponta(arm, "Chave") - P.cabeca(arm, "Chave")).normalized()
                P.gira(arm, "Chave", ax, 90)
            else:
                for bn in ("Waist", "Spine01", "Spine02"):
                    if bn in arm.pose.bones:
                        P.gira(arm, bn, P.VX, 8)
        bpy.context.view_layer.update()
        medidas[pnome] = mede_esticamento(m, rest, edges_c, rest_len)
        for vnome, az in (("frente", 0), ("tres_quartos", 40), ("costas", 180)):
            aponta(cam, alvo, az, 16)
            sc.render.filepath = os.path.join(tmp_dir, f"{tag}_{pnome}_{vnome}.png")
            bpy.ops.render.render(write_still=True)

    with open(os.path.join(pasta_provas, f"medidas_esticamento_{tag}.json"), "w", encoding="utf-8") as fh:
        json.dump(medidas, fh, indent=1)
    print(f"MEDIDAS_{tag.upper()}:", json.dumps(medidas), flush=True)


roda_conjunto(glb_antes, "antes", False)
roda_conjunto(glb_depois, "depois", True)
print("ESFORCO_OK")
