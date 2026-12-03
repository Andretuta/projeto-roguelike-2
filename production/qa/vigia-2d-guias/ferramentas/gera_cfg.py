import json
U1 = r"E:\TIMERUSH-rascunhos-inimigos\vigia-guia\ual1.json"
U2 = r"E:\TIMERUSH-rascunhos-inimigos\vigia-guia\ual2.json"
A = {
 "g_parado":       dict(file=U1, clip="Idle_Loop", frames=[0, 15, 30, 45], in_place="media", amortece=0.5),
 "g_andar_formal": dict(file=U1, clip="Walk_Formal_Loop", frames=[0, 4, 8, 12, 16, 20, 24, 28], in_place="media"),
 "g_andar_zumbi":  dict(file=U2, clip="Zombie_Walk_Fwd_Loop", frames=[0, 4, 8, 12, 16, 20, 24, 28], in_place="media"),
 "g_aviso_a":      dict(file=U2, clip="Sword_Heavy_Combo", frames=[0, 3, 6, 9], mirror=True),
 "g_golpe_a":      dict(file=U2, clip="Sword_Heavy_Combo", frames=[10, 12, 14, 16, 19, 22], mirror=True, ref=None),
 "g_golpe_b":      dict(file=U2, clip="Melee_Hook", frames=[0, 2, 4, 6, 8, 10, 11]),
 "g_golpe_b_rec":  dict(file=U2, clip="Melee_Hook_Rec", frames=[0, 4, 8, 14]),
 "g_dano":         dict(file=U2, clip="Hit_Knockback", frames=[0, 4, 8, 12, 16, 20]),
 "g_morte":        dict(file=U1, clip="Death01", frames=[0, 6, 12, 18, 24, 30, 36, 44, 50, 57], chao_tudo=[3, 4, 5, 6, 7, 8, 9]),
}
for a in A.values():
    a.pop("ref", None)
json.dump({"anims": A}, open("prova-1/guia_cfg.json", "w"), indent=1)
print(len(A), "animacoes")
