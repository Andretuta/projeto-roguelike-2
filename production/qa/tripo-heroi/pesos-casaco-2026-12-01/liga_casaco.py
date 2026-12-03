# -*- coding: utf-8 -*-
"""liga_casaco.py - liga restricoes direcionais nos 6 ossos de casaco do heroi.

Uso (dentro do Blender, logo apos importar o GLB consertado):
    import sys
    sys.path.insert(0, r"C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/production/qa/tripo-heroi/pesos-casaco-2026-12-01")
    from liga_casaco import liga_ossos_casaco
    liga_ossos_casaco(arm)

Seguro para qualquer armadura: se os 6 ossos Coat_* nao existirem, nao faz nada
e devolve 0. Pode ser chamado mais de uma vez sem duplicar restricoes.
"""
import math

OSSOS_CASACO = (
    "Coat_FL", "Coat_L", "Coat_BL",
    "Coat_FR", "Coat_R", "Coat_BR",
)

# Especificacao por painel:
# (osso_casaco, coxa_fonte, razao_frente_z, razao_tras_z, abre_frente_graus, abre_tras_graus, abducao_x, sinal_lado)
# Nos eixos locais de L_Thigh / R_Thigh do Tripo:
#   - local Z < 0: coxa vai para a FRENTE (+X mundo)
#   - local Z > 0: coxa vai para TRAS (-X mundo)
#   - local X > 0: abre para a ESQUERDA (+Y mundo); local X < 0: abre para a DIREITA (-Y mundo)
_SPECS = (
    ("Coat_FL", "L_Thigh", 1.02, 0.22, 10.0,  2.0, 0.70, +1.0),
    ("Coat_L",  "L_Thigh", 0.85, 0.78, 12.0, 10.0, 0.80, +1.0),
    ("Coat_BL", "L_Thigh", 0.35, 1.05,  4.0, 10.0, 0.70, +1.0),
    ("Coat_FR", "R_Thigh", 1.02, 0.22, 10.0,  2.0, 0.70, -1.0),
    ("Coat_R",  "R_Thigh", 0.85, 0.78, 12.0, 10.0, 0.80, -1.0),
    ("Coat_BR", "R_Thigh", 0.35, 1.05,  4.0, 10.0, 0.70, -1.0),
)


def liga_ossos_casaco(arm) -> int:
    """Anexa restricoes nativas TRANSFORM (LOCAL -> LOCAL) nos 6 ossos Coat_*."""
    if arm is None or getattr(arm, "type", None) != "ARMATURE":
        return 0
    pbones = arm.pose.bones
    ligados = 0
    for bname, src, fwd_r, bwd_r, fwd_fl, bwd_fl, abd_r, sgn in _SPECS:
        if bname not in pbones or src not in pbones:
            continue
        pb = pbones[bname]
        for c in list(pb.constraints):
            if c.name.startswith("casaco_"):
                pb.constraints.remove(c)

        # 1) Coxa avancando para a frente (Z local em [-100 deg, 0])
        c_fwd = pb.constraints.new("TRANSFORM")
        c_fwd.name = "casaco_frente"
        c_fwd.target = arm
        c_fwd.subtarget = src
        c_fwd.owner_space = "LOCAL"
        c_fwd.target_space = "LOCAL"
        c_fwd.map_from = "ROTATION"
        c_fwd.map_to = "ROTATION"
        c_fwd.use_motion_extrapolate = False
        c_fwd.from_min_z_rot = math.radians(-100.0)
        c_fwd.from_max_z_rot = 0.0
        c_fwd.map_to_z_from = "Z"
        c_fwd.to_min_z_rot = math.radians(-100.0 * fwd_r)
        c_fwd.to_max_z_rot = 0.0
        c_fwd.map_to_x_from = "Z"
        c_fwd.to_min_x_rot = math.radians(sgn * fwd_fl)
        c_fwd.to_max_x_rot = 0.0
        c_fwd.mix_mode_rot = "ADD"

        # 2) Coxa recuando para tras (Z local em [0, +80 deg])
        c_bwd = pb.constraints.new("TRANSFORM")
        c_bwd.name = "casaco_tras"
        c_bwd.target = arm
        c_bwd.subtarget = src
        c_bwd.owner_space = "LOCAL"
        c_bwd.target_space = "LOCAL"
        c_bwd.map_from = "ROTATION"
        c_bwd.map_to = "ROTATION"
        c_bwd.use_motion_extrapolate = False
        c_bwd.from_min_z_rot = 0.0
        c_bwd.from_max_z_rot = math.radians(80.0)
        c_bwd.map_to_z_from = "Z"
        c_bwd.to_min_z_rot = 0.0
        c_bwd.to_max_z_rot = math.radians(80.0 * bwd_r)
        c_bwd.map_to_x_from = "Z"
        c_bwd.to_min_x_rot = 0.0
        c_bwd.to_max_x_rot = math.radians(sgn * bwd_fl)
        c_bwd.mix_mode_rot = "ADD"

        # 3) Abertura lateral (abducao) da coxa -> aba abre para fora, nunca entra na outra perna
        c_abd = pb.constraints.new("TRANSFORM")
        c_abd.name = "casaco_abducao"
        c_abd.target = arm
        c_abd.subtarget = src
        c_abd.owner_space = "LOCAL"
        c_abd.target_space = "LOCAL"
        c_abd.map_from = "ROTATION"
        c_abd.map_to = "ROTATION"
        c_abd.use_motion_extrapolate = False
        c_abd.map_to_x_from = "X"
        if sgn > 0:
            c_abd.from_min_x_rot = 0.0
            c_abd.from_max_x_rot = math.radians(70.0)
            c_abd.to_min_x_rot = 0.0
            c_abd.to_max_x_rot = math.radians(70.0 * abd_r)
        else:
            c_abd.from_min_x_rot = math.radians(-70.0)
            c_abd.from_max_x_rot = 0.0
            c_abd.to_min_x_rot = math.radians(-70.0 * abd_r)
            c_abd.to_max_x_rot = 0.0
        c_abd.mix_mode_rot = "ADD"

        ligados += 1
    return ligados
