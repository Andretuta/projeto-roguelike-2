# ===========================================================================
# RODADA 6b ([2] Artista Técnico, 01/12/2026): ataque1 = 1H_Melee_Attack_Slice_Diagonal do KayKit
# Adventurers (Kay Lousberg, CC0 1.0) transferido para o esqueleto do herói (Tripo).
# Mesma técnica aprovada na etapa 1 (rotação de mundo relativa ao descanso sobre uma pose de referência
# alinhada à pose T da fonte; espada filha do R_Hand com encaixe fixo), com:
#   - encaixe da espada copiado do osso handslot.r da fonte (a lâmina sai na linha do punho fechado);
#   - pernas NÃO vêm da fonte (o pé de trás dela escorrega): partem da guarda do idle do herói;
#     o pé de trás fica preso no mundo do jogo, o da frente dá o passo do impulso (0,4 U) e pousa no
#     acerto; os dois pés mantêm o giro do idle; IK de duas juntas;
#   - quadril: deslocamento de peso da fonte (fração KH) + descida QUEDA no acerto;
#   - recuperação: os 2 últimos quadros puxam o corpo para a guarda do idle (IDLE_W);
#   - giro extra opcional por direção (giro_se / giro_ne) para a varrida aparecer inteira; o passo e o
#     pé preso seguem a direção do jogo, não a do corpo girado.
# Bloco inserido no render_r6b.py antes de "todos = set(mats)".
# ===========================================================================
KAY = kv["kaykit"]
ACAO_K = kv.get("acao_k", "1H_Melee_Attack_Slice_Diagonal")
LUNGE_U = float(kv.get("lunge_u", "0.4"))
LUNGE_T = float(kv.get("lunge_t", "0.15"))
U_BL = 0.64
QUEDA = float(kv.get("queda", "0.05"))
KH = float(kv.get("kh", "0.2"))
ATRASO = float(kv.get("atraso", "0.3"))  # fração do impulso que o quadril fica para trás no golpe (volta na recuperação)
PASSO_ALTO = float(kv.get("passo_alto", "0.03"))
T_POUSO = float(kv.get("t_pouso", "0.07"))
GIRO_SE = float(kv.get("giro_se", "0"))
GIRO_NE = float(kv.get("giro_ne", "0"))
C3 = Matrix(((0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0)))  # fonte (frente -Y) -> herói (frente +X)
C3i = C3.inverted()
MAPA = [
    ("hips", "Hip"), ("spine", "Waist"), ("chest", "Spine02"), ("head", "Head"),
    ("upperarm.l", "L_Upperarm"), ("lowerarm.l", "L_Forearm"), ("hand.l", "L_Hand"),
    ("upperarm.r", "R_Upperarm"), ("lowerarm.r", "R_Forearm"), ("hand.r", "R_Hand"),
]
A1_FONTE = [float(x) for x in kv.get("a1_fonte", "2.0,5.0,9.75,10.5,11.25,13.0,17.0,22.0").split(",")]
A1_T = [0.0, 0.035, 0.07, 0.11, 0.15, 0.1875, 0.225, 0.2625]
IDLE_W = [float(x) for x in kv.get("idle_w", "0,0,0,0,0,0,0.35,0.7").split(",")]
DROP = [float(x) for x in kv.get("drop", "0,0.5,1,1,1,0.7,0.4,0.2").split(",")]
# recuperação: o pé de trás recolhe o impulso e fecha a guarda do idle no último quadro
RECOLHE = [float(x) for x in kv.get("recolhe", "0,0,0,0,0,0,0.5,1").split(",")]
GIRO_ATUAL = [0.0]
info["r6b"] = {"acao": ACAO_K, "a1_fonte": A1_FONTE, "queda": QUEDA, "kh": KH, "atraso": ATRASO, "idle_w": IDLE_W, "drop": DROP, "recolhe": RECOLHE}
print("R6B_PARAMS", info["r6b"], flush=True)

_antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=KAY)
_novos = [o for o in bpy.data.objects if o not in _antes]
arm_s = [o for o in _novos if o.type == "ARMATURE"][0]
for _o in _novos:
    _o.hide_render = True
ad_s = arm_s.animation_data or arm_s.animation_data_create()
for _tr in list(ad_s.nla_tracks):
    _tr.mute = True
MW_S = arm_s.matrix_world.copy()
_bs = arm_s.data.bones
S_REST = {s: (MW_S @ _bs[s].matrix_local).to_3x3().normalized() for s in [m[0] for m in MAPA] + ["handslot.r", "handslot.l"]}


def fonte_em(f):
    act = bpy.data.actions[ACAO_K]
    ad_s.action = act
    if getattr(act, "slots", None):
        ad_s.action_slot = act.slots[0]
    sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
    upd()
    mw = arm_s.matrix_world
    nomes = [m[0] for m in MAPA] + ["handslot.r"]
    rots = {s: (mw @ arm_s.pose.bones[s].matrix).to_3x3().normalized() for s in nomes}
    hips = (mw @ arm_s.pose.bones["hips"].head).copy()
    return rots, hips


# o encaixe handslot.r -> hand.r fica parado no clipe? (se fica, a espada filha da mão é exata)
_rel0 = (S_REST["hand.r"].inverted() @ S_REST["handslot.r"]).to_quaternion()
_desvio = 0.0
for _f in [x * 0.5 for x in range(0, 49)]:
    _r, _ = fonte_em(_f)
    _rel = (_r["hand.r"].inverted() @ _r["handslot.r"]).to_quaternion()
    _desvio = max(_desvio, math.degrees(_rel0.rotation_difference(_rel).angle))
info["r6b"]["handslot_desvio_max_graus"] = round(_desvio, 3)
_, HIPS_S0 = fonte_em(0.0)
print("R6B_HANDSLOT_DESVIO_MAX_GRAUS %.3f" % _desvio, flush=True)

# perna da fonte x perna do herói (para o deslocamento de peso do quadril)
B._por_acao(arms, None)
zera_pose()
upd()
_P = arm.pose.bones
_perna_h = (_P["L_Calf"].head - _P["L_Thigh"].head).length + (_P["L_Foot"].head - _P["L_Calf"].head).length
_perna_s = ((MW_S @ _bs["lowerleg.l"].head_local - MW_S @ _bs["upperleg.l"].head_local).length
            + (MW_S @ _bs["foot.l"].head_local - MW_S @ _bs["lowerleg.l"].head_local).length)
R_K = _perna_h / _perna_s
info["r6b"]["r_perna"] = R_K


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
            ang = math.radians(78.0 if b.name.startswith("R_") else 26.0)
            ang *= (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


def ik_perna(lado, bola_alvo, R_fixo=None, voltas=2):
    erro = 0.0
    for _ in range(voltas):
        erro = _ik_perna_1(lado, bola_alvo, R_fixo)
    return erro


def _ik_perna_1(lado, bola_alvo, R_fixo=None):
    th, ca, ft, toe = lado + "_Thigh", lado + "_Calf", lado + "_Foot", lado + "_ToeBase"
    upd()
    P = arm.pose.bones
    if R_fixo is not None:
        pon_rot(ft, R_fixo)
        upd()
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


# --- guarda do idle do herói (quadro 0), no mesmo referencial do ataque1 (arm.location = loc0) ---
B._por_acao(arms, idle_acao)
aplica_escala()
fecha_maos(so_direita=True)
sc.frame_set(0)
upd()
_P = arm.pose.bones
_h = _P["Hip"].head.copy()
_desl = Vector((_h.x - rest_hip.x, _h.y - rest_hip.y, 0.0))
IDLE_HIP = _h - _desl
IDLE_BALL = {l_: _P[l_ + "_ToeBase"].head - _desl for l_ in ("L", "R")}
IDLE_FOOT_R = {l_: _P[l_ + "_Foot"].matrix.to_3x3().normalized() for l_ in ("L", "R")}
IDLE_ROT = {h_: _P[h_].matrix.to_3x3().normalized() for _, h_ in MAPA}
# bola do pé no referencial do osso do pé (para levantar o calcanhar girando sobre a bola)
OFF_LOCAL = {l_: IDLE_FOOT_R[l_].inverted() @ (_P[l_ + "_ToeBase"].head - _P[l_ + "_Foot"].head) for l_ in ("L", "R")}
FRENTE = "L" if IDLE_BALL["L"].x > IDLE_BALL["R"].x else "R"
TRAS = "R" if FRENTE == "L" else "L"
info["r6b"]["pe_da_frente_no_idle"] = FRENTE
print("R6B_IDLE pe_frente=%s bolaL=%s bolaR=%s" % (FRENTE, tuple(round(x, 3) for x in IDLE_BALL["L"]),
                                                   tuple(round(x, 3) for x in IDLE_BALL["R"])), flush=True)
B._por_acao(arms, None)

# --- pose de referência do herói alinhada à pose T da fonte ---
zera_pose()
maos_r6()
upd()
for _s, _hn in MAPA:
    _b = _bs[_s]
    mira(_hn, C3 @ (MW_S.to_3x3() @ (_b.tail_local - _b.head_local)).normalized())
for _lado, _sl in (("R", "r"), ("L", "l")):
    # linha dos nós dos dedos (mínimo -> indicador) = eixo do cabo = Y do handslot da fonte
    upd()
    _P = arm.pose.bones
    _y = (_P[_lado + "_Hand"].tail - _P[_lado + "_Hand"].head).normalized()
    _kh = _P[_lado + "_Index1"].head - _P[_lado + "_Pinky1"].head
    _ks = C3 @ (S_REST["handslot." + _sl] @ Vector((0.0, 1.0, 0.0)))
    _kh = (_kh - _kh.dot(_y) * _y).normalized()
    _ks = (_ks - _ks.dot(_y) * _y).normalized()
    _ang = math.degrees(math.atan2(_kh.cross(_ks).dot(_y), _kh.dot(_ks)))
    gira_osso(_lado + "_Hand", _y, _ang)
    info["r6b"]["roll_mao_" + _lado] = round(_ang, 1)
upd()
D_T = {_hn: arm.pose.bones[_hn].matrix.to_3x3().normalized() for _, _hn in MAPA}
SNAP_REF = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}

# encaixe da espada (uma vez), copiado do handslot.r: lâmina = Y do handslot, fio = X do handslot,
# passando pelo centro do punho fechado do herói.
_P = arm.pose.bones
_pts = [_P["R_%s1" % n].head for n in ("Index", "Mid", "Ring", "Pinky")] + [_P["R_%s3" % n].tail for n in ("Index", "Mid", "Ring", "Pinky")]
GRIP_ARM = sum(_pts, Vector((0, 0, 0))) / len(_pts)
G_ARM = (C3 @ (S_REST["handslot.r"] @ Vector((0, 1, 0)))).normalized()
_e = C3 @ (S_REST["handslot.r"] @ Vector((1, 0, 0)))
E_ARM = (_e - _e.dot(G_ARM) * G_ARM).normalized()
_espada_presa = [False]


def prende_espada():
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
        ob.matrix_basis = ob.matrix_world.inverted() @ M
    upd()
    erro = max((ob.matrix_world.translation - M.translation).length for ob in partes_espada)
    info["r6b"]["espada_encaixe_erro"] = erro
    print("R6B_ESPADA_PRESA erro=%.6f" % erro, flush=True)
    _espada_presa[0] = True


def ponta_espada_mundo():
    ob = [o for o in partes_espada if o.name.startswith("espada_ponta")][-1]
    return ob.matrix_world @ Vector((0.0, y_tip, 0.0)), ob.matrix_world @ Vector((0.0, -0.068, 0.0))


def calcanhar(lado, bola, R_pe, folga=0.995):
    """Se o tornozelo não alcança com o pé chato, gira o pé sobre a bola (calcanhar sobe) o mínimo
    necessário. A bola não sai do lugar. Devolve (giro do pé, graus)."""
    upd()
    P = arm.pose.bones
    H = P[lado + "_Thigh"].head
    alc = ((P[lado + "_Calf"].head - H).length + (P[lado + "_Foot"].head - P[lado + "_Calf"].head).length) * folga
    frente = R_pe @ OFF_LOCAL[lado]
    eixo = Vector((frente.x, frente.y, 0.0)).cross(Vector((0.0, 0.0, 1.0)))
    if eixo.length < 1e-6:
        return R_pe, 0.0
    eixo.normalize()
    for sinal in (1.0, -1.0):
        for g_ in range(0, 82, 2):
            Rg = Matrix.Rotation(math.radians(sinal * g_), 3, eixo) @ R_pe
            ank = bola - Rg @ OFF_LOCAL[lado]
            if g_ == 0:
                if (ank - H).length <= alc:
                    return R_pe, 0.0
                continue
            if (bola - Rg @ OFF_LOCAL[lado]).z < (bola - R_pe @ OFF_LOCAL[lado]).z:
                break  # este sentido abaixa o calcanhar: tenta o outro
            if (ank - H).length <= alc:
                return Rg, sinal * g_
    print("R6B_CALCANHAR_SEM_SOLUCAO", lado, round((bola - H).length, 4), round(alc, 4), flush=True)
    return R_pe, 0.0


def _slerp_m(Ra, Rb, w):
    if w <= 0.0:
        return Ra
    return Ra.to_quaternion().slerp(Rb.to_quaternion(), w).to_matrix()


def _suave(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


_CACHE_A1 = {}
DIAG_A1 = []


def aplica_a1_r6b(k):
    if not _espada_presa[0]:
        prende_espada()
    chave = (k, round(GIRO_ATUAL[0], 3))
    if chave in _CACHE_A1:
        for bn, (l, r, sc_) in _CACHE_A1[chave].items():
            pb = arm.pose.bones[bn]
            pb.location, pb.rotation_quaternion, pb.scale = l, r, sc_
        upd()
        return
    esc = arm.matrix_world.to_scale()
    s_mundo = (esc.x + esc.y + esc.z) / 3.0
    lunge_total = LUNGE_U * U_BL / s_mundo                 # em unidades da armadura
    t = A1_T[k]
    g = math.radians(GIRO_ATUAL[0])
    vdir = Vector((math.cos(-g), math.sin(-g), 0.0))       # direção do jogo vista pela armadura
    volta = vdir * (lunge_total * min(t / LUNGE_T, 1.0))   # o sprite anda isto; o desenho volta isto
    passo = vdir * (lunge_total * _suave(t / T_POUSO))     # o pé da frente anda o impulso e pousa no acerto
    alto = PASSO_ALTO * math.sin(math.pi * min(t / T_POUSO, 1.0))
    w = IDLE_W[k]
    rots, hips = fonte_em(A1_FONTE[k])
    B._por_acao(arms, None)
    zera_pose()
    maos_r6()
    upd()
    peso = C3 @ Vector((hips.x - HIPS_S0.x, hips.y - HIPS_S0.y, 0.0)) * (R_K * KH)
    hip_alvo = IDLE_HIP + (peso + Vector((0.0, 0.0, -QUEDA * DROP[k])) - volta * ATRASO) * (1.0 - w)
    for s_, hn in MAPA:
        if hn == "R_Hand":
            s_ = "handslot.r"  # a mão gira junto com o encaixe da arma: a espada fica igual à da fonte
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        Rt = _slerp_m(Rt, IDLE_ROT[hn], w)
        if hn == "Hip":
            pon_rot(hn, Rt, loc=hip_alvo)
        else:
            pon_rot(hn, Rt)
    rc = RECOLHE[k]
    alvo = {TRAS: IDLE_BALL[TRAS] - volta + vdir * (lunge_total * rc) + Vector((0.0, 0.0, PASSO_ALTO * math.sin(math.pi * rc))),
            FRENTE: IDLE_BALL[FRENTE] + passo - volta + Vector((0.0, 0.0, alto))}
    erros = {}
    calc = {}
    for lado in ("L", "R"):
        R_pe, calc[lado] = calcanhar(lado, alvo[lado], IDLE_FOOT_R[lado])
        erros[lado] = ik_perna(lado, alvo[lado], R_pe)
    upd()
    P = arm.pose.bones
    tip, pom = ponta_espada_mundo()
    inv_c = cam.matrix_world.inverted()
    lam = (inv_c @ tip - inv_c @ pom)
    DIAG_A1.append({
        "k": k, "giro": GIRO_ATUAL[0], "fonte_f": A1_FONTE[k], "t": t, "idle_w": w,
        "bola_L_mundo_jogo": [round(x, 4) for x in (P["L_ToeBase"].head + volta)],
        "bola_R_mundo_jogo": [round(x, 4) for x in (P["R_ToeBase"].head + volta)],
        "erro_ik": {kk: round(vv, 4) for kk, vv in erros.items()},
        "calcanhar_graus": calc,
        "lamina_tela_px": round(Vector((lam.x, lam.y)).length / B.PX, 1),
        "lamina_total_px": round(lam.length / B.PX, 1),
        "ponta_espada_mundo": [round(x, 4) for x in tip],
    })
    _CACHE_A1[chave] = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}
