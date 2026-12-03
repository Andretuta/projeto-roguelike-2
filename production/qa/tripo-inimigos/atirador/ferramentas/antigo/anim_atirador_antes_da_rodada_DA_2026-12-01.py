# -*- coding: utf-8 -*-
"""anim_atirador.py - animações procedurais do Atirador (78 ossos Tripo; frente +X, esquerda +Y, cima +Z; besta rígida na L_Hand).
aplica(arm, anim, k, n) deixa o esqueleto na pose do quadro k de n, em rotações de MUNDO em torno de cada osso.
Convenções: membro pendurado vai para a FRENTE com giro em Y NEGATIVO; osso para cima inclina para a frente com Y POSITIVO;
abrir braço para a esquerda (+Y) = X positivo no lado L, negativo no lado R."""
import math
from mathutils import Vector
import pose_lib as P
import pose_extra as X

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


def caminha(arm, k, n):
    ph = 2 * math.pi * k / n
    aL = 26 * C(ph)
    aR = -aL
    flexL = 48 * max(0.0, -S(ph))
    flexR = 48 * max(0.0, S(ph))
    Yb(arm, "Spine01", 4)
    Yb(arm, "Waist", 2)
    torce(arm, "Waist", 6 * C(ph))
    torce(arm, "Spine01", -5 * C(ph))
    torce(arm, "Head", 3 * C(ph))
    P.gira(arm, "Pelvis", VXX, 2.5 * S(ph))
    for lado, a, fx in (("L", aL, flexL), ("R", aR, flexR)):
        frente(arm, f"{lado}_Thigh", a)
        P.gira(arm, f"{lado}_Calf", VY, fx)
        P.gira(arm, f"{lado}_Foot", VY, (a - fx) * 0.85)
    frente(arm, "R_Upperarm", -0.8 * aL * 0.7)
    P.gira(arm, "R_Forearm", VY, -10 - 8 * max(0.0, -C(ph)))
    frente(arm, "L_Upperarm", aL * 0.25)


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


def aplica(arm, anim, k, n):
    P.zera(arm)
    if anim == "idle":
        pos_idle(arm, k, n)
    elif anim == "andar":
        caminha(arm, k, n)
    elif anim == "aviso":
        u = ease((k + 1) / n)
        pos_idle(arm, 0, 4)
        mira(arm, u, tremor=1.0 if k >= n - 2 else 0.0)
        Yb(arm, "Spine02", -2 * u)
    elif anim == "ataque":
        pos_idle(arm, 0, 4)
        if k == 0:
            mira(arm, 1.0)
        elif k == 1:
            mira(arm, 1.0, alvo_dir=(1.0, 0.0, 0.22))
            Yb(arm, "Spine01", -7)
            Yb(arm, "Spine02", -5)
            Yb(arm, "Head", 5)
            X.translada(arm, "Hip", (-0.015, 0, 0))
        else:
            mira(arm, 0.45)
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
