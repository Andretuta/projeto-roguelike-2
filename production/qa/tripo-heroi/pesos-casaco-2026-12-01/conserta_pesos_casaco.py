# -*- coding: utf-8 -*-
"""conserta_pesos_casaco.py - conserto reproduzivel dos pesos do casaco do heroi 3D (Tripo).

Uso (Blender 5.2 sem janela):
    E:\\ferramentas\\blender-5.2.5-windows-x64\\blender.exe -b --factory-startup ^
        --python conserta_pesos_casaco.py -- <glb_entrada> <glb_saida> ^
        [--relatorio <json>] [--modo ossos|78ossos] [--sem-meshopt]

O que faz:
  1. Solda virtualmente vertices coincidentes (1e-4) para atravessar costuras UV
     sem alterar a topologia, contagem de vertices, UVs nem normais da malha.
  2. Separa com exatidao topologica bracos/luvas/dedos (z < 0,64) do tronco/casaco/pernas:
     - 0% dos vertices das luvas/maos/bracos e alterado;
     - 100% da influencia de braco/mao/dedo/clavicula e removida do tronco inferior,
       cinto, casaco e pernas.
  3. Separa com exatidao topologica as duas abas baixas do casaco das pernas (z < 0,48),
     incluindo forro interno e dobras escuras (sem buraco na mascara).
  4. Detecta o cinto (cor quente/dourada + contorno de altura por azimute) e estabiliza
     o cinto em Pelvis + Waist (tira puxao de coxa no cinto).
  5. Particiona a faixa acima da fenda (0,48 <= z < cinto) entre casaco e calca via
     Dijkstra geodesico ponderado por cor + limpeza de ilhas minusculas.
  6. Modo padrao (`ossos`, 84 ossos): cria 6 ossos de casaco filhos de Pelvis
     (Coat_FL, Coat_L, Coat_BL, Coat_FR, Coat_R, Coat_BR) com o mesmo pivo e eixos
     locais das coxas, e suaviza os pesos nas fronteiras (<= 4 ossos por vertice,
     soma = 1,0, identicos em costuras UV).
     Modo opcional (`78ossos`): mantem so os 78 ossos originais do Tripo.
  7. Exporta o GLB consertado (com EXT_meshopt_compression por padrao) e grava um
     relatorio JSON de invariantes de peso e segmentacao.
"""
import heapq
import json
import math
import os
import sys
from collections import deque

import bpy
import numpy as np

_HERE = os.path.dirname(os.path.abspath(__file__))
if _HERE not in sys.path:
    sys.path.insert(0, _HERE)
from liga_casaco import OSSOS_CASACO, liga_ossos_casaco  # noqa: E402


ARM_BONE_KEYS = (
    "Hand", "Forearm", "Elbow", "Index", "Mid", "Ring", "Pinky", "Thumb",
    "Upperarm", "Clavicle",
)


def smoothstep(e0: float, e1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - e0) / max(1e-6, e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def segmenta_malha(arm, ob) -> dict:
    """Segmenta a malha soldada virtualmente em:
      0 = tronco superior / cabeca / ombros
      1 = calca / pernas / botas
      2 = saia do casaco (aba esquerda e direita, frente, costas e forro interno)
      3 = cinto + fivela de engrenagem
      4 = antebracos / punhos / luvas / dedos abaixo de z = 0,64
    """
    me = ob.data
    MW = ob.matrix_world
    n_verts = len(me.vertices)
    co = np.array([list(MW @ v.co) for v in me.vertices], dtype=np.float64)

    # Solda virtual por coordenada 3D (1e-4 m) para unir costuras UV no grafo
    q = np.round(co * 10000.0).astype(np.int64)
    pos_to_uid = {}
    v_to_uid = np.empty(n_verts, dtype=np.int32)
    uid_coords = []
    for i in range(n_verts):
        key = (int(q[i, 0]), int(q[i, 1]), int(q[i, 2]))
        uid = pos_to_uid.get(key)
        if uid is None:
            uid = len(uid_coords)
            pos_to_uid[key] = uid
            uid_coords.append(co[i])
        v_to_uid[i] = uid
    n_unique = len(uid_coords)
    uid_coords = np.array(uid_coords, dtype=np.float64)

    adj = [set() for _ in range(n_unique)]
    for e in me.edges:
        u1, u2 = int(v_to_uid[e.vertices[0]]), int(v_to_uid[e.vertices[1]])
        if u1 != u2:
            adj[u1].add(u2)
            adj[u2].add(u1)
    adj_list = [list(s) for s in adj]

    # Cor da textura em cada vertice
    img = None
    for m in me.materials:
        if m and m.node_tree:
            for nd in m.node_tree.nodes:
                if nd.type == "TEX_IMAGE" and nd.image:
                    img = nd.image
                    break
    if img is None:
        raise RuntimeError("Textura de cor nao encontrada no material do GLB.")
    W, H = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
    uv = np.zeros((n_verts, 2), dtype=np.float32)
    uvl = me.uv_layers.active.data
    for l in me.loops:
        uv[l.vertex_index] = uvl[l.index].uv
    xi = np.clip((uv[:, 0] % 1.0) * W, 0, W - 1).astype(int)
    yi = np.clip((uv[:, 1] % 1.0) * H, 0, H - 1).astype(int)
    v_rgb = px[yi, xi, :3]

    uid_rgb = np.zeros((n_unique, 3), dtype=np.float64)
    uid_cnt = np.zeros(n_unique, dtype=np.int32)
    np.add.at(uid_rgb, v_to_uid, v_rgb)
    np.add.at(uid_cnt, v_to_uid, 1)
    uid_rgb /= np.maximum(uid_cnt[:, None], 1)

    r, g, b = uid_rgb[:, 0], uid_rgb[:, 1], uid_rgb[:, 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b

    def get_comps(mask):
        vis = np.zeros(n_unique, dtype=bool)
        comps = []
        for s in range(n_unique):
            if not mask[s] or vis[s]:
                continue
            dq = deque([s])
            vis[s] = True
            nodes = []
            while dq:
                u = dq.popleft()
                nodes.append(u)
                for nb in adj_list[u]:
                    if mask[nb] and not vis[nb]:
                        vis[nb] = True
                        dq.append(nb)
            comps.append(nodes)
        comps.sort(key=len, reverse=True)
        return comps

    # 1) Separacao topologica exata de bracos/luvas abaixo de z = 0,64
    c64 = get_comps(uid_coords[:, 2] < 0.64)
    body_low = np.zeros(n_unique, dtype=bool)
    body_low[c64[0]] = True
    arms_low = np.zeros(n_unique, dtype=bool)
    for c in c64[1:]:
        arms_low[c] = True

    # 2) Separacao topologica exata das abas baixas do casaco vs pernas abaixo de z = 0,48
    c48 = get_comps(body_low & (uid_coords[:, 2] < 0.48))
    legs_seed = np.zeros(n_unique, dtype=bool)
    coat_l_seed = np.zeros(n_unique, dtype=bool)
    coat_r_seed = np.zeros(n_unique, dtype=bool)
    legs_seed[c48[0]] = True
    for c in c48[1:3]:
        if uid_coords[c, 1].mean() > 0:
            coat_l_seed[c] = True
        else:
            coat_r_seed[c] = True

    # 3) Deteccao do cinto e da fivela de engrenagem (z em [0,565, 0,645])
    # Couro marrom do cinto (r - b > 0,085, lum < 0,68) OU dourado/bronze da fivela na frente (x > 0,04, |y| < 0,05, r - b > 0,07)
    is_belt_leather = ((r - b) > 0.085) & (lum < 0.68)
    is_buckle_gold = (uid_coords[:, 0] > 0.035) & (np.abs(uid_coords[:, 1]) < 0.055) & ((r - b) > 0.07) & (lum < 0.96)
    belt_raw = (
        body_low
        & (uid_coords[:, 2] >= 0.562)
        & (uid_coords[:, 2] <= 0.648)
        & (is_belt_leather | is_buckle_gold)
    )
    belt_dil = belt_raw.copy()
    for _ in range(2):
        nxt = belt_dil.copy()
        for u in np.where(belt_dil)[0]:
            for nb in adj_list[u]:
                if body_low[nb] and 0.562 <= uid_coords[nb, 2] <= 0.648:
                    # Fecha frestas escuras dentro da fivela e do cinto sem vazar no tecido claro do casaco
                    in_buckle = (uid_coords[nb, 0] > 0.035) and (abs(uid_coords[nb, 1]) < 0.052) and (uid_coords[nb, 2] >= 0.568)
                    if (r[nb] - b[nb] > 0.065) or (lum[nb] < 0.28) or (in_buckle and lum[nb] < 0.55):
                        nxt[nb] = True
        belt_dil = nxt
    belt_comps = get_comps(belt_dil)
    belt_mask = np.zeros(n_unique, dtype=bool)
    if belt_comps:
        belt_mask[belt_comps[0]] = True

    torso_xy = uid_coords[belt_mask, :2].mean(0)
    n_bins = 36
    belt_z_min = np.full(n_bins, 0.605)
    ang = np.arctan2(uid_coords[:, 1] - torso_xy[1], uid_coords[:, 0] - torso_xy[0])
    bin_idx = np.clip(((ang + math.pi) / (2 * math.pi) * n_bins).astype(int), 0, n_bins - 1)
    for k in range(n_bins):
        m = belt_mask & (bin_idx == k)
        if m.sum() >= 3:
            belt_z_min[k] = float(np.percentile(uid_coords[m, 2], 5))
    belt_z_min_s = np.array([
        0.25 * belt_z_min[(k - 1) % n_bins] + 0.5 * belt_z_min[k] + 0.25 * belt_z_min[(k + 1) % n_bins]
        for k in range(n_bins)
    ])
    v_belt_z_min = belt_z_min_s[bin_idx]

    # 4) Particao abaixo do cinto (casaco vs calca) com Dijkstra geodesico + cor
    below_belt = body_low & (~belt_mask) & (uid_coords[:, 2] < v_belt_z_min + 0.005)
    is_navy = (b - r > 0.032) & (lum < 0.36)
    is_coat_color = (lum > 0.34) & ((b - r) < 0.025) & ((r - b) < 0.14)

    seed_pants = legs_seed | (below_belt & (uid_coords[:, 2] >= 0.48) & is_navy)
    seed_coat = coat_l_seed | coat_r_seed | (below_belt & (uid_coords[:, 2] >= 0.48) & is_coat_color)
    seed_coat &= ~seed_pants

    label = np.zeros(n_unique, dtype=np.int8)
    label[arms_low] = 4
    label[belt_mask] = 3
    label[seed_pants] = 1
    label[seed_coat] = 2

    dist = np.full(n_unique, np.inf, dtype=np.float64)
    pq = []
    for u in np.where(seed_pants | seed_coat)[0]:
        dist[u] = 0.0
        heapq.heappush(pq, (0.0, int(u), int(label[u])))

    while pq:
        d, u, lab = heapq.heappop(pq)
        if d > dist[u]:
            continue
        pu = uid_coords[u]
        cu = uid_rgb[u]
        for nb in adj_list[u]:
            if not below_belt[nb] or seed_pants[nb] or seed_coat[nb]:
                continue
            edge_len = float(np.linalg.norm(uid_coords[nb] - pu))
            col_diff = float(np.linalg.norm(uid_rgb[nb] - cu))
            nd = d + edge_len * (1.0 + 8.0 * col_diff)
            if nd < dist[nb]:
                dist[nb] = nd
                label[nb] = lab
                heapq.heappush(pq, (nd, nb, lab))

    for u in np.where(below_belt & (label == 0))[0]:
        label[u] = 2 if lum[u] > 0.25 else 1

    # Limpeza de pontinhos isolados acima da fenda (z >= 0,48)
    for _ in range(3):
        new_lab = label.copy()
        for u in np.where(below_belt & (uid_coords[:, 2] >= 0.48))[0]:
            c1 = sum(1 for nb in adj_list[u] if label[nb] == 1)
            c2 = sum(1 for nb in adj_list[u] if label[nb] == 2)
            if label[u] == 1 and c2 > c1 * 2 and not is_navy[u]:
                new_lab[u] = 2
            elif label[u] == 2 and c1 > c2 * 2 and not is_coat_color[u]:
                new_lab[u] = 1
        label = new_lab

    for target_lab, other_lab in ((1, 2), (2, 1)):
        for c in get_comps((label == target_lab) & below_belt):
            if len(c) < 80:
                label[c] = other_lab

    return {
        "co": co,
        "v_to_uid": v_to_uid,
        "uid_coords": uid_coords,
        "adj_list": adj_list,
        "label": label,
        "body_low": body_low,
        "arms_low": arms_low,
        "belt_mask": belt_mask,
        "coat_l_seed": coat_l_seed,
        "coat_r_seed": coat_r_seed,
        "v_belt_z_min": v_belt_z_min,
        "torso_xy": torso_xy,
    }


def _ler_pesos_soldados(ob, v_to_uid, n_unique):
    gi = {g.index: g.name for g in ob.vertex_groups}
    w_list = [{} for _ in range(n_unique)]
    for v in ob.data.vertices:
        u = int(v_to_uid[v.index])
        d = w_list[u]
        for g in v.groups:
            if g.weight > 1e-5:
                bn = gi[g.group]
                d[bn] = d.get(bn, 0.0) + g.weight
    for u in range(n_unique):
        d = w_list[u]
        s = sum(d.values())
        if s > 1e-6:
            for k in list(d.keys()):
                d[k] /= s
    return w_list


def _suavizar_pesos(w_list, adj_list, mask_indices, iters=8, alpha=0.45, max_bones=4):
    for _ in range(iters):
        new_w = {}
        for u in mask_indices:
            nbs = adj_list[u]
            if not nbs:
                continue
            acc = {k: val * (1.0 - alpha) for k, val in w_list[u].items()}
            inv_n = alpha / len(nbs)
            for nb in nbs:
                for k, val in w_list[nb].items():
                    acc[k] = acc.get(k, 0.0) + val * inv_n
            top = sorted(acc.items(), key=lambda kv: -kv[1])[:max_bones]
            s = sum(val for _, val in top if val > 1e-4)
            if s > 1e-6:
                new_w[u] = {k: val / s for k, val in top if val > 1e-4}
        for u, d in new_w.items():
            w_list[u] = d


def _aplicar_pesos(ob, v_to_uid, w_list):
    needed = set()
    for d in w_list:
        needed.update(d.keys())
    for bn in sorted(needed):
        if bn not in ob.vertex_groups:
            ob.vertex_groups.new(name=bn)
    n_verts = len(ob.data.vertices)
    all_idx = list(range(n_verts))
    for vg in ob.vertex_groups:
        vg.remove(all_idx)
    by_bone = {}
    for i, u in enumerate(v_to_uid):
        for bn, w in w_list[int(u)].items():
            if w > 1e-4:
                by_bone.setdefault(bn, []).append((i, w))
    for bn, pairs in by_bone.items():
        vg = ob.vertex_groups[bn]
        for i, w in pairs:
            vg.add([i], float(w), "REPLACE")


def conserta_casaco(arm, ob, modo: str = "ossos") -> dict:
    """Aplica o conserto completo de pesos (e cria os 6 ossos Coat_* no modo 'ossos')."""
    seg = segmenta_malha(arm, ob)
    uc = seg["uid_coords"]
    n_unique = len(uc)
    label = seg["label"]
    adj_list = seg["adj_list"]
    v_belt_z = seg["v_belt_z_min"]
    coat_l = seg["coat_l_seed"]
    coat_r = seg["coat_r_seed"]
    torso_xy = seg["torso_xy"]

    w_list = _ler_pesos_soldados(ob, seg["v_to_uid"], n_unique)
    gi_names = {g.name for g in ob.vertex_groups}
    arm_bones = {n for n in gi_names if any(k in n for k in ARM_BONE_KEYS)}

    # 1) Remove 100% da influencia de braco/mao/dedo/clavicula de todo o tronco inferior (casaco, cinto, calca)
    limpos_braco = 0
    for u in np.where(seg["body_low"])[0]:
        d = w_list[u]
        removed = False
        for k in list(d.keys()):
            if k in arm_bones:
                del d[k]
                removed = True
        if removed:
            limpos_braco += 1
            s = sum(d.values())
            if s > 1e-5:
                for k in d:
                    d[k] /= s
            else:
                d["Pelvis"] = 1.0

    # 2) Estabiliza o cinto em Pelvis + Waist
    for u in np.where(label == 3)[0]:
        t_h = smoothstep(0.575, 0.635, float(uc[u, 2]))
        w_list[u] = {"Pelvis": 1.0 - 0.55 * t_h, "Waist": 0.55 * t_h}

    z_hem = float(uc[label == 2, 2].min())

    if modo == "ossos":
        # Cria os 6 ossos de casaco filhos de Pelvis no mesmo pivo e eixos locais das coxas
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        eb = arm.data.edit_bones
        pelvis_eb = eb["Pelvis"]
        l_thigh_eb = eb["L_Thigh"]
        r_thigh_eb = eb["R_Thigh"]
        l_head = l_thigh_eb.head.copy()
        r_head = r_thigh_eb.head.copy()
        l_dir = (l_thigh_eb.tail - l_thigh_eb.head).normalized()
        r_dir = (r_thigh_eb.tail - r_thigh_eb.head).normalized()
        l_roll = l_thigh_eb.roll
        r_roll = r_thigh_eb.roll

        for bname, (h_loc, bdir, broll) in (
            ("Coat_FL", (l_head, l_dir, l_roll)),
            ("Coat_L",  (l_head, l_dir, l_roll)),
            ("Coat_BL", (l_head, l_dir, l_roll)),
            ("Coat_FR", (r_head, r_dir, r_roll)),
            ("Coat_R",  (r_head, r_dir, r_roll)),
            ("Coat_BR", (r_head, r_dir, r_roll)),
        ):
            if bname in eb:
                eb.remove(eb[bname])
            b = eb.new(bname)
            b.parent = pelvis_eb
            b.use_connect = False
            b.head = h_loc
            b.tail = h_loc + bdir * 0.25
            b.roll = broll
        bpy.ops.object.mode_set(mode="OBJECT")

        for u in np.where(label == 2)[0]:
            x, y, z = float(uc[u, 0]), float(uc[u, 1]), float(uc[u, 2])
            z_top = float(v_belt_z[u])
            u_down = max(0.0, min(1.0, (z_top - z) / max(1e-6, z_top - z_hem)))
            k_coat = 0.08 + 0.92 * smoothstep(0.0, 0.26, u_down)

            dx = x - float(torso_xy[0])
            dy = y - float(torso_xy[1])
            abs_ang = abs(math.degrees(math.atan2(dy, dx)))
            sig = 36.0
            w_f = math.exp(-0.5 * ((abs_ang - 35.0) / sig) ** 2)
            w_s = math.exp(-0.5 * ((abs_ang - 90.0) / sig) ** 2)
            w_b = math.exp(-0.5 * ((abs_ang - 145.0) / sig) ** 2)
            ws = w_f + w_s + w_b
            w_f, w_s, w_b = w_f / ws, w_s / ws, w_b / ws

            if coat_l[u]:
                m_l = 1.0
            elif coat_r[u]:
                m_l = 0.0
            else:
                m_l = smoothstep(-0.04, 0.04, y)
                if z >= 0.465 and x < 0.0:
                    bridge = (1.0 - smoothstep(0.015, 0.055, abs(y))) * smoothstep(0.465, 0.51, z)
                    k_coat *= (1.0 - 0.45 * bridge)

            d = {}
            wp = 1.0 - k_coat
            if wp > 1e-4:
                d["Pelvis"] = wp
            if m_l > 1e-4:
                for nm, wt in (("Coat_FL", w_f), ("Coat_L", w_s), ("Coat_BL", w_b)):
                    val = k_coat * m_l * wt
                    if val > 1e-4:
                        d[nm] = val
            if (1.0 - m_l) > 1e-4:
                for nm, wt in (("Coat_FR", w_f), ("Coat_R", w_s), ("Coat_BR", w_b)):
                    val = k_coat * (1.0 - m_l) * wt
                    if val > 1e-4:
                        d[nm] = val
            top = sorted(d.items(), key=lambda kv: -kv[1])[:4]
            s = sum(val for _, val in top)
            w_list[u] = {k: val / s for k, val in top}
    elif modo == "78ossos":
        for u in np.where(label == 2)[0]:
            x, y, z = float(uc[u, 0]), float(uc[u, 1]), float(uc[u, 2])
            z_top = float(v_belt_z[u])
            u_down = max(0.0, min(1.0, (z_top - z) / max(1e-6, z_top - z_hem)))
            k_base = 0.08 + 0.80 * smoothstep(0.0, 0.55, u_down)
            if z >= 0.465 and x < 0.0:
                bridge = (1.0 - smoothstep(0.015, 0.055, abs(y))) * smoothstep(0.465, 0.51, z)
                k_base *= (1.0 - 0.50 * bridge)
            if coat_l[u]:
                m_l = 1.0
            elif coat_r[u]:
                m_l = 0.0
            else:
                m_l = smoothstep(-0.04, 0.04, y)
            d = {}
            wp = 1.0 - k_base
            if wp > 1e-4:
                d["Pelvis"] = wp
            if k_base * m_l > 1e-4:
                d["L_Thigh"] = k_base * m_l
            if k_base * (1.0 - m_l) > 1e-4:
                d["R_Thigh"] = k_base * (1.0 - m_l)
            w_list[u] = d
    else:
        raise ValueError(f"Modo desconhecido: {modo}")

    # 3) Suavizacao laplaciana na malha soldada (casaco, cinto e anel de 5 saltos nas fronteiras >= 0,46)
    smooth_mask = (label == 2) | (label == 3)
    frontier = smooth_mask.copy()
    for _ in range(5):
        nxt = frontier.copy()
        for u in np.where(frontier)[0]:
            for nb in adj_list[u]:
                if not seg["arms_low"][nb] and uc[nb, 2] >= 0.46:
                    nxt[nb] = True
        frontier = nxt
    _suavizar_pesos(w_list, adj_list, list(np.where(frontier)[0]), iters=12, alpha=0.45, max_bones=4)
    _aplicar_pesos(ob, seg["v_to_uid"], w_list)

    if modo == "ossos":
        liga_ossos_casaco(arm)

    # Relatorio de invariantes
    n_sem_peso = 0
    n_mais4 = 0
    casaco_com_braco = 0
    luva_com_casaco = 0
    max_desvio_soma = 0.0
    gi = {g.index: g.name for g in ob.vertex_groups}
    coat_set = set(OSSOS_CASACO)
    v_lab = label[seg["v_to_uid"]]
    for v in ob.data.vertices:
        i = v.index
        gs = [(gi[g.group], g.weight) for g in v.groups if g.weight > 1e-4]
        if not gs:
            n_sem_peso += 1
            continue
        if len(gs) > 4:
            n_mais4 += 1
        soma = sum(w for _, w in gs)
        max_desvio_soma = max(max_desvio_soma, abs(soma - 1.0))
        if v_lab[i] in (1, 2, 3) and any(n in arm_bones for n, _ in gs):
            casaco_com_braco += 1
        if v_lab[i] == 4 and any((n in coat_set or n in ("Pelvis", "L_Thigh", "R_Thigh")) for n, _ in gs):
            luva_com_casaco += 1

    return {
        "modo": modo,
        "n_ossos": len(arm.data.bones),
        "ossos_casaco": [b.name for b in arm.data.bones if b.name in coat_set],
        "vertices_totais": len(ob.data.vertices),
        "vertices_soldados": int(n_unique),
        "segmentacao_vertices_soldados": {
            "tronco_superior": int((label == 0).sum()),
            "calca_e_botas": int((label == 1).sum()),
            "saia_casaco": int((label == 2).sum()),
            "cinto": int((label == 3).sum()),
            "antebracos_e_luvas": int((label == 4).sum()),
        },
        "vertices_soldados_limpos_de_braco": int(limpos_braco),
        "invariantes": {
            "sem_peso": n_sem_peso,
            "mais_de_4_ossos": n_mais4,
            "corpo_inferior_com_peso_braco_ou_dedo": casaco_com_braco,
            "luva_com_peso_casaco_ou_perna": luva_com_casaco,
            "max_desvio_soma_pesos": round(max_desvio_soma, 6),
        },
    }


def _parse_args(argv):
    args = argv[argv.index("--") + 1:] if "--" in argv else []
    if len(args) < 2:
        raise SystemExit("Uso: ... -- <glb_entrada> <glb_saida> [--relatorio <json>] [--modo ossos|78ossos] [--sem-meshopt]")
    out = {"entrada": args[0], "saida": args[1], "relatorio": "", "modo": "ossos", "meshopt": True}
    i = 2
    while i < len(args):
        a = args[i]
        if a == "--relatorio" and i + 1 < len(args):
            out["relatorio"] = args[i + 1]
            i += 2
        elif a == "--modo" and i + 1 < len(args):
            out["modo"] = args[i + 1]
            i += 2
        elif a == "--sem-meshopt":
            out["meshopt"] = False
            i += 1
        else:
            i += 1
    return out


def main():
    cfg = _parse_args(sys.argv)
    os.makedirs(os.path.dirname(os.path.abspath(cfg["saida"])), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=cfg["entrada"])
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    ob = [o for o in bpy.data.objects if o.type == "MESH" and o.visible_get() and len(o.vertex_groups) > 0][0]
    if arm.animation_data:
        arm.animation_data.action = None
    bpy.context.view_layer.update()

    rel = conserta_casaco(arm, ob, modo=cfg["modo"])

    # Zera pose antes de exportar
    for pb in arm.pose.bones:
        pb.matrix_basis.identity()
    bpy.context.view_layer.update()

    exp_kw = {
        "filepath": cfg["saida"],
        "export_format": "GLB",
        "export_animations": False,
        "export_skins": True,
        "export_all_influences": False,
    }
    if cfg["meshopt"]:
        exp_kw["export_meshopt_compression_enable"] = True
        exp_kw["export_meshopt_extension"] = "EXT_meshopt_compression"
    bpy.ops.export_scene.gltf(**exp_kw)

    rel["glb_entrada"] = cfg["entrada"]
    rel["glb_saida"] = cfg["saida"]
    rel["tamanho_saida_mb"] = round(os.path.getsize(cfg["saida"]) / (1024 * 1024), 2)
    rel["meshopt"] = cfg["meshopt"]

    if cfg["relatorio"]:
        os.makedirs(os.path.dirname(os.path.abspath(cfg["relatorio"])), exist_ok=True)
        with open(cfg["relatorio"], "w", encoding="utf-8") as f:
            json.dump(rel, f, ensure_ascii=False, indent=2)
    print("CONSERTO_OK", json.dumps(rel, ensure_ascii=False))


if __name__ == "__main__":
    main()
