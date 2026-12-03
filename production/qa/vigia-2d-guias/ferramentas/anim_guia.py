# -*- coding: utf-8 -*-
"""anim_guia.py - faz o papel de anim_vigia.py para as folhas-guia: poe o Vigia (rig v2) com clipes CC0 da Quaternius (UAL1/UAL2, extraidos por extrai_ual.py).
Retarget por direcao de osso (sem Tripo, sem Mixamo): Bacia/Tronco/Cabeca = rotacao completa (delta do repouso), pernas = mira relativa ao repouso,
bracos = mira absoluta (o Vigia tem o braco-pendulo a direita e o braco das laminas a esquerda). Config em JSON (env VIGIA_GUIA_CFG)."""
import os, json, math
import bpy
from mathutils import Matrix, Vector
import pose_lib as P

CFG = json.load(open(os.environ["VIGIA_GUIA_CFG"], encoding="utf-8"))
QUADROS = {"idle": 1}
for _n, _c in CFG["anims"].items():
    QUADROS[_n] = len(_c["frames"])
TUNE = {}
HIP_SCALE = 0.496   # altura do quadril do Vigia (0,455) / do boneco da Quaternius (0,917)
C = Matrix.Rotation(math.pi / 2, 3, "Z")                         # Quaternius: frente = -Y, esquerda = +X  ->  Vigia: frente = +X, esquerda = +Y
MIR = Matrix(((1, 0, 0), (0, -1, 0), (0, 0, 1)))
_SRC = {}


def _src(arq):
    if arq not in _SRC:
        _SRC[arq] = json.load(open(arq, encoding="utf-8"))
    return _SRC[arq]


def _rot_em(arm, nome, R3, pos_cabeca=None):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    M = AW @ pb.matrix
    c = M.translation.copy()
    new = Matrix.Translation(c) @ R3.to_4x4() @ Matrix.Translation(-c) @ M
    pb.matrix = AW.inverted() @ new
    bpy.context.view_layer.update()


def _delta(arm, nome, R3_delta):
    """gira o osso para a orientacao de repouso (mundo) multiplicada pelo delta pedido."""
    AW = arm.matrix_world
    Rrest = (AW @ arm.data.bones[nome].matrix_local).to_3x3()
    cur = (AW @ arm.pose.bones[nome].matrix).to_3x3()
    _rot_em(arm, nome, (R3_delta @ Rrest) @ cur.inverted())


def _mira(arm, nome, dir_mundo):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    cur = (AW @ pb.tail - AW @ pb.head).normalized()
    q = cur.rotation_difference(dir_mundo.normalized())
    _rot_em(arm, nome, q.to_matrix())


def _ref_xy(cfg_anim, dados):
    """deslocamento horizontal de referencia do quadril: media (andar/idle) ou primeiro quadro (golpes)."""
    if "ref" in cfg_anim:
        return cfg_anim["ref"]
    arq = _src(cfg_anim["file"])
    fr = arq["clips"][cfg_anim["clip"]]["frames"]
    pts = [Vector(fr[str(f)]["pelvis"]["head"]) for f in cfg_anim["frames"]]
    if cfg_anim.get("in_place", "primeiro") == "media":
        ref = sum((p for p in pts), Vector()) / len(pts)
    else:
        ref = pts[0]
    cfg_anim["ref"] = [ref.x, ref.y]
    return cfg_anim["ref"]


def aplica(arm, anim, k, n=None, d="se"):
    P.zera(arm)
    if anim == "idle":
        return
    c = CFG["anims"][anim]
    arq = _src(c["file"])
    rest = arq["rest"]
    dados = arq["clips"][c["clip"]]["frames"][str(c["frames"][k])]
    Cm = (MIR @ C) if c.get("mirror") else C
    Ci = Cm.inverted()
    ref = _ref_xy(c, dados)
    # translacao do quadril: z sobre o repouso, xy sobre a referencia
    dp = Vector(dados["pelvis"]["head"]) - Vector(rest["pelvis"]["head"])
    dxy = Vector((dados["pelvis"]["head"][0] - ref[0], dados["pelvis"]["head"][1] - ref[1], 0.0))
    t = (Cm @ dxy + Cm @ Vector((0, 0, dp.z))) * HIP_SCALE
    pb = arm.pose.bones["Bacia"]
    AW = arm.matrix_world
    pb.matrix = AW.inverted() @ (Matrix.Translation(t) @ (AW @ pb.matrix))
    bpy.context.view_layer.update()

    amort = c.get("amortece", 1.0)   # <1 reduz a inclinacao de bacia/tronco/cabeca (o idle da Quaternius e curvado para a frente)

    def Rdelta(osso):
        R = Cm @ (Matrix(dados[osso]["rot"]) @ Matrix(rest[osso]["rot"]).inverted()) @ Ci
        if amort != 1.0:
            eixo, ang = R.to_quaternion().to_axis_angle()
            R = Matrix.Rotation(ang * amort, 3, eixo)
        return R
    _delta(arm, "Bacia", Rdelta("pelvis"))
    lado_s = {"D": "r", "E": "l"}
    if c.get("mirror"):
        lado_s = {"D": "l", "E": "r"}
    for L in ("D", "E"):
        s = lado_s[L]
        for v, so in ((f"Coxa_{L}", f"thigh_{s}"), (f"Canela_{L}", f"calf_{s}"), (f"Pe_{L}", f"foot_{s}")):
            bv = arm.data.bones[v]
            vr = (AW @ bv.tail_local - AW @ bv.head_local).normalized()
            sr = Cm @ (Vector(rest[so]["tail"]) - Vector(rest[so]["head"]))
            sp = Cm @ (Vector(dados[so]["tail"]) - Vector(dados[so]["head"]))
            q = sr.normalized().rotation_difference(sp.normalized())
            _mira(arm, v, (q @ vr))
    _delta(arm, "Tronco", Rdelta("spine_03"))
    _delta(arm, "Cabeca", Rdelta("Head"))
    # bracos: mira absoluta (D = pendulo, E = laminas)
    for v, so in (("Braco_D", f"upperarm_{lado_s['D']}"), ("Pendulo", f"lowerarm_{lado_s['D']}"),
                  ("Braco_E", f"upperarm_{lado_s['E']}"), ("CuboLaminas", f"lowerarm_{lado_s['E']}")):
        dv = Cm @ (Vector(dados[so]["tail"]) - Vector(dados[so]["head"]))
        _mira(arm, v, dv)
    bpy.context.view_layer.update()


def params(anim, k, n=None, d="se"):
    return {}


def chao(anim, k):
    c = CFG["anims"].get(anim, {})
    return "tudo" if k in c.get("chao_tudo", []) else "pes"


def info_pes(arm, inv, px):
    """posicao no quadro (px do quadro 512, pivo em [256,468]) e altura (z do mundo) das cabecas dos ossos do pe e das pontas."""
    out = {}
    for L in ("D", "E"):
        pb = arm.pose.bones[f"Pe_{L}"]
        AW = arm.matrix_world
        h, t = AW @ pb.head, AW @ pb.tail
        r = {}
        for nm, p in (("tornozelo", h), ("ponta", t)):
            cm = inv @ p
            r[nm] = {"x": round(256 + cm.x / px, 1), "y": round(468 - cm.y / px, 1), "z": round(p.z, 4)}
        out[L] = r
    return out
