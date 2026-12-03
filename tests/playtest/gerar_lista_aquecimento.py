#!/usr/bin/env python3
"""Refaz a lista "files" de assets/data/first_room_warmup.json: os arquivos que a 1a sala lê no clique do título.

Como: roda a sonda tests/playtest/primeira_sala_custo.gd duas vezes, sem janela e com --verbose (a Godot imprime uma
linha "Loading resource: ..." por arquivo lido): uma COM o título (só o que o Main lê ao abrir) e uma SEM o título
(--sem-titulo: o Main abre e monta a 1a sala). O que só aparece na segunda é o que a 1a sala lê. Fica só .png e .tscn,
na ordem em que a sala os lê; "enabled" e "frame_budget_ms" do arquivo não mudam.

Uso (na raiz do projeto, sem janela):
    python tests/playtest/gerar_lista_aquecimento.py [--godot CAMINHO] [--dry]
Rode de novo quando entrar arte nova na 1a sala (casa_pesos_1), para a lista não ficar velha: um arquivo que saiu da
lista não quebra nada (a sala o lê no clique, como sempre); um que não existe mais é pego pelo teste test_first_room_warmup.
"""

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "assets" / "data" / "first_room_warmup.json"
DEFAULT_GODOT = "C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe"
LOADING = re.compile(r"Loading resource: (res://\S+)")


def loaded(godot: str, extra: list[str]) -> list[str]:
    command = [godot, "--headless", "--path", str(ROOT), "--verbose", "-s",
               "res://tests/playtest/primeira_sala_custo.gd", "--"] + extra
    out = subprocess.run(command, capture_output=True, timeout=300, check=False).stdout.decode("utf-8", "replace")
    return [m.group(1) for m in LOADING.finditer(out)]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=DEFAULT_GODOT)
    parser.add_argument("--dry", action="store_true", help="só mostra, não grava")
    args = parser.parse_args()
    with_title = set(loaded(args.godot, []))
    room_only = [p for p in loaded(args.godot, ["--sem-titulo"]) if p not in with_title]
    files: list[str] = []
    for path in room_only:
        if path.endswith((".png", ".tscn")) and path not in files:
            files.append(path)
    if not files:
        print("nenhum arquivo achado: a Godot rodou? confira --godot", file=sys.stderr)
        return 1
    data = json.loads(DATA.read_text(encoding="utf-8")) if DATA.exists() else {}
    data["files"] = files
    print("%d arquivos (%d png, %d tscn)" % (len(files), sum(f.endswith(".png") for f in files),
                                              sum(f.endswith(".tscn") for f in files)))
    if not args.dry:
        text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
        DATA.write_text(text, encoding="utf-8", newline="\n")
        print("gravado em", DATA)
    return 0


if __name__ == "__main__":
    sys.exit(main())
