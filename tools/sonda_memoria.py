#!/usr/bin/env python3
"""Sonda de vazamento do jogo, sem janela: anota a memória da Godot (Performance) e a contagem
de nós por classe, em dois casos:

  --caso sala    (padrão): o robô explorador joga partidas com recomeços; uma linha por sala que começa
  --caso parada: o herói fica parado numa sala só, sem morrer (--sem-morte), sem recomeço;
                 uma linha a cada 30 s. Separa o que cresce por TEMPO do que cresce por SALA.

Medidas: OBJECT_COUNT, OBJECT_NODE_COUNT, OBJECT_ORPHAN_NODE_COUNT, OBJECT_RESOURCE_COUNT,
MEMORY_STATIC e, por classe, quantos nós de cada tipo existem (só nós: o GDScript não lista recursos).

Uso (uma linha):
  python tools/sonda_memoria.py [--caso sala|parada] [--minutos 22] [--seed 301] [--salas-minimo 20] [--fotos]
  python tools/sonda_memoria.py --reparar <pasta>     (só relê o log de uma rodada já feita)

Por padrão roda com --no-shots: as fotos ocupam memória e mascaram o que é do jogo (--fotos liga).
Saída: E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/sonda-memoria/<AAAA-MM-DD_HHMMSS>/
  log.txt, sonda.json, LEIA_ME.md. Sem janela (tools/run_hidden.py). Não é suíte: não passa pelo vigia.
Códigos: 0 medido; 1 o jogo saiu com erro; 2 não deu para o veredito (poucas salas ou poucas medidas).
"""

import argparse
import datetime
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUN_HIDDEN = ROOT / "tools" / "run_hidden.py"
SAIDA_BASE = Path("E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/sonda-memoria")
JANELA = "1280x720"
RE_CONTAGEM = re.compile(
    r"\[explora\] contagem (.+?): objetos (\d+), nos (\d+), orfaos (\d+), recursos (\d+), estatica ([\d.]+) MB")
RE_CLASSES = re.compile(r"\[explora\] classes (.+?): (.*)$")
# "começar" pode vir com o ç estragado no log (a saída da Godot não é UTF-8 limpa): aceita qualquer letra.
RE_SALA_INICIO = re.compile(r"ao come\S{1,3}ar a sala (\d+)")
RE_ERRO = re.compile(r"SCRIPT ERROR|Parse Error", re.IGNORECASE)
METRICAS = ("objetos", "nos", "orfaos", "recursos", "estatica_mb")


def inclinacao(valores: list[float]) -> float:
    """Inclinação da reta de mínimos quadrados, por passo (0 se não há o que medir)."""
    n = len(valores)
    if n < 2:
        return 0.0
    mx = (n - 1) / 2.0
    my = sum(valores) / n
    cov = sum((x - mx) * (y - my) for x, y in enumerate(valores))
    var = sum((x - mx) ** 2 for x in range(n))
    return cov / var if var else 0.0


def ler_classes(texto_classes: str) -> dict[str, int]:
    dados: dict[str, int] = {}
    for parte in texto_classes.split(", "):
        nome, _, numero = parte.rpartition(" ")
        if nome and numero.isdigit():
            dados[nome] = int(numero)
    return dados


def main() -> int:
    parser = argparse.ArgumentParser(description="Sonda de vazamento: memória e nós por classe, sem janela.")
    parser.add_argument("--caso", choices=["sala", "parada"], default="sala")
    parser.add_argument("--minutos", type=float, default=15.0, help="duração (sala: partida longa; parada: tempo parado)")
    parser.add_argument("--seed", type=int, default=201, help="semente da partida (caso sala)")
    parser.add_argument("--salas-minimo", type=int, default=20, help="salas que o veredito de sala exige")
    parser.add_argument("--fotos", action="store_true", help="liga as fotos e o GIF (padrão: --no-shots)")
    parser.add_argument("--reparar", default="", help="pasta de uma rodada já feita: só relê o log.txt dela")
    args = parser.parse_args()

    if args.reparar:
        saida = Path(args.reparar)
        stamp = saida.name
        texto = (saida / "log.txt").read_text(encoding="utf-8", errors="replace")
        codigo_jogo: object = "relido"
    else:
        stamp = datetime.datetime.now().strftime("%Y-%m-%d_%H%M%S") + f"_{args.caso}"
        saida = SAIDA_BASE / stamp
        saida.mkdir(parents=True, exist_ok=True)
        fotos = saida / "fotos"
        fotos.mkdir(exist_ok=True)
        if args.caso == "sala":
            godot_args = ["--autoplay=explora", f"--seed={args.seed}", "--com-oferta", "--estilo-carta=aleatoria",
                          f"--minutos={args.minutos:g}"]
            timeout = int(args.minutos * 60 + 300)
        else:
            godot_args = ["--autoplay=still", f"--seconds={args.minutos * 60:g}", "--sem-morte",
                          "--room=casa_pesos_1"]
            timeout = int(args.minutos * 60 + 300)
        godot_args += [f"--shots={fotos.as_posix()}"] if args.fotos else ["--no-shots"]
        cmd = [sys.executable, str(RUN_HIDDEN), "--timeout", str(timeout), "--",
               "--windowed", "--resolution", JANELA, "--"] + godot_args
        proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
        texto = proc.stdout + proc.stderr
        (saida / "log.txt").write_text(texto, encoding="utf-8")
        codigo_jogo = proc.returncode

    linhas: list[dict] = []
    classes: list[tuple[str, dict[str, int]]] = []
    erros = 0
    sala_atual = 0
    for linha in texto.splitlines():
        if RE_ERRO.search(linha):
            erros += 1
        achado = RE_CONTAGEM.search(linha)
        if achado:
            marco = achado.group(1)
            inicio = RE_SALA_INICIO.search(marco)
            if inicio:
                sala_atual = int(inicio.group(1))
            linhas.append({"marco": marco, "sala": sala_atual, "objetos": int(achado.group(2)),
                           "nos": int(achado.group(3)), "orfaos": int(achado.group(4)),
                           "recursos": int(achado.group(5)), "estatica_mb": float(achado.group(6))})
        achado_classes = RE_CLASSES.search(linha)
        if achado_classes:
            classes.append((achado_classes.group(1), ler_classes(achado_classes.group(2))))
    (saida / "sonda.json").write_text(json.dumps({"linhas": linhas, "classes": classes}, ensure_ascii=False, indent=1),
                                      encoding="utf-8")

    if args.caso == "sala":
        medidas = [l for l in linhas if RE_SALA_INICIO.search(l["marco"])]
        eixo = "sala"
        minimo = args.salas_minimo
    else:
        medidas = [l for l in linhas if l["marco"].startswith("parada")]
        eixo = "30 s"
        minimo = 4
    # O primeiro marco é o aquecimento (carga da sala 1, menu, primeiros 30 s): fica de fora da inclinação.
    base = medidas[1:]
    serie = {k: [float(l[k]) for l in base] for k in ("objetos", "nos", "orfaos", "recursos", "estatica_mb")}
    cresce = {k: inclinacao(v) for k, v in serie.items()}
    limite = {"objetos": 1.0, "nos": 0.5, "orfaos": 0.5, "recursos": 0.5, "estatica_mb": 0.1}
    cresceu = [k for k in METRICAS if abs(cresce[k]) >= limite[k]]
    if len(medidas) < minimo:
        veredito = f"não medido: só {len(medidas)} medidas (precisa de {minimo})"
        codigo = 2
    elif not cresceu:
        veredito = f"ESTÁVEL: nenhuma contagem sobe por {eixo}"
        codigo = 0
    else:
        veredito = f"CRESCE por {eixo}: " + "; ".join(f"{k} {cresce[k]:+.2f}" for k in cresceu)
        codigo = 0

    # Classes: primeira e última medição, as que mais cresceram.
    tabela_classes = ""
    if len(classes) >= 2:
        primeira, ultima = classes[0][1], classes[-1][1]
        ganhos = sorted(((ultima.get(c, 0) - primeira.get(c, 0), c) for c in set(primeira) | set(ultima)), reverse=True)
        tabela_classes = ("| classe | primeira | última | variação |\n|---|---:|---:|---:|\n"
                          + "\n".join(f"| {c} | {primeira.get(c, 0)} | {ultima.get(c, 0)} | {d:+d} |"
                                      for d, c in ganhos[:12]) + "\n")

    tabela = ["| # | marco | objetos | nós | órfãos | recursos | estática MB |", "|---|---|---:|---:|---:|---:|---:|"]
    for i, l in enumerate(medidas, 1):
        tabela.append(f"| {i} | {l['marco']} | {l['objetos']} | {l['nos']} | {l['orfaos']} | {l['recursos']} | "
                      f"{l['estatica_mb']:.1f} |")
    erro_txt = f"{erros} linha(s) de erro no log (SCRIPT ERROR / Parse Error)" if erros else "nenhum erro de script no log"
    repetir = (f"python tools/sonda_memoria.py --caso {args.caso} --minutos {args.minutos:g}"
               + (f" --seed {args.seed}" if args.caso == "sala" else ""))
    (saida / "LEIA_ME.md").write_text(
        f"# Sonda de vazamento: caso {args.caso} (tools/sonda_memoria.py)\n\n"
        f"- Rodada: {stamp}; {args.minutos:g} min; saída da Godot {codigo_jogo}; fotos: {'sim' if args.fotos else 'não (--no-shots)'}.\n"
        f"- Medidas: {len(medidas)}. {erro_txt}.\n"
        f"- Inclinação por {eixo}: objetos {cresce['objetos']:+.2f}, nós {cresce['nos']:+.2f}, "
        f"órfãos {cresce['orfaos']:+.2f}, recursos {cresce['recursos']:+.2f}, estática {cresce['estatica_mb']:+.3f} MB.\n"
        f"- **Veredito: {veredito}.**\n\n"
        "## Medidas\n\n" + "\n".join(tabela) + "\n\n"
        "## Classes de nó (primeira contra última medição)\n\n" + (tabela_classes or "sem linhas de classe\n") + "\n"
        f"Repetir: `{repetir}`\n",
        encoding="utf-8")
    print(f"sonda_memoria ({args.caso}): {veredito}. Medidas: {len(medidas)}. Erros no log: {erros}. Saída: {saida}")
    return codigo


if __name__ == "__main__":
    sys.exit(main())
