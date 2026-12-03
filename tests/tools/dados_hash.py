#!/usr/bin/env python3
"""Impressao digital dos dados de jogo (nao ha git no projeto): grava ou compara o SHA-256 de assets/data/*.json.
  python tests/tools/dados_hash.py --gravar production/qa/baseline-dados.json   # tira a foto do estado de hoje
  python tests/tools/dados_hash.py --comparar production/qa/baseline-dados.json # lista o que mudou desde a foto
Serve ao portao 2D->3D: 'nenhum numero de combate mudou' vira uma conferencia, nao uma promessa."""
import hashlib, json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]
def snap():
    return {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted((root / "assets/data").glob("*.json"))}
if len(sys.argv) == 3 and sys.argv[1] == "--gravar":
    pathlib.Path(sys.argv[2]).write_text(json.dumps(snap(), indent=1), encoding="utf-8"); print("gravado", sys.argv[2])
elif len(sys.argv) == 3 and sys.argv[1] == "--comparar":
    old = json.loads(pathlib.Path(sys.argv[2]).read_text(encoding="utf-8")); new = snap()
    diff = [k for k in sorted(set(old) | set(new)) if old.get(k) != new.get(k)]
    print("iguais" if not diff else "mudaram: " + ", ".join(diff)); sys.exit(1 if diff else 0)
else:
    print(__doc__); sys.exit(2)
