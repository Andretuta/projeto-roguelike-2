"""Bancada: lote 12 do heroi (especial, dano, morte; se/ne): folha bruta -> limpa + traco engrossado -> tira 256.
Uso: python -I heroi_lote12.py <pasta_saida>   (le brutos-ilustrador; precisa de acabamento.py, corrida_poses.py e heroi_folha.py na mesma pasta; depois tools/arte_conserta.py personagem + tools/arte_qc.py)"""
import os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from acabamento import clean_alpha, dehalo
from corrida_poses import thicken
B = "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/assets/art/concept/brutos-ilustrador/"
O = sys.argv[1] if len(sys.argv) > 1 else "heroi-lote12/v3/"
O = O if O.endswith("/") else O + "/"
os.makedirs(O, exist_ok=True)
# nome: (fileiras, colunas, escala, fps, sem_pulo)
S = {"especial_se": (2, 3, .380, 12, 1), "especial_ne": (2, 3, .381, 12, 1), "dano_se": (1, 3, .3126, 8, 1),
     "dano_ne": (1, 3, .3086, 8, 1), "morte_se": (2, 4, .424, 8, 0), "morte_ne": (2, 4, .4335, 8, 0)}
for n, (r, c, f, fps, sp) in S.items():
    im = dehalo(clean_alpha(Image.open(B + "char_heroi_%s_r1.png" % n).convert("RGBA"), 60, 235))
    im = thicken(im, 1)   # r=1: 2 px no quadro 256 (varredura de 02/12: r=0 deixa 1 px, r>=2 engrossa 4 a 6 px)
    limpo = O + "%s_limpo.png" % n
    im.save(limpo)
    cmd = [sys.executable, "-I", os.path.dirname(os.path.abspath(__file__)) + "/heroi_folha.py", limpo, str(r), str(c),
           O + "char_heroi_%s_256.png" % n, "--escala", str(f), "--fps", str(fps), "--prefixo", O + "prev_" + n]
    if sp:
        cmd.append("--sem-pulo")
    out = subprocess.run(cmd, capture_output=True, text=True).stdout
    print(n, [l for l in out.splitlines() if "CORTADO" in l or l.startswith("tira")])
