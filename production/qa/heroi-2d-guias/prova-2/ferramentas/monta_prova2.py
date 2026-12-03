# monta_prova2.py - monta as folhas da prova-2 (folha com marcas + quadros limpos + JSON) a partir dos renders 4x.
# uso: python -I monta_prova2.py <anim_render> [<anim_render> ...]   ex.: gjog gsprint
import sys, subprocess, os
ROOT = "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/production/qa/heroi-2d-guias/prova-2"
GF = "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/production/qa/heroi-2d-guias/ferramentas/guia_folha.py"
RENDER = "E:/TIMERUSH-rascunhos-anim3d/guias/prova2/render"
VISTAS = [("s", "s"), ("se", "se"), ("e", "l"), ("ne", "ne"), ("norte", "n")]
# render: (pasta de saida, quadros, colunas, linhas, ciclo, posicoes de impacto (0-based))
CFG = {
    "gidle":   ("idle_sword_idle", 6, 3, 2, 1, []),
    "gjog":    ("corrida_jog", 10, 5, 2, 1, []),
    "gsprint": ("corrida_sprint", 10, 5, 2, 1, []),
    "gata1":   ("ataque1_regular_a", 6, 3, 2, 0, [3]),
    "gata2":   ("ataque2_regular_b", 6, 3, 2, 0, [3]),
    "gata3":   ("ataque3_regular_c", 8, 4, 2, 0, [4]),
    "gbad1":   ("badalada_heavy_combo", 6, 3, 2, 0, [3]),
    "gbad2":   ("badalada_spell_shoot", 6, 3, 2, 0, []),
    "gesq1":   ("esquiva_roll", 6, 3, 2, 0, []),
    "gesq2":   ("esquiva_sword_dash", 6, 3, 2, 0, []),
    "gdano":   ("dano_hit_chest", 3, 3, 2, 0, []),
    "gmorte":  ("morte_death01", 10, 5, 2, 0, []),
}
for a in sys.argv[1:]:
    pasta, n, cols, rows, ciclo, marca = CFG[a]
    od = f"{ROOT}/{pasta}"; os.makedirs(od, exist_ok=True)
    for vr, vn in VISTAS:
        cmd = ["python", "-I", GF, f"{RENDER}/{a}", a, vr, f"{od}/folha_{pasta}_{vn}.png", str(cols), str(rows), ",".join(str(i) for i in range(n)),
               "anel=1", f"ciclo={ciclo}", f"limpos={od}/quadros", f"json={od}/{pasta}_{vn}.json", f"nome={pasta}", f"vista_nome={vn}"]
        if marca: cmd.append("marca=" + ",".join(str(x) for x in marca))
        r = subprocess.run(cmd, capture_output=True, text=True)
        print(a, vn, (r.stdout.strip().splitlines() or [r.stderr.strip()[-200:]])[0][:110])
