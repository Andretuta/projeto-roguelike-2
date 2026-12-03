"""Mede o deslize da sola de apoio do herói 2D nas 8 direções (Chefe, 02/12/2026).

Entrada: o JSON da sonda tests/playtest/heroi_passada/heroi_corrida_vistas.gd e o JSON de medidas
de cada tira (<vista>=<arquivo _medidas.json>, com a sola de cada quadro em px a partir do pivô).
Para cada apoio (quadros seguidos do mesmo pé no chão) calcula onde a sola fica NA TELA a cada
passo da simulação: pé do herói + ajuste do desenho + sola do quadro (espelhada se a figura vira).
  vai_e_vem = quanto a sola varia durante o apoio (máximo - mínimo, no eixo do movimento)
  saldo     = sola no último instante do apoio - no primeiro (o que sobra de deslize por passo)
O primeiro e o último apoio de cada corrida ficam de fora (podem estar cortados).

python -I tools/heroi_passada/analisa_vistas.py sonda.json l=..._medidas.json [saida.txt]
"""
import json
import sys
from pathlib import Path


def main():
    sonda = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    solas, apoio = {}, sonda["corrida"].get("vistas", {})
    saida = None
    for arg in sys.argv[2:]:
        if "=" not in arg:
            saida = Path(arg)
            continue
        vista, arquivo = arg.split("=", 1)
        medidas = json.loads(Path(arquivo).read_text(encoding="utf-8"))
        solas[vista] = {q["quadro"]: q["solas"][0] for q in medidas["quadros"] if q["solas"]}
    linhas_txt = ["direção | vista | passos | apoios medidos | vai e vem médio (px) | saldo médio (px) | pior vai e vem (px) | saldo de lado médio (px)"]
    for nome, dado in sonda["direcoes"].items():
        linhas = dado["linhas"]
        vistas = sorted({ln["vista"] for ln in linhas})
        vista = max(vistas, key=lambda v: sum(1 for ln in linhas if ln["vista"] == v))
        quadros_apoio = [int(q) for q in apoio.get(vista, {}).get("apoio", [])]
        if vista not in solas or not quadros_apoio:
            linhas_txt.append(f"{nome} | {vista} | {dado['passos']} | - | sem sola medida nesta vista | - | -")
            continue
        dx = linhas[-1]["x"] - linhas[0]["x"]
        dy = linhas[-1]["y"] - linhas[0]["y"]
        norma = (dx * dx + dy * dy) ** 0.5
        ux, uy = dx / norma, dy / norma
        # Grupos de apoio: quadros de apoio seguidos, sem quadro no ar no meio.
        grupos, atual = [], []
        for ln in linhas:
            if ln["vista"] == vista and ln["quadro"] in quadros_apoio:
                sola = solas[vista][ln["quadro"]]
                lado = -1.0 if ln["espelho"] else 1.0
                x = ln["x"] + ln["ajuste_x"] + lado * sola["x"]
                y = ln["y"] + ln["ajuste_y"] + (sola["y"] - 224)
                if atual and ln["quadro"] < atual[-1][2]:
                    grupos.append(atual)
                    atual = []
                atual.append((x * ux + y * uy, -x * uy + y * ux, ln["quadro"]))
            elif atual:
                grupos.append(atual)
                atual = []
        if atual:
            grupos.append(atual)
        meio = grupos[1:-1]
        if not meio:
            linhas_txt.append(f"{nome} | {vista} | {dado['passos']} | 0 | corrida curta demais | - | -")
            continue
        vai = [max(p[0] for p in g) - min(p[0] for p in g) for g in meio]
        saldo = [g[-1][0] - g[0][0] for g in meio]
        # De lado: o quanto a sola anda na perpendicular ao movimento durante o apoio (na diagonal, é o que
        # sobra quando o desenho recua o pé só na horizontal).
        lado = [g[-1][1] - g[0][1] for g in meio]
        linhas_txt.append("%s | %s | %d | %d | %.1f | %+.1f | %.1f | %+.1f" % (
            nome, vista, dado["passos"], len(meio), sum(vai) / len(vai), sum(saldo) / len(saldo), max(vai), sum(lado) / len(lado)))
    texto = "\n".join(linhas_txt) + "\n"
    print(texto)
    if saida:
        saida.write_text(texto, encoding="utf-8")


if __name__ == "__main__":
    main()
