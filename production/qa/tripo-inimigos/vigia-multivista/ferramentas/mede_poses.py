# -*- coding: utf-8 -*-
"""mede_poses.py - define as poses de esforco, mede a folga haste+lente x corpo (exata, KD-tree em todos os vertices) e grava poses_def.json"""
import json, sys, os
import numpy as np
from rigmath import Rig
rg = Rig(); OSS = {o["nome"]: o for o in rg.OSSOS}
LIM = 6.0 / 180   # 6 cm numa figura de 1,80 m, em unidades de altura 1,0
import math
def lam_ang(n):
    o = OSS[n]; v = np.array(o["cauda"]) - np.array(o["cabeca"]); return math.degrees(math.atan2(v[2], v[1]))
rx_h = -90.0 - lam_ang("Lamina_hora"); rx_m = -90.0 - lam_ang("Lamina_minuto")
def folga_so_pendulo(spec):
    return rg.folga(rg.compose(spec))[0]
def extra_fora(sinal):
    for e in range(0, 90):
        if folga_so_pendulo({"Pendulo": [("X", -e), ("Y", sinal * 90)]}) >= LIM + 0.001: return e
    return 90
EF, ET = extra_fora(-1), extra_fora(+1)
print("abertura extra para balanco 90 com folga >= 6 cm: frente", EF, "tras", ET)
def varre(ax, sg):
    lim = 0
    for g in range(0, 181):
        if folga_so_pendulo({"Pendulo": [(ax, sg * g)]}) < LIM: break
        lim = g
    return lim
lim = {"frente (Ry-)": varre("Y", -1), "tras (Ry+)": varre("Y", +1), "fora (Rx-)": varre("X", -1), "dentro (Rx+)": varre("X", +1)}
print("limites do pendulo com folga >= 6 cm (a partir do repouso):", lim)
POSES = {
 "00_repouso": {},
 "01_pendulo_frente_90_puro": {"Pendulo": [("Y", -90)]},
 "01b_pendulo_frente_90_com_abertura_%d" % EF: {"Pendulo": [("X", -EF), ("Y", -90)]},
 "02_pendulo_tras_90_puro": {"Pendulo": [("Y", +90)]},
 "02b_pendulo_tras_90_com_abertura_%d" % ET: {"Pendulo": [("X", -ET), ("Y", +90)]},
 "03_pendulo_fora_45": {"Pendulo": [("X", -45)]},
 "04_pendulo_dentro_20": {"Pendulo": [("X", +20)]},
 "05_laminas_abertas": {"Lamina_hora": [("X", -22)], "Lamina_minuto": [("X", +20)]},
 "06_laminas_fechadas": {"Lamina_hora": [("X", rx_h - 3)], "Lamina_minuto": [("X", rx_m + 3)]},
 "07_estocada_cubo_frente_75": {"CuboLaminas": [("Y", -75)], "Lamina_hora": [("X", rx_h - 3)], "Lamina_minuto": [("X", rx_m + 3)],
     "Tronco": [("Y", +18)], "Coxa_D": [("Y", -40)], "Canela_D": [("Y", +45)], "Pe_D": [("Y", -5)],
     "Coxa_E": [("Y", +25)], "Canela_E": [("Y", +20)], "Pe_E": [("Y", -45)]},
 "08_cabeca_+40": {"Cabeca": [("Z", +40)]},
 "09_cabeca_-40": {"Cabeca": [("Z", -40)]},
 "10_agachado": {"Tronco": [("Y", +20)], "Coxa_E": [("Y", -55)], "Canela_E": [("Y", +95)], "Pe_E": [("Y", -40)],
     "Coxa_D": [("Y", -55)], "Canela_D": [("Y", +95)], "Pe_D": [("Y", -40)], "Pendulo": [("Y", -15)], "CuboLaminas": [("Y", -15)]},
 "11_passo": {"Coxa_D": [("Y", -35)], "Canela_D": [("Y", +10)], "Pe_D": [("Y", +25)], "Coxa_E": [("Y", +20)], "Canela_E": [("Y", +25)],
     "Pe_E": [("Y", -45)], "Bacia": [("Z", +6)], "Tronco": [("Z", -10)], "Pendulo": [("Y", +25)], "CuboLaminas": [("Y", -25)]},
 "12_chave_giro_90": {"Chave": [("Y", 90)]},
 "13_esforco_pendulo_tras_tronco_torcido": {"Tronco": [("Z", +25), ("Y", +12)], "Pendulo": [("X", -10), ("Y", +70)], "CuboLaminas": [("Y", -35)], "Cabeca": [("Z", -25)]},
}
res = {}
for n, sp in POSES.items():
    Mb, dz = rg.ground(sp); f, c = rg.folga(Mb)
    res[n] = dict(giros=sp, dz_chao=round(dz, 4), folga=round(f, 4), folga_cm_a_1m80=round(f * 180, 1), mais_perto=c)
    print("%-44s folga %.1f cm (%s)" % (n, f * 180, c))
json.dump(dict(poses=res, limites_6cm=lim, abertura_extra=dict(frente=EF, tras=ET)), open("poses_def.json", "w"), indent=1, ensure_ascii=False)
