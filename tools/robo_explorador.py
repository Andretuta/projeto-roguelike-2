#!/usr/bin/env python3
"""robo_explorador.py - roda o robo explorador do TIMERUSH em varias partidas e junta os achados.

O que faz (02/12/2026, [2] Programador de Ferramentas e Testes, pedido do chefe):
  1. Para cada semente (--partidas N, a partir de --semente-inicial), roda
     `tools/run_hidden.py` com `--autoplay=explora --seed=N --com-oferta`: joga do titulo
     ate o "Continua." (ou ate --longa-minutos). Janela invisivel; so sai o que o
     run_hidden confirma: janelas_na_tela=0 pegou_foco=nao.
  2. Guarda o log e as fotos no E: (material pesado, regra do estudio) e copia para
     production/qa/evidence/robo-explorador/<rodada>/ so o que pesa pouco: o log, a folha
     de contato de cada partida (JPG), o GIF de cada luta de chefe e os numeros.
  3. Junta os achados (erros do log do Godot, alertas do robo, quadros lentos, memoria
     por partida) e escreve LEIA_ME.md com a lista por gravidade e o comando para repetir.

Uso (na raiz do projeto):
  python tools/robo_explorador.py --rodada rodada-1 --partidas 20
  python tools/robo_explorador.py --rodada rodada-1 --longa-minutos 30
  python tools/robo_explorador.py --rodada rodada-1 --so-relatorio     (so refaz o LEIA_ME a partir dos logs)

Regras: nunca abre janela na tela do usuario (run_hidden.py); nada sai da maquina; nao muda
o codigo do jogo; fotos novas em pasta nova (a trava do run_hidden recusa pasta com fotos).
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import time
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW_BASE = Path("E:/TIMERUSH-rascunhos-2026-12-02/tools-programmer-testes/robo-explorador")
OUT_BASE = ROOT / "production" / "qa" / "evidence" / "robo-explorador"
RUN_HIDDEN = ROOT / "tools" / "run_hidden.py"
WINDOW = "1280x720"
PARTIDA_TIMEOUT = 1000  # s: 15 min de partida + folga para subir e fechar
GRAVIDADE_ALERTA = {
    "quadro acima de 100 ms": "alta",
    "sala travada": "alta",
    "partida sem fim": "alta",
    "inimigo fora do piso": "alta",
    "herói fora do piso": "alta",
    "elevador não levou": "alta",
    "sala sem inimigos": "alta",
    "pausa": "alta",
    "inimigo parado": "média",
}

RE_RESUMO = re.compile(
    r"\[explora\] RESUMO seed=(\d+) fim=(\S+) tempo_s=([\d.]+) salas=(\d+) vitorias=(\d+) mortes=(\d+) "
    r"subidas=(\d+) ofertas=(\d+) pausas=(\d+) pausas_congeladas=(\d+) alertas=(\d+) quadros_50ms=(\d+) "
    r"quadros_100ms=(\d+) pior_quadro_ms=([\d.]+) pior_quadro_onde=\[(.*?)\] textura_inicio_MB=([\d.]+) "
    r"textura_fim_MB=([\d.]+) estatica_fim_MB=([\d.]+)")
RE_ALERTA = re.compile(r"\[explora\] ALERTA (.+?): (.*) \(t=([\d.]+) s; (.*)\)\s*$")
RE_MEMORIA = re.compile(r"\[explora\] memoria (.+?): textura ([\d.]+) MB, estatica ([\d.]+) MB, objetos (\d+)")
RE_JANELAS = re.compile(r"janelas_na_tela=(\d+) pegou_foco=(\w+)")
RE_SALA = re.compile(r"\[explora\] sala (\d+): (.*), chefe (sim|não)")
RE_CARTAS = re.compile(r"\[explora\] CARTAS (\{.*\})\s*$")
# Estilo de escolha de carta, em rodízio pelas sementes (cada 4 partidas têm um de cada).
ESTILOS = ["primeira", "naipe", "troca", "aleatoria"]


def parse_log(text: str) -> dict:
    """Lê o log de uma partida: resumo, alertas, memoria, quadros lentos e erros do Godot."""
    info: dict = {"resumo": None, "alertas": [], "memoria": [], "salas": [], "continua": False,
                  "erros": [], "janelas": None, "quadros_lentos": 0, "morte": 0, "cartas": None}
    for line in text.splitlines():
        if "[explora] CONTINUA alcançado" in line:
            info["continua"] = True
        m = RE_CARTAS.search(line)
        if m:
            try:
                info["cartas"] = json.loads(m.group(1))
            except json.JSONDecodeError:
                info["cartas"] = None
            continue
        m = RE_RESUMO.search(line)
        if m:
            info["resumo"] = {
                "seed": int(m.group(1)), "fim": m.group(2), "tempo_s": float(m.group(3)),
                "salas": int(m.group(4)), "vitorias": int(m.group(5)), "mortes": int(m.group(6)),
                "subidas": int(m.group(7)), "ofertas": int(m.group(8)), "pausas": int(m.group(9)),
                "pausas_congeladas": int(m.group(10)), "alertas": int(m.group(11)),
                "quadros_50ms": int(m.group(12)), "quadros_100ms": int(m.group(13)),
                "pior_quadro_ms": float(m.group(14)), "pior_quadro_onde": m.group(15),
                "textura_inicio_MB": float(m.group(16)), "textura_fim_MB": float(m.group(17)),
                "estatica_fim_MB": float(m.group(18)),
            }
            continue
        m = RE_ALERTA.search(line)
        if m:
            info["alertas"].append({"tipo": m.group(1), "detalhe": m.group(2), "t": float(m.group(3)),
                                    "onde": m.group(4)})
            continue
        m = RE_MEMORIA.search(line)
        if m:
            info["memoria"].append({"quando": m.group(1), "textura_MB": float(m.group(2)),
                                    "estatica_MB": float(m.group(3)), "objetos": int(m.group(4))})
            continue
        m = RE_SALA.search(line)
        if m:
            info["salas"].append({"n": int(m.group(1)), "sala": m.group(2), "chefe": m.group(3) == "sim"})
            continue
        if "[explora] quadro lento" in line:
            info["quadros_lentos"] += 1
        if "[explora] morte " in line:
            info["morte"] += 1
        m = RE_JANELAS.search(line)
        if m:
            info["janelas"] = {"janelas_na_tela": int(m.group(1)), "pegou_foco": m.group(2)}
        if re.search(r"\bERROR\b|\bWARNING\b|SCRIPT ERROR", line) and "[explora]" not in line:
            info["erros"].append(line.strip())
    return info


def estilo_da_semente(seed: int, semente_inicial: int = 0) -> str:
    """Rodizio dos estilos de carta pela semente (nao pela ordem): primeira, naipe, troca, aleatoria.
    Pela semente, os lotes de partidas podem ser rodados em dias diferentes sem mudar o rodizio."""
    return ESTILOS[seed % len(ESTILOS)]


def run_partida(seed: int, raw_dir: Path, minutos: float | None, estilo: str = "aleatoria") -> tuple[int, str]:
    """Roda uma partida (ou a longa) sem janela e devolve (codigo, saida)."""
    raw_dir.mkdir(parents=True, exist_ok=True)
    timeout = int(minutos * 60 + 300) if minutos else PARTIDA_TIMEOUT
    godot_args = ["--autoplay=explora", f"--seed={seed}", "--com-oferta", f"--estilo-carta={estilo}",
                  f"--shots={raw_dir.as_posix()}"]
    if minutos:
        godot_args.append(f"--minutos={minutos:g}")
    cmd = [sys.executable, str(RUN_HIDDEN), "--timeout", str(timeout), "--",
           "--windowed", "--resolution", WINDOW, "--"] + godot_args
    started = time.time()
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    out = proc.stdout + proc.stderr
    (raw_dir / "log.txt").write_text(out, encoding="utf-8")
    print(f"  semente {seed}: saida {proc.returncode}, {time.time() - started:.0f} s, log {len(out.splitlines())} linhas",
          flush=True)
    return proc.returncode, out


def contact_sheet(raw_dir: Path, dest: Path, title: str) -> int:
    """Folha de contato da partida: salas, mortes, ofertas, chefe e uma foto a cada 10 s."""
    from PIL import Image, ImageDraw
    photos = sorted(p for p in raw_dir.glob("*.png"))
    if not photos:
        return 0
    priority = [p for p in photos if not p.name.startswith("t")]
    timed = [p for p in photos if p.name.startswith("t")]
    cap = 72
    if len(timed) > cap - len(priority):
        step = len(timed) / max(1, cap - len(priority))
        timed = [timed[int(i * step)] for i in range(cap - len(priority))]
    chosen = sorted(priority + timed, key=lambda p: p.name)
    thumb_w, thumb_h, cols = 320, 180, 6
    rows = (len(chosen) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * thumb_w, rows * (thumb_h + 18) + 30), (20, 20, 24))
    draw = ImageDraw.Draw(sheet)
    draw.text((6, 6), title, fill=(230, 230, 230))
    for i, photo in enumerate(chosen):
        x = (i % cols) * thumb_w
        y = 30 + (i // cols) * (thumb_h + 18)
        with Image.open(photo) as img:
            sheet.paste(img.convert("RGB").resize((thumb_w, thumb_h)), (x, y))
        draw.text((x + 2, y + thumb_h + 2), photo.stem[:46], fill=(200, 200, 160))
    dest.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(dest, "JPEG", quality=82)
    return len(chosen)


def boss_gifs(raw_dir: Path, dest_dir: Path, partida: str) -> list[str]:
    """Um GIF por luta de chefe (quadros de chefe-gif-NN, 8 por segundo)."""
    from PIL import Image
    made: list[str] = []
    for folder in sorted(raw_dir.glob("chefe-gif-*")):
        frames_paths = sorted(folder.glob("*.png"))
        if len(frames_paths) < 2:
            continue
        frames = []
        for path in frames_paths:
            with Image.open(path) as img:
                frames.append(img.convert("RGB").quantize(colors=128))
        dest_dir.mkdir(parents=True, exist_ok=True)
        name = f"{partida}-{folder.name}.gif"
        frames[0].save(dest_dir / name, save_all=True, append_images=frames[1:], duration=125, loop=0,
                       optimize=True)
        made.append(name)
    return made


def gravidade(tipo: str) -> str:
    return GRAVIDADE_ALERTA.get(tipo, "média")


def build_report(rodada: str, partidas: list[dict], out_dir: Path, longa: dict | None) -> None:
    """Escreve partidas.json e LEIA_ME.md com os achados por gravidade."""
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "partidas.json").write_text(json.dumps({"partidas": partidas, "longa": longa},
                                                      ensure_ascii=False, indent=2), encoding="utf-8")
    achados: dict[str, list[dict]] = {"alta": [], "média": [], "baixa": []}
    # 1) erros e avisos do log do Godot (meta zero)
    for p in partidas:
        if p["erros"]:
            achados["alta"].append({"titulo": "Erro ou aviso no log do Godot",
                                    "seed": p["seed"], "detalhe": f'{len(p["erros"])} linha(s): ' + p["erros"][0][:220],
                                    "repetir": p["repetir"]})
    # 2) alertas do robo, agrupados por tipo
    por_tipo: dict[str, list[dict]] = defaultdict(list)
    for p in partidas + ([longa] if longa else []):
        for a in p.get("alertas", []):
            por_tipo[a["tipo"]].append({"seed": p["seed"], **a, "repetir": p["repetir"]})
    for tipo, itens in por_tipo.items():
        seeds = sorted({i["seed"] for i in itens})
        achados[gravidade(tipo)].append({"titulo": f"Alerta: {tipo} ({len(itens)} vez(es))",
                                         "seed": ", ".join(str(s) for s in seeds),
                                         "detalhe": itens[0]["detalhe"][:260] + f' (ex.: {itens[0]["onde"][:160]})',
                                         "repetir": itens[0]["repetir"]})
    # 3) memoria: cresce de uma partida para a outra?
    texturas = [(p["seed"], p["resumo"]["textura_inicio_MB"]) for p in partidas if p.get("resumo")]
    if len(texturas) >= 3:
        primeira, ultima = texturas[0][1], texturas[-1][1]
        subida = max(v for _, v in texturas) - min(v for _, v in texturas)
        if ultima - primeira > 20.0:
            achados["média"].append({"titulo": "Memoria de textura cresce entre partidas",
                                     "seed": f"{texturas[0][0]} -> {texturas[-1][0]}",
                                     "detalhe": f"textura no inicio da partida: {primeira:.1f} MB na primeira e {ultima:.1f} MB na ultima ({subida:.1f} MB de variacao)",
                                     "repetir": partidas[-1]["repetir"]})
    # 4) quadros lentos (50 a 100 ms) e pior quadro
    lentos = [p for p in partidas if p.get("resumo") and p["resumo"]["quadros_50ms"] > 0]
    if lentos:
        pior = max(lentos, key=lambda p: p["resumo"]["pior_quadro_ms"])
        achados["média"].append({"titulo": "Quadros acima de 50 ms (abaixo de 100 ms)",
                                 "seed": ", ".join(str(p["seed"]) for p in lentos),
                                 "detalhe": f'{sum(p["resumo"]["quadros_50ms"] for p in lentos)} quadros no total; pior de {pior["resumo"]["pior_quadro_ms"]:.0f} ms na semente {pior["seed"]}: {pior["resumo"]["pior_quadro_onde"][:200]}',
                                 "repetir": pior["repetir"]})
    # 5) partidas que nao chegaram ao fim
    sem_fim = [p for p in partidas if not p.get("continua")]
    for p in sem_fim:
        achados["alta"].append({"titulo": "Partida nao chegou ao 'Continua.'", "seed": p["seed"],
                                "detalhe": f'fim: {p.get("fim", "sem resumo")}', "repetir": p["repetir"]})
    lines: list[str] = []
    lines.append(f"# Robô explorador: rodada {rodada}")
    lines.append("")
    lines.append("Feito por [2] Programador de Ferramentas e Testes, 02/12/2026. Sem janela: "
                 "`janelas_na_tela` e `pegou_foco` conferidos em cada partida (ver `partidas.json`).")
    lines.append("")
    total = len(partidas)
    ok = sum(1 for p in partidas if p.get("continua"))
    lines.append(f"- Partidas com semente: {total}; chegaram ao 'Continua.': {ok}; sem janela em todas: "
                 f"{'sim' if all(p.get('janelas') and p['janelas']['janelas_na_tela'] == 0 and p['janelas']['pegou_foco'] == 'nao' for p in partidas) else 'NAO CONFERIDO EM TODAS'}.")
    if longa:
        lines.append(f"- Partida longa de {longa.get('minutos', 30)} min: {longa.get('alertas_n', 0)} alerta(s), "
                     f"{longa.get('mortes', 0)} morte(s), memoria de textura no inicio "
                     f"{longa.get('textura_inicio', 0):.1f} MB e no fim {longa.get('textura_fim', 0):.1f} MB.")
    lines.append("")
    for grav in ("alta", "média", "baixa"):
        lines.append(f"## Gravidade {grav}")
        lines.append("")
        if not achados[grav]:
            lines.append("Nenhum achado.")
            lines.append("")
            continue
        for a in achados[grav]:
            lines.append(f"- **{a['titulo']}** (semente: {a['seed']}). {a['detalhe']}")
            lines.append(f"  - Repetir: `{a['repetir']}`")
        lines.append("")
    lines.append("## Tabela das partidas")
    lines.append("")
    lines.append("| semente | fim | tempo (s) | salas | mortes | ofertas | pausas (congeladas) | alertas | quadros >=50 ms | >=100 ms | pior quadro (ms) | textura inicio/fim (MB) |")
    lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for p in partidas:
        r = p.get("resumo") or {}
        if not r:
            lines.append(f"| {p['seed']} | sem resumo | - | - | - | - | - | - | - | - | - | - |")
            continue
        lines.append(f"| {p['seed']} | {r['fim']} | {r['tempo_s']:.0f} | {r['salas']} | {r['mortes']} | {r['ofertas']} | "
                     f"{r['pausas']} ({r['pausas_congeladas']}) | {r['alertas']} | {r['quadros_50ms']} | {r['quadros_100ms']} | "
                     f"{r['pior_quadro_ms']:.0f} | {r['textura_inicio_MB']:.1f} / {r['textura_fim_MB']:.1f} |")
    lines.append("")
    lines.extend(tabela_cartas(partidas + ([longa] if longa else [])))
    lines.append("## Não conferido pelo robô")
    lines.append("")
    lines.append("- Se a animação de cada inimigo está tocando de verdade: o robô só vê estado e posição parados; "
                 "a alerta de 'inimigo parado' é por posição e estado, não pela animação.")
    lines.append("- Sons, a sensação de jogo e se a luta é divertida: são olho e ouvido humanos.")
    lines.append("- Os quadros lentos vêm de um PC com outros programas abertos; o número serve para comparar partidas, não como medida final.")
    lines.append("- Mesma semente repete o sorteio de salas, ondas e as decisões do robô, mas o tempo de cada quadro muda: "
                 "um alerta de quadro pode não reaparecer na repetição.")
    lines.append("- Fotos e GIFs brutos ficam no E:, em `E:/TIMERUSH-rascunhos-testes/robo-explorador/{rodada}/`.".replace("{rodada}", rodada))
    (out_dir / "LEIA_ME.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def analyse(raw_dir: Path, seed: int, minutos: float | None, estilo: str = "aleatoria") -> dict:
    text = (raw_dir / "log.txt").read_text(encoding="utf-8", errors="replace") if (raw_dir / "log.txt").exists() else ""
    info = parse_log(text)
    repetir = (f"python tools/run_hidden.py --timeout {PARTIDA_TIMEOUT} -- --windowed --resolution {WINDOW} -- "
               f"--autoplay=explora --seed={seed} --com-oferta --estilo-carta={estilo} --shots=<pasta-nova>")
    if minutos:
        repetir += f" --minutos={minutos:g}"
    return {"seed": seed, "repetir": repetir, "estilo": estilo, "continua": info["continua"],
            "resumo": info["resumo"], "alertas": info["alertas"], "memoria": info["memoria"],
            "salas": info["salas"], "erros": info["erros"], "janelas": info["janelas"],
            "fim": (info["resumo"] or {}).get("fim", "sem resumo"), "mortes": info["morte"],
            "cartas": info["cartas"]}


def tabela_cartas(partidas: list[dict]) -> list[str]:
    """Tabela das cartas: uma linha por carta de assets/data/cards.json (carta nova entra sozinha)."""
    cards_path = ROOT / "assets" / "data" / "cards.json"
    cards = json.loads(cards_path.read_text(encoding="utf-8"))["cards"]
    medidos = [p["cartas"] for p in partidas if p.get("cartas")]
    sinal = any(c.get("efeito_sinal") for c in medidos)
    stop_total = sum(int(c.get("hora_parada_ligadas", 0)) for c in medidos)
    linhas = ["## Cartas: equipadas, nível e efeitos", ""]
    linhas.append(f"Hora Parada ligada pelo robô (tecla Q com a Corda cheia), total nas partidas: {stop_total}. "
                  f"Sinal `Hero.card_effect` no código: {'sim' if sinal else 'ainda não (contrato previsto para 03 a 05/12); efeitos aparecem como não medidos'}.")
    linhas.append("")
    linhas.append("| carta | naipe | vaga | oferecida (vezes) | escolhida (vezes) | nível máximo nas escolhas | nível no fim das partidas (máx.) | partidas com a carta no baralho | efeitos disparados | estilos que a escolheram |")
    linhas.append("|---|---|---|---|---|---|---|---|---|---|")
    for cid, card in cards.items():
        oferecida = escolhida = nivel_escolha = nivel_fim = partidas_com = 0
        estilos: set[str] = set()
        efeitos = 0
        for p in medidos:
            ofertas = p.get("ofertas", [])
            for oferta in ofertas:
                if cid in oferta.get("opcoes", []):
                    oferecida += 1
                if oferta.get("escolheu") == cid:
                    escolhida += 1
                    nivel_escolha = max(nivel_escolha, int(oferta.get("nivel", 1)))
                    estilos.add(p.get("estilo", "?"))
            niveis = p.get("niveis_fim", {})
            nivel_fim = max(nivel_fim, int(niveis.get(cid, 0)))
            if cid in p.get("baralho_fim", {}).values():
                partidas_com += 1
            for chave, n in p.get("efeitos", {}).items():
                if chave.startswith(cid + "|"):
                    efeitos += int(n)
        if not medidos:
            status_efeito = "sem partidas"
        elif not sinal:
            status_efeito = "não medido"
        else:
            status_efeito = str(efeitos) if efeitos else "nunca disparou"
        if escolhida == 0 and oferecida == 0:
            status_efeito = status_efeito + " (nunca apareceu)" if status_efeito != "sem partidas" else status_efeito
        linhas.append(f"| {cid} | {card.get('suit', '?')} | {card.get('slot', '?')} | {oferecida} | {escolhida} | "
                      f"{nivel_escolha or '-'} | {nivel_fim or '-'} | {partidas_com} | {status_efeito} | "
                      f"{', '.join(sorted(estilos)) or '-'} |")
    linhas.append("")
    return linhas


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rodada", required=True, help="nome da rodada, ex.: rodada-1")
    parser.add_argument("--partidas", type=int, default=20, help="quantas partidas com sementes diferentes")
    parser.add_argument("--semente-inicial", type=int, default=101)
    parser.add_argument("--longa-minutos", type=float, default=0.0, help="roda so uma partida longa de N min")
    parser.add_argument("--so-relatorio", action="store_true", help="nao roda nada: refaz o relatorio dos logs")
    args = parser.parse_args()

    raw_base = RAW_BASE / args.rodada
    out_dir = OUT_BASE / args.rodada
    partidas: list[dict] = []
    longa: dict | None = None
    if args.longa_minutos:
        raw = raw_base / f"longa-{args.longa_minutos:g}min"
        if not args.so_relatorio:
            run_partida(args.semente_inicial, raw, args.longa_minutos)
        longa = analyse(raw, args.semente_inicial, args.longa_minutos)
        longa["minutos"] = args.longa_minutos
        longa["alertas_n"] = len(longa["alertas"])
        textos = [m for m in longa["memoria"]]
        longa["textura_inicio"] = textos[0]["textura_MB"] if textos else 0.0
        longa["textura_fim"] = textos[-1]["textura_MB"] if textos else 0.0
        contact_sheet(raw, out_dir / "folhas" / f"longa-{args.longa_minutos:g}min.jpg",
                      f"Partida longa {args.longa_minutos:g} min, semente {args.semente_inicial}")
        (out_dir / "logs").mkdir(parents=True, exist_ok=True)
        (out_dir / "logs" / f"longa-{args.longa_minutos:g}min.txt").write_text(
            (raw / "log.txt").read_text(encoding="utf-8", errors="replace"), encoding="utf-8")
        build_report(args.rodada, partidas, out_dir, longa)
        return 0

    for i in range(args.partidas):
        seed = args.semente_inicial + i
        raw = raw_base / f"partida-{seed}"
        estilo = estilo_da_semente(seed, args.semente_inicial)
        if not args.so_relatorio:
            run_partida(seed, raw, None, estilo)
        p = analyse(raw, seed, None, estilo)
        partidas.append(p)
        name = f"partida-{seed}"
        contact_sheet(raw, out_dir / "folhas" / f"{name}.jpg", f"Semente {seed} ({p['fim']})")
        boss_gifs(raw, out_dir / "chefes", name)
        (out_dir / "logs").mkdir(parents=True, exist_ok=True)
        (out_dir / "logs" / f"{name}.txt").write_text((raw / "log.txt").read_text(encoding="utf-8", errors="replace")
                                                      if (raw / "log.txt").exists() else "", encoding="utf-8")
        build_report(args.rodada, partidas, out_dir, None)
    print(f"relatorio: {out_dir / 'LEIA_ME.md'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
