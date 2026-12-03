# -*- coding: utf-8 -*-
"""anim_cordacurta_v3.py - rodada 2 do Corda-Curta (rig v2/v3 de 9 ossos).
Quadros exatos de assets/data/actor_sprites.json: idle 4, andar 4, aviso 4, ataque 4, brecha 3, dano 2, morte 6.
Mudancas da rodada 2 (pedido do chefe):
 - antebraco+garra mais grossos (escala do osso BracoG_L, so ele);
 - lado ne com ajuste proprio (braco aberto para sair da silhueta do corpo, corpo 3/4, pernas afastadas);
 - chave OSCILA em torno da vista de frente (KEY_FACE por direcao, medida no render) em vez de girar 360 graus;
 - aviso com o braco acima da cabeca; ataque q0 com o braco todo estendido para a frente-baixo.
Todos os numeros de ajuste ficam em TUNE (o render aceita t_<nome>=valor)."""
import math
import bpy
from mathutils import Vector, Matrix
import pose_lib as P

S, C = math.sin, math.cos
TAU = 2 * math.pi
VX, VY, VZ = P.VX, P.VY, P.VZ

TUNE = dict(
    sc_x=1.30, sc_y=1.12, sc_z=1.30,          # escala do antebraco+garra (so o osso BracoG_L)
    ne_out=-14.0, ne_fwd=0.0, ne_bob=0.02, ne_out_alto=35.0, ne_fwd_alto=0.0, ne_twist=0.0, ne_perna=0.09, ne_lean=0.0, ne_cot=0.0, ne_tw_alto=-95.0,
    se_out=0.0, se_twist=0.0,
    key_tilt=0.65, idle_fwd=-12.0, idle_out=18.0, idle_cot=12.0,
)
KEY_FACE = {"se": 0.0, "ne": 0.0}  # graus; o render mede e grava aqui antes de posar

# oscilacao da chave (graus em torno da vista de frente): nunca de perfil
KEY_OSC = {
    "idle": [-40, 0, 40, 0],
    "andar": [-50, 0, 50, 0],
    "aviso": [-50, 35, -35, 50],
    "ataque": [0, 28, 0, -28],
    "brecha": [0, 0, 0],
    "dano": [25, -25],
    "morte": [-30, 40, -45, 25, 10, 10],
}


def _transl(arm, nome, v):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    pb.matrix = AW.inverted() @ (Matrix.Translation(Vector(v)) @ (AW @ pb.matrix))
    bpy.context.view_layer.update()


def pose(arm, bob=0.0, shy=0.0, shx=0.0, lean=0.0, roll=0.0, twist=0.0, chave=0.0,
         bg_fwd=0.0, bg_out=0.0, bg_cot=0.0, bg_tw=0.0, bp_fwd=0.0, bp_out=0.0, bp_cot=0.0,
         rs=0.0, rl=0.0, ls=0.0, ll=0.0, root_roll=0.0, perna_x=0.0, esc=1.0):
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
    if TUNE["key_tilt"]:
        pin = (P.ponta(arm, "Chave") - P.cabeca(arm, "Chave")).normalized()
        eixo_t = pin.cross(VZ)
        if eixo_t.length > 1e-5:
            P.gira(arm, "Chave", eixo_t.normalized(), math.degrees(math.acos(max(-1.0, min(1.0, pin.z)))) * TUNE["key_tilt"])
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
    for nome, sw, lf, dx in (("PernaR", rs, rl, perna_x), ("PernaL", ls, ll, -perna_x)):
        if sw:
            P.gira(arm, nome, VX, -sw)
        if lf or dx:
            _transl(arm, nome, (dx, 0, lf))
    if root_roll:
        P.gira(arm, "Root", VY, root_roll)
    # antebraco + garra mais grossos (so o osso do antebraco)
    pb = arm.pose.bones["BracoG_L"]
    pb.scale = (TUNE["sc_x"] * esc, TUNE["sc_y"] * esc, TUNE["sc_z"] * esc)
    bpy.context.view_layer.update()


def p_idle(k, n):
    t = k / n
    return dict(
        bob=0.012 * S(TAU * t),
        lean=1.8 * S(TAU * t + 0.6),
        roll=1.4 * S(TAU * t + 1.5),
        bg_fwd=TUNE["idle_fwd"] + 2.5 * S(TAU * t + 0.9),
        bg_out=TUNE["idle_out"],
        bg_cot=TUNE["idle_cot"] + 2.0 * S(TAU * t),
        bp_fwd=4 + 2.5 * S(TAU * t + 2.0),
        bp_out=2 + 1.5 * S(TAU * t),
    )


def p_andar(k, n):
    t = k / n
    c = C(TAU * t)
    s = S(TAU * t)
    passa = abs(s)
    return dict(
        bob=-0.010 + 0.022 * passa,
        lean=5.0,
        roll=-4.0 * c,
        twist=5.0 * c,
        rs=18 * c, ls=-18 * c,
        rl=(0.024 if s < -0.9 else 0.0),
        ll=(0.024 if s > 0.9 else 0.0),
        bg_fwd=TUNE["idle_fwd"] + 2.0 - 8.0 * c,
        bg_out=TUNE["idle_out"],
        bg_cot=14.0 + 4.0 * passa,
        bp_fwd=6.0 + 10.0 * c,
        bp_out=4.0,
    )


def p_aviso(k, n):
    seq = [
        dict(lean=-3, bob=-0.008, twist=-2, bg_fwd=40, bg_out=8, bg_cot=22, bp_fwd=8, bp_out=4),
        dict(lean=-7, bob=-0.004, twist=-4, bg_fwd=105, bg_out=0, bg_cot=22, bp_fwd=14, bp_out=0),
        dict(lean=-10, bob=0.0, twist=-6, bg_fwd=158, bg_out=-18, bg_cot=8, bp_fwd=18, bp_out=-4, roll=1.5),
        dict(lean=-12, bob=0.005, twist=-8, bg_fwd=172, bg_out=-26, bg_cot=4, bp_fwd=22, bp_out=-6, roll=3.0),
    ]
    return dict(seq[k])


def p_ataque(k, n):
    seq = [
        dict(lean=18, bob=-0.020, shy=0.045, twist=10, bg_fwd=30, bg_out=-4, bg_cot=0, bp_fwd=-14, bp_out=-4, rs=-10, ls=12),
        dict(lean=15, bob=-0.016, shy=0.038, twist=8, bg_fwd=28, bg_out=-3, bg_cot=0, bp_fwd=-8, bp_out=0, rs=-6, ls=8),
        dict(lean=6, bob=-0.006, shy=0.012, twist=4, bg_fwd=24, bg_out=14, bg_cot=8, bp_fwd=0, bp_out=2),
        dict(lean=2, bob=-0.002, shy=0.003, twist=1, bg_fwd=TUNE["idle_fwd"] + 1, bg_out=TUNE["idle_out"], bg_cot=12, bp_fwd=4, bp_out=4),
    ]
    return dict(seq[k])


def p_brecha(k, n):
    t = k / n
    return dict(
        lean=22 + 2.0 * S(TAU * t),
        bob=-0.028 + 0.004 * S(TAU * t + 1.0),
        shy=0.022,
        roll=2.8 * S(TAU * t + 0.5),
        bg_fwd=TUNE["idle_fwd"] - 3 + 1.5 * S(TAU * t),
        bg_out=TUNE["idle_out"] - 2,
        bg_cot=10.0,
        bp_fwd=-6.0,
        bp_out=2.0,
    )


def p_dano(k, n):
    seq = [
        dict(lean=-15, roll=-7, twist=-7, shy=-0.028, bob=-0.006, bg_fwd=28, bg_out=8, bg_cot=22, bp_fwd=22, bp_out=-10),
        dict(lean=-5, roll=-2.5, twist=-2.5, shy=-0.010, bob=-0.002, bg_fwd=18, bg_out=12, bg_cot=16, bp_fwd=10, bp_out=-2),
    ]
    return dict(seq[k])


def p_morte(k, n):
    seq = [
        dict(lean=-12, roll=-6, shy=-0.022, bob=-0.006, bg_fwd=32, bg_out=8, bg_cot=24, bp_fwd=20, bp_out=-10),
        dict(lean=16, roll=10, shy=-0.010, bob=-0.042, bg_fwd=20, bg_out=10, bg_cot=14, bp_fwd=12, bp_out=-8, rs=8, ls=-8),
        dict(lean=36, roll=26, shy=0.010, bob=-0.068, bg_fwd=14, bg_out=6, bg_cot=10, bp_fwd=8, bp_out=-12),
        dict(lean=54, roll=40, shx=-0.015, bob=-0.088, bg_fwd=8, bg_out=-4, bg_cot=6, bp_fwd=6, bp_out=-18),
        dict(lean=66, roll=48, shx=-0.022, bob=-0.098, bg_fwd=4, bg_out=-10, bg_cot=2, bp_fwd=4, bp_out=-24),
        dict(lean=72, roll=52, shx=-0.030, bob=-0.108, bg_fwd=-2, bg_out=-18, bg_cot=-4, bp_fwd=0, bp_out=-32),
    ]
    return dict(seq[k])


ANIMS = {
    "idle": p_idle, "andar": p_andar, "aviso": p_aviso, "ataque": p_ataque,
    "brecha": p_brecha, "dano": p_dano, "morte": p_morte,
}
QUADROS = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 4, "brecha": 3, "dano": 2, "morte": 6}


def params(anim, k, n=None, d="se"):
    n = n or QUADROS[anim]
    p = dict(ANIMS[anim](k, n))
    # ajuste por direcao (aditivo)
    if d == "ne":
        alto = anim == "aviso" and k >= 1
        p["bg_out"] = p.get("bg_out", 0.0) + (TUNE["ne_out_alto"] if alto else TUNE["ne_out"])
        p["bg_fwd"] = p.get("bg_fwd", 0.0) + (TUNE["ne_fwd_alto"] if alto else TUNE["ne_fwd"])
        p["twist"] = p.get("twist", 0.0) + TUNE["ne_twist"]
        if alto:
            p["bg_tw"] = p.get("bg_tw", 0.0) + TUNE["ne_tw_alto"]
        p["lean"] = p.get("lean", 0.0) + TUNE["ne_lean"]
        p["bg_cot"] = p.get("bg_cot", 0.0) + TUNE["ne_cot"]
        if anim not in ("morte",):
            p["perna_x"] = TUNE["ne_perna"]
            p["bob"] = p.get("bob", 0.0) + TUNE["ne_bob"]
    else:
        p["bg_out"] = p.get("bg_out", 0.0) + TUNE["se_out"]
        p["twist"] = p.get("twist", 0.0) + TUNE["se_twist"]
    p["chave"] = KEY_FACE.get(d, 0.0) + KEY_OSC[anim][k]
    return p


def chao(anim, k):
    return "tudo" if (anim == "morte" and k >= 1) else "pes"


def aplica(arm, anim, k, n=None, lean0=None, d="se"):
    p = params(anim, k, n, d)
    if lean0 is not None:
        p["lean"] = p.get("lean", 0.0) + lean0
    pose(arm, **p)






