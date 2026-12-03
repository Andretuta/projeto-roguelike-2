# -*- coding: utf-8 -*-
"""gera_provas_casaco.py - gera folhas de prova ANTES vs DEPOIS e medicoes de aceite.

Uso (Blender 5.2 sem janela):
    E:\\ferramentas\\blender-5.2.5-windows-x64\\blender.exe -b --factory-startup ^
        --python gera_provas_casaco.py -- <glb_original> <glb_consertado> ^
        <pasta_rascunho_E> <pasta_entrega>

Nota: reimporta o GLB consertado direto do disco e liga os 6 ossos de casaco via
`liga_casaco.liga_ossos_casaco(arm)` (prova real de ida e volta do GLB).
As fotos individuais ficam em `<pasta_rascunho_E>` (disco E:), e as folhas finais
+ JSON de medicoes vao para `<pasta_entrega>`.
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

_HERE = os.path.dirname(os.path.abspath(__file__))
if _HERE not in sys.path:
    sys.path.insert(0, _HERE)
from conserta_pesos_casaco import ARM_BONE_KEYS, segmenta_malha  # noqa: E402
from liga_casaco import OSSOS_CASACO, liga_ossos_casaco  # noqa: E402


def _carrega(filepath: str, liga_casaco: bool = False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=filepath)
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    ob = [o for o in bpy.data.objects if o.type == "MESH" and o.visible_get() and len(o.vertex_groups) > 0][0]
    if arm.animation_data:
        arm.animation_data.action = None
    bpy.context.view_layer.update()
    ligados = liga_ossos_casaco(arm) if liga_casaco else 0
    return arm, ob, ligados


def _carrega_acao(clip_path: str):
    antes_obj = set(bpy.data.objects)
    antes_act = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=clip_path)
    for o in [o for o in bpy.data.objects if o not in antes_obj]:
        bpy.data.objects.remove(o, do_unlink=True)
    novas = [a for a in bpy.data.actions if a not in antes_act]
    return novas[0] if novas else None


def _liga_acao(arm, act):
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    if act is not None and hasattr(act, "slots") and len(act.slots):
        arm.animation_data.action_slot = act.slots[0]


def _setup_render(altura: float, res=(440, 560), escala_cam=1.45, color_type="TEXTURE", bg=(0.55, 0.57, 0.6)):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = color_type
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = bg
    cd = bpy.data.cameras.new("c")
    cd.type = "ORTHO"
    cd.ortho_scale = altura * escala_cam
    cam = bpy.data.objects.new("c", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return sc, cam


def _aponta_cam(cam, centro: Vector, altura: float, az_graus: float, elev_fator: float = 0.9):
    vf = Vector((1.0, 0.0, 0.0))
    d = (Matrix.Rotation(math.radians(az_graus), 3, "Z") @ vf).normalized()
    pos = centro + d * (altura * 4.0) + Vector((0, 0, altura * elev_fator))
    cam.location = pos
    cam.rotation_euler = (centro - pos).to_track_quat("-Z", "Y").to_euler()


def _dist_seg(p: Vector, a: Vector, b: Vector) -> float:
    ab = b - a
    l2 = ab.length_squared
    if l2 < 1e-12:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / l2))
    return (p - (a + ab * t)).length


def _mede_pesos_gerais(arm, ob, seg) -> dict:
    AW = arm.matrix_world
    MW = ob.matrix_world
    ossos = {b.name: (AW @ b.head_local, AW @ b.tail_local) for b in arm.data.bones}
    co = seg["co"]
    altura = float(co[:, 2].max() - co[:, 2].min())
    lim_longe = 0.20 * altura
    gi = {g.index: g.name for g in ob.vertex_groups}
    arm_bones = {n for n in gi.values() if any(k in n for k in ARM_BONE_KEYS)}
    coat_set = set(OSSOS_CASACO)
    v_lab = seg["label"][seg["v_to_uid"]]

    sem_peso = 0
    mais4 = 0
    longe = 0
    longe_por_osso = {}
    corpo_com_braco = 0
    luva_com_casaco = 0

    for v in ob.data.vertices:
        i = v.index
        p = MW @ v.co
        gs = [(gi[g.group], g.weight) for g in v.groups if g.weight > 0.02 and gi[g.group] in ossos]
        if not gs:
            sem_peso += 1
            continue
        if len(gs) > 4:
            mais4 += 1
        ruim = False
        for n, w in gs:
            if w > 0.10 and _dist_seg(p, *ossos[n]) > lim_longe:
                ruim = True
                longe_por_osso[n] = longe_por_osso.get(n, 0) + 1
        if ruim:
            longe += 1
        if v_lab[i] in (1, 2, 3) and any(n in arm_bones for n, _ in gs):
            corpo_com_braco += 1
        if v_lab[i] == 4 and any((n in coat_set or n in ("Pelvis", "L_Thigh", "R_Thigh")) for n, _ in gs):
            luva_com_casaco += 1

    # Confere consistencia de pesos em costuras UV (vertices coincidentes)
    max_diff_uv = 0.0
    v_to_uid = seg["v_to_uid"]
    uid_first = {}
    for v in ob.data.vertices:
        u = int(v_to_uid[v.index])
        d = {gi[g.group]: g.weight for g in v.groups if g.weight > 1e-4}
        if u not in uid_first:
            uid_first[u] = d
        else:
            d0 = uid_first[u]
            for k in set(d.keys()) | set(d0.keys()):
                diff = abs(d.get(k, 0.0) - d0.get(k, 0.0))
                if diff > max_diff_uv:
                    max_diff_uv = diff

    return {
        "n_ossos": len(ossos),
        "vertices": len(ob.data.vertices),
        "sem_peso": sem_peso,
        "mais_de_4_ossos": mais4,
        "com_osso_longe_demais": longe,
        "longe_por_osso": dict(sorted(longe_por_osso.items(), key=lambda kv: -kv[1])[:10]),
        "corpo_inferior_com_peso_braco_ou_dedo": corpo_com_braco,
        "luva_com_peso_casaco_ou_perna": luva_com_casaco,
        "max_diff_costura_uv": round(max_diff_uv, 5),
    }


def _prepara_arestas(ob, seg):
    rest_pts = seg["co"]
    edge_v0 = np.array([e.vertices[0] for e in ob.data.edges], dtype=np.int32)
    edge_v1 = np.array([e.vertices[1] for e in ob.data.edges], dtype=np.int32)
    rest_len = np.linalg.norm(rest_pts[edge_v1] - rest_pts[edge_v0], axis=1)
    v_lab = seg["label"][seg["v_to_uid"]]
    coat_e = (rest_len > 1e-4) & ((v_lab[edge_v0] == 2) | (v_lab[edge_v1] == 2))
    belt_e = (rest_len > 1e-4) & ((v_lab[edge_v0] == 3) | (v_lab[edge_v1] == 3))
    return rest_len, edge_v0, edge_v1, coat_e, belt_e


def _mede_esticamento(ob, rest_len, edge_v0, edge_v1, coat_e, belt_e) -> dict:
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me_ev = ev.to_mesh()
    MW = ev.matrix_world
    pts = np.array([list(MW @ v.co) for v in me_ev.vertices], dtype=np.float64)
    ev.to_mesh_clear()
    cur_len = np.linalg.norm(pts[edge_v1] - pts[edge_v0], axis=1)
    valid = rest_len > 1e-4
    ratios = np.ones_like(rest_len)
    ratios[valid] = cur_len[valid] / rest_len[valid]
    rc = ratios[coat_e]
    rb = ratios[belt_e]
    clc = cur_len[coat_e]
    return {
        "casaco_max_razao": round(float(rc.max()), 3),
        "casaco_p995_razao": round(float(np.percentile(rc, 99.5)), 3),
        "casaco_max_aresta_mm": round(float(clc.max() * 1000.0), 2),
        "casaco_gt2x": int((rc > 2.0).sum()),
        "casaco_gt3x": int((rc > 3.0).sum()),
        "cinto_max_razao": round(float(rb.max()), 3),
    }


def _aplica_pose_esforco(arm, tag: str):
    AW = arm.matrix_world
    vf = Vector((1.0, 0.0, 0.0))
    vl = Vector((0.0, 1.0, 0.0))
    Z = Vector((0.0, 0.0, 1.0))

    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()

    def gira(nome, eixo, graus):
        pb = arm.pose.bones[nome]
        M = AW @ pb.matrix
        c = M.translation.copy()
        pb.matrix = AW.inverted() @ (
            Matrix.Translation(c) @ Matrix.Rotation(math.radians(graus), 4, eixo) @ Matrix.Translation(-c) @ M
        )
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


def _renderiza_mascara(glb_orig: str, pasta_rasc: str):
    arm, ob, _ = _carrega(glb_orig, False)
    seg = segmenta_malha(arm, ob)
    me = ob.data
    co = seg["co"]
    mn, mx = co.min(0), co.max(0)
    altura = float(mx[2] - mn[2])
    v_to_uid = seg["v_to_uid"]
    label = seg["label"]
    coat_l = seg["coat_l_seed"]
    coat_r = seg["coat_r_seed"]
    uc = seg["uid_coords"]

    col_attr = me.color_attributes.new(name="seg_col", type="BYTE_COLOR", domain="CORNER")
    palette = {
        0: (0.45, 0.45, 0.45, 1.0),
        1: (0.10, 0.25, 0.90, 1.0),
        3: (0.20, 0.88, 0.22, 1.0),
        4: (0.95, 0.16, 0.16, 1.0),
    }
    v_cols = np.zeros((len(me.vertices), 4), dtype=np.float32)
    for i in range(len(me.vertices)):
        u = int(v_to_uid[i])
        lb = int(label[u])
        if lb == 2:
            if coat_l[u] or (not coat_r[u] and uc[u, 1] >= 0):
                v_cols[i] = (0.10, 0.88, 0.85, 1.0)
            else:
                v_cols[i] = (0.95, 0.85, 0.15, 1.0)
        else:
            v_cols[i] = palette[lb]
    loop_verts = np.array([l.vertex_index for l in me.loops], dtype=np.int32)
    col_attr.data.foreach_set("color", v_cols[loop_verts].reshape(-1))

    sc, cam = _setup_render(altura, res=(440, 560), escala_cam=1.22, color_type="VERTEX", bg=(0.20, 0.20, 0.23))
    centro = Vector(((mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2, 0.48))
    for nv, az, el in (("frente", 0, 0.15), ("tq", 45, 0.15), ("costas", 180, 0.15), ("baixo", 35, -0.55)):
        _aponta_cam(cam, centro, altura, az, elev_fator=el * 3.0 / max(1e-6, altura))
        sc.render.filepath = os.path.join(pasta_rasc, f"mascara_{nv}.png")
        bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    glb_orig, glb_fix, pasta_rasc, pasta_ent = args[:4]
    os.makedirs(pasta_rasc, exist_ok=True)
    os.makedirs(pasta_ent, exist_ok=True)
    clip_dir = os.path.dirname(glb_orig)

    POSES = ("bracos_no_alto", "passo_fundo", "corrida", "torcao")
    VISTAS = ((0, "frente"), (50, "tq"), (180, "costas"))
    SLASH_FRAMES = (35, 45, 48, 51)
    RUN_FRAMES = (12, 15, 19, 24)

    medidas = {"antes": {"poses": {}, "slash": {}, "run": {}}, "depois": {"poses": {}, "slash": {}, "run": {}}}

    # 1) Mascara de segmentacao (4 vistas)
    _renderiza_mascara(glb_orig, pasta_rasc)

    # 2) Poses de esforco + clipes reais (ANTES vs DEPOIS reimportado do disco)
    for fase, glb_path, usa_hook in (("antes", glb_orig, False), ("depois", glb_fix, True)):
        arm, ob, ligados = _carrega(glb_path, liga_casaco=usa_hook)
        seg = segmenta_malha(arm, ob)
        medidas[fase]["ossos_casaco_ligados"] = ligados
        medidas[fase]["pesos"] = _mede_pesos_gerais(arm, ob, seg)
        rest_len, e0, e1, coat_e, belt_e = _prepara_arestas(ob, seg)

        co = seg["co"]
        mn, mx = co.min(0), co.max(0)
        altura = float(mx[2] - mn[2])
        centro = Vector(((mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2))
        sc, cam = _setup_render(altura, res=(440, 560), escala_cam=1.45)

        # 4 poses de esforco x 3 vistas
        for tag in POSES:
            _aplica_pose_esforco(arm, tag)
            medidas[fase]["poses"][tag] = _mede_esticamento(ob, rest_len, e0, e1, coat_e, belt_e)
            for az, nv in VISTAS:
                _aponta_cam(cam, centro, altura, az, elev_fator=0.9)
                sc.render.filepath = os.path.join(pasta_rasc, f"{fase}_pose_{tag}_{nv}.png")
                bpy.ops.render.render(write_still=True)

        # Clipes reais: slash e run
        cam.data.ortho_scale = altura * 1.60
        for cname, cfile, frames in (
            ("slash", "heroi_capa_golpe_slash_tripo_v1_clip.glb", SLASH_FRAMES),
            ("run",   "heroi_capa_corrida_tripo_v1_clip.glb",     RUN_FRAMES),
        ):
            cpath = os.path.join(clip_dir, cfile)
            if not os.path.exists(cpath):
                continue
            act = _carrega_acao(cpath)
            _liga_acao(arm, act)
            for f in frames:
                sc.frame_set(f)
                bpy.context.view_layer.update()
                medidas[fase][cname][f"f{f}"] = _mede_esticamento(ob, rest_len, e0, e1, coat_e, belt_e)
                hip_w = arm.matrix_world @ arm.pose.bones["Hip"].head
                c_cur = Vector((hip_w.x, hip_w.y, 0.50))
                for az, nv in ((50, "tq"), (180, "costas")):
                    _aponta_cam(cam, c_cur, altura, az, elev_fator=0.95)
                    sc.render.filepath = os.path.join(pasta_rasc, f"{fase}_{cname}_f{f:03d}_{nv}.png")
                    bpy.ops.render.render(write_still=True)

    with open(os.path.join(pasta_ent, "medidas_antes_depois.json"), "w", encoding="utf-8") as f:
        json.dump(medidas, f, ensure_ascii=False, indent=2)
    print("PROVAS_RENDER_OK")


if __name__ == "__main__":
    main()
