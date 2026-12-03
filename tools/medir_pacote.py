"""Mede o pacote do navegador (exportação Web da Godot) contra o orçamento.

Uso (sem janela, só leitura):
    python -I tools/medir_pacote.py <pasta da exportação ou .zip> [--json saida.json]

O que mede:
- cada arquivo: tamanho bruto e gzip nível 9 (o itch.io serve com gzip);
- o total que o navegador baixa (soma dos gzip) contra a meta de 80 MB e o alerta de 100 MB;
- os limites do itch.io para HTML5 (500 MB extraído, 200 MB por arquivo, 1.000 arquivos, 240 caracteres no caminho);
- o index.pck por grupo (cenário, bonecos, interface, efeitos, áudio, fontes, addons, código e dados), com gzip por grupo.

MB = 1.000.000 bytes. Orçamento: production/orcamento-cenario-3d.md (Diretor Técnico).
Não grava nada, a não ser o --json, se pedido.
"""
from __future__ import annotations

import gzip
import io
import json
import os
import re
import struct
import sys
import zipfile

META_MB = 80.0
ALERTA_MB = 100.0
ITCH_TOTAL_MB = 500.0
ITCH_ARQUIVO_MB = 200.0
ITCH_ARQUIVOS = 1000
ITCH_CAMINHO = 240

# Teto de cada grupo do pck, em MB depois do gzip (production/orcamento-cenario-3d.md, tabela 2).
TETO_GRUPO = {
    "cenário": 21.0,
    "bonecos e armas": 26.0,
    "interface e cartas": 5.0,
    "efeitos": 3.0,
    "áudio": 7.0,
    "fontes": 1.5,
    "addons (depuração)": 0.5,
    "código, cenas e dados": 3.0,
    "outros": 2.0,
}

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def mb(n: float) -> float:
    return round(n / 1e6, 2)


def gz(data: bytes) -> int:
    return len(gzip.compress(data, 9))


def ler_arquivos(alvo: str) -> dict[str, bytes]:
    files: dict[str, bytes] = {}
    if alvo.lower().endswith(".zip"):
        with zipfile.ZipFile(alvo) as z:
            for info in z.infolist():
                if not info.is_dir():
                    files[info.filename] = z.read(info)
    else:
        for base, _dirs, names in os.walk(alvo):
            for name in names:
                p = os.path.join(base, name)
                rel = os.path.relpath(p, alvo).replace(os.sep, "/")
                with open(p, "rb") as f:
                    files[rel] = f.read()
    return files


def mapa_importados() -> dict[str, str]:
    """res://.godot/imported/x -> res://caminho/de/origem, lido dos .import do projeto."""
    m: dict[str, str] = {}
    for base, dirs, names in os.walk(RAIZ):
        # production/ e design/ guardam cópias de teste com o mesmo .import: não valem como origem.
        dirs[:] = [d for d in dirs if d not in (".godot", ".git", "build", "antigo", "production", "design", "docs")]
        for name in names:
            if not name.endswith(".import"):
                continue
            src = os.path.relpath(os.path.join(base, name[:-7]), RAIZ).replace(os.sep, "/")
            try:
                txt = open(os.path.join(base, name), encoding="utf-8", errors="ignore").read()
            except OSError:
                continue
            for dest in re.findall(r'"(res://\.godot/imported/[^"]+)"', txt):
                m[dest] = "res://" + src
    return m


def ler_pck(data: bytes) -> list[tuple[str, int, int]] | None:
    """Lista (caminho, início, tamanho) do pck da Godot 4 (formato 2 ou 3). None se não reconhecer."""
    if data[:4] != b"GDPC":
        return None
    versao = struct.unpack_from("<I", data, 4)[0]
    flags = struct.unpack_from("<I", data, 20)[0]
    if flags & 1:  # diretório cifrado
        return None
    file_base = struct.unpack_from("<Q", data, 24)[0]
    if versao >= 3:
        dir_ofs = struct.unpack_from("<Q", data, 32)[0]
    elif versao == 2:
        dir_ofs = 32 + 16 * 4
    else:
        return None
    if flags & 2:  # pck relativo
        pass
    pos = dir_ofs
    count = struct.unpack_from("<I", data, pos)[0]
    pos += 4
    out: list[tuple[str, int, int]] = []
    for _ in range(count):
        n = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        path = data[pos:pos + n].rstrip(b"\0").decode("utf-8", "replace")
        pos += n
        ofs, size = struct.unpack_from("<QQ", data, pos)
        pos += 16 + 16 + 4  # md5 e flags
        if not path.startswith("res://"):
            path = "res://" + path
        out.append((path, file_base + ofs if versao >= 2 else ofs, size))
    return out


def grupo(src: str) -> str:
    s = src.lower()
    if s.startswith("res://addons/"):
        return "addons (depuração)" if any(k in s for k in ("limbo_console", "gut", "debug_menu")) else "outros"
    if s.endswith((".ttf", ".otf", ".woff", ".woff2", ".fontdata")):
        return "fontes"
    if "/assets/audio/" in s or s.endswith((".wav", ".ogg", ".mp3", ".sample", ".oggvorbisstr")):
        return "áudio"
    if "/assets/art/environment/" in s:
        return "cenário"
    if "/assets/art/characters/" in s or "/assets/art/weapons/" in s:
        return "bonecos e armas"
    if "/assets/art/ui/" in s:
        return "interface e cartas"
    if "/assets/art/vfx/" in s or "/src/vfx/" in s or "/scenes/vfx/" in s:
        return "efeitos"
    if s.endswith((".gd", ".gdc", ".tscn", ".scn", ".tres", ".res", ".json", ".cfg", ".gdshader", ".translation", ".remap", ".import", ".csv")):
        return "código, cenas e dados"
    return "outros"


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except (AttributeError, ValueError):
        pass
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 2
    alvo = args[0]
    saida = args[args.index("--json") + 1] if "--json" in args else ""
    files = ler_arquivos(alvo)
    total_raw = total_gz = 0
    linhas = []
    problemas: list[str] = []
    for name, data in sorted(files.items()):
        g = gz(data)
        total_raw += len(data)
        total_gz += g
        linhas.append({"arquivo": name, "bruto_mb": mb(len(data)), "gzip_mb": mb(g)})
        if len(data) > ITCH_ARQUIVO_MB * 1e6:
            problemas.append(f"{name} passa de {ITCH_ARQUIVO_MB:.0f} MB (limite do itch.io)")
        if len(name) > ITCH_CAMINHO:
            problemas.append(f"caminho com mais de {ITCH_CAMINHO} caracteres: {name}")
    if len(files) > ITCH_ARQUIVOS:
        problemas.append(f"{len(files)} arquivos (limite do itch.io: {ITCH_ARQUIVOS})")
    if total_raw > ITCH_TOTAL_MB * 1e6:
        problemas.append(f"extraído {mb(total_raw)} MB (limite do itch.io: {ITCH_TOTAL_MB:.0f} MB)")
    if "index.html" not in files:
        problemas.append("falta index.html na raiz")

    print("== Pacote do navegador ==")
    for l in linhas:
        if l["bruto_mb"] >= 0.05:
            print(f"  {l['arquivo']:<34} bruto {l['bruto_mb']:>7.2f} MB   gzip {l['gzip_mb']:>7.2f} MB")
    print(f"  {len(files)} arquivos; extraído {mb(total_raw)} MB; o navegador baixa ~{mb(total_gz)} MB (gzip)")
    estado = "OK" if total_gz <= META_MB * 1e6 else ("ACIMA DA META" if total_gz <= ALERTA_MB * 1e6 else "ALERTA: ACIMA DE 100 MB")
    print(f"  meta {META_MB:.0f} MB, alerta {ALERTA_MB:.0f} MB: {estado}")
    print(f"  tempo de download (cálculo, sem cache): {total_gz * 8 / 20e6:.0f} s a 20 Mb/s; {total_gz * 8 / 50e6:.0f} s a 50 Mb/s")

    grupos: dict[str, list[int]] = {}
    pck = next((d for n, d in files.items() if n.endswith(".pck")), None)
    if pck is not None:
        entradas = ler_pck(pck)
        if entradas is None:
            print("== index.pck: formato não reconhecido; só o total ==")
        else:
            imp = mapa_importados()
            maiores = []
            for path, ofs, size in entradas:
                src = imp.get(path, path)
                if path.endswith(".fontdata"):
                    src = path
                chunk = pck[ofs:ofs + size]
                gsz = gz(chunk)
                k = grupo(src)
                acc = grupos.setdefault(k, [0, 0, 0])
                acc[0] += size
                acc[1] += gsz
                acc[2] += 1
                maiores.append((gsz, size, src))
            print(f"== index.pck por grupo ({len(entradas)} entradas) ==")
            for k, (raw, gsz, n) in sorted(grupos.items(), key=lambda kv: -kv[1][1]):
                teto = TETO_GRUPO.get(k)
                marca = "" if teto is None or gsz <= teto * 1e6 else f"   ACIMA DO TETO ({teto} MB)"
                print(f"  {k:<24} {n:>4} arq.  bruto {mb(raw):>7.2f} MB   gzip {mb(gsz):>7.2f} MB{marca}")
                if marca:
                    problemas.append(f"grupo {k}: {mb(gsz)} MB gzip, teto {teto} MB")
            print("== 10 maiores (gzip) ==")
            for gsz, size, src in sorted(maiores, reverse=True)[:10]:
                print(f"  {mb(gsz):>6.2f} MB gzip ({mb(size):>6.2f} bruto)  {src}")

    if total_gz > ALERTA_MB * 1e6:
        problemas.append(f"download {mb(total_gz)} MB passa do alerta de {ALERTA_MB:.0f} MB")
    print("== Resultado ==")
    print("  " + ("; ".join(problemas) if problemas else "dentro do orçamento e dos limites do itch.io"))
    if saida:
        with open(saida, "w", encoding="utf-8") as f:
            json.dump({"arquivos": linhas, "baixa_gzip_mb": mb(total_gz), "extraido_mb": mb(total_raw),
                       "grupos": {k: {"bruto_mb": mb(v[0]), "gzip_mb": mb(v[1]), "arquivos": v[2]} for k, v in grupos.items()},
                       "problemas": problemas}, f, ensure_ascii=False, indent=1)
    return 1 if problemas else 0


if __name__ == "__main__":
    sys.exit(main())
