# -*- coding: utf-8 -*-
"""mede_poses2.py - poses de esforco do rig v2 (Braco_D + Pendulo, Braco_E + CuboLaminas), folga exata e poses_def2.json"""
import json, math
import numpy as np
from scipy.spatial import cKDTree
from rigmath import Rig
rg = Rig("mesh_rig2.npz", "partes2.json"); OSS = {o["nome"]: o for o in rg.OSSOS}
LIM = 6.0 / 180
def lam_ang(n):
    o = OSS[n]; v = np.array(o["cauda"]) - np.array(o["cabeca"]); return math.degrees(math.atan2(v[2], v[1]))
rx_h = -90.0 - lam_ang("Lamina_hora"); rx_m = -90.0 - lam_ang("Lamina_minuto")
def fg(spec): return rg.folga(rg.compose(spec))[0]
def extra_fora(sg, base=None):
    for e in range(0, 90):
        sp = {"Pendulo": [("X", -e), ("Y", sg * 90)]}
        if fg(sp) >= LIM + 0.001: return e
    return 90
EF, ET = extra_fora(-1), extra_fora(+1)
def varre(osso, ax, sg, extra=None):
    lim = 0
    for g in range(0, 181):
        sp = {osso: [(ax, sg * g)]}
        if extra: sp.update(extra(g))
        if fg(sp) < LIM: break
        lim = g
    return lim
lim_pend = {"frente (Y-)": varre("Pendulo", "Y", -1), "tras (Y+)": varre("Pendulo", "Y", +1), "fora (X-)": varre("Pendulo", "X", -1), "dentro (X+)": varre("Pendulo", "X", +1)}
# braco D inteiro (pendulo acompanha rigido) e com a haste pendurada (compensada)
lim_braco = {"frente (Y-)": varre("Braco_D", "Y", -1), "tras (Y+)": varre("Braco_D", "Y", +1), "fora (X-)": varre("Braco_D", "X", -1), "dentro (X+)": varre("Braco_D", "X", +1)}
print("limites Pendulo", lim_pend, "| Braco_D com haste rigida", lim_braco, "| abertura extra +-90", EF, ET)
FECH = {"Lamina_hora": [("X", rx_h - 3)], "Lamina_minuto": [("X", rx_m + 3)]}
PERNAS_ESTOCADA = {"Tronco": [("Y", +18)], "Coxa_D": [("Y", -40)], "Canela_D": [("Y", +45)], "Pe_D": [("Y", -5)],
                   "Coxa_E": [("Y", +25)], "Canela_E": [("Y", +20)], "Pe_E": [("Y", -45)]}
POSES = {
 "00_repouso": {},
 "01_pendulo_balanca_frente_90_braco_parado": {"Pendulo": [("Y", -90)]},
 "01b_pendulo_balanca_frente_90_com_abertura_%d" % EF: {"Pendulo": [("X", -EF), ("Y", -90)]},
 "02_pendulo_balanca_tras_90_braco_parado": {"Pendulo": [("Y", +90)]},
 "02b_pendulo_balanca_tras_90_com_abertura_%d" % ET: {"Pendulo": [("X", -ET), ("Y", +90)]},
 "03_braco_D_aponta_frente_70_haste_pendurada": {"Braco_D": [("Y", -70)], "Pendulo": [("Y", +70)]},
 "04_braco_D_frente_70_haste_balanca_atras_10": {"Braco_D": [("Y", -70)], "Pendulo": [("Y", +80)]},
 "05_braco_D_fora_50_haste_pendurada": {"Braco_D": [("X", -50)], "Pendulo": [("X", +50)]},
 "06_laminas_abertas": {"Lamina_hora": [("X", -22)], "Lamina_minuto": [("X", +20)]},
 "07_laminas_fechadas": FECH,
 "08_estocada_com_punho": dict(PERNAS_ESTOCADA, Braco_E=[("Y", -55)], CuboLaminas=[("Y", -35)], **FECH),
 "09a_varredura_laminas_inicio": dict({"Braco_E": [("Y", -75), ("Z", +35)], "CuboLaminas": [("Y", -15)], "Lamina_hora": [("X", -22)], "Lamina_minuto": [("X", +20)]}),
 "09b_varredura_laminas_meio": dict({"Braco_E": [("Y", -75), ("Z", 0)], "CuboLaminas": [("Y", -15)], "Lamina_hora": [("X", -22)], "Lamina_minuto": [("X", +20)]}),
 "09c_varredura_laminas_fim": dict({"Braco_E": [("Y", -75), ("Z", -30)], "CuboLaminas": [("Y", -15)], "Lamina_hora": [("X", -22)], "Lamina_minuto": [("X", +20)]}),
 "10_cabeca_+40": {"Cabeca": [("Z", +40)]},
 "11_cabeca_-40": {"Cabeca": [("Z", -40)]},
 "12_agachado": {"Tronco": [("Y", +20)], "Coxa_E": [("Y", -55)], "Canela_E": [("Y", +70)], "Pe_E": [("Y", -15)],
     "Coxa_D": [("Y", -55)], "Canela_D": [("Y", +70)], "Pe_D": [("Y", -15)], "Braco_D": [("Y", -15)], "Pendulo": [("Y", +15)], "Braco_E": [("Y", -15)]},
 "13_passo": {"Coxa_D": [("Y", -35)], "Canela_D": [("Y", +10)], "Pe_D": [("Y", +25)], "Coxa_E": [("Y", +20)], "Canela_E": [("Y", +25)],
     "Pe_E": [("Y", -45)], "Bacia": [("Z", +6)], "Tronco": [("Z", -10)], "Braco_D": [("Y", +25)], "Pendulo": [("Y", -10)], "Braco_E": [("Y", -25)]},
 "14_chave_giro_90": {"Chave": [("Y", 90)]},
 "15_esforco_haste_atras_tronco_torcido": {"Tronco": [("Z", +25), ("Y", +12)], "Braco_D": [("Y", +20)], "Pendulo": [("X", -10), ("Y", +60)], "Braco_E": [("Y", -35)], "Cabeca": [("Z", -25)]},
}
# folga das laminas contra o corpo (informativa): vertices das duas laminas x tudo que nao e braco E/cubo/laminas
iL = [rg.PARTES.index(n) for n in ("Lamina_hora", "Lamina_minuto")]
lam = np.where(np.isin(rg.vpart, iL))[0]
nao = np.where(~np.isin(rg.vpart, iL + [rg.PARTES.index("Braco_E"), rg.PARTES.index("CuboLaminas")]))[0]
def folga_laminas(Mb):
    W = rg.verts(Mb); d, j = cKDTree(W[nao]).query(W[lam]); k = d.argmin(); return float(d[k]), rg.PARTES[rg.vpart[nao[j[k]]]]
res = {}
for n, sp in POSES.items():
    Mb, dz = rg.ground(sp); f, c = rg.folga(Mb); fl, cl = folga_laminas(Mb)
    res[n] = dict(giros=sp, dz_chao=round(dz, 4), folga=round(f, 4), folga_cm_a_1m80=round(f * 180, 1), mais_perto=c,
                  laminas_cm_a_1m80=round(fl * 180, 1), laminas_mais_perto=cl)
    print("%-52s haste %.1f cm (%s) | laminas %.1f cm (%s)" % (n, f * 180, c, fl * 180, cl))
json.dump(dict(poses=res, limites_6cm_pendulo=lim_pend, limites_6cm_braco_D_haste_rigida=lim_braco, abertura_extra=dict(frente=EF, tras=ET)), open("poses_def2.json", "w"), indent=1, ensure_ascii=False)
