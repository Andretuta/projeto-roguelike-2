"""Deslize da sola nas 8 direções com a mira parada ([2] Artista Técnico, 02/12/2026; pedido do chefe bf662cfb).

Uso: python -I tools/heroi_passada/analisa_mira_canto.py <sonda.json> <pasta das medidas das tiras> <botas_corrida.json> [saida.txt]
  sonda.json: tests/playtest/heroi_passada/heroi_corrida_vistas_mira.gd
  pasta: onde estão char_heroi_corrida_{l,s,norte}_256_medidas.json (production/qa/evidence/heroi-2d-corrida-vistas/rodada-1/)
  botas_corrida.json: a sola da tira antiga ne (production/qa/evidence/heroi-2d-movimento/rodada-1/)

Sola na tela, a cada passo da simulação = pé do herói + ajuste do desenho + sola do quadro (espelhada se a figura vira).
Medidas, no eixo em que o herói anda:
  no quadro: quanto a sola anda enquanto o MESMO quadro fica na tela (o desenho parado; devia ser 0). Só quadros com pé
             no chão: apoio do dado (l), bota no chão (ne), sola mais baixa em y >= 226 (s e norte, que não têm apoio no dado).
  saldo do apoio / vai e vem: do primeiro ao último instante do apoio e máx - mín (só l e ne, que têm os apoios marcados).
  px por ciclo: o chão andado por ciclo de 2 passos (alvo do chefe: 176 L/O, 139 diagonais, 88 S/N).
"""
import json
import os
import sys

SPEC = {"direita": 176, "esquerda": 176, "baixo": 88, "cima": 88,
        "direita_baixo": 139, "esquerda_baixo": 139, "direita_cima": 139, "esquerda_cima": 139}


def soles(folder, boots_path):
    out = {}
    for view in ("l", "s", "norte"):
        m = json.load(open(os.path.join(folder, "char_heroi_corrida_%s_256_medidas.json" % view), encoding="utf-8"))
        out[view] = {}
        for q in m["quadros"]:
            if q["solas"]:
                low = max(q["solas"], key=lambda s: s["y"])
                out[view][q["quadro"]] = (low["x"], low["y"]) if view != "l" else (q["solas"][0]["x"], q["solas"][0]["y"])
    boots = json.load(open(boots_path, encoding="utf-8"))
    out["ne"] = {}
    for row in boots["ne"]:
        b = next((b for b in row["botas"] if b["no_chao"]), None)
        if b is not None:
            out["ne"][row["quadro"]] = (b["sola_x"] - 128.0, 227.0)
    return out


def ground_frames(view, run_cfg, table):
    if view == "l":
        return set(run_cfg.get("vistas", {}).get("l", {}).get("apoio", []))
    if view == "ne":
        return set(table["ne"])
    return {q for q, (_, y) in table[view].items() if y >= 226}


def stance_groups(view, frame):
    if view == "l":
        return 0 if frame in (0, 1, 2) else 1 if frame in (5, 6, 7) else None
    if view == "ne":
        return frame
    return None


def main():
    probe = json.load(open(sys.argv[1], encoding="utf-8"))
    table = soles(sys.argv[2], sys.argv[3])
    run_cfg = probe["corrida"]
    lines = ["mira na tela: %s (mouse parado)" % probe.get("mira_tela"),
             "direção | vista | passos | px/ciclo (alvo) | no quadro: médio / pior (px) | saldo do apoio médio (px) | vai e vem médio / pior (px)"]
    for name, data in probe["direcoes"].items():
        rows = data["linhas"]
        views = sorted({r["vista"] for r in rows})
        view = max(views, key=lambda v: sum(1 for r in rows if r["vista"] == v))
        dx, dy = rows[-1]["x"] - rows[0]["x"], rows[-1]["y"] - rows[0]["y"]
        norm = (dx * dx + dy * dy) ** 0.5
        ux, uy = dx / norm, dy / norm
        cycles = sum(1 for a, b in zip(rows, rows[1:]) if b["fase"] < a["fase"] - 0.5)
        first = next(i for i, r in enumerate(rows) if r["fase"] > 0)
        span = rows[-1]["fase"] - rows[first]["fase"] + cycles
        px_cycle = ((rows[-1]["x"] - rows[first]["x"]) ** 2 + (rows[-1]["y"] - rows[first]["y"]) ** 2) ** 0.5 / span if span > 0 else 0
        on_ground = ground_frames(view, run_cfg, table)

        def sole_along(r):
            sx, sy = table[view][r["quadro"]]
            side = -1.0 if r["espelho"] else 1.0
            x = r["x"] + r["ajuste_x"] + side * sx
            y = r["y"] + r["ajuste_y"] + (sy - 224)
            return x * ux + y * uy

        holds, current = [], []
        for r in rows:
            if r["vista"] != view or r["quadro"] not in on_ground or r["quadro"] not in table[view]:
                if current:
                    holds.append(current)
                current = []
                continue
            if current and current[-1][0] != r["quadro"]:
                holds.append(current)
                current = []
            current.append((r["quadro"], sole_along(r)))
        if current:
            holds.append(current)
        holds = holds[1:-1]
        drift = [abs(h[-1][1] - h[0][1]) for h in holds if len(h) > 1]
        groups, cur, cur_g = [], [], None
        for r in rows:
            g = stance_groups(view, r["quadro"]) if r["vista"] == view and r["quadro"] in on_ground else None
            if g is None or g != cur_g:
                if cur:
                    groups.append(cur)
                cur, cur_g = [], g
            if g is not None:
                cur.append(sole_along(r))
        if cur:
            groups.append(cur)
        groups = [g for g in groups[1:-1] if len(g) > 1]
        saldo = [abs(g[-1] - g[0]) for g in groups]
        swing = [max(g) - min(g) for g in groups]
        f = lambda v: "%.1f" % (sum(v) / len(v)) if v else "-"
        w = lambda v: "%.1f" % max(v) if v else "-"
        lines.append("%s | %s | %d | %.0f (%d) | %s / %s | %s | %s / %s" % (
            name, view, data["passos"], px_cycle, SPEC[name], f(drift), w(drift), f(saldo), f(swing), w(swing)))
    text = "\n".join(lines) + "\n"
    print(text)
    if len(sys.argv) > 4:
        open(sys.argv[4], "w", encoding="utf-8").write(text)


if __name__ == "__main__":
    main()
