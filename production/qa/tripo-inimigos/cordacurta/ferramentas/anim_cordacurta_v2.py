# -*- coding: utf-8 -*-
"""anim_cordacurta_v2.py - animacoes procedurais refinadas do Corda-Curta (rig v2 de 9 ossos).
Quadros exatos de assets/data/actor_sprites.json: idle 4, andar 4, aviso 4, ataque 4, brecha 3, dano 2, morte 6.
Correcoes v2: garra recolhida perto da linha dos pes no idle/andar (sem vazar pela borda de 256),
aviso com braco erguido alto sobre a cabeca, ataque com patada frontal em arco, tronco endireitado (-10 deg)."""
import math
import bpy
from mathutils import Vector, Matrix
import pose_lib as P

S, C = math.sin, math.cos
TAU = 2 * math.pi
VX, VY, VZ = P.VX, P.VY, P.VZ
PASSO_CHAVE = 45.0  # 180 deg de simetria -> 4 quadros fecham meia volta (loop perfeito)

LEAN0 = 0.0  # o barril do Tripo ja nasce reto
# Pose pesada fiel ao desenho 2D: braco grande caido para baixo-frente junto ao corpo, garra apontando para o chao.
IDLE_FWD, IDLE_OUT, IDLE_COT = 10.0, 14.0, 12.0


def _transl(arm, nome, v):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    pb.matrix = AW.inverted() @ (Matrix.Translation(Vector(v)) @ (AW @ pb.matrix))
    bpy.context.view_layer.update()


def pose(arm, bob=0.0, shy=0.0, shx=0.0, lean=0.0, roll=0.0, twist=0.0, chave=0.0,
         bg_fwd=0.0, bg_out=0.0, bg_cot=0.0, bg_tw=0.0, bp_fwd=0.0, bp_out=0.0, bp_cot=0.0,
         rs=0.0, rl=0.0, ls=0.0, ll=0.0, root_roll=0.0):
    P.zera(arm)
    if bob or shy or shx:
        _transl(arm, "Corpo", (shx, shy, bob))
    if twist:
        P.gira(arm, "Corpo", VZ, twist)
    if roll:
        P.gira(arm, "Corpo", VY, roll)
    if lean:
        P.gira(arm, "Corpo", VX, -lean)
    if chave:
        ax = (P.ponta(arm, "Chave") - P.cabeca(arm, "Chave")).normalized()
        P.gira(arm, "Chave", ax, chave)
    # braco grande (direito, +X)
    if bg_fwd:
        P.gira(arm, "BracoG_U", VX, -bg_fwd)
    if bg_out:
        P.gira(arm, "BracoG_U", VY, bg_out)
    if bg_tw:
        ax = (P.ponta(arm, "BracoG_U") - P.cabeca(arm, "BracoG_U")).normalized()
        P.gira(arm, "BracoG_U", ax, bg_tw)
    if bg_cot:
        P.gira(arm, "BracoG_L", VX, -bg_cot)
    # braco pequeno (esquerdo, -X)
    if bp_fwd:
        P.gira(arm, "BracoP_U", VX, -bp_fwd)
    if bp_out:
        P.gira(arm, "BracoP_U", VY, -bp_out)
    if bp_cot:
        P.gira(arm, "BracoP_L", VX, -bp_cot)
    # pernas
    for nome, sw, lf in (("PernaR", rs, rl), ("PernaL", ls, ll)):
        if sw:
            P.gira(arm, nome, VX, -sw)
        if lf:
            _transl(arm, nome, (0, 0, lf))
    if root_roll:
        P.gira(arm, "Root", VY, root_roll)


def p_idle(k, n):
    t = k / n
    return dict(
        bob=0.012 * S(TAU * t),
        lean=LEAN0 + 1.8 * S(TAU * t + 0.6),
        roll=1.4 * S(TAU * t + 1.5),
        bg_fwd=IDLE_FWD + 2.5 * S(TAU * t + 0.9),
        bg_out=IDLE_OUT,
        bg_cot=IDLE_COT + 2.0 * S(TAU * t),
        bp_fwd=4 + 2.5 * S(TAU * t + 2.0),
        bp_out=2 + 1.5 * S(TAU * t),
        chave=PASSO_CHAVE * k,
    )


def p_andar(k, n):
    t = k / n
    c = C(TAU * t)  # +1 em q0 (R na frente), -1 em q2 (L na frente)
    s = S(TAU * t)
    passa = abs(s)
    return dict(
        bob=-0.010 + 0.022 * passa,
        lean=LEAN0 + 6.0,
        roll=-4.0 * c,
        twist=5.0 * c,
        rs=18 * c, ls=-18 * c,
        rl=(0.024 if s < -0.9 else 0.0),
        ll=(0.024 if s > 0.9 else 0.0),
        bg_fwd=12.0 - 8.0 * c,
        bg_out=14.0,
        bg_cot=14.0 + 4.0 * passa,
        bp_fwd=6.0 + 10.0 * c,
        bp_out=4.0,
        chave=PASSO_CHAVE * k,
    )


def p_aviso(k, n):
    # q0: recua e arma; q1: sobe; q2: alto; q3: ponto mais alto sobre a cabeca (trava, olho e garra vermelhos)
    seq = [
        dict(lean=LEAN0 - 3, bob=-0.008, twist=-2, bg_fwd=38, bg_out=10, bg_cot=28, bp_fwd=8, bp_out=4),
        dict(lean=LEAN0 - 7, bob=-0.004, twist=-4, bg_fwd=92, bg_out=-8, bg_cot=38, bp_fwd=14, bp_out=0),
        dict(lean=LEAN0 - 10, bob=0.0, twist=-6, bg_fwd=132, bg_out=-24, bg_cot=36, bp_fwd=18, bp_out=-4, roll=1.5),
        dict(lean=LEAN0 - 13, bob=0.005, twist=-8, bg_fwd=148, bg_out=-28, bg_cot=30, bp_fwd=22, bp_out=-6, roll=3.0),
    ]
    d = dict(seq[k])
    d["chave"] = PASSO_CHAVE * (k + 1)
    return d


def p_ataque(k, n):
    # phases [0, 1, 3]: q0 = acerto (0,12 s, patada pesada descendo para frente-baixo, olho e garra vermelhos); q1 = rebote; q2-q3 = volta ao idle
    seq = [
        dict(lean=LEAN0 + 22, bob=-0.024, shy=0.045, twist=14, bg_fwd=24, bg_out=10, bg_cot=10, bp_fwd=-14, bp_out=-4, rs=-10, ls=12),
        dict(lean=LEAN0 + 15, bob=-0.016, shy=0.030, twist=9, bg_fwd=20, bg_out=12, bg_cot=12, bp_fwd=-8, bp_out=0, rs=-6, ls=8),
        dict(lean=LEAN0 + 7, bob=-0.006, shy=0.012, twist=4, bg_fwd=14, bg_out=14, bg_cot=12, bp_fwd=0, bp_out=2),
        dict(lean=LEAN0 + 2, bob=-0.002, shy=0.003, twist=1, bg_fwd=11, bg_out=14, bg_cot=12, bp_fwd=4, bp_out=4),
    ]
    d = dict(seq[k])
    d["chave"] = PASSO_CHAVE * (k + 5)
    return d


def p_brecha(k, n):
    # "sem corda": corpo caido para a frente, braco grande pendurado pesado perto do chao, CHAVE PARADA
    t = k / n
    return dict(
        lean=LEAN0 + 24 + 2.0 * S(TAU * t),
        bob=-0.028 + 0.004 * S(TAU * t + 1.0),
        shy=0.022,
        roll=2.8 * S(TAU * t + 0.5),
        bg_fwd=6.0 + 1.5 * S(TAU * t),
        bg_out=12.0,
        bg_cot=10.0,
        bp_fwd=-6.0,
        bp_out=2.0,
        chave=0.0,
    )


def p_dano(k, n):
    seq = [
        dict(lean=LEAN0 - 15, roll=-7, twist=-7, shy=-0.028, bob=-0.006, bg_fwd=28, bg_out=8, bg_cot=22, bp_fwd=22, bp_out=-10),
        dict(lean=LEAN0 - 5, roll=-2.5, twist=-2.5, shy=-0.010, bob=-0.002, bg_fwd=18, bg_out=12, bg_cot=16, bp_fwd=10, bp_out=-2),
    ]
    d = dict(seq[k])
    d["chave"] = PASSO_CHAVE * (k + 1)
    return d


def p_morte(k, n):
    # q0 golpe; q1..q3 tomba para a frente/lado (deita horizontalmente em se e ne); q4 caido; q5 assentado mais baixo, chave parada
    seq = [
        dict(lean=LEAN0 - 12, roll=-6, shy=-0.022, bob=-0.006, bg_fwd=32, bg_out=8, bg_cot=24, bp_fwd=20, bp_out=-10, chave=PASSO_CHAVE * 1.0),
        dict(lean=LEAN0 + 16, roll=10, shy=-0.010, bob=-0.042, bg_fwd=20, bg_out=10, bg_cot=14, bp_fwd=12, bp_out=-8, rs=8, ls=-8, chave=PASSO_CHAVE * 2.5),
        dict(lean=LEAN0 + 36, roll=26, shy=0.010, bob=-0.068, bg_fwd=14, bg_out=6, bg_cot=10, bp_fwd=8, bp_out=-12, chave=PASSO_CHAVE * 3.6),
        dict(lean=LEAN0 + 54, roll=40, shx=-0.015, bob=-0.088, bg_fwd=8, bg_out=-4, bg_cot=6, bp_fwd=6, bp_out=-18, chave=PASSO_CHAVE * 4.3),
        dict(lean=LEAN0 + 66, roll=48, shx=-0.022, bob=-0.098, bg_fwd=4, bg_out=-10, bg_cot=2, bp_fwd=4, bp_out=-24, chave=PASSO_CHAVE * 4.6),
        dict(lean=LEAN0 + 72, roll=52, shx=-0.030, bob=-0.108, bg_fwd=-2, bg_out=-18, bg_cot=-4, bp_fwd=0, bp_out=-32, chave=PASSO_CHAVE * 4.6),
    ]
    return seq[k]


ANIMS = {
    "idle": p_idle, "andar": p_andar, "aviso": p_aviso, "ataque": p_ataque,
    "brecha": p_brecha, "dano": p_dano, "morte": p_morte,
}
QUADROS = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 4, "brecha": 3, "dano": 2, "morte": 6}


def params(anim, k, n=None):
    n = n or QUADROS[anim]
    return ANIMS[anim](k, n)


def chao(anim, k):
    return "tudo" if (anim == "morte" and k >= 1) else "pes"


def aplica(arm, anim, k, n=None, lean0=None):
    d = dict(params(anim, k, n))
    if lean0 is not None:
        d["lean"] = d.get("lean", 0.0) - LEAN0 + lean0
    pose(arm, **d)
