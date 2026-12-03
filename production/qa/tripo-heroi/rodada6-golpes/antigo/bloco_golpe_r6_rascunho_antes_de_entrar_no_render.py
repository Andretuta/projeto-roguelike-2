# ===========================================================================
# RODADA 6 ([2] Artista Técnico, 01/12/2026): golpe de verdade transferido do UAL2
# (Quaternius, Universal Animation Library 2, CC0 1.0) para o esqueleto do herói (Tripo).
# Este bloco é inserido no render_r6.py (cópia do render_r5b.py), antes de "todos = set(mats)".
#   - rotação de cada osso em espaço de mundo, relativa à pose de descanso da fonte, sobre uma
#     pose de referência do herói alinhada à pose T da fonte (mesma direção de osso e mesma linha
#     dos nós dos dedos na mão);
#   - pelve: deslocamento da fonte (versão RM) com o avanço pelo chão escalado para o impulso do
#     jogo (lunge_distance 0,4 U em windup+active) e o resto na razão das pernas;
#   - pés: bola do pé plantada enquanto a fonte está apoiada (altura e velocidade), por IK de duas
#     juntas; o pé de apoio fica parado NO MUNDO DO JOGO (o sprite anda o lunge, o desenho volta);
#   - espada: objetos filhos do osso R_Hand (encaixe fixo, calculado uma vez na referência);
#   - frente e costas: a mesma pose, só a câmera muda (sem giro extra por direção).
# ===========================================================================
UAL2 = kv.get("ual2", "")
VZ = float(kv.get("vz", "0.75"))          # fração da descida da pelve da fonte que fica
LUNGE_U = float(kv.get("lunge_u", "0.4"))  # combat_hero.json attack.lunge_distance
LUNGE_T = float(kv.get("lunge_t", "0.15"))  # windup + active do ataque1
U_BL = 0.64  # 1 U do chão do jogo = 0,64 unidade do Blender na câmera do jogo (Iso: 45,25 px por U em x)
C3 = Matrix(((0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0)))  # fonte (frente -Y) -> herói (frente +X)
C3i = C3.inverted()

MAPA = [
    ("pelvis", "Hip"), ("spine_01", "Waist"), ("spine_02", "Spine01"), ("spine_03", "Spine02"),
    ("neck_01", "NeckTwist01"), ("Head", "Head"),
    ("clavicle_l", "L_Clavicle"), ("upperarm_l", "L_Upperarm"), ("lowerarm_l", "L_Forearm"), ("hand_l", "L_Hand"),
    ("clavicle_r", "R_Clavicle"), ("upperarm_r", "R_Upperarm"), ("lowerarm_r", "R_Forearm"), ("hand_r", "R_Hand"),
    ("thigh_l", "L_Thigh"), ("calf_l", "L_Calf"), ("foot_l", "L_Foot"), ("ball_l", "L_ToeBase"),
    ("thigh_r", "R_Thigh"), ("calf_r", "R_Calf"), ("foot_r", "R_Foot"), ("ball_r", "R_ToeBase"),
]

# Ataque 1: quadro do jogo -> (ação da fonte, quadro da fonte a 24 qps) e instante do jogo.
# phases [2, 2, 4] em 0,07 / 0,08 / 0,15 s. Contato (ponto mais rápido, ~60% do arco) no 1º ativo.
A1_FONTE = [
    ("Sword_Regular_A", 2.5),       # k0 PREP: desce o quadril, passo saindo, lâmina indo para trás
    ("Sword_Regular_A", 4.5),       # k1 PREP: pé da frente plantado, lâmina armada atrás-baixo
    ("Sword_Regular_A", 6.0),       # k2 ATIVO: contato, lâmina na frente do corpo (ponto mais rápido)
    ("Sword_Regular_A", 6.75),      # k3 ATIVO: o arco continua
    ("Sword_Regular_A", 7.5),       # k4 REC: lâmina freia no alto
    ("Sword_Regular_A", 9.0),       # k5 REC
    ("Sword_Regular_A_Rec", 3.0),   # k6 REC: começo do _Rec
    ("Sword_Regular_A_Rec", 6.0),   # k7 REC
]
A1_T = [0.0, 0.035, 0.07, 0.11, 0.15, 0.1875, 0.225, 0.2625]

_antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=UAL2)
_novos = [o for o in bpy.data.objects if o not in _antes]
arm_s = [o for o in _novos if o.type == "ARMATURE"][0]
for _o in _novos:
    _o.hide_render = True
ad_s = arm_s.animation_data or arm_s.animation_data_create()
for _tr in list(ad_s.nla_tracks):
    _tr.mute = True
MW_S = arm_s.matrix_world.copy()
S_REST = {s: (MW_S @ arm_s.data.bones[s].matrix_local).to_3x3().normalized() for s, _ in MAPA}


def fonte_em(acao, f):
    act = bpy.data.actions[acao]
    ad_s.action = act
    if getattr(act, "slots", None):
        ad_s.action_slot = act.slots[0]
    sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
    upd()
    mw = arm_s.matrix_world
    rots = {s: (mw @ arm_s.pose.bones[s].matrix).to_3x3().normalized() for s, _ in MAPA}
    pos = {n: (mw @ arm_s.pose.bones[n].head).copy() for n in ("pelvis", "root", "ball_l", "ball_r")}
    return rots, pos


# --- linha do tempo contínua da fonte (A e depois _Rec, com o _Rec emendado no fim do A) ---
_amostras = []
_fim_a = None
for _acao, _f1 in (("Sword_Regular_A", 10.25), ("Sword_Regular_A_Rec", 23.0)):
    _f = 0.0
    _desl = Vector((0, 0, 0))
    if _acao.endswith("_Rec"):
        _, _p0 = fonte_em(_acao, 0.0)
        _desl = _fim_a - _p0["root"]
    while _f <= _f1 + 1e-6:
        _, _p = fonte_em(_acao, _f)
        _amostras.append(((_acao, round(_f, 2)), {n: v + _desl for n, v in _p.items()}))
        _f += 0.25
    if not _acao.endswith("_Rec"):
        _fim_a = _amostras[-1][1]["root"].copy()
_indice = {k: i for i, (k, _) in enumerate(_amostras)}


def _plantado(n, i):
    p = _amostras[i][1][n]
    j0, j1 = max(i - 1, 0), min(i + 1, len(_amostras) - 1)
    vel = (_amostras[j1][1][n] - _amostras[j0][1][n]).length / max((j1 - j0) * 0.25 / 24.0, 1e-6)
    return p.z < 0.03 and vel < 0.6


# bola do pé "segura": enquanto plantado, fica onde pousou
_seguro = {n: [] for n in ("ball_l", "ball_r")}
for _n in _seguro:
    _ancora = None
    for _i in range(len(_amostras)):
        if _plantado(_n, _i):
            if _ancora is None:
                _ancora = _amostras[_i][1][_n].copy()
            _seguro[_n].append((_ancora.copy(), True))
        else:
            _ancora = None
            _seguro[_n].append((_amostras[_i][1][_n].copy(), False))

# --- escalas: razão das pernas e avanço pelo chão casado com o lunge do jogo ---
B._por_acao(arms, None)
zera_pose()
upd()
_P = arm.pose.bones
_perna_h = ((_P["L_Calf"].head - _P["L_Thigh"].head).length + (_P["L_Foot"].head - _P["L_Calf"].head).length)
_bs = arm_s.data.bones
_perna_s = ((_bs["calf_l"].head_local - _bs["thigh_l"].head_local).length
            + (_bs["foot_l"].head_local - _bs["calf_l"].head_local).length)
R_PERNA = _perna_h / _perna_s
HIP0 = _P["Hip"].head.copy()
BALL0_Z = {"ball_l": _P["L_ToeBase"].head.z, "ball_r": _P["R_ToeBase"].head.z}
_i0 = _indice[("Sword_Regular_A", 0.0)]
_iN = _indice[A1_FONTE[-1]]
_s0 = _amostras[_i0][1]
_viagem_s = Vector(((_amostras[_iN][1]["pelvis"] - _s0["pelvis"]).x, (_amostras[_iN][1]["pelvis"] - _s0["pelvis"]).y, 0.0))
_viagem_h = (C3 @ _viagem_s) * R_PERNA
info["r6"] = {"r_perna": R_PERNA, "viagem_fonte_m": _viagem_s.length}
print("R6_ESCALAS r_perna=%.3f viagem_fonte=%.3f m viagem_heroi_sem_ajuste=%.3f" % (R_PERNA, _viagem_s.length, _viagem_h.length), flush=True)


def _h(v):
    return Vector((v.x, v.y, 0.0))


def alvo_hip(i, k_av):
    s = _amostras[i][1]
    dh = C3 @ _h(s["pelvis"] - _s0["pelvis"])
    z = R_PERNA * (_s0["pelvis"].z - arm_s.data.bones["pelvis"].head_local.z) + R_PERNA * VZ * (s["pelvis"].z - _s0["pelvis"].z)
    return HIP0 + dh * (k_av * R_PERNA) + Vector((0, 0, z))


def alvo_bola(n, i, k_av):
    p, firme = _seguro[n][i]
    p0 = _seguro[n][_i0][0]
    base_h = C3 @ _h(p0 - _s0["pelvis"])
    dh = C3 @ _h(p - p0)
    v = HIP0 + base_h * R_PERNA + dh * (k_av * R_PERNA)
    v.z = BALL0_Z[n] + R_PERNA * (p.z - 0.015)
    return v, firme


def pon_rot(nome, R_alvo, loc=None):
    upd()
    pb = arm.pose.bones[nome]
    if loc is not None:
        esc = pb.matrix.to_scale()
        pb.matrix = Matrix.Translation(loc) @ R_alvo.to_4x4() @ Matrix.Diagonal((esc.x, esc.y, esc.z, 1.0))
        return
    Rc = pb.matrix.to_3x3().normalized()
    D = (R_alvo @ Rc.inverted()).to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ D @ Matrix.Translation(-h) @ pb.matrix


def rot_sobre(nome, de, para):
    upd()
    pb = arm.pose.bones[nome]
    R = de.rotation_difference(para).to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix


def maos_r6():
    """Mão direita fechada no cabo (martelo); a esquerda relaxada (dedos meio dobrados)."""
    eixo = Vector((1, 0, 0))
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            dir_ = b.name.startswith("R_")
            ang = math.radians(78.0 if dir_ else 26.0)
            ang *= (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


def ik_perna(lado, bola_alvo):
    th, ca, ft, toe = lado + "_Thigh", lado + "_Calf", lado + "_Foot", lado + "_ToeBase"
    upd()
    P = arm.pose.bones
    R_ft = P[ft].matrix.to_3x3().normalized()
    off = P[toe].head - P[ft].head
    ank = bola_alvo - off
    H, K, A = P[th].head.copy(), P[ca].head.copy(), P[ft].head.copy()
    a, b = (K - H).length, (A - K).length
    v = ank - H
    d = min(max(v.length, abs(a - b) + 1e-4), (a + b) * 0.999)
    u = v.normalized()
    n = v.cross(K - H)
    if n.length < 1e-7:
        n = u.cross(Vector((0.0, 1.0, 0.0)))
    n.normalize()
    w = n.cross(u).normalized()
    if w.dot(K - H) < 0:
        w = -w
    cos_a = max(-1.0, min(1.0, (a * a + d * d - b * b) / (2 * a * d)))
    sin_a = math.sqrt(max(0.0, 1.0 - cos_a * cos_a))
    Kn = H + u * (a * cos_a) + w * (a * sin_a)
    Ae = H + u * d
    rot_sobre(th, K - H, Kn - H)
    upd()
    K2, A2 = P[ca].head.copy(), P[ft].head.copy()
    rot_sobre(ca, A2 - K2, Ae - K2)
    pon_rot(ft, R_ft)
    upd()
    return (P[toe].head - bola_alvo).length


# --- pose de referência do herói alinhada à pose T da fonte ---
B._por_acao(arms, None)
zera_pose()
maos_r6()
upd()
for _s, _hn in MAPA:
    _b = arm_s.data.bones[_s]
    mira(_hn, C3 @ (MW_S.to_3x3() @ (_b.tail_local - _b.head_local)).normalized())
for _lado, _sl in (("R", "r"), ("L", "l")):
    upd()
    _P = arm.pose.bones
    _y = (_P[_lado + "_Hand"].tail - _P[_lado + "_Hand"].head).normalized()
    _kh = _P[_lado + "_Index1"].head - _P[_lado + "_Pinky1"].head
    _ks = C3 @ (MW_S.to_3x3() @ (_bs["index_01_" + _sl].head_local - _bs["pinky_01_" + _sl].head_local))
    _kh = (_kh - _kh.dot(_y) * _y).normalized()
    _ks = (_ks - _ks.dot(_y) * _y).normalized()
    _ang = math.degrees(math.atan2(_kh.cross(_ks).dot(_y), _kh.dot(_ks)))
    gira_osso(_lado + "_Hand", _y, _ang)
    info["r6"]["roll_mao_" + _lado] = round(_ang, 1)
upd()
D_T = {_hn: arm.pose.bones[_hn].matrix.to_3x3().normalized() for _, _hn in MAPA}
SNAP_REF = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}

# encaixe da espada (uma vez): linha da lâmina = eixo Z local de hand_r na fonte (o mesmo da prévia do
# chefe), passando pelo centro do punho fechado; fio na direção dos dedos.
_P = arm.pose.bones
_pts = [_P["R_%s1" % n].head for n in ("Index", "Mid", "Ring", "Pinky")] + [_P["R_%s3" % n].tail for n in ("Index", "Mid", "Ring", "Pinky")]
GRIP_ARM = sum(_pts, Vector((0, 0, 0))) / len(_pts)
G_ARM = (C3 @ (S_REST["hand_r"] @ Vector((0, 0, 1)))).normalized()
_e = C3 @ (S_REST["hand_r"] @ Vector((0, 1, 0)))
E_ARM = (_e - _e.dot(G_ARM) * G_ARM).normalized()
_espada_presa = [False]


def prende_espada():
    """Filhos do osso R_Hand com a matriz da referência (precisa do pivô já posto)."""
    for _bn, (_l, _r, _sc) in SNAP_REF.items():
        _pb = arm.pose.bones[_bn]
        _pb.location, _pb.rotation_quaternion, _pb.scale = _l, _r, _sc
    upd()
    mw = arm.matrix_world
    c_w = mw @ GRIP_ARM
    R3 = mw.to_3x3().normalized()
    yl = (R3 @ G_ARM).normalized()
    xl = (R3 @ E_ARM).normalized()
    zl = xl.cross(yl).normalized()
    esc = mw.to_scale()
    s = (esc.x + esc.y + esc.z) / 3.0
    M = Matrix.Translation(c_w) @ Matrix((xl, yl, zl)).transposed().to_4x4() @ Matrix.Scale(s, 4)
    for ob in partes_espada:
        ob.parent = None
        ob.matrix_world = M
        ob.parent = arm
        ob.parent_type = "BONE"
        ob.parent_bone = "R_Hand"
        ob.matrix_parent_inverse = Matrix.Identity(4)
        ob.matrix_basis = Matrix.Identity(4)
    upd()
    for ob in partes_espada:
        P_ = ob.matrix_world.copy()            # matriz do pai (osso) com base identidade
        ob.matrix_basis = P_.inverted() @ M
    upd()
    erro = max((ob.matrix_world.translation - M.translation).length for ob in partes_espada)
    info["r6"]["espada_encaixe_erro"] = erro
    print("R6_ESPADA_PRESA erro=%.6f" % erro, flush=True)
    _espada_presa[0] = True


def ponta_espada_mundo():
    ob = [o for o in partes_espada if o.name.startswith("espada_ponta")][-1]
    return ob.matrix_world @ Vector((0.0, y_tip, 0.0)), ob.matrix_world @ Vector((0.0, -0.068, 0.0))


_CACHE_A1 = {}
DIAG_A1 = []


def aplica_a1_r6(k):
    if not _espada_presa[0]:
        prende_espada()
    if k in _CACHE_A1:
        for bn, (l, r, sc_) in _CACHE_A1[k].items():
            pb = arm.pose.bones[bn]
            pb.location, pb.rotation_quaternion, pb.scale = l, r, sc_
        upd()
        return
    esc = arm.matrix_world.to_scale()
    s_mundo = (esc.x + esc.y + esc.z) / 3.0
    lunge_total = LUNGE_U * U_BL / s_mundo                      # em unidades da armadura
    k_av = lunge_total / max(_viagem_h.length, 1e-6)
    t = A1_T[k]
    lunge_t = lunge_total * min(t / LUNGE_T, 1.0)
    acao, f = A1_FONTE[k]
    i = _indice[(acao, f)]
    rots, _ = fonte_em(acao, f)
    B._por_acao(arms, None)
    zera_pose()
    maos_r6()
    upd()
    volta = Vector((lunge_t, 0.0, 0.0))  # o sprite anda o lunge no jogo: o desenho volta o mesmo tanto
    for s_, hn in MAPA:
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        if hn == "Hip":
            pon_rot(hn, Rt, loc=alvo_hip(i, k_av) - volta)
        else:
            pon_rot(hn, Rt)
    erros = {}
    for n, lado in (("ball_l", "L"), ("ball_r", "R")):
        alvo, firme = alvo_bola(n, i, k_av)
        erros[lado] = ik_perna(lado, alvo - volta)
        erros[lado + "_firme"] = firme
    upd()
    P = arm.pose.bones
    DIAG_A1.append({
        "k": k, "fonte": [acao, f], "t": t, "lunge_arm": round(lunge_t, 4), "k_av": round(k_av, 4),
        "bola_L_arm": [round(x, 4) for x in P["L_ToeBase"].head], "bola_R_arm": [round(x, 4) for x in P["R_ToeBase"].head],
        "bola_L_mundo_jogo": [round(x, 4) for x in (P["L_ToeBase"].head + volta)],
        "bola_R_mundo_jogo": [round(x, 4) for x in (P["R_ToeBase"].head + volta)],
        "erro_ik": {kk: (round(vv, 4) if isinstance(vv, float) else vv) for kk, vv in erros.items()},
        "ponta_espada_mundo": [round(x, 4) for x in ponta_espada_mundo()[0]],
        "pomo_espada_mundo": [round(x, 4) for x in ponta_espada_mundo()[1]],
    })
    _CACHE_A1[k] = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}
