"""Chefe, 02/12/2026: instala a tira nova de corrida de uma diagonal e preenche os dados da vista a partir das solas medidas.
Uso: python -I -X utf8 patch_diag_2.py <se|ne> <pasta com a tira, o relevo e o _medidas.json> <passada_px>"""
import io
import json
import shutil
import sys
from pathlib import Path

R = Path("C:/Users/andre/OpenBot/Shared/projeto-roguelike-2")
vista, pasta, passada = sys.argv[1], Path(sys.argv[2]), float(sys.argv[3])
FOLGA_PX = 4.0  # o quadro de apoio vizinho do ar avança só isto para o lado do ar

med = json.loads((pasta / f"char_heroi_corrida_{vista}_256_medidas.json").read_text(encoding="utf-8"))
qs = med["quadros"]
n = len(qs)
apoio = [q["quadro"] for q in qs if q["apoio"]]
eixo = med["eixo"]
# Centro de cada quadro, em px andados desde o contato do passo: o pé de apoio recua no eixo.
meio = passada / 2.0
centro_px = [None] * n
for passo in (0, 1):
    base = passo * 5
    a0 = qs[base]["solas"][0]["no_eixo"]
    ultimo = 0.0
    for i in range(base, base + 5):
        if qs[i]["apoio"]:
            ultimo = a0 - qs[i]["solas"][0]["no_eixo"]
            centro_px[i] = passo * meio + ultimo
        else:
            centro_px[i] = passo * meio + (ultimo + meio) / 2.0
centros = [round(c / passada, 4) for c in centro_px]
inicios = []
for i in range(n):
    ant = (i - 1) % n
    c, ca = centro_px[i], centro_px[ant] - (passada if i == 0 else 0.0)
    if qs[i]["apoio"] and qs[ant]["apoio"]:
        ini = (c + ca) / 2.0
    elif qs[i]["apoio"]:
        ini = c - FOLGA_PX
    else:
        ini = ca + FOLGA_PX
    inicios.append(round((ini / passada) % 1.0, 4))
dados = {"passada_px": int(passada), "eixo": eixo, "centros": centros, "inicios": inicios, "contatos": [0.0, 0.5],
         "apoio": apoio, "trava_pe": 0.3, "trava_max_px": 5}
print(vista, json.dumps(dados))

# Arquivos
arte = R / "assets/art/characters"
guarda = arte / "antigo" / f"corrida_{vista}_8_quadros_2026-12-02"
guarda.mkdir(parents=True, exist_ok=True)
for nome in (f"char_heroi_corrida_{vista}_256.png", f"char_heroi_corrida_{vista}_n_256.png"):
    if not (guarda / (nome + ".txt")).exists():
        shutil.copyfile(arte / nome, guarda / (nome + ".txt"))
    shutil.copyfile(pasta / nome, arte / nome)

# Dados
p = R / "assets/data/actor_sprites.json"
copia = R / f"assets/data/antigo/actor_sprites_antes_da_corrida_{vista}_nova_2026-12-02.json.txt"
if not copia.exists():
    shutil.copyfile(p, copia)
s = io.open(p, encoding="utf-8", newline="").read()
assert "\r" not in s
linha = json.dumps(dados, ensure_ascii=False)
chave = f'"{vista}": {{"passada_px"'
assert chave not in s, "a vista já tem dados"
a = '            "s": {"passada_px": 150'
assert s.count(a) == 1
s = s.replace(a, f'            "{vista}": {linha},' + chr(10) + a)
if vista == "se":
    a = '''          [{"vista": "l", "espelho": false}, {"vista": "se", "espelho": false}],
          [{"vista": "l", "espelho": false}, {"vista": "se", "espelho": false}],
          [{"vista": "s", "espelho": false}, {"vista": "se", "espelho": "lado"}],
          [{"vista": "l", "espelho": true}, {"vista": "se", "espelho": true}],
          [{"vista": "l", "espelho": true}, {"vista": "se", "espelho": true}],'''
    b = '''          [{"vista": "l", "espelho": false}, {"vista": "se", "espelho": false}],
          [{"vista": "se", "espelho": false}, {"vista": "l", "espelho": false}],
          [{"vista": "s", "espelho": false}, {"vista": "se", "espelho": "lado"}],
          [{"vista": "se", "espelho": true}, {"vista": "l", "espelho": true}],
          [{"vista": "l", "espelho": true}, {"vista": "se", "espelho": true}],'''
    assert s.count(a) == 1
    s = s.replace(a, b)
json.loads(s)
io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("ok", vista)
