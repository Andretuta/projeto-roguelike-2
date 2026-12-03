"""Deslize do pé de apoio da corrida do herói 2D, a partir da sonda tests/playtest/heroi_passada.

Uso: python -I analisa_passada.py <botas_corrida.json> <passada_<dir>.json> [<mais passadas> ...]
Para cada quadro desenhado: pé de apoio no chão (px do mundo) = pé do herói + (sola_x da tira - 128), espelhado se a
figura estiver virada; a altura da sola na tira não muda (227 em todos os quadros apoiados), então todo o andar vertical
do herói vira deslize vertical. Um "apoio" = quadros seguidos da tira com a mesma bota no chão (q0-q1-q2 e q4-q5-q6 na se;
na ne cada quadro apoiado é um pé diferente, então o apoio dura 1 quadro). Deslize do apoio = quanto a sola andou no chão
do primeiro ao último quadro desenhado do apoio. Também: o deslize a cada troca de quadro da tira (a sola deveria ficar parada).
"""
import json
import sys

PIVOT_X = 128.0
# Quadros da tira em que a MESMA bota segue no chão (medido em botas_corrida.json: a sola anda 157 -> 123 -> 125 na se).
STANCES = {"se": [[0, 1, 2], [4, 5, 6]], "ne": [[0], [1], [2], [4], [5], [6]]}


def main():
    boots = json.load(open(sys.argv[1], encoding="utf-8"))
    sole = {side: {row["quadro"]: next((b["sola_x"] for b in row["botas"] if b["no_chao"]), None) for row in rows}
            for side, rows in boots.items()}
    out = {}
    for path in sys.argv[2:]:
        run = json.load(open(path, encoding="utf-8"))
        frames = [f for f in run["quadros"] if f["anim"] == "corrida"]
        fps = float(run["corrida"]["fps"])
        side = frames[0]["lado"]
        pts = []
        for f in frames:
            x = sole[f["lado"]].get(f["quadro"])
            if x is None:
                pts.append(None)
                continue
            sign = -1.0 if f["espelho"] else 1.0
            pts.append((f["pe_mundo"][0] + sign * (x - PIVOT_X), f["pe_mundo"][1]))
        # apoios: sequências de quadros desenhados cujo quadro da tira está no mesmo grupo
        group_of = {}
        for gi, g in enumerate(STANCES[side]):
            for q in g:
                group_of[q] = gi
        stances = []
        current = None
        for f, p in zip(frames, pts):
            g = group_of.get(f["quadro"]) if p is not None else None
            if g is None:
                current = None
                continue
            if current is None or current["grupo"] != g:
                current = {"grupo": g, "pontos": []}
                stances.append(current)
            current["pontos"].append(p)
        slides = []
        for s in stances[1:-1]:  # o primeiro e o último podem estar cortados
            (x0, y0), (x1, y1) = s["pontos"][0], s["pontos"][-1]
            slides.append({"dx": round(x1 - x0, 1), "dy": round(y1 - y0, 1), "px": round(((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5, 1)})
        # a cada troca de quadro da tira dentro do mesmo apoio: o salto da sola no chão
        jumps = []
        for a, b, fa, fb in zip(pts, pts[1:], frames, frames[1:]):
            if a is None or b is None or fa["quadro"] == fb["quadro"]:
                continue
            if group_of.get(fa["quadro"]) != group_of.get(fb["quadro"]):
                continue
            jumps.append({"de": fa["quadro"], "para": fb["quadro"], "dx": round(b[0] - a[0], 1), "dy": round(b[1] - a[1], 1)})
        t = frames[-1]["t"] - frames[0]["t"]
        dist = ((frames[-1]["pe_mundo"][0] - frames[0]["pe_mundo"][0]) ** 2 + (frames[-1]["pe_mundo"][1] - frames[0]["pe_mundo"][1]) ** 2) ** 0.5
        mean = lambda key: round(sum(abs(s[key]) for s in slides) / max(len(slides), 1), 1)
        res = {"direcao": run["direcao"], "fps": fps, "lado": side, "velocidade_tela_px_s": round(dist / t, 1),
               "apoios_medidos": len(slides), "deslize_por_passo_px_medio": mean("px"), "deslize_dx_medio": mean("dx"),
               "deslize_dy_medio": mean("dy"), "apoios": slides, "saltos_da_sola_na_troca_de_quadro": jumps[:8]}
        out[path] = res
        print("%-13s fps %4.1f lado %s v %5.1f px/s | deslize por passo %5.1f px (dx %5.1f, dy %5.1f) em %d apoios | saltos %s" % (
            run["direcao"], fps, side, res["velocidade_tela_px_s"], res["deslize_por_passo_px_medio"], res["deslize_dx_medio"],
            res["deslize_dy_medio"], len(slides), [(j["de"], j["para"], j["dx"]) for j in jumps[:4]]))
    return out


if __name__ == "__main__":
    main()
