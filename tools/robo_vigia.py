#!/usr/bin/env python3
"""Robô da luta com o Vigia no jogo inteiro: uma Godot por semente, sem janela (headless), do título
até o fim da torre ("CONTINUA") e até o robô voltar à sala 1 pelo "Jogar de novo" (o autoplay fecha
sozinho). Usa o autoplay_bot --autoplay=fight --ate-o-fim --com-oferta, como o corte do jam.

Uso (na raiz do projeto):
  python tools/robo_vigia.py --dodge 0.7 --seeds 1-10 [--paralelo 2] [--limite-s 1500]

Mede, por semente: venceu (chegou ao CONTINUA), tempo total de jogo (do título ao CONTINUA, com as
mortes), mortes com andar e a luta com o Vigia de cada morte (vida ao chegar, último golpe, vida do Vigia).
Saída: E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/robo-vigia/<AAAA-MM-DD_HHMMSS>/
  logs/semente-N.log, resumo.json, LEIA_ME.md. Mata só o próprio processo ao estourar --limite-s.
Códigos: 0 terminou; 1 alguma semente deu SCRIPT ERROR ou estourou o tempo; 2 uso errado.
"""

import argparse
import datetime
import json
import os
import re
import subprocess
import sys
import threading
import time
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe")
SAIDA_BASE = Path("E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/robo-vigia")
CREATE_NO_WINDOW = 0x08000000
ANSI = re.compile(r"\x1b\[[0-9;]*m")
RE_DERROTA = re.compile(r"\[bot\] sala (\d+) \(andar (\d+)\): (DERROTA|VITORIA)\s+tempo=([\d.]+) s\s+vida_perdida=(\d+)"
                        r".*t_jogo=([\d.]+) s")
RE_VIGIA = re.compile(r"\[vigia\] (DERROTA|VITORIA): luta ([\d.]+) s; chegou com (\d+) de vida; "
                      r"vida do Vigia no fim (\d+)%; último golpe (\S+);")
RE_CONTINUA = re.compile(r"CONTINUA: .*?: ([\d.]+) s de jogo, com (\d+) morte")
RE_RECOMECO_SALA1 = re.compile(r"\[bot\] sala \d+ come\S{1,3}ou \(andar 1,")  # o número da sala segue contando; o andar 1 é o recomeço
RE_AVISO = re.compile(r"\[bot\] AVISO")
# Plano da morte forçada (lote de 30 por esquiva): sementes 1-5 depois de vencer (vida deve ficar em 1); 6-10 no meio
# da luta (4 s depois de começar); 11-15 no quadro em que a subida começa; 16-20 durante a subida (2,5 s depois);
# 21-30 controle, sem morte forçada.
PLANO_MORTE: dict[int, tuple[str, float]] = {**{s: ("vencida", 0.0) for s in range(1, 6)},
    **{s: ("luta", 4.0) for s in range(6, 11)}, **{s: ("subida", 0.0) for s in range(11, 16)},
    **{s: ("subida", 2.5) for s in range(16, 21)}}
RE_TRAVOU = re.compile(r"\[subida\] TRAVOU (\{.*\})\s*$")  # retrato do cão de guarda da subida (uma linha JSON)
RE_SUBIDA = re.compile(r"\[bot\] subida (\d+): do andar (\d+) para o (\d+), vida (\d+)")  # vida antes da cura da subida


def ler_faixa(texto: str) -> list[int]:
    inicio, _, fim = texto.partition("-")
    return list(range(int(inicio), int(fim or inicio) + 1))


def uma_semente(seed: int, dodge: float, limite_s: float, pasta_logs: Path, resultados: dict, trava: threading.Lock,
                carta: str = "ciclo", forcar: float = -1.0, forcar_cada: int = 6, plano: bool = False) -> None:
    log = pasta_logs / f"semente-{seed}.log"
    args = [GODOT, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--",
            "--autoplay=fight", "--ate-o-fim", "--com-oferta", f"--dodge={dodge:g}", "--no-shots",
            f"--seed={seed}", "--runs=8", f"--carta={(seed % 3) if carta == 'ciclo' else int(carta)}"]
    alvo_plano = PLANO_MORTE.get(seed) if plano else None
    if alvo_plano is not None:
        args += [f"--morte-alvo={alvo_plano[0]}", f"--morte-s={alvo_plano[1]:g}"]
    elif forcar >= 0.0 and seed % forcar_cada == 0:
        args += ["--morte-alvo=vencida", f"--morte-s={forcar:g}"]
    res: dict = {"semente": seed, "venceu": False, "tempo_jogo_s": None, "mortes": [], "jogou_de_novo": False,
                 "erros_de_script": 0, "avisos": [], "estourou_tempo": False, "ultima_morte": None,
                 "ultima_sala": None, "luta_vigia": None, "lutas_vigia": [], "subidas": {}, "travou": [], "morte_forcada": False, "morte_alvo": alvo_plano[0] if alvo_plano else None, "carta": (seed % 3) if carta == "ciclo" else int(carta)}
    t0 = time.time()
    p = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, creationflags=CREATE_NO_WINDOW,
                         cwd=str(ROOT))
    fim_timer = threading.Timer(limite_s, lambda: (res.__setitem__("estourou_tempo", True), p.kill()))
    fim_timer.start()
    with open(log, "w", encoding="utf-8") as f:
        for raw in p.stdout:
            linha = ANSI.sub("", raw.decode("utf-8", "replace")).rstrip()
            f.write(linha + "\n")
            if "SCRIPT ERROR" in linha:
                res["erros_de_script"] += 1
            if RE_AVISO.search(linha):
                res["avisos"].append(linha.strip())
            if "MORTE FORÇADA" in linha:
                res["morte_forcada"] = True
            m = RE_TRAVOU.search(linha)
            if m:
                try:
                    res["travou"].append(json.loads(m.group(1)))
                except json.JSONDecodeError:
                    res["travou"].append({"motivo": "retrato ilegível", "linha": linha[:300]})
                continue
            m = RE_SUBIDA.search(linha)
            if m:
                res["subidas"][int(m.group(1))] = {"para_andar": int(m.group(3)), "vida": int(m.group(4))}
                continue
            m = RE_VIGIA.search(linha)
            if m:
                # A linha [vigia] sai logo depois da linha [bot] da mesma sala: vai para a última morte e
                # para a luta com o Vigia desta semente (vitória ou derrota).
                luta = {"resultado": m.group(1), "luta_s": float(m.group(2)), "chegou_com": int(m.group(3)),
                        "vida_vigia_pct": int(m.group(4)), "ultimo_golpe": m.group(5),
                        "vida_perdida": (res["ultima_sala"] or {}).get("vida_perdida")}
                res["luta_vigia"] = luta
                res["lutas_vigia"].append(luta)
                if res["ultima_morte"] is not None and res["ultima_morte"].get("vigia") is None:
                    res["ultima_morte"]["vigia"] = luta
                continue
            m = RE_DERROTA.search(linha)
            if m:
                morte = {"sala": int(m.group(1)), "andar": int(m.group(2)), "resultado": m.group(3),
                         "tempo_sala_s": float(m.group(4)), "vida_perdida": int(m.group(5)),
                         "t_jogo_s": float(m.group(6)), "vigia": None}
                res["ultima_sala"] = {"andar": morte["andar"], "vida_perdida": morte["vida_perdida"]}
                res["ultima_morte"] = morte if m.group(3) == "DERROTA" else None
                if m.group(3) == "DERROTA":
                    res["mortes"].append(morte)
                continue
            m = RE_CONTINUA.search(linha)
            if m:
                res["venceu"] = True
                res["tempo_jogo_s"] = float(m.group(1))
                res["mortes_na_torre"] = int(m.group(2))
                continue
            if res["venceu"] and RE_RECOMECO_SALA1.search(linha):
                res["jogou_de_novo"] = True
    p.wait()
    fim_timer.cancel()
    res["codigo"] = p.returncode
    res["tempo_real_s"] = round(time.time() - t0)
    with trava:
        resultados[seed] = res
        print(f"semente {seed}: {'VENCEU' if res['venceu'] else 'NÃO VENCEU'}"
              f" em {res['tempo_jogo_s'] if res['tempo_jogo_s'] is not None else '-'} s de jogo;"
              f" mortes {len(res['mortes'])}; Jogar de novo {'ok' if res['jogou_de_novo'] else 'não'};"
              f" erros {res['erros_de_script']}; real {res['tempo_real_s']} s", flush=True)


def metricas(ordenado: list[dict]) -> dict:
    """Números do Game Designer (corte v4): vitória por tentativa (10 ÷ tentativas, cada morte é uma tentativa
    a mais), mortes por andar com as do andar 7 (o Vigia) à parte, luta com o Vigia, vida perdida na luta com
    o Vigia e a partida das vitórias. Também a vida na subida 6 (a que leva ao Vigia)."""
    vitorias = [r for r in ordenado if r["venceu"]]
    mortes = [m for r in ordenado for m in r["mortes"]]
    tentativas = len(mortes) + len(vitorias)
    lutas = [l for r in ordenado for l in r["lutas_vigia"]]
    mortes_vigia = [l for l in lutas if l.get("resultado") == "DERROTA"]
    duracoes = [l["luta_s"] for l in lutas]
    perdidas = [l["vida_perdida"] for l in lutas if l.get("vida_perdida") is not None]
    subida6 = [r["subidas"][6]["vida"] for r in ordenado if 6 in r["subidas"]]
    tempos = [r["tempo_jogo_s"] for r in vitorias if r["tempo_jogo_s"] is not None]
    mortes_por_andar: dict[str, int] = {}
    for m in mortes:
        chave = str(m["andar"])
        mortes_por_andar[chave] = mortes_por_andar.get(chave, 0) + 1

    def faixa(valores: list[float]) -> dict:
        if not valores:
            return {"n": 0}
        return {"n": len(valores), "min": round(min(valores), 1), "mediana": round(median(valores), 1),
                "max": round(max(valores), 1)}

    return {
        "sementes": len(ordenado),
        "vitorias": len(vitorias),
        "tentativas": tentativas,
        "vitoria_por_tentativa_pct": round(100.0 * len(vitorias) / tentativas, 1) if tentativas else None,
        "mortes_por_andar": dict(sorted(mortes_por_andar.items())),
        "mortes_no_vigia_andar_7": len(mortes_vigia),
        "chegaram_ao_vigia": len(lutas),
        "vigia_mata_pct_de_quem_chega": round(100.0 * len(mortes_vigia) / len(lutas), 1) if lutas else None,
        "luta_vigia_s": faixa(duracoes),
        "vida_perdida_no_vigia": faixa(perdidas),
        "vida_na_subida_6": faixa(subida6),
        "partida_vitorias_s": faixa(tempos),
        "erros_de_script": sum(r["erros_de_script"] for r in ordenado),
        "partidas": len(ordenado),
        "mortes_forcadas": sum(1 for r in ordenado if r.get("morte_forcada")),
        "mortes_forcadas_com_derrota": sum(1 for r in ordenado if r.get("morte_forcada") and r["mortes"]),
        "partidas_sem_fim": sum(1 for r in ordenado if not r["venceu"]),
        "subida_travou": sum(len(r["travou"]) for r in ordenado),
        "travamentos_com_heroi_morto": sum(1 for r in ordenado for x in r["travou"] if not (x.get("heroi") or {}).get("vivo", True)),
        "sementes_com_travamento": [r["semente"] for r in ordenado if r["travou"]],
        "travamentos": [{"semente": r["semente"], "carta": r["carta"], **x} for r in ordenado for x in r["travou"]],
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Robô da luta com o Vigia no jogo inteiro, sem janela.")
    parser.add_argument("--dodge", type=float, default=0.7, help="chance de reagir a cada golpe anunciado (0 a 1)")
    parser.add_argument("--seeds", default="1-10", help="faixa de sementes, ex.: 1-10")
    parser.add_argument("--paralelo", type=int, default=2, help="Godots ao mesmo tempo (no máximo 3)")
    parser.add_argument("--limite-s", type=float, default=1500.0, help="tempo real máximo de cada semente, s")
    parser.add_argument("--carta", default="ciclo", help="carta da oferta: ciclo (semente mod 3), 0, 1 ou 2")
    parser.add_argument("--forcar-morte", type=float, default=-1.0,
                        help="morte forçada S s depois de a sala vencer, nas sementes múltiplas de --forcar-cada")
    parser.add_argument("--forcar-cada", type=int, default=6, help="a cada quantas sementes força a morte (6 = 10 de 60)")
    parser.add_argument("--plano-morte", action="store_true", help="morte forçada pelo plano do lote de 30 (sementes 1-20)")
    args = parser.parse_args()
    seeds = ler_faixa(args.seeds)
    paralelo = max(1, min(args.paralelo, 3))
    stamp = datetime.datetime.now().strftime("%Y-%m-%d_%H%M%S") + f"_d{args.dodge:g}"
    saida = SAIDA_BASE / stamp
    pasta_logs = saida / "logs"
    pasta_logs.mkdir(parents=True, exist_ok=True)
    resultados: dict = {}
    trava = threading.Lock()
    sem = threading.Semaphore(paralelo)
    threads = []

    def trabalho(seed: int) -> None:
        with sem:
            uma_semente(seed, args.dodge, args.limite_s, pasta_logs, resultados, trava, args.carta,
                        args.forcar_morte, args.forcar_cada, args.plano_morte)

    for seed in seeds:
        t = threading.Thread(target=trabalho, args=(seed,))
        threads.append(t)
        t.start()
    for t in threads:
        t.join()

    ordenado = [resultados[s] for s in sorted(resultados)]
    met = metricas(ordenado)
    (saida / "resumo.json").write_text(json.dumps({"metricas": met, "sementes": ordenado}, ensure_ascii=False, indent=1),
                                       encoding="utf-8")
    print("metricas: " + json.dumps(met, ensure_ascii=False), flush=True)
    vencidas = [r for r in ordenado if r["venceu"]]
    tempos = [r["tempo_jogo_s"] for r in vencidas if r["tempo_jogo_s"] is not None]
    erros = sum(r["erros_de_script"] for r in ordenado)
    linhas = ["| semente | resultado | tempo de jogo (s) | mortes na torre | Jogar de novo | erros de script |",
              "|---:|---|---:|---:|---|---:|"]
    for r in ordenado:
        res_txt = "VENCEU" if r["venceu"] else ("TEMPO ESGOTADO" if r["estourou_tempo"] else "SEM FIM")
        linhas.append(f"| {r['semente']} | {res_txt} | {r['tempo_jogo_s'] if r['tempo_jogo_s'] is not None else '-'} "
                      f"| {r.get('mortes_na_torre', '-')} | {'sim' if r['jogou_de_novo'] else 'não'} | {r['erros_de_script']} |")
    mortes_txt = []
    for r in ordenado:
        for m in r["mortes"]:
            v = m["vigia"]
            detalhe = (f"; Vigia: luta {v['luta_s']:.1f} s, chegou com {v['chegou_com']}, último golpe {v['ultimo_golpe']}, "
                       f"vida dele {v['vida_vigia_pct']}%") if v else ""
            mortes_txt.append(f"- semente {r['semente']}: andar {m['andar']} (sala {m['sala']}), "
                              f"t_jogo {m['t_jogo_s']:.0f} s, vida perdida {m['vida_perdida']}{detalhe}")
    (saida / "LEIA_ME.md").write_text(
        f"# Robô do Vigia no jogo inteiro (tools/robo_vigia.py)\n\n"
        f"- Esquiva {args.dodge:g}; sementes {args.seeds}; {len(seeds)} rodadas; paralelo {paralelo}.\n"
        f"- Vitórias: {len(vencidas)} de {len(ordenado)}. Tempo de jogo médio das vitórias: "
        f"{(sum(tempos) / len(tempos)) if tempos else 0:.0f} s.\n"
        f"- Erros de script no total: {erros}.\n\n"
        "## Sementes\n\n" + "\n".join(linhas) + "\n\n"
        "## Mortes\n\n" + ("\n".join(mortes_txt) if mortes_txt else "sem mortes") + "\n\n"
        f"Repetir: `python tools/robo_vigia.py --dodge {args.dodge:g} --seeds {args.seeds} --paralelo {paralelo}`\n",
        encoding="utf-8")
    print(f"robo_vigia: {len(vencidas)} de {len(ordenado)} vitórias; erros de script {erros}. Saída: {saida}")
    falhou = erros > 0 or any(r["estourou_tempo"] or not r["venceu"] for r in ordenado)
    return 1 if falhou else 0


if __name__ == "__main__":
    sys.exit(main())
