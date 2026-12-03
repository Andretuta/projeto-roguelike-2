# -*- coding: utf-8 -*-
"""anim_atirador.py - animações procedurais do Atirador (78 ossos Tripo; frente +X, esquerda +Y, cima +Z; besta rígida na L_Hand).
aplica(arm, anim, k, n) deixa o esqueleto na pose do quadro k de n, em rotações de MUNDO em torno de cada osso.
Convenções: membro pendurado vai para a FRENTE com giro em Y NEGATIVO; osso para cima inclina para a frente com Y POSITIVO;
abrir braço para a esquerda (+Y) = X positivo no lado L, negativo no lado R."""
import math
from mathutils import Vector
import pose_lib as P
import pose_extra as X
import pose_tiro as T

EIXO_BESTA = (0.657, -0.129, -0.743)     # no repouso: da mão para a ponta da besta
PONTO_ARCO = (0.14, 0.083, 0.404)        # meio do arco da besta (a mão direita segura aqui)
S = math.sin
C = math.cos
VF, VL, VZ, VXX, VY = P.VF, P.VL, P.VZ, P.VX, P.VY


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def Yb(arm, osso, deg):      # osso para cima: + inclina p/ frente
    P.gira(arm, osso, VY, deg)


def frente(arm, osso, deg):  # membro pendurado: vai p/ frente
    P.gira(arm, osso, VY, -deg)


def torce(arm, osso, deg):
    P.gira(arm, osso, VZ, deg)


def mira(arm, u, tremor=0.0, alvo_dir=(1.0, 0.0, 0.03)):
    """u: 0 = besta baixa no quadril, 1 = apontando para a frente com as duas mãos."""
    if u <= 0:
        return
    torce(arm, "Waist", 6 * u)
    torce(arm, "Spine01", 6 * u)
    torce(arm, "Spine02", 4 * u)
    Yb(arm, "Spine01", 3 * u)
    ombro = P.cabeca(arm, "L_Upperarm")
    mao_final = ombro + Vector((0.30, 0.02, -0.02))
    mao = P.cabeca(arm, "L_Hand").lerp(mao_final, ease(u))
    X.ik2(arm, "L_Upperarm", "L_Forearm", "L_Hand", mao, Vector((0.2, 0.6, -0.4)))
    d = Vector(alvo_dir) + Vector((0, 0, 0.012 * S(40 * u) * tremor))
    atual = X.eixo_besta(arm, EIXO_BESTA)
    alvo = atual.lerp(d.normalized(), ease(u)).normalized()
    X.alinha_besta(arm, EIXO_BESTA, alvo)
    ponto = X.ponto_na_besta(arm, PONTO_ARCO)
    cur = P.cabeca(arm, "R_Hand")
    X.ik2(arm, "R_Upperarm", "R_Forearm", "R_Hand", cur.lerp(ponto, ease(u)), Vector((0.0, -0.5, -0.8)))
    torce(arm, "Head", -4 * u)


def mira_tiro(arm, u, tremor=0.0, alvo_dir=(1.0, 0.0, 0.03), coice=0.0, mao_d=(0.0, 0.0, -0.025), mao_e=(0.11, -0.03, -0.035)):
    """Pose de mira da rodada do Diretor de Arte: duas mãos na besta, joelhos dobrados, pés afastados, peso na frente,
    tronco girado ~16°. u: 0 = idle, 1 = mirando. coice: 0..1 (tronco para trás, ponta sobe)."""
    e = ease(u)
    T.guarda_repouso_se_preciso(arm)
    T.pernas_tiro(arm, e)
    torce(arm, "Hip", 4 * e)
    torce(arm, "Waist", 5 * e)
    torce(arm, "Spine01", 5 * e)
    torce(arm, "Spine02", 4 * e)
    Yb(arm, "Spine01", 7 * e)
    Yb(arm, "Spine02", 3 * e)
    Yb(arm, "Head", -8 * e)
    ombro = P.cabeca(arm, "L_Upperarm")
    mao_final = ombro + Vector(mao_e)
    mao = P.cabeca(arm, "L_Hand").lerp(mao_final, e)
    X.ik2(arm, "L_Upperarm", "L_Forearm", "L_Hand", mao, Vector((0.2, 0.6, -0.4)))
    d = Vector(alvo_dir) + Vector((0, 0, 0.012 * S(40 * u) * tremor))
    atual = X.eixo_besta(arm, EIXO_BESTA)
    X.alinha_besta(arm, EIXO_BESTA, atual.lerp(d.normalized(), e).normalized())
    ponto = X.ponto_na_besta(arm, T.PONTO_FUSTE) + Vector(mao_d)
    cur = P.cabeca(arm, "R_Hand")
    X.ik2(arm, "R_Upperarm", "R_Forearm", "R_Hand", cur.lerp(ponto, e), Vector((0.0, -0.5, -0.8)))
    torce(arm, "Head", -5 * e)


CORR_ANDAR = {}     # (direcao, quadro) -> agachamento extra c (graus), calculado por render_atirador.py (calibra_andar) para a altura do quadro ficar estavel
DIR_ATUAL = None
AMP_ANDAR = 16.0                              # amplitude da passada (graus da coxa); 21 era a anterior
AMP_ANDAR_DIR = {"ne": 13.0}      # costas: a pernas abertas o quadril cai ~0,6 px por grau e a vista ne esconde a passada; 13 deixa o corpo <= 3 px abaixo do parado
LEAN_ANDAR = 0.4                  # escala da inclinacao do tronco no andar (4 e 2 graus); menos inclinacao = tronco mais alto na tela
FOOT_K_ANDAR = 0.85
FLEX_ANDAR = 0.0                             # flexao do joelho na perna que balanca (graus); 48 antes: levantava o pe perto da camera e a altura de tela caia 14 px
ADD_ANDAR = {"se": -10.0, "ne": 10.0}        # aducao das pernas (pes na mesma linha), sinal por direcao: a profundidade do pe mais baixo da tela


def caminha(arm, k, n):
    ph = 2 * math.pi * k / n
    c = CORR_ANDAR.get((DIR_ATUAL, k), 0.0)
    AMP = AMP_ANDAR_DIR.get(DIR_ATUAL, AMP_ANDAR)
    aL = AMP * C(ph)        # passada curta: a altura de tela do quadro (topo da cabeca ate o pe mais baixo) so varia pela profundidade do pe
    aR = -aL
    flexL = FLEX_ANDAR * max(0.0, -S(ph))
    flexR = FLEX_ANDAR * max(0.0, S(ph))
    Yb(arm, "Spine01", 4 * LEAN_ANDAR)
    Yb(arm, "Waist", 2 * LEAN_ANDAR)
    torce(arm, "Waist", 6 * C(ph))
    torce(arm, "Spine01", -5 * C(ph))
    torce(arm, "Head", 3 * C(ph))
    P.gira(arm, "Pelvis", VXX, 2.5 * S(ph))
    for lado, a, fx in (("L", aL, flexL), ("R", aR, flexR)):
        fx2 = max(0.0, fx + 1.2 * c)          # agachamento extra c: mais flexao no joelho, coxa um pouco mais para frente
        t = 0.5 * (fx2 - fx)
        frente(arm, f"{lado}_Thigh", a + t)
        add = ADD_ANDAR.get(DIR_ATUAL, 0.0)
        if add:
            P.gira(arm, f"{lado}_Thigh", VXX, add * (1.0 if lado == 'L' else -1.0) * max(0.0, a / AMP))
        P.gira(arm, f"{lado}_Calf", VY, fx2)
        P.gira(arm, f"{lado}_Foot", VY, (a + t - fx2) * FOOT_K_ANDAR)
    frente(arm, "R_Upperarm", -0.8 * aL * 0.7)
    P.gira(arm, "R_Forearm", VY, -10 - 8 * max(0.0, -C(ph)))
    frente(arm, "L_Upperarm", aL * 0.25)
    # pé no chão em todo quadro: o quadril sobe/desce até a sola mais baixa da malha tocar o chão do repouso
    X.translada(arm, "Hip", (0, 0, T.REPOUSO["z_sola"] - T.z_minimo_malha()))


def pos_idle(arm, k, n):
    ph = 2 * math.pi * k / n
    b = S(ph)
    Yb(arm, "Spine01", 1.6 * b)
    Yb(arm, "Spine02", 1.2 * b)
    Yb(arm, "Head", -1.8 * b)
    P.gira(arm, "L_Clavicle", VXX, 2.5 * b)
    P.gira(arm, "R_Clavicle", VXX, -2.5 * b)
    P.gira(arm, "Pelvis", VXX, 1.5 * C(ph))
    frente(arm, "R_Upperarm", 2.0 * b)
    frente(arm, "L_Upperarm", -1.5 * b)
    X.translada(arm, "Hip", (0, 0, 0.004 * b))
    for lado in ("L", "R"):
        P.gira(arm, f"{lado}_Calf", VY, 3)
        frente(arm, f"{lado}_Thigh", 2)
        P.gira(arm, f"{lado}_Foot", VY, -1)


def aplica(arm, anim, k, n, d=None):
    global DIR_ATUAL
    DIR_ATUAL = d
    P.zera(arm)
    T.guarda_repouso(arm)
    if anim == "idle":
        pos_idle(arm, k, n)
    elif anim == "andar":
        caminha(arm, k, n)
    elif anim == "aviso":
        u = ease((k + 1) / n)
        pos_idle(arm, 0, 4)
        mira_tiro(arm, u, tremor=1.0 if k >= n - 2 else 0.0)
    elif anim == "ataque":
        pos_idle(arm, 0, 4)
        if k == 0:
            mira_tiro(arm, 1.0)
        elif k == 1:
            mira_tiro(arm, 1.0, alvo_dir=(1.0, 0.0, 0.22))
            Yb(arm, "Spine01", -9)
            Yb(arm, "Spine02", -6)
            Yb(arm, "Head", 6)
        else:
            mira_tiro(arm, 0.5)
            Yb(arm, "Spine01", -2)
    elif anim == "dano":
        pos_idle(arm, 0, 4)
        a = (1.0, 0.6)[k]
        Yb(arm, "Spine01", -20 * a)
        Yb(arm, "Spine02", -12 * a)
        Yb(arm, "Head", -18 * a)
        P.gira(arm, "Waist", VXX, -8 * a)
        torce(arm, "Waist", -10 * a)
        P.gira(arm, "R_Upperarm", VXX, -40 * a)
        frente(arm, "R_Upperarm", -25 * a)
        P.gira(arm, "L_Upperarm", VXX, 14 * a)
        X.translada(arm, "Hip", (-0.045 * a, 0, -0.015 * a))
        for lado in ("L", "R"):
            P.gira(arm, f"{lado}_Calf", VY, 14 * a)
            frente(arm, f"{lado}_Thigh", 8 * a)
    elif anim == "morte":
        pos_idle(arm, 0, 4)
        t = k / (n - 1)
        # curva de queda: golpe (k0), joelhos cedem (k1), desaba (k2-k3), deitado (k4), assenta (k5)
        queda = (0.0, 0.10, 0.35, 0.72, 1.0, 1.0)[k]
        recoil = (1.0, 0.8, 0.3, 0.0, 0.0, 0.0)[k]
        joelho = (0.2, 1.0, 0.8, 0.45, 0.12, 0.08)[k]
        for lado in ("L", "R"):
            P.gira(arm, f"{lado}_Calf", VY, 50 * joelho)
            frente(arm, f"{lado}_Thigh", 22 * joelho)
        P.gira(arm, "Head", VY, -22 * recoil - 12 * queda)
        Yb(arm, "Spine01", -14 * recoil - 6 * queda)
        P.gira(arm, "R_Upperarm", VXX, -75 * queda - 20 * recoil)
        P.gira(arm, "L_Upperarm", VXX, 12 * queda + 8 * recoil)
        frente(arm, "L_Upperarm", -25 * queda)
        pe = P.cabeca(arm, "L_Foot").lerp(P.cabeca(arm, "R_Foot"), 0.5)
        pe.z = 0.0
        P.gira(arm, "Hip", VY, -86 * queda, pivo=pe)
        if k == 5:
            # assenta: o corpo cai ~1,5 cm, o braço da besta solta para o lado e a cabeça tomba
            X.translada(arm, "Hip", (0, 0, -0.015))
            P.gira(arm, "L_Upperarm", VXX, 16)
            torce(arm, "Head", 12)

