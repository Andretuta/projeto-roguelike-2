"""Instala uma tira de corrida do herói (qualquer vista) e preenche os dados da vista a partir das solas medidas.
Chefe, 02/12/2026. Versão geral do instala_tira_diag.py: aceita vista que já tem dados (troca a linha) e
mais de um quadro no ar por passo.
Uso: python -I -X utf8 instala_corrida.py <vista> <pasta com a tira, o relevo e o _medidas.json> <passada_px> <rótulo da cópia>

A tira tem 2 passos de n/2 quadros. Em cada passo, os quadros de apoio ficam centrados no quanto a sola
recuou desde o contato (medido no eixo do movimento); os do ar se repartem por igual até o contato seguinte.
"""
import io
import json
import re
import shutil
import sys
from pathlib import Path

R = Path("C:/Users/andre/OpenBot/Shared/projeto-roguelike-2")
vista, pasta, passada, rotulo = sys.argv[1], Path(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
# o quadro de apoio vizinho do ar avança só isto para o lado do ar (5º argumento, opcional)
FOLGA_PX = float(sys.argv[5]) if len(sys.argv) > 5 else 4.0

med = json.loads((pasta / f"char_heroi_corrida_{vista}_256_medidas.json").read_text(encoding="utf-8"))
qs = med["quadros"]
n = len(qs)
por_passo = n // 2
apoio = [q["quadro"] for q in qs if q["apoio"]]
meio = passada / 2.0
centro_px = [None] * n
for passo in (0, 1):
    base = passo * por_passo
    a0 = qs[base]["solas"][0]["no_eixo"]
    ultimo = 0.0
    no_ar = [i for i in range(base, base + por_passo) if not qs[i]["apoio"]]
    for i in range(base, base + por_passo):
        if qs[i]["apoio"]:
            ultimo = a0 - qs[i]["solas"][0]["no_eixo"]
            centro_px[i] = passo * meio + ultimo
    for j, i in enumerate(no_ar):
        centro_px[i] = passo * meio + ultimo + (meio - ultimo) * (j + 1) / (len(no_ar) + 1)
centros = [round(c / passada, 4) for c in centro_px]
inicios = []
for i in range(n):
    ant = (i - 1) % n
    c, ca = centro_px[i], centro_px[ant] - (passada if i == 0 else 0.0)
    if qs[i]["apoio"] and not qs[ant]["apoio"]:
        ini = c - FOLGA_PX
    elif not qs[i]["apoio"] and qs[ant]["apoio"]:
        ini = ca + FOLGA_PX
    else:
        ini = (c + ca) / 2.0
    inicios.append(round((ini / passada) % 1.0, 4))
dados = {"passada_px": int(passada), "eixo": med["eixo"], "centros": centros, "inicios": inicios, "contatos": [0.0, 0.5],
         "apoio": apoio, "trava_pe": 0.3, "trava_max_px": 5}
print(vista, json.dumps(dados))

arte = R / "assets/art/characters"
guarda = arte / "antigo" / f"corrida_{vista}_{rotulo}_2026-12-02"
guarda.mkdir(parents=True, exist_ok=True)
for nome in (f"char_heroi_corrida_{vista}_256.png", f"char_heroi_corrida_{vista}_n_256.png"):
    if not (guarda / (nome + ".txt")).exists():
        shutil.copyfile(arte / nome, guarda / (nome + ".txt"))
    shutil.copyfile(pasta / nome, arte / nome)

p = R / "assets/data/actor_sprites.json"
copia = R / f"assets/data/antigo/actor_sprites_antes_da_corrida_{vista}_{rotulo}_2026-12-02.json.txt"
if not copia.exists():
    shutil.copyfile(p, copia)
s = io.open(p, encoding="utf-8", newline="").read()
assert "\r" not in s
linha = f'            "{vista}": ' + json.dumps(dados, ensure_ascii=False)
achou = re.findall(r'^            "%s": \{"passada_px".*$' % re.escape(vista), s, flags=re.M)
assert len(achou) == 1, achou
velha = achou[0]
s = s.replace(velha, linha + ("," if velha.rstrip().endswith(",") else ""))
json.loads(s)
io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("ok", vista)
