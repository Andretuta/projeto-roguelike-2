# ===========================================================================
# RODADA 6, ETAPA 2 ([2] Artista Técnico, 01/12/2026): golpes do KayKit Adventurers (Kay Lousberg, CC0 1.0)
# transferidos para o esqueleto do herói (Tripo) com a técnica aprovada na etapa 1b:
#   - rotação de mundo relativa ao descanso sobre uma pose de referência alinhada à pose T da fonte;
#   - espada filha do R_Hand com encaixe fixo copiado do handslot.r da fonte (a mão segue o handslot);
#   - pernas partem da guarda do idle: pé de trás preso no mundo do jogo, o da frente dá o passo do
#     impulso e pousa no acerto; IK de duas juntas; recuperação puxa o corpo para a guarda do idle.
# Novidades da etapa 2:
#   - ataque1: peito inclinado para dentro do corte e cabeça para o alvo nos quadros ativos;
#   - ataque2: 1H_Melee_Attack_Slice_Horizontal tocado de trás para a frente (varre da direita para a
#     esquerda: o combo alterna de lado; a espada continua na mão direita, nada espelhado);
#   - ataque3/especial: 2H_Melee_Attack_Chop, mão esquerda no pomo por IK de duas juntas;
#   - TODAS as animações usam a mesma espada filha do R_Hand: nas que vêm dos clipes Tripo (idle,
#     corrida, morte) e na esquiva de poses, só o punho gira para a lâmina apontar onde apontava;
#   - esquivak: Dodge_Forward do KayKit (0,4 s -> 0,22 s), para comparar com a esquiva atual;
#   - golpeado: Hit_A do KayKit em 6 quadros (prévia, fora do atlas).
# Bloco inserido no render_e2.py antes de "todos = set(mats)".
# ===========================================================================
KAY = kv["kaykit"]
LUNGE_U = float(kv.get("lunge_u", "0.4"))
U_BL = 0.64
PASSO_ALTO = float(kv.get("passo_alto", "0.03"))
C3 = Matrix(((0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0)))  # fonte (frente -Y) -> herói (frente +X)
C3i = C3.inverted()
MAPA = [
    ("hips", "Hip"), ("spine", "Waist"), ("chest", "Spine02"), ("head", "Head"),
    ("upperarm.l", "L_Upperarm"), ("lowerarm.l", "L_Forearm"), ("hand.l", "L_Hand"),
    ("upperarm.r", "R_Upperarm"), ("lowerarm.r", "R_Forearm"), ("hand.r", "R_Hand"),
]
MAPA_PERNA = [
    ("upperleg.l", "L_Thigh"), ("lowerleg.l", "L_Calf"), ("foot.l", "L_Foot"),
    ("upperleg.r", "R_Thigh"), ("lowerleg.r", "R_Calf"), ("foot.r", "R_Foot"),
]


def _lista(nome, padrao):
    return [float(x) for x in kv.get(nome, padrao).split(",")]


T_A12 = [0.0, 0.035, 0.07, 0.11, 0.15, 0.1875, 0.225, 0.2625]
T_A3 = [0.0, 0.035, 0.07, 0.105, 0.14, 0.17333, 0.20667] + [0.24 + 0.31 * i / 7.0 for i in range(7)]
GOLPES = {
    "ataque1": dict(
        acao="1H_Melee_Attack_Slice_Diagonal", T=T_A12, lunge_t=0.15, t_pouso=0.07,
        fonte=_lista("a1_fonte", "2.0,5.0,10.0,10.5,11.25,13.0,17.0,22.0"),
        idle_w=_lista("a1_idle_w", "0,0,0,0,0,0.2,0.45,0.75"),
        drop=_lista("a1_drop", "0,0.5,1,1,1.1,1.1,0.7,0.2"),
        recolhe=_lista("a1_recolhe", "0,0,0,0,0,0,0.5,1"),
        queda=float(kv.get("a1_queda", "0.05")), kh=0.2, atraso=0.3,
        inclina=_lista("a1_inclina", "0,0.3,1,1,0.6,0.3,0.1,0"), inclina_graus=float(kv.get("a1_inclina_graus", "12")),
        cabeca=_lista("a1_cabeca", "0,0.3,1,1,0.6,0.3,0.1,0"), duas_maos=False, reverso=False),
    "ataque2": dict(
        acao=kv.get("a2_acao", "1H_Melee_Attack_Slice_Horizontal"), T=T_A12, lunge_t=0.15, t_pouso=0.07,
        fonte=_lista("a2_fonte", "11.0,11.5,6.75,6.0,5.0,4.0,4.0,3.0"),
        idle_w=_lista("a2_idle_w", "0.3,0,0,0,0,0.2,0.45,0.75"),
        drop=_lista("a2_drop", "0.3,0.6,1,1,1.1,1.0,0.7,0.2"),
        recolhe=_lista("a2_recolhe", "0,0,0,0,0,0,0.5,1"),
        queda=float(kv.get("a2_queda", "0.05")), kh=float(kv.get("a2_kh", "0.2")), atraso=float(kv.get("a2_atraso", "0.3")),
        inclina=_lista("a2_inclina", "0,0.3,1,1,0.6,0.3,0.1,0"), inclina_graus=float(kv.get("a2_inclina_graus", "10")),
        cabeca=_lista("a2_cabeca", "0,0.3,1,1,0.6,0.3,0.1,0"), duas_maos=False, reverso=True),
    "ataque3": dict(
        acao="2H_Melee_Attack_Chop", T=T_A3, lunge_t=0.24, t_pouso=0.14,
        fonte=_lista("a3_fonte", "2.0,6.0,10.0,15.0,20.0,20.75,21.5,23.0,25.0,27.5,30.0,33.0,36.0,39.0"),
        idle_w=_lista("a3_idle_w", "0,0,0,0,0,0,0,0,0,0.1,0.3,0.55,0.8,1.0"),
        drop=_lista("a3_drop", "0,0.3,0.4,0.5,1,1.2,1.3,1.3,1.2,1.0,0.8,0.5,0.25,0"),
        recolhe=_lista("a3_recolhe", "0,0,0,0,0,0,0,0,0,0,0,0.4,0.8,1"),
        queda=float(kv.get("a3_queda", "0.07")), kh=0.2, atraso=0.3,
        inclina=_lista("a3_inclina", "0,0,0,0,0,0,0,0,0,0,0,0,0,0"), inclina_graus=0.0,
        cabeca=_lista("a3_cabeca", "0,0,0,0,0.6,0.6,0.6,0.4,0.2,0,0,0,0,0"), duas_maos=True, reverso=False),
}
GIRO_ATUAL = [0.0]
info["e2"] = {n: {k: v for k, v in g.items()} for n, g in GOLPES.items()}
print("E2_PARAMS", json.dumps(info["e2"]), flush=True)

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
_NOMES_S = [m[0] for m in MAPA] + [m[0] for m in MAPA_PERNA] + ["handslot.r", "handslot.l"]
S_REST = {s: (MW_S @ _bs[s].matrix_local).to_3x3().normalized() for s in _NOMES_S}


def fonte_em(acao, f):
    act = bpy.data.actions[acao]
    ad_s.action = act
    if getattr(act, "slots", None):
        ad_s.action_slot = act.slots[0]
    sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
    upd()
    mw = arm_s.matrix_world
    rots = {s: (mw @ arm_s.pose.bones[s].matrix).to_3x3().normalized() for s in _NOMES_S}
    hips = (mw @ arm_s.pose.bones["hips"].head).copy()
    return rots, hips


HIPS0 = {}
for _n in set(g["acao"] for g in GOLPES.values()) | {"Dodge_Forward", "Hit_A"}:
    HIPS0[_n] = fonte_em(_n, 0.0)[1]
    # o encaixe handslot.r -> hand.r se mexe no clipe? (a mão do herói segue o handslot, então a espada fica exata)
    _r0, _ = fonte_em(_n, 0.0)
    _rel0 = (_r0["hand.r"].inverted() @ _r0["handslot.r"]).to_quaternion()
    _dv = 0.0
    _fim = bpy.data.actions[_n].frame_range[1]
    for _f in [x * 0.5 for x in range(0, int(_fim * 2) + 1)]:
        _r, _ = fonte_em(_n, _f)
        _dv = max(_dv, math.degrees(_rel0.rotation_difference((_r["hand.r"].inverted() @ _r["handslot.r"]).to_quaternion()).angle))
    info["e2"].setdefault("handslot_desvio_graus", {})[_n] = round(_dv, 2)

# perna da fonte x perna do herói (para o deslocamento de peso do quadril)
B._por_acao(arms, None)
zera_pose()
upd()
_P = arm.pose.bones
_perna_h = (_P["L_Calf"].head - _P["L_Thigh"].head).length + (_P["L_Foot"].head - _P["L_Calf"].head).length
_perna_s = ((MW_S @ _bs["lowerleg.l"].head_local - MW_S @ _bs["upperleg.l"].head_local).length
            + (MW_S @ _bs["foot.l"].head_local - MW_S @ _bs["lowerleg.l"].head_local).length)
R_K = _perna_h / _perna_s
info["e2"]["r_perna"] = R_K
# frente do rosto no referencial da cabeça (o herói em descanso olha para +X da armadura)
HEAD_FWD_LOCAL = _P["Head"].matrix.to_3x3().normalized().inverted() @ Vector((1.0, 0.0, 0.0))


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


def rot_sobre(nome, de, para, frac=1.0):
    upd()
    pb = arm.pose.bones[nome]
    q_ = de.rotation_difference(para)
    if frac < 1.0:
        q_ = Quaternion((1, 0, 0, 0)).slerp(q_, frac)
    R = q_.to_matrix().to_4x4()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix


def maos_e2(esquerda_fechada=False):
    """Mão direita fechada no cabo; a esquerda relaxada (ou fechada no pomo, no golpe de duas mãos)."""
    eixo = Vector((1, 0, 0))
    for b in arm.pose.bones:
        if any(k in b.name for k in DEDOS):
            fechada = b.name.startswith("R_") or esquerda_fechada
            ang = math.radians(78.0 if fechada else 26.0)
            ang *= (0.48 if "Thumb" in b.name else (0.85 if b.name.endswith("1") else 1.05))
            sinal = -1.0 if b.name.startswith("L_") else 1.0
            b.rotation_quaternion = Quaternion(eixo, sinal * ang)


def ik_duas(raiz, meio, fim, alvo_fim, R_fim=None, voltas=2):
    """IK de duas juntas: leva a cabeça de `fim` até alvo_fim mantendo o plano do cotovelo/joelho atual.
    R_fim (giro de mundo da ponta) é reposto no fim. Devolve o erro."""
    erro = 0.0
    P = arm.pose.bones
    for _ in range(voltas):
        upd()
        if R_fim is None:
            R_keep = P[fim].matrix.to_3x3().normalized()
        else:
            R_keep = R_fim
        H, K, A = P[raiz].head.copy(), P[meio].head.copy(), P[fim].head.copy()
        a, b = (K - H).length, (A - K).length
        v = alvo_fim - H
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
        rot_sobre(raiz, K - H, Kn - H)
        upd()
        K2, A2 = P[meio].head.copy(), P[fim].head.copy()
        rot_sobre(meio, A2 - K2, Ae - K2)
        pon_rot(fim, R_keep)
        upd()
        erro = (P[fim].head - alvo_fim).length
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
    ik_duas(th, ca, ft, bola_alvo - off, R_ft, voltas=1)
    return (P[toe].head - bola_alvo).length


def ik_perna(lado, bola_alvo, R_fixo=None, voltas=2):
    erro = 0.0
    for _ in range(voltas):
        erro = _ik_perna_1(lado, bola_alvo, R_fixo)
    return erro


# --- pose de referência do herói alinhada à pose T da fonte ---
zera_pose()
maos_e2()
upd()
for _s, _hn in MAPA + MAPA_PERNA:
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
    info["e2"]["roll_mao_" + _lado] = round(_ang, 1)
upd()
D_T = {_hn: arm.pose.bones[_hn].matrix.to_3x3().normalized() for _, _hn in MAPA + MAPA_PERNA}
SNAP_REF = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}
_P = arm.pose.bones


def _centro_punho(lado):
    pts = [_P["%s_%s1" % (lado, n)].head for n in ("Index", "Mid", "Ring", "Pinky")] + \
          [_P["%s_%s3" % (lado, n)].tail for n in ("Index", "Mid", "Ring", "Pinky")]
    return sum(pts, Vector((0, 0, 0))) / len(pts)


# encaixe da espada (uma vez), copiado do handslot.r: lâmina = Y do handslot, fio = X do handslot,
# passando pelo centro do punho fechado do herói.
GRIP_ARM = _centro_punho("R")
G_ARM = (C3 @ (S_REST["handslot.r"] @ Vector((0, 1, 0)))).normalized()
_e = C3 @ (S_REST["handslot.r"] @ Vector((1, 0, 0)))
E_ARM = (_e - _e.dot(G_ARM) * G_ARM).normalized()
R_MAO_REF = _P["R_Hand"].matrix.to_3x3().normalized()
LAMINA_LOCAL = (R_MAO_REF.inverted() @ G_ARM).normalized()          # eixo da lâmina no referencial da mão
GRIP_LOCAL = R_MAO_REF.inverted() @ (GRIP_ARM - _P["R_Hand"].head)  # centro do punho no referencial da mão
# mão esquerda no pomo: o punho esquerdo fecha logo abaixo do direito, no eixo do cabo
maos_e2(esquerda_fechada=True)
upd()
R_MAOE_REF = _P["L_Hand"].matrix.to_3x3().normalized()
PUNHO_E_LOCAL = R_MAOE_REF.inverted() @ (_centro_punho("L") - _P["L_Hand"].head)
LARG_PUNHO = (_P["R_Index1"].head - _P["R_Pinky1"].head).length
POMO_DIST = max(0.068, LARG_PUNHO * 1.15)  # do centro do punho direito ao centro do esquerdo, ao longo do cabo
info["e2"]["pomo_dist"] = round(POMO_DIST, 4)
maos_e2()
upd()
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
    info["e2"]["espada_encaixe_erro"] = erro
    print("E2_ESPADA_PRESA erro=%.6f" % erro, flush=True)
    _espada_presa[0] = True


def ponta_espada_mundo():
    ob = [o for o in partes_espada if o.name.startswith("espada_ponta")][-1]
    return ob.matrix_world @ Vector((0.0, y_tip, 0.0)), ob.matrix_world @ Vector((0.0, -0.068, 0.0))


def lamina_arm():
    upd()
    return (arm.pose.bones["R_Hand"].matrix.to_3x3().normalized() @ LAMINA_LOCAL).normalized()


PUNHO_MODO = kv.get("punho", "total")
PUNHO_MAX = float(kv.get("punho_max", "35"))


def punho_para(dir_arm):
    """A lâmina (filha da mão) passa a apontar para perto de dir_arm (a direção que a 5b dava à espada solta).
    modo antebraco: primeiro o antebraço gira no próprio eixo (virar a palma, natural), depois o pulso
    corrige o resto até PUNHO_MAX graus. modo total: o pulso corrige tudo. modo nenhum: nada.
    Devolve (giro do antebraço, giro do pulso, desvio final da lâmina) em graus."""
    alvo = Vector(dir_arm).normalized()
    if PUNHO_MODO == "nenhum":
        return (0.0, 0.0, round(math.degrees(lamina_arm().angle(alvo)), 1))
    g_ante = 0.0
    if PUNHO_MODO == "antebraco":
        upd()
        pbf = arm.pose.bones["R_Forearm"]
        eixo_f = (pbf.tail - pbf.head).normalized()
        R_m = arm.pose.bones["R_Hand"].matrix.to_3x3().normalized()
        melhor = (9e9, 0.0)
        for g_ in range(-180, 181, 3):
            Rg = Matrix.Rotation(math.radians(g_), 3, eixo_f)
            ang = (Rg @ R_m @ LAMINA_LOCAL).angle(alvo)
            # torção de antebraço custa: prefere giros pequenos quando o ganho é pouco
            custo = math.degrees(ang) + 0.15 * abs(g_)
            if custo < melhor[0]:
                melhor = (custo, float(g_))
        g_ante = melhor[1]
        if abs(g_ante) > 0.01:
            gira_osso("R_Forearm", eixo_f, g_ante)
    cur = lamina_arm()
    resto = math.degrees(cur.angle(alvo))
    lim = 999.0 if PUNHO_MODO == "total" else PUNHO_MAX
    frac = 1.0 if resto <= lim else lim / resto
    rot_sobre("R_Hand", cur, alvo, frac=frac)
    upd()
    return (round(g_ante, 1), round(resto * frac, 1), round(math.degrees(lamina_arm().angle(alvo)), 1))


def congela_pose():
    """Tira a ação da armadura sem mudar a pose (o render reavaliaria a ação e apagaria o giro do punho)."""
    upd()
    snap = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}
    B._por_acao(arms, None)
    for bn, (l, r, s_) in snap.items():
        pb = arm.pose.bones[bn]
        pb.location, pb.rotation_quaternion, pb.scale = l, r, s_
    upd()


def calcanhar(lado, bola, R_pe, folga=0.995):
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
                break
            if (ank - H).length <= alc:
                return Rg, sinal * g_
    print("E2_CALCANHAR_SEM_SOLUCAO", lado, round((bola - H).length, 4), round(alc, 4), flush=True)
    return R_pe, 0.0


def _slerp_m(Ra, Rb, w):
    if w <= 0.0:
        return Ra
    return Ra.to_quaternion().slerp(Rb.to_quaternion(), w).to_matrix()


def _suave(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


# --- idle (clipe Tripo) com a espada no punho ---
IDLE_ESP = [(0.50, -0.82, -0.26 + 0.03 * math.sin(2.0 * math.pi * k / 12.0)) for k in range(12)]
GIRO_PUNHO = {}


def pose_idle(k, nq=12):
    B._por_acao(arms, idle_acao)
    aplica_escala()
    fecha_maos(so_direita=True)
    t = IDLE_FRAMES[k]
    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
    upd()
    h = arm.pose.bones["Hip"].head
    desl = Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
    congela_pose()
    GIRO_PUNHO[("idle", k)] = punho_para(IDLE_ESP[k])
    return desl


# guarda do idle (quadro 0) no referencial dos golpes (arm.location = loc0), já com o punho girado
_desl = pose_idle(0)
_P = arm.pose.bones
_h = _P["Hip"].head.copy()
IDLE_HIP = _h - _desl
IDLE_BALL = {l_: _P[l_ + "_ToeBase"].head - _desl for l_ in ("L", "R")}
IDLE_FOOT_R = {l_: _P[l_ + "_Foot"].matrix.to_3x3().normalized() for l_ in ("L", "R")}
IDLE_ROT = {h_: _P[h_].matrix.to_3x3().normalized() for _, h_ in MAPA}
OFF_LOCAL = {l_: IDLE_FOOT_R[l_].inverted() @ (_P[l_ + "_ToeBase"].head - _P[l_ + "_Foot"].head) for l_ in ("L", "R")}
FRENTE = "L" if IDLE_BALL["L"].x > IDLE_BALL["R"].x else "R"
TRAS = "R" if FRENTE == "L" else "L"
info["e2"]["pe_da_frente_no_idle"] = FRENTE
B._por_acao(arms, None)

_CACHE = {}
DIAG = {}
MEDINDO = [False]


def _diag_comum(nome, k, extra):
    if MEDINDO[0]:
        return
    P = arm.pose.bones
    tip, pom = ponta_espada_mundo()
    inv_c = cam.matrix_world.inverted()
    lam = (inv_c @ tip - inv_c @ pom)
    d = {"k": k, "giro": GIRO_ATUAL[0],
         "lamina_tela_px": round(Vector((lam.x, lam.y)).length / B.PX, 1),
         "lamina_total_px": round(lam.length / B.PX, 1),
         "ponta_tela_y": round((inv_c @ tip).y / B.PX, 1),
         "cabeca_px": [round(128 + (inv_c @ (arm.matrix_world @ ((P["Head"].head + P["Head"].tail) * 0.5))).x / B.PX, 1),
                       round(224 - (inv_c @ (arm.matrix_world @ ((P["Head"].head + P["Head"].tail) * 0.5))).y / B.PX, 1)]}
    d.update(extra)
    DIAG.setdefault(nome, []).append(d)


DIAG_MAO_E = []
_cad = []
_b = arm.data.bones["L_Hand"]
while _b is not None:
    _cad.append(_b.name)
    _b = _b.parent
info["e2"]["cadeia_mao_esquerda"] = _cad
print("E2_CADEIA_MAO_E", _cad, flush=True)


def mao_esquerda_no_pomo():
    """Mão esquerda fechada no pomo (giro de mundo da fonte 2H) por IK de duas juntas. Os braços do herói
    são curtos: se a esquerda não alcança, a espada inteira (mesmo giro) chega para perto do peito o mínimo
    necessário e o braço direito acompanha, também por IK."""
    P = arm.pose.bones
    upd()
    R_mao = P["R_Hand"].matrix.to_3x3().normalized()
    R_e = P["L_Hand"].matrix.to_3x3().normalized()
    lam = (R_mao @ LAMINA_LOCAL).normalized()
    off_d = R_mao @ GRIP_LOCAL
    off_e = R_e @ PUNHO_E_LOCAL
    grip0 = P["R_Hand"].head + off_d
    grip = grip0.copy()
    alc = {l_: (P[l_ + "_Forearm"].head - P[l_ + "_Upperarm"].head).length + (P[l_ + "_Hand"].head - P[l_ + "_Forearm"].head).length
           for l_ in ("L", "R")}
    om = {l_: P[l_ + "_Upperarm"].head.copy() for l_ in ("L", "R")}
    for _ in range(40):
        pulso = {"R": grip - off_d, "L": grip - lam * POMO_DIST - off_e}
        ok = True
        for l_ in ("L", "R"):
            v = pulso[l_] - om[l_]
            lim = alc[l_] * 0.97
            if v.length > lim:
                grip -= v.normalized() * (v.length - lim)
                ok = False
        if ok:
            break
    pulso = {"R": grip - off_d, "L": grip - lam * POMO_DIST - off_e}
    erro_d = 0.0
    if (grip - grip0).length > 1e-5:
        erro_d = ik_duas("R_Upperarm", "R_Forearm", "R_Hand", pulso["R"], R_mao)
    erro = ik_duas("L_Upperarm", "L_Forearm", "L_Hand", pulso["L"], R_e)
    upd()
    real = P["L_Hand"].head + P["L_Hand"].matrix.to_3x3().normalized() @ PUNHO_E_LOCAL
    alvo_punho = (P["R_Hand"].head + P["R_Hand"].matrix.to_3x3().normalized() @ GRIP_LOCAL) - lam * POMO_DIST
    DIAG_MAO_E.append({"espada_aproximada": round((grip - grip0).length, 4), "alcance": round(alc["L"], 4),
                       "erro_pulso_e": round(erro, 4), "erro_pulso_d": round(erro_d, 4)})
    return round((real - alvo_punho).length, 4)


def aplica_golpe(nome, k):
    G = GOLPES[nome]
    if not _espada_presa[0]:
        prende_espada()
    chave = (nome, k, round(GIRO_ATUAL[0], 3))
    if chave in _CACHE:
        for bn, (l, r, sc_) in _CACHE[chave].items():
            pb = arm.pose.bones[bn]
            pb.location, pb.rotation_quaternion, pb.scale = l, r, sc_
        upd()
        return
    esc = arm.matrix_world.to_scale()
    s_mundo = (esc.x + esc.y + esc.z) / 3.0
    lunge_total = LUNGE_U * U_BL / s_mundo                 # em unidades da armadura
    t = G["T"][k]
    g = math.radians(GIRO_ATUAL[0])
    vdir = Vector((math.cos(-g), math.sin(-g), 0.0))       # direção do jogo vista pela armadura
    volta = vdir * (lunge_total * min(t / G["lunge_t"], 1.0))
    passo = vdir * (lunge_total * _suave(t / G["t_pouso"]))
    alto = PASSO_ALTO * math.sin(math.pi * min(t / G["t_pouso"], 1.0))
    w = G["idle_w"][k]
    rots, hips = fonte_em(G["acao"], G["fonte"][k])
    h0 = HIPS0[G["acao"]]
    B._por_acao(arms, None)
    zera_pose()
    maos_e2(esquerda_fechada=G["duas_maos"])
    upd()
    peso = C3 @ Vector((hips.x - h0.x, hips.y - h0.y, 0.0)) * (R_K * G["kh"])
    if G["reverso"]:
        peso = -peso  # tocado de trás para a frente: o peso vai para a frente no corte, como no golpe de verdade
    hip_alvo = IDLE_HIP + (peso + Vector((0.0, 0.0, -G["queda"] * G["drop"][k])) - volta * G["atraso"]) * (1.0 - w)
    for s_, hn in MAPA:
        if hn == "R_Hand":
            s_ = "handslot.r"
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        Rt = _slerp_m(Rt, IDLE_ROT[hn], w)
        if hn == "Hip":
            pon_rot(hn, Rt, loc=hip_alvo)
        else:
            pon_rot(hn, Rt)
    # peito para dentro do corte (para a frente e um pouco para o lado da lâmina) e cabeça para o alvo
    wi = G["inclina"][k] * G["inclina_graus"]
    if wi > 0.01:
        direita = vdir.cross(Vector((0.0, 0.0, 1.0)))
        lado_corte = -1.0 if G["reverso"] else 1.0  # ataque1 corta para a direita; o ataque2, para a esquerda
        ld = (vdir * math.cos(math.radians(20.0)) + direita * (lado_corte * math.sin(math.radians(20.0)))).normalized()
        eixo = Vector((0.0, 0.0, 1.0)).cross(ld).normalized()
        gira_osso("Waist", eixo, 0.4 * wi)
        gira_osso("Spine02", eixo, 0.6 * wi)
    wc = G["cabeca"][k]
    giro_cab = 0.0
    if wc > 0.01:
        upd()
        R_h = arm.pose.bones["Head"].matrix.to_3x3().normalized()
        cur = (R_h @ HEAD_FWD_LOCAL).normalized()
        alvo = (vdir * math.cos(math.radians(18.0)) - Vector((0.0, 0.0, math.sin(math.radians(18.0))))).normalized()
        giro_cab = math.degrees(cur.angle(alvo)) * 0.7 * wc
        rot_sobre("Head", cur, alvo, frac=0.7 * wc)
    erro_mao_e = None
    if G["duas_maos"]:
        erro_mao_e = mao_esquerda_no_pomo()
    rc = G["recolhe"][k]
    alvo = {TRAS: IDLE_BALL[TRAS] - volta + vdir * (lunge_total * rc) + Vector((0.0, 0.0, PASSO_ALTO * math.sin(math.pi * rc))),
            FRENTE: IDLE_BALL[FRENTE] + passo - volta + Vector((0.0, 0.0, alto))}
    erros, calc = {}, {}
    for lado in ("L", "R"):
        R_pe, calc[lado] = calcanhar(lado, alvo[lado], IDLE_FOOT_R[lado])
        erros[lado] = ik_perna(lado, alvo[lado], R_pe)
    upd()
    P = arm.pose.bones
    _diag_comum(nome, k, {
        "fonte_f": G["fonte"][k], "t": t, "idle_w": w,
        "bola_L_mundo_jogo": [round(x, 4) for x in (P["L_ToeBase"].head + volta)],
        "bola_R_mundo_jogo": [round(x, 4) for x in (P["R_ToeBase"].head + volta)],
        "erro_ik": {kk: round(vv, 4) for kk, vv in erros.items()},
        "calcanhar_graus": calc, "erro_mao_esquerda": erro_mao_e, "giro_cabeca_graus": round(giro_cab, 1),
    })
    _CACHE[chave] = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}


# --- esquiva do KayKit (Dodge_Forward): corpo todo da fonte, pernas inclusive; no lugar (o jogo anda o sprite) ---
EK_FONTE = _lista("ek_fonte", "0.0,1.6,3.2,4.8,6.4,8.0")
EK_IDLE_W = _lista("ek_idle_w", "0,0,0,0,0.25,0.5")
GH_FONTE = _lista("gh_fonte", "1.0,2.5,4.0,6.0,9.0,13.0")


def aplica_clipe_inteiro(nome, k, acao, f, w, pernas_da_fonte=True):
    if not _espada_presa[0]:
        prende_espada()
    rots, hips = fonte_em(acao, f)
    h0 = HIPS0[acao]
    B._por_acao(arms, None)
    zera_pose()
    maos_e2()
    upd()
    dz = (hips.z - h0.z) * R_K
    dx = C3 @ Vector((hips.x - h0.x, hips.y - h0.y, 0.0)) * R_K
    if pernas_da_fonte:
        # pernas da fonte (quase esticadas): o quadril parte da altura de descanso, no lugar (o jogo anda o sprite)
        hip_alvo = Vector((IDLE_HIP.x, IDLE_HIP.y, rest_hip.z + dz)).lerp(IDLE_HIP, w)
    else:
        hip_alvo = IDLE_HIP + (Vector((0.0, 0.0, dz)) + dx * 0.6) * (1.0 - w)
    lista = MAPA + (MAPA_PERNA if pernas_da_fonte else [])
    for s_, hn in lista:
        if hn == "R_Hand":
            s_ = "handslot.r"
        Rt = C3 @ (rots[s_] @ S_REST[s_].inverted()) @ C3i @ D_T[hn]
        if hn in IDLE_ROT:
            Rt = _slerp_m(Rt, IDLE_ROT[hn], w)
        if hn == "Hip":
            pon_rot(hn, Rt, loc=hip_alvo)
        else:
            pon_rot(hn, Rt)
    erros = {}
    if pernas_da_fonte:
        # o pé mais baixo encosta no chão em todo quadro (corpo todo da fonte: sem IK)
        upd()
        P = arm.pose.bones
        z_pe = min(min(P[l_ + "_ToeBase"].head.z, P[l_ + "_Foot"].head.z) for l_ in ("L", "R"))
        z_chao = min(IDLE_BALL["L"].z, IDLE_BALL["R"].z)
        hb = P["Hip"]
        hb.matrix = Matrix.Translation((0.0, 0.0, z_chao - z_pe)) @ hb.matrix
        upd()
    if not pernas_da_fonte:
        for lado in ("L", "R"):
            R_pe, _ = calcanhar(lado, IDLE_BALL[lado], IDLE_FOOT_R[lado])
            erros[lado] = round(ik_perna(lado, IDLE_BALL[lado], R_pe), 4)
    elif w > 0.0:
        # mistura com a guarda: as pernas vão para os pés do idle na mesma fração
        upd()
        P = arm.pose.bones
        for lado in ("L", "R"):
            b_ = P[lado + "_ToeBase"].head.copy()
            alvo_b = b_.lerp(IDLE_BALL[lado], w)
            erros[lado] = round(ik_perna(lado, alvo_b, _slerp_m(P[lado + "_Foot"].matrix.to_3x3().normalized(), IDLE_FOOT_R[lado], w)), 4)
    upd()
    _diag_comum(nome, k, {"fonte_f": f, "idle_w": w, "erro_ik": erros})


todos = set(mats)
for ob in partes_espada:
    todos |= {s.material for s in ob.material_slots if s.material}


def mede_cam_y_min_e_centro_x():
    upd()
    inv_c = cam.matrix_world.inverted()
    cs = [inv_c @ p for p in B._vertices_mundo(malhas)]
    ys = [c.y for c in cs]
    xs = [c.x for c in cs]
    return min(ys), (min(xs) + max(xs)) * 0.5, max(ys)


def render_passadas(anim_nome, dir_nome, k):
    B._passada(todos, "toon")
    sc.view_settings.view_transform = "Standard"
    sc.render.filter_size = FILTER_SIZE
    sc.eevee.taa_render_samples = TAA
    sc.render.filepath = os.path.join(SAIDA, f"{anim_nome}_{dir_nome}_{k:02d}_toon.png")
    bpy.ops.render.render(write_still=True)

    B._passada(todos, "nor")
    sc.view_settings.view_transform = "Raw"
    sc.render.filter_size = 1.0
    sc.eevee.taa_render_samples = 8
    sc.render.filepath = os.path.join(SAIDA, f"{anim_nome}_{dir_nome}_{k:02d}_nor.png")
    bpy.ops.render.render(write_still=True)

    B._passada(todos, "prof")
    sc.view_settings.view_transform = "Raw"
    sc.render.filter_size = 0.0
    sc.eevee.taa_render_samples = 1
    sc.render.filepath = os.path.join(SAIDA, f"{anim_nome}_{dir_nome}_{k:02d}_prof.png")
    bpy.ops.render.render(write_still=True)


def seta_frame_anim(anim, k, nq):
    if not _espada_presa[0]:
        prende_espada()
    if anim == "idle":
        desl = pose_idle(k, nq)
        arm.location = loc0 - desl
        upd()
    elif anim == "corrida":
        B._por_acao(arms, run_acao)
        aplica_escala()
        fecha_maos(so_direita=False)
        t = run_f0 + (run_f1 - run_f0) * k / nq
        arm.location = loc0 - run_dv * ((t - run_f0) / max(run_f1 - run_f0, 1e-6)) - run_centro
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        congela_pose()
        bal = math.sin(2.0 * math.pi * k / nq)
        GIRO_PUNHO[("corrida", k)] = punho_para((-0.36 + 0.10 * bal, -0.78, -0.46 + 0.06 * bal))
    elif anim in GOLPES:
        arm.location = loc0
        sc.frame_set(1)
        aplica_golpe(anim, k)
    elif anim == "esquiva":
        arm.location = loc0
        sc.frame_set(1)
        esp = aplica_pose_lista(CHAVES_ESQ, k / max(nq - 1, 1))
        GIRO_PUNHO[("esquiva", k)] = punho_para(esp)
    elif anim == "esquivak":
        arm.location = loc0
        sc.frame_set(1)
        aplica_clipe_inteiro("esquivak", k, "Dodge_Forward", EK_FONTE[k], EK_IDLE_W[k], pernas_da_fonte=True)
    elif anim == "golpeado":
        arm.location = loc0
        sc.frame_set(1)
        aplica_clipe_inteiro("golpeado", k, "Hit_A", GH_FONTE[k], 0.0, pernas_da_fonte=False)
    elif anim == "morte":
        B._por_acao(arms, clip_acoes["fall"])
        aplica_escala()
        fecha_maos(so_direita=True)
        t = FALL_FRAMES[k]
        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
        upd()
        h = arm.pose.bones["Hip"].head
        arm.location = loc0 - Vector((h.x - rest_hip.x, h.y - rest_hip.y, 0.0))
        upd()
        # mesma direção que a 5b dava à espada solta (mão + 12 graus), agora girando só o punho
        pbh = arm.pose.bones["R_Hand"]
        pbf = arm.pose.bones["R_Forearm"]
        d_loc = (pbh.matrix.to_3x3().normalized() @ Vector((0.88, 0.44, 0.16))).normalized()
        fdir = (pbf.tail - pbf.head).normalized()
        ax = fdir.cross(d_loc)
        if ax.length > 1e-4:
            d_loc = (Quaternion(ax.normalized(), math.radians(12.0)) @ d_loc).normalized()
        congela_pose()
        GIRO_PUNHO[("morte", k)] = punho_para(d_loc)


# (quadros, giro_extra_se, giro_extra_ne, escala_extra) — os da 5b, menos os golpes novos
SPEC = {
    "idle":     (12, -16.0,  -8.0, 1.03),
    "corrida":  (10,   0.0,   0.0, 1.08),
    "ataque1":  (8, float(kv.get("a1_giro_se", "30")), float(kv.get("a1_giro_ne", "0")), 1.01),
    "ataque2":  (8, float(kv.get("a2_giro_se", "0")), float(kv.get("a2_giro_ne", "0")), 1.01),
    "ataque3":  (14, float(kv.get("a3_giro_se", "0")), float(kv.get("a3_giro_ne", "0")), 1.02),
    "esquiva":  (6,   -4.0, -24.0, 1.04),
    "esquivak": (6, float(kv.get("ek_giro_se", "-4")), float(kv.get("ek_giro_ne", "-24")), 1.04),
    "golpeado": (6, -16.0, -8.0, 1.03),
    "morte":    (20, -12.0,   0.0, 1.00),
}

os.makedirs(SAIDA, exist_ok=True)
SO_DIAG = kv.get("so_diag", "0") == "1"
SO_KS = {}
for _it in kv.get("ks", "").split(";"):
    if ":" in _it:
        _a, _l = _it.split(":")
        SO_KS[_a] = [int(x) for x in _l.split(",")]

for anim in ANIMS:
    nq, g_se, g_ne, esc_extra = SPEC[anim]
    info["anims"][anim] = {"quadros": nq, "dirs": {}}
    base_anim = Matrix.Scale(esc_extra, 4) @ base

    for d in DIRS:
        ang = B.DIRECOES[d] + (g_se if d == "se" else g_ne)
        GIRO_ATUAL[0] = (g_se if d == "se" else g_ne)
        mat_dir = Matrix.Rotation(math.radians(ang), 4, "Z") @ base_anim

        if anim == "morte":
            pivo.matrix_world = mat_dir
            MEDINDO[0] = True
            seta_frame_anim(anim, 0, nq)
            ymin0, _, _ = mede_cam_y_min_e_centro_x()
            dz_anim = (0.0 - ymin0) / math.cos(B.ELEV)
        else:
            ymins = []
            MEDINDO[0] = True
            for k in range(nq):
                pivo.matrix_world = mat_dir
                seta_frame_anim(anim, k, nq)
                ymin, _, _ = mede_cam_y_min_e_centro_x()
                ymins.append(ymin)
            dz_anim = (0.0 - min(ymins)) / math.cos(B.ELEV)
        MEDINDO[0] = False

        mat_anc = Matrix.Translation((0.0, 0.0, dz_anim)) @ mat_dir
        alturas = []
        ks = SO_KS.get(anim, list(range(nq)))
        for k in ks:
            pivo.matrix_world = mat_anc
            _CACHE.clear()
            seta_frame_anim(anim, k, nq)
            ymin, xmid, ymax = mede_cam_y_min_e_centro_x()
            alturas.append(round((ymax - ymin) / B.PX, 1))
            if anim not in GOLPES and anim not in ("esquivak", "golpeado"):
                _diag_comum(anim, k, {"giro_punho_graus": GIRO_PUNHO.get((anim, k))})
            DIAG[anim][-1]["_dir"] = d
            # ponta x sola da bota, em px de tela (a ponta não pode descer abaixo das botas)
            DIAG[anim][-1]["sola_tela_y"] = round(ymin / B.PX, 1)
            if not SO_DIAG:
                render_passadas(anim, d, k)

        info["anims"][anim]["dirs"][d] = {"dz": round(dz_anim, 4), "alturas_px": alturas}
        print("E2_ANIM_OK", anim, d, len(ks), "/", nq, "alturas_px=", alturas, flush=True)

info["e2"]["diag"] = DIAG
info["e2"]["diag_mao_esquerda"] = DIAG_MAO_E
with open(os.path.join(SAIDA, "info_e2.json"), "w", encoding="utf-8") as fh:
    json.dump(info, fh, indent=1, default=str)
print("E2_RENDER_DONE", ANIMS, DIRS, flush=True)
