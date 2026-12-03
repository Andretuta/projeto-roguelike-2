TAGS = ['descanso','bracos_no_alto','passo_fundo','corrida','torcao_mira']
def pose(arm, tag):
    P.zera(arm)
    if tag == "descanso":
        return
    if tag == "bracos_no_alto":
        for n in ("L_Upperarm", "R_Upperarm"):
            P.gira_ate(arm, n, P.VF, 115, lambda p: p.z)
    elif tag == "passo_fundo":
        P.gira_ate(arm, "L_Thigh", P.VL, 65, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Calf", P.VL, 60, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Thigh", P.VL, 35, lambda p: -p.dot(P.VF))
    elif tag == "corrida":
        P.gira_ate(arm, "L_Thigh", P.VL, 40, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Calf", P.VL, 35, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Thigh", P.VL, 30, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Calf", P.VL, 50, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Upperarm", P.VL, 40, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Upperarm", P.VL, 40, lambda p: -p.dot(P.VF))
    elif tag == "torcao_mira":
        for n in ("Waist", "Spine01", "Spine02"):
            P.gira(arm, n, P.VZ, 22)
        P.gira_ate(arm, "L_Upperarm", P.VL, 80, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Upperarm", P.VF, 35, lambda p: p.z)

