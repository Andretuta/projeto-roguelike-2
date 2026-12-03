# -*- coding: utf-8 -*-
"""mede_quadros.py - python -I mede_quadros.py <info_cordacurta.json> : margens de cada quadro no 256 (pivo y 240, x 128).
Mostra topo/base/esq/dir em pixels de quadro e marca os que passam da borda (< 3 px)."""
import json, sys
d = json.load(open(sys.argv[1])); piv = d["pivo"]
ruins = 0
for a, v in d["anims"].items():
    for dd in ("se", "ne"):
        for k, r in v.get(dd, {}).items():
            topo = piv[1] - r["y_max_px"]; base = piv[1] - r["y_min_px"]; esq = piv[0] + r["x_min_px"]; dir_ = piv[0] + r["x_max_px"]
            ruim = topo < 3 or base > 252 or esq < 3 or dir_ > 252
            ruins += ruim
            print(f"{a:7s} {dd} q{k}: topo {topo:6.1f} base {base:6.1f} esq {esq:6.1f} dir {dir_:6.1f}  alto {base-topo:5.1f}" + ("  <<< BORDA" if ruim else ""))
print("quadros perto da borda:", ruins)
