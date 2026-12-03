# -*- coding: utf-8 -*-
"""anim_cordacurta.py - animacoes procedurais do Corda-Curta (rig proprio de 9 ossos; frente +Y, direita do robo +X, cima +Z).
aplica(arm, anim, k, n) deixa o esqueleto na pose do quadro k de n. Tudo em rotacoes de MUNDO em torno de cada osso (pose_lib).
Quadros e tempos iguais aos de assets/data/actor_sprites.json (corda_curta): idle 4, andar 4, aviso 4, ataque 4, brecha 3, dano 2, morte 6.

Convencoes (graus): lean + = tronco para a frente; roll + = topo do tronco para o lado direito do robo (+X); twist + = nariz para a esquerda.
Braco grande: fwd + = levanta para a frente (180 = vertical); out + = abre para fora (+X). cot + = antebraco dobra para a frente/cima.
Perna: swing + = pe para a frente; lift = altura do pe (U)."""
import math
import bpy
from mathutils import Vector, Matrix
import pose_lib as P

S, C = math.sin, math.cos
TAU = 2 * math.pi
VX, VY, VZ = P.VX, P.VY, P.VZ
PASSO_CHAVE = 45.0        # graus por quadro: a chave tem simetria de 180, entao 4 quadros fecham meia volta
ESTADO = {}


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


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
    # braco grande
    if bg_fwd:
        P.gira(arm, "BracoG_U", VX, -bg_fwd)
    if bg_out:
        P.gira(arm, "BracoG_U", VY, bg_out)
    if bg_tw:
        ax = (P.ponta(arm, "BracoG_U") - P.cabeca(arm, "BracoG_U")).normalized()
        P.gira(arm, "BracoG_U", ax, bg_tw)
    if bg_cot:
        P.gira(arm, "BracoG_L", VX, -bg_cot)
    # braco pequeno
    if bp_fwd:
        P.gira(arm, "BracoP_U", VX, -bp_fwd)
    if bp_out:
        P.gira(arm, "BracoP_U", VY, -bp_out)
    if bp_cot:
        P.gira(arm, "BracoP_L", VX, -bp_cot)
    # pernas (penduradas no Root: seguem so o salto do corpo se o chamador pedir)
    for nome, sw, lf in (("PernaR", rs, rl), ("PernaL", ls, ll)):
        if sw:
            P.gira(arm, nome, VX, -sw)
        if lf:
            _transl(arm, nome, (0, 0, lf))
    if root_roll:
        P.gira(arm, "Root", VY, root_roll)


def _transl(arm, nome, v):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    pb.matrix = AW.inverted() @ (Matrix.Translation(Vector(v)) @ (AW @ pb.matrix))
    bpy.context.view_layer.update()


# ------------------------------------------------------------------------------------------------ as animacoes
IDLE_FWD, IDLE_OUT, IDLE_COT = 30.0, 8.0, 10.0   # braco grande no idle: a garra fica perto do chao (no desenho de hoje ela toca a linha dos pes)
LEAN0 = 0.0      # correcao do tronco inclinado (Diretor de Arte: endireitar 15 a 20 graus); ajustada por dir no render


def p_idle(k, n):
    t = k / n
    return dict(bob=0.012 * S(TAU * t), lean=LEAN0 + 1.6 * S(TAU * t + 0.6), roll=1.2 * S(TAU * t + 1.5),
                bg_fwd=IDLE_FWD + 2.0 * S(TAU * t + 0.9), bg_out=IDLE_OUT, bg_cot=IDLE_COT + 1.5 * S(TAU * t), bp_fwd=3 + 2 * S(TAU * t + 2.0),
                bp_out=2 + 1.5 * S(TAU * t), chave=PASSO_CHAVE * k)


def p_andar(k, n):
    t = k / n                      # q0 e q2: pe toca o chao (pe de uma perna na frente)
    c = C(TAU * t)                 # +1 em q0 (R na frente), -1 em q2
    s = S(TAU * t)
    passa = abs(s)                 # 1 nas passagens (q1, q3)
    return dict(bob=-0.012 + 0.024 * passa, lean=LEAN0 + 4.0, roll=-3.0 * c, twist=4.0 * c,
                rs=17 * c, ls=-17 * c, rl=(0.022 if s < -0.9 else 0.0), ll=(0.022 if s > 0.9 else 0.0),
                bg_fwd=12 - 6 * c, bg_cot=8, bg_out=2, bp_fwd=4 + 7 * c, bp_out=2, chave=PASSO_CHAVE * k)


def p_aviso(k, n):
    seq = [dict(lean=LEAN0 - 5, bob=-0.014, bg_fwd=30, bg_cot=25, bp_fwd=8, bp_out=4),
           dict(lean=LEAN0 - 9, bob=-0.010, bg_fwd=85, bg_cot=40, bp_fwd=12, bp_out=6),
           dict(lean=LEAN0 - 12, bob=-0.004, bg_fwd=140, bg_cot=30, bg_out=8, bp_fwd=16, bp_out=8),
           dict(lean=LEAN0 - 14, bob=0.0, bg_fwd=158, bg_cot=22, bg_out=14, bp_fwd=20, bp_out=10, roll=2.0)]
    d = dict(seq[k]); d["chave"] = PASSO_CHAVE * (k + 1)
    if k == 3:
        d["twist"] = 2.5
    return d


def p_ataque(k, n):
    seq = [dict(lean=LEAN0 + 16, bob=-0.026, shy=0.03, bg_fwd=38, bg_cot=8, bg_out=0, bp_fwd=-10, bp_out=8, rs=-8, ls=10),
           dict(lean=LEAN0 + 12, bob=-0.020, shy=0.025, bg_fwd=28, bg_cot=10, bp_fwd=-6, bp_out=6, rs=-6, ls=8),
           dict(lean=LEAN0 + 7, bob=-0.008, shy=0.012, bg_fwd=16, bg_cot=8, bp_fwd=0, bp_out=3),
           dict(lean=LEAN0 + 3, bob=-0.002, shy=0.004, bg_fwd=10, bg_cot=5, bp_fwd=2, bp_out=2)]
    d = dict(seq[k]); d["chave"] = PASSO_CHAVE * (k + 5)
    return d


def p_brecha(k, n):
    t = k / n
    return dict(lean=LEAN0 + 19 + 2 * S(TAU * t), bob=-0.034 + 0.004 * S(TAU * t + 1), shy=0.02, roll=3 * S(TAU * t + 0.5),
                bg_fwd=-2, bg_cot=-6, bg_out=6, bp_fwd=-4, bp_out=6, chave=0.0)


def p_dano(k, n):
    seq = [dict(lean=LEAN0 - 15, roll=-7, twist=-6, shy=-0.035, bob=-0.01, bg_fwd=22, bg_out=24, bg_cot=14, bp_fwd=18, bp_out=26),
           dict(lean=LEAN0 - 6, roll=-2.5, twist=-2.5, shy=-0.014, bob=-0.004, bg_fwd=14, bg_out=12, bg_cot=8, bp_fwd=8, bp_out=12)]
    d = dict(seq[k]); d["chave"] = PASSO_CHAVE * (k + 1)
    return d


def p_morte(k, n):
    seq = [dict(lean=LEAN0 - 14, roll=-6, shy=-0.03, bob=-0.01, bg_fwd=44, bg_out=22, bg_cot=20, bp_fwd=20, bp_out=22, chave=PASSO_CHAVE * 1),
           dict(lean=LEAN0 + 8, roll=10, shy=-0.02, bob=-0.05, bg_fwd=24, bg_out=14, bg_cot=12, bp_fwd=12, bp_out=18, rs=8, ls=-8, chave=PASSO_CHAVE * 2.6),
           dict(lean=LEAN0 + 18, roll=38, shy=0.0, bob=-0.07, bg_fwd=16, bg_out=18, bg_cot=8, bp_fwd=10, bp_out=22, chave=PASSO_CHAVE * 3.8),
           dict(lean=LEAN0 + 24, roll=70, shx=-0.02, bob=-0.09, bg_fwd=6, bg_out=26, bg_cot=0, bp_fwd=8, bp_out=26, chave=PASSO_CHAVE * 4.6),
           dict(lean=LEAN0 + 26, roll=84, shx=-0.03, bob=-0.10, bg_fwd=4, bg_out=30, bg_cot=-4, bp_fwd=6, bp_out=30, chave=PASSO_CHAVE * 5.0),
           dict(lean=LEAN0 + 26, roll=88, shx=-0.032, bob=-0.10, bg_fwd=2, bg_out=34, bg_cot=-8, bp_fwd=4, bp_out=36, chave=PASSO_CHAVE * 5.15)]
    return seq[k]


ANIMS = {"idle": p_idle, "andar": p_andar, "aviso": p_aviso, "ataque": p_ataque, "brecha": p_brecha, "dano": p_dano, "morte": p_morte}
QUADROS = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 4, "brecha": 3, "dano": 2, "morte": 6}


def params(anim, k, n=None):
    n = n or QUADROS[anim]
    d = ANIMS[anim](k, n)
    return d


def chao(anim, k):
    """O que fica no chao: 'pes' (so as solas) ou 'tudo' (corpo tombado)."""
    return "tudo" if (anim == "morte" and k >= 3) else "pes"


def aplica(arm, anim, k, n=None, lean0=None):
    d = dict(params(anim, k, n))
    if lean0 is not None:
        d["lean"] = d.get("lean", 0.0) - LEAN0 + lean0
    pose(arm, **d)
