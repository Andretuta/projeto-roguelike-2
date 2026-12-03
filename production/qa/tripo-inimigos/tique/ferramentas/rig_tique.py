# -*- coding: utf-8 -*-
"""rig_tique.py - esqueleto proprio do Tique (besouro de corda) montado em memoria no Blender, sem janela.
Frente do bicho = -Y (a camera do jogo olha de -Y), esquerda = +X, cima = +Z (altura 0,66).
Ossos: Corpo (raiz), Chave (pino vertical no casco), MandE/MandD (mandibulas, giram em Z), e 6 patas de 2 ossos
Coxa_<p>/Tibia_<p> com p em E1 E2 E3 D1 D2 D3 (E = +X; 1 = frente, 3 = tras). Pesos por ilha de malha: cada ilha
inteira num osso (sem difusao), exceto ilhas de pata que cruzam o joelho: mistura suave 42%-58% do comprimento.
Uso: arm, ob, info = rig_tique.monta(glb)"""
import math
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

HIP = {"E1": (0.16, -0.28, 0.27), "E2": (0.17, -0.10, 0.27), "E3": (0.17, 0.08, 0.27), "E4": (0.15, 0.26, 0.27),
       "D1": (-0.16, -0.28, 0.27), "D2": (-0.17, -0.10, 0.27), "D3": (-0.17, 0.08, 0.27), "D4": (-0.15, 0.26, 0.27)}


def _ilhas(me):
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    visto, ilhas = set(), []
    for v in bm.verts:
        if v.index in visto:
            continue
        pilha, comp = [v], []
        visto.add(v.index)
        while pilha:
            a = pilha.pop()
            comp.append(a.index)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in visto:
                    visto.add(b.index)
                    pilha.append(b)
        ilhas.append(np.array(comp))
    bm.free()
    return ilhas


def _suave(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def monta(glb):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
    me = ob.data
    MW = ob.matrix_world
    co = np.array([tuple(MW @ v.co) for v in me.vertices])
    ilhas = _ilhas(me)
    cent = np.array([co[c].mean(0) for c in ilhas])
    mn = np.array([co[c].min(0) for c in ilhas])
    mx = np.array([co[c].max(0) for c in ilhas])
    diag = np.linalg.norm(mx - mn, axis=1)
    grupo = []
    for i in range(len(ilhas)):
        x, y, z = cent[i]
        if z > 0.44 and abs(x) < 0.07 and abs(y) < 0.15:
            g = "Chave"
        elif diag[i] > 0.30:
            g = "Corpo"
        elif y < -0.36 and abs(x) < 0.16 and z < 0.36 and diag[i] < 0.25:
            g = "MandE" if x >= 0 else "MandD"
        elif y < -0.28 and abs(x) < 0.15:
            g = "Corpo"
        elif (abs(x) > 0.285) or (z < 0.25):
            g = min(HIP, key=lambda k: np.linalg.norm(np.array(HIP[k]) - cent[i] * np.array([1, 1, 0.5])))
        else:
            g = "Corpo"
        grupo.append(g)
    # --- patas por cadeia: cada lado (+X / -X) tem 3 cadeias; fragmentos entram do quadril para fora, cada um na cadeia cuja PONTA atual esta mais perto ---
    cand = [i for i, g in enumerate(grupo) if g in HIP]
    rng = np.random.RandomState(1)
    amostra = {i: co[ilhas[i]][rng.choice(len(ilhas[i]), min(150, len(ilhas[i])), replace=False)] for i in cand}
    for i in list(cand):
        if abs(cent[i][0]) < 0.125:          # peca escondida sob o casco: fica no corpo
            grupo[i] = "Corpo"
            cand.remove(i)
    # polilinhas (vista de cima, x/y do mundo) de cada pata, medidas no modelo; fragmento -> pata mais proxima (media das amostras)
    POLI = {"1": [(0.14, -0.22), (0.24, -0.31), (0.32, -0.37)], "2": [(0.15, -0.14), (0.36, -0.157), (0.46, -0.164)],
            "3": [(0.2, -0.08), (0.31, -0.07), (0.43, 0.05)], "4": [(0.2, 0.04), (0.33, 0.07), (0.40, 0.20), (0.50, 0.26)]}

    def _dseg(pt, a_, b_):
        a_, b_ = np.array(a_), np.array(b_)
        ab = b_ - a_
        t = np.clip(((pt - a_) @ ab) / (ab @ ab), 0.0, 1.0)
        return np.linalg.norm(pt - (a_ + t[:, None] * ab), axis=1)

    def _dpoli(pts_xy, poli):
        return np.minimum.reduce([_dseg(pts_xy, poli[i], poli[i + 1]) for i in range(len(poli) - 1)])

    for i in cand:
        sg = 1.0 if cent[i][0] > 0 else -1.0
        xy = amostra[i][:, :2] * np.array([sg, 1.0])
        melhor = min(POLI, key=lambda k: float(_dpoli(xy, POLI[k]).mean()))
        grupo[i] = ("E" if sg > 0 else "D") + melhor
        if float(cent[i][1]) > 0.40 and abs(cent[i][0]) > 0.25 and len(ilhas[i]) < 700:
            grupo[i] = "Descarte"              # pe solto que flutua atras do corpo: some do render
    grupo = np.array(grupo)
    # --- geometria dos ossos ---
    info = {"grupo_contagem": {str(g): int((grupo == g).sum()) for g in set(grupo)}}
    verts_de = {g: np.concatenate([ilhas[i] for i in np.where(grupo == g)[0]]) for g in set(grupo)}
    DESCARTE = verts_de.pop('Descarte', np.array([], dtype=int))
    osso = {}   # nome -> (head, tail, pai)
    osso["Corpo"] = (Vector((0, 0.0, 0.25)), Vector((0, -0.2, 0.25)), None)
    kv_ = co[verts_de["Chave"]]
    cx, cy = kv_[:, 0].mean(), kv_[:, 1].mean()
    osso["Chave"] = (Vector((cx, cy, 0.34)), Vector((cx, cy, kv_[:, 2].max())), "Corpo")
    for m in ("MandE", "MandD"):
        if m in verts_de:
            p = co[verts_de[m]]
            base = p[np.argmax(p[:, 1])]
            ponta = p[np.argmin(p[:, 1])]
            osso[m] = (Vector(base), Vector(ponta), "Corpo")
    pernas = {}
    for p in HIP:
        if p not in verts_de:
            continue
        pts = co[verts_de[p]]
        hip = np.array(HIP[p])
        d = np.linalg.norm(pts - hip, axis=1)
        h = pts[np.argsort(d)[:30]].mean(0)       # ponto mais proximo do quadril
        t = pts[np.argsort(-d)[:30]].mean(0)      # ponta da pata
        eixo = (t - h)
        L = np.linalg.norm(eixo)
        u = eixo / L
        proj = (pts - h) @ u / L
        # joelho: centro dos vertices na fatia 42-58%
        sl = pts[(proj > 0.42) & (proj < 0.58)]
        joelho = sl.mean(0) if len(sl) else h + 0.5 * eixo
        osso["Coxa_" + p] = (Vector(h), Vector(joelho), "Corpo")
        osso["Tibia_" + p] = (Vector(joelho), Vector(t), "Coxa_" + p)
        pernas[p] = dict(h=h, j=joelho, t=t, u=u, L=L)
    info["pernas"] = {p: {k: (v.tolist() if hasattr(v, "tolist") else v) for k, v in d.items()} for p, d in pernas.items()}
    # --- armature (o objeto fica na origem do mundo; a malha importada pode ter transformacao: aplicamos) ---
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ad = bpy.data.armatures.new("Tique_Esqueleto")
    arm = bpy.data.objects.new("Tique_Esqueleto", ad)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for nome, (h, t, pai) in osso.items():
        eb = ad.edit_bones.new(nome)
        eb.head, eb.tail = h, t
        if (t - h).length < 1e-4:
            eb.tail = h + Vector((0, 0, 0.01))
    for nome, (h, t, pai) in osso.items():
        if pai:
            ad.edit_bones[nome].parent = ad.edit_bones[pai]
    bpy.ops.object.mode_set(mode="OBJECT")
    # --- pesos ---
    ob.vertex_groups.clear()
    vgs = {n: ob.vertex_groups.new(name=n) for n in osso}
    co2 = np.array([tuple(v.co) for v in me.vertices])
    for g in set(grupo):
        if g == 'Descarte':
            continue
        idx = verts_de[g]
        if g in ("Corpo", "Chave", "MandE", "MandD"):
            vgs[g].add([int(i) for i in idx], 1.0, "REPLACE")
        else:
            P_ = pernas[g]
            for isl_i in np.where(grupo == g)[0]:
                ids = ilhas[isl_i]
                proj = (co2[ids] - P_["h"]) @ P_["u"] / P_["L"]
                wt = _suave(0.42, 0.58, proj)
                for vi, w_t in zip(ids, wt):
                    if w_t < 0.999:
                        vgs["Coxa_" + g].add([int(vi)], float(1.0 - w_t), "REPLACE")
                    if w_t > 0.001:
                        vgs["Tibia_" + g].add([int(vi)], float(w_t), "REPLACE")
    mod = ob.modifiers.new("arm", "ARMATURE")
    mod.object = arm
    mod.use_deform_preserve_volume = False
    ob.parent = arm
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    bpy.context.view_layer.update()
    if len(DESCARTE):
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.verts[int(i)] for i in DESCARTE], context="VERTS")
        bm.to_mesh(me)
        bm.free()
    info["ossos"] = {n: ([round(v, 4) for v in h], [round(v, 4) for v in t], pai) for n, (h, t, pai) in osso.items()}
    return arm, ob, info

