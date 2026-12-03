# -*- coding: utf-8 -*-
"""anim_tique.py - animacoes do Tique (besouro de corda): idle 4, andar 4, aviso 3, ataque 3, dano 2, morte 5 (21 por lado).
Frente = -Y, esquerda = +X, cima = +Z. Patas E1..E4 (+X, frente->tras) e D1..D4 (-X): 8 patas. Rotacoes em eixo de MUNDO no pivo do osso.
  frente da pata: E: Z- ; D: Z+      levantar: Y- (E) / Y+ (D)   (pe sobe)      mandibula abrir: MandE Z+, MandD Z-
  corpo: pitch X+ = a frente desce; roll Y; yaw Z.   Tripe: grupo A = E1 D2 E3, grupo B = D1 E2 D3."""
import math
import bpy
from mathutils import Matrix, Vector
import pose_lib as P

VX = Vector((1, 0, 0))
VY = Vector((0, 1, 0))
VZ = Vector((0, 0, 1))
TAU = 2 * math.pi
S = math.sin
C = math.cos
QUADROS = {"idle": 4, "andar": 4, "aviso": 3, "ataque": 3, "dano": 2, "morte": 5}
TUNE = dict(ne_yaw=-50.0, swing=26.0, lev=34.0, joelho=24.0, key_amp=50.0)
LEGS = ("E1", "E2", "E3", "E4", "D1", "D2", "D3", "D4")


def _transl(arm, nome, v):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    pb.matrix = AW.inverted() @ (Matrix.Translation(Vector(v)) @ (AW @ pb.matrix))
    bpy.context.view_layer.update()


def g(arm, nome, eixo, graus):
    if graus and nome in arm.pose.bones:
        P.gira(arm, nome, eixo, graus)


def perna(arm, p, frente=0.0, lev=0.0, joelho=0.0):
    """frente: graus (+ = pe vai para frente); lev: graus (+ = pe sobe); joelho: dobra a tibia (+ = fecha para cima)."""
    lado = 1.0 if p[0] == "E" else -1.0
    c, t = "Coxa_" + p, "Tibia_" + p
    g(arm, c, VZ, -lado * frente)
    g(arm, c, VY, -lado * lev)
    g(arm, t, VY, -lado * joelho)


def pose(arm, bob=0.0, sx=0.0, sy=0.0, pitch=0.0, roll=0.0, yaw=0.0, chave=0.0, mand=0.0,
         pernas=None, mand_e=None, mand_d=None):
    P.zera(arm)
    if bob or sx or sy:
        _transl(arm, "Corpo", (sx, sy, bob))
    if roll:
        g(arm, "Corpo", VY, roll)
    if pitch:
        g(arm, "Corpo", VX, pitch)
    if yaw:
        g(arm, "Corpo", VZ, yaw)
    if chave:
        g(arm, "Chave", VZ, chave)
    g(arm, "MandE", VZ, mand if mand_e is None else mand_e)
    g(arm, "MandD", VZ, -mand if mand_d is None else mand_d)
    for p, kw in (pernas or {}).items():
        perna(arm, p, **kw)
    bpy.context.view_layer.update()


def p_idle(k, n):
    t = k / n
    pn = {}
    for i, p in enumerate(LEGS):
        pn[p] = dict(frente=2.0 * S(TAU * t + i * 1.1), lev=1.5 * max(0.0, S(TAU * t + i * 0.9)), joelho=0.0)
    return dict(bob=0.006 * S(TAU * t), pitch=1.6 * S(TAU * t + 0.8), roll=1.2 * S(TAU * t + 1.7), yaw=2.0 * S(TAU * t + 0.4),
                mand=3.0 + 2.5 * S(TAU * t + 1.0), pernas=pn)


def _tripe(u, grupo_a):
    """u em [0,1). Devolve (frente, lev) da pata: apoio = pe vai de +F a -F; balanco = sobe e volta de -F a +F."""
    F, L = TUNE["swing"], TUNE["lev"]
    uu = u if grupo_a else (u + 0.5) % 1.0
    if uu < 0.5:
        return F * (1.0 - 4.0 * uu), 0.0
    s = (uu - 0.5) * 2.0
    return -F + 2.0 * F * s, L * S(math.pi * s)


def p_andar(k, n):
    u = (k + 0.5) / n
    pn = {}
    for p in LEGS:
        a = p in ("E1", "D2", "E3", "D4")
        f, lv = _tripe(u, a)
        pn[p] = dict(frente=f, lev=lv, joelho=0.7 * lv)
    return dict(bob=0.012 * abs(S(TAU * u * 2.0)) - 0.006, pitch=1.0 * C(TAU * u * 2.0), roll=3.0 * S(TAU * u), yaw=4.0 * S(TAU * u),
                mand=2.0, pernas=pn)


def p_aviso(k, n):
    if n == 4:   # guia 2D: 4 quadros (abaixa e recua, ergue as patas da frente, patas no alto + mandibulas abrindo, trava)
        seq4 = [
            dict(bob=-0.020, sy=0.030, pitch=9.0, mand=6.0, pernas={"E1": dict(frente=-6, lev=0), "D1": dict(frente=-6, lev=0)}),
            dict(bob=-0.014, sy=0.026, pitch=2.0, mand=10.0, pernas={"E1": dict(frente=4, lev=18, joelho=10), "D1": dict(frente=4, lev=18, joelho=10)}),
            dict(bob=-0.008, sy=0.020, pitch=-4.0, mand=18.0, pernas={"E1": dict(frente=10, lev=34, joelho=20), "D1": dict(frente=10, lev=34, joelho=20)}),
            dict(bob=0.004, sy=0.012, pitch=-8.0, mand=34.0, pernas={"E1": dict(frente=14, lev=46, joelho=26), "D1": dict(frente=14, lev=46, joelho=26),
                                                                   "E2": dict(frente=-4, lev=0), "D2": dict(frente=-4, lev=0)}),
        ]
        return dict(seq4[k])
    # q0: abaixa a frente e recua; q1: ergue as patas da frente; q2 (trava): mandibulas abertas, patas da frente no alto
    seq = [
        dict(bob=-0.020, sy=0.030, pitch=9.0, mand=6.0, pernas={"E1": dict(frente=-6, lev=0), "D1": dict(frente=-6, lev=0)}),
        dict(bob=-0.008, sy=0.020, pitch=-4.0, mand=14.0, pernas={"E1": dict(frente=10, lev=34, joelho=20), "D1": dict(frente=10, lev=34, joelho=20)}),
        dict(bob=0.004, sy=0.012, pitch=-8.0, mand=34.0, pernas={"E1": dict(frente=14, lev=46, joelho=26), "D1": dict(frente=14, lev=46, joelho=26),
                                                               "E2": dict(frente=-4, lev=0), "D2": dict(frente=-4, lev=0)}),
    ]
    return dict(seq[k])


def p_ataque(k, n):
    if n == 6:   # guia 2D: 2 preparo (agacha, recua, abre as mandibulas), 2 bote, 2 recuperacao
        pr = {"E1": dict(frente=-8, lev=18, joelho=12), "D1": dict(frente=-8, lev=18, joelho=12)}
        seq6 = [
            dict(bob=-0.020, sy=0.040, pitch=8.0, mand=24.0, pernas=pr),
            dict(bob=-0.026, sy=0.055, pitch=11.0, mand=34.0, pernas={"E1": dict(frente=-10, lev=26, joelho=18), "D1": dict(frente=-10, lev=26, joelho=18),
                                                                     "E2": dict(frente=-6), "D2": dict(frente=-6)}),
            dict(bob=-0.012, sy=-0.050, pitch=6.0, mand=26.0, pernas={"E1": dict(frente=20, lev=14), "D1": dict(frente=20, lev=14), "E2": dict(frente=12), "D2": dict(frente=12),
                                                                     "E3": dict(frente=-2), "D3": dict(frente=-2), "E4": dict(frente=-10), "D4": dict(frente=-10)}),
            dict(bob=-0.012, sy=-0.110, pitch=7.0, mand=8.0, pernas={"E1": dict(frente=26, lev=10, joelho=0), "D1": dict(frente=26, lev=10, joelho=0),
                                                                    "E2": dict(frente=14), "D2": dict(frente=14), "E3": dict(frente=-4), "D3": dict(frente=-4), "E4": dict(frente=-14), "D4": dict(frente=-14)}),
            dict(bob=-0.006, sy=-0.050, pitch=3.0, mand=20.0, pernas={"E1": dict(frente=14, lev=6), "D1": dict(frente=14, lev=6)}),
            dict(bob=0.0, sy=-0.010, pitch=-2.0, mand=12.0, pernas={}),
        ]
        return dict(seq6[k])
    seq = [  # q0 = bote (vermelho nas pontas, mandibulas fechando a frente)
        dict(bob=-0.012, sy=-0.110, pitch=7.0, mand=8.0, pernas={"E1": dict(frente=26, lev=10, joelho=0), "D1": dict(frente=26, lev=10, joelho=0),
                                                                 "E2": dict(frente=14), "D2": dict(frente=14), "E3": dict(frente=-4), "D3": dict(frente=-4), "E4": dict(frente=-14), "D4": dict(frente=-14)}),
        dict(bob=-0.006, sy=-0.050, pitch=3.0, mand=20.0, pernas={"E1": dict(frente=14, lev=6), "D1": dict(frente=14, lev=6)}),
        dict(bob=0.0, sy=-0.010, pitch=-2.0, mand=12.0, pernas={}),
    ]
    return dict(seq[k])


def p_dano(k, n):
    seq = [
        dict(bob=0.020, sy=0.040, pitch=-16.0, roll=22.0, yaw=-8.0, mand=28.0,
             pernas={p: dict(frente=(10 if i % 2 else -10), lev=22, joelho=10) for i, p in enumerate(LEGS)}),
        dict(bob=0.008, sy=0.020, pitch=-6.0, roll=8.0, yaw=-3.0, mand=14.0,
             pernas={p: dict(frente=(4 if i % 2 else -4), lev=8) for i, p in enumerate(LEGS)}),
    ]
    return dict(seq[k])


def p_morte(k, n):
    if n == 6:   # guia 2D: 6 quadros, cai de lado e encolhe as patas
        def pn6(f, lv, jo):
            return {p: dict(frente=(f if i % 2 else -f), lev=lv, joelho=jo) for i, p in enumerate(LEGS)}
        seq6 = [
            dict(bob=0.010, pitch=-5.0, roll=-14.0, mand=28.0, pernas=pn6(6, 14, 4)),
            dict(bob=0.016, pitch=-5.0, roll=-30.0, mand=32.0, pernas=pn6(8, 26, 10)),
            dict(bob=0.020, pitch=-4.0, roll=-46.0, mand=36.0, pernas=pn6(12, 38, 20)),
            dict(bob=0.0, pitch=-2.0, roll=-62.0, sy=0.02, mand=30.0, pernas=pn6(8, 52, 40)),
            dict(bob=0.0, pitch=0.0, roll=-72.0, sy=0.03, mand=18.0, pernas=pn6(4, 60, 58)),
            dict(bob=0.0, pitch=3.0, roll=-76.0, sy=0.035, mand=6.0, pernas=pn6(0, 66, 74)),
        ]
        return dict(seq6[k])

    # cai de lado (para longe da camera: roll negativo, barriga fica escondida), patas encolhem para cima; o ultimo quadro difere do anterior
    def pn(f, lv, jo):
        return {p: dict(frente=(f if i % 2 else -f), lev=lv, joelho=jo) for i, p in enumerate(LEGS)}
    seq = [
        dict(bob=0.010, pitch=-6.0, roll=-22.0, mand=30.0, pernas=pn(8, 22, 8)),
        dict(bob=0.020, pitch=-4.0, roll=-46.0, mand=36.0, pernas=pn(12, 38, 20)),
        dict(bob=0.0, pitch=-2.0, roll=-64.0, sy=0.02, mand=30.0, pernas=pn(8, 52, 40)),
        dict(bob=0.0, pitch=0.0, roll=-72.0, sy=0.03, mand=18.0, pernas=pn(4, 60, 58)),
        dict(bob=0.0, pitch=3.0, roll=-76.0, sy=0.035, mand=6.0, pernas=pn(0, 66, 74)),
    ]
    return dict(seq[k])


ANIMS = {"idle": p_idle, "andar": p_andar, "aviso": p_aviso, "ataque": p_ataque, "dano": p_dano, "morte": p_morte}
# oscilacao da chave em torno de KEY_FACE (nunca de perfil); a chave para no fim da morte
KEY_OSC = {"idle": [-40, 0, 40, 0], "andar": [-50, -10, 50, 10], "aviso": [-30, 0, 30], "ataque": [0, 25, -25],
           "dano": [30, -30], "morte": [-30, 40, -20, 10, 10]}
KEY_FACE = {"se": -45.0, "ne": 45.0}


def params(anim, k, n=None, d="se"):
    n = n or QUADROS[anim]
    p = dict(ANIMS[anim](k, n))
    ko = KEY_OSC[anim]
    if len(ko) != n:   # n diferente do jogo (guias 2D): interpola a oscilacao da chave
        t = k * (len(ko) - 1) / max(1, n - 1)
        i0 = int(t); i1 = min(i0 + 1, len(ko) - 1)
        kok = ko[i0] + (ko[i1] - ko[i0]) * (t - i0)
    else:
        kok = ko[k]
    p["chave"] = KEY_FACE.get(d, 0.0) + kok
    if d == "ne" and anim in ("aviso", "ataque"):
        p["yaw"] = p.get("yaw", 0.0) + TUNE.get("ne_yaw", -35.0)   # no ne a cabeca fica atras do casco: vira o bicho para a camera
    return p


def chao(anim, k):
    return "tudo" if (anim == "morte" and k >= 1) else "pes"


def aplica(arm, anim, k, n=None, d="se"):
    pose(arm, **params(anim, k, n, d))
