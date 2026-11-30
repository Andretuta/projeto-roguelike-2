#!/usr/bin/env python3
"""run_hidden_exe.py - roda QUALQUER programa na area de trabalho oculta do run_hidden.py.

Do [2] Artista Tecnico (30/11/2026). Reaproveita tools/run_hidden.py (que e da
Godot e acrescenta --path): aqui o executavel vem no primeiro argumento e nada
e acrescentado. Serve a ferramentas de arte que sao apps da Godot e precisam de
placa de video para exportar (Material Maker), sem nenhuma janela na tela do
usuario. A ultima linha diz se alguma janela apareceu ou pegou o foco; se sim,
sai com 125, como o run_hidden.py.

Uso:  python tools/run_hidden_exe.py --timeout 150 -- <programa.exe> <argumentos...>
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import run_hidden  # noqa: E402


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--timeout", type=float, default=180.0)
    parser.add_argument("command", nargs="+")
    args = parser.parse_args()
    exe, rest = args.command[0], args.command[1:]
    run_hidden.find_godot = lambda: exe  # o executavel pedido, sem --path
    code, output, windows, focus = run_hidden.run_hidden(rest, args.timeout)
    sys.stdout.write(output)
    print(f"run_hidden_exe: saida={code} janelas_na_tela={windows} pegou_foco={'sim' if focus else 'nao'}")
    if windows or focus:
        return 125
    return code


if __name__ == "__main__":
    sys.exit(main())
