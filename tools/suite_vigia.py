#!/usr/bin/env python3
"""Vigia da suíte de testes do TIMERUSH (GUT + smokes), sempre sem janela.

Roda a suíte com a Godot em `--headless`, SEM `-glog`: o padrão do projeto imprime
"* nome_do_teste" a cada teste e não imprime os asserts que passam. Com -glog=2 ou 3
a caixa de texto interna do GUT guarda cada linha e estoura a memória (achado de
02/12/2026, test_hora_da_sala com 10000 ofertas).

Grava num log com hora cada linha da saída e marca o INÍCIO de cada parte, script e
teste. Mata a Godot (a árvore inteira) e sai com erro se:
  - a rodada passa do limite de tempo (124);
  - a memória privada da Godot passa do limite (126);
  - uma parte dá SCRIPT ERROR e fica sem saída por GRACA_ERRO_S segundos (125; segue a próxima parte).
Recusa começar (3) se já houver outra suíte da Godot rodando; não mata nada de outro agente.

Uso (uma linha):
  python tools/suite_vigia.py [--limite-min 6] [--memoria-mb 2048] [--so-gut | --so-smoke] [--gdir res://tests/unit]

Saída: E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/vigia-suite/<AAAA-MM-DD_HHMMSS>/log.txt
Códigos: 0 tudo passou; 1 alguma parte falhou; 3 recusado; 124 tempo; 125 SCRIPT ERROR preso; 126 memória.
"""

import argparse
import ctypes
import datetime
import os
import re
import subprocess
import sys
import threading
import time
from ctypes import wintypes
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOG_BASE = Path("E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/vigia-suite")
ANSI = re.compile(r"\x1b\[[0-9;]*m|\[[0-9;]*m")
RE_SCRIPT = re.compile(r"^(res://\S+\.gd)$")
RE_TESTE = re.compile(r"^\* (test_\w+)")
CREATE_NO_WINDOW = 0x08000000  # não abre janela de console no Windows
GRACA_ERRO_S = 30.0  # depois de SCRIPT ERROR, quantos segundos sem saída antes de matar
CHECA_A_CADA_S = 2.0  # de quanto em quanto tempo olha tempo e memória
LIMITE_MIN_PADRAO = 6.0
LIMITE_MEM_PADRAO_MB = 2048


def achar_godot() -> str:
    """Mesma regra do run_hidden.py: variável GODOT, senão engine.path do project.yaml."""
    caminho = os.environ.get("GODOT", "")
    if not caminho:
        texto = (ROOT / "project.yaml").read_text(encoding="utf-8")
        achado = re.search(r'^\s+path:\s*"([^"]+)"', texto, re.MULTILINE)
        if not achado:
            sys.exit("suite_vigia: engine.path não está no project.yaml e GODOT não foi definida")
        caminho = achado.group(1)
    simples = caminho.replace("_console.exe", ".exe")
    if simples != caminho and os.path.isfile(simples):
        caminho = simples
    if not os.path.isfile(caminho):
        sys.exit(f"suite_vigia: executável da Godot não encontrado: {caminho}")
    return caminho


def agora() -> str:
    return datetime.datetime.now().strftime("%H:%M:%S.%f")[:-3]


def passos(args):
    base = ["--headless", "--path", str(ROOT)]
    if not args.so_smoke:
        yield ("gut", base + ["-s", "res://addons/gut/gut_cmdln.gd", f"-gdir={args.gdir}", "-gexit"])
    if not args.so_gut:
        for arquivo in sorted((ROOT / "tests" / "smoke").glob("*_check.gd")):
            yield (arquivo.stem, base + ["-s", f"res://tests/smoke/{arquivo.name}"])


def suites_rodando() -> list[tuple[int, str]]:
    """Godots que estão rodando a suíte (GUT ou smokes). Só lê; não mata nada."""
    script = ("Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'Godot*' -and "
              "$_.CommandLine -match 'gut_cmdln|res://tests/' } | "
              "ForEach-Object { $_.ProcessId.ToString() + ' ' + $_.CommandLine }")
    try:
        saida = subprocess.run(["powershell", "-NoProfile", "-Command", script], capture_output=True,
                               text=True, timeout=90, creationflags=CREATE_NO_WINDOW).stdout
    except (subprocess.SubprocessError, OSError) as erro:
        sys.exit(f"suite_vigia: não consegui listar os processos da Godot ({erro}); não comecei, por segurança")
    achados = []
    for linha in saida.splitlines():
        pid, _, cmd = linha.strip().partition(" ")
        if pid.isdigit():
            achados.append((int(pid), cmd))
    return achados


class _ContadoresMemoria(ctypes.Structure):
    _fields_ = [("cb", wintypes.DWORD), ("PageFaultCount", wintypes.DWORD),
                ("PeakWorkingSetSize", ctypes.c_size_t), ("WorkingSetSize", ctypes.c_size_t),
                ("QuotaPeakPagedPoolUsage", ctypes.c_size_t), ("QuotaPagedPoolUsage", ctypes.c_size_t),
                ("QuotaPeakNonPagedPoolUsage", ctypes.c_size_t), ("QuotaNonPagedPoolUsage", ctypes.c_size_t),
                ("PagefileUsage", ctypes.c_size_t), ("PeakPagefileUsage", ctypes.c_size_t)]


def memoria_mb(pid: int) -> float:
    """Memória privada (commit) do processo, em MB. Devolve 0 se não der para ler."""
    kernel = ctypes.WinDLL("kernel32", use_last_error=True)
    psapi = ctypes.WinDLL("psapi")
    kernel.OpenProcess.restype = ctypes.c_void_p
    handle = kernel.OpenProcess(0x0410, False, pid)  # PROCESS_QUERY_INFORMATION | PROCESS_VM_READ
    if not handle:
        return 0.0
    try:
        cont = _ContadoresMemoria()
        cont.cb = ctypes.sizeof(cont)
        if psapi.GetProcessMemoryInfo(handle, ctypes.byref(cont), cont.cb):
            return cont.PagefileUsage / 1048576
        return 0.0
    finally:
        kernel.CloseHandle(handle)


def matar_arvore(proc: subprocess.Popen) -> None:
    subprocess.run(["taskkill", "/F", "/T", "/PID", str(proc.pid)],
                   capture_output=True, creationflags=CREATE_NO_WINDOW)
    if proc.poll() is None:
        proc.kill()


def ler_saida(proc, log, estado) -> None:
    """Lê a saída da Godot linha a linha, grava com hora e guarda o último início."""
    for bruto in iter(proc.stdout.readline, b""):
        linha = ANSI.sub("", bruto.decode("utf-8", "replace")).rstrip("\r\n")
        estado["ultima_saida"] = time.monotonic()
        if "SCRIPT ERROR" in linha and "erro_em" not in estado:
            estado["erro_em"] = time.monotonic()
        achado = RE_SCRIPT.match(linha.strip())
        if achado:
            estado["script"] = achado.group(1)
            estado["teste"] = "-"
            estado["inicio_teste"] = time.monotonic()
            log.write(f"{agora()} >> INICIO script {achado.group(1)}\n")
        else:
            teste = RE_TESTE.match(linha)
            if teste:
                estado["teste"] = teste.group(1)
                estado["inicio_teste"] = time.monotonic()
                log.write(f"{agora()} >> INICIO teste {teste.group(1)} ({estado.get('script', '?')})\n")
        log.write(f"{agora()} {linha}\n")
        log.flush()


def abortar(proc, leitor, log, nome, estado, codigo, motivo) -> int:
    """Mata a Godot, grava o motivo e o último script e teste iniciados."""
    matar_arvore(proc)
    proc.wait()
    leitor.join(timeout=5)
    agora_s = time.monotonic()
    log.write(f"{agora()} !!! {motivo} (parte {nome})\n")
    log.write(f"{agora()} !!! último script iniciado: {estado['script']}\n")
    log.write(f"{agora()} !!! último teste iniciado: {estado['teste']} "
              f"(há {agora_s - estado['inicio_teste']:.0f} s); "
              f"sem nenhuma linha de saída há {agora_s - estado['ultima_saida']:.0f} s\n")
    log.flush()
    return codigo


def rodar_passo(nome, godot_args, godot, log, prazo, limite_mem_mb, estado) -> int:
    """Roda uma parte da suíte e devolve o código de saída (124, 125 ou 126 são de vigia)."""
    log.write(f"{agora()} === PARTE {nome}: {godot} {' '.join(godot_args)}\n")
    log.flush()
    # Smoke não imprime marcador de início: a parte inteira conta como o script iniciado.
    estado.update(script=nome, teste="-", ultima_saida=time.monotonic(), inicio_teste=time.monotonic())
    estado.pop("erro_em", None)
    proc = subprocess.Popen([godot] + godot_args, cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, creationflags=CREATE_NO_WINDOW)
    leitor = threading.Thread(target=ler_saida, args=(proc, log, estado), daemon=True)
    leitor.start()
    while True:
        restante = prazo - time.monotonic()
        if restante <= 0:
            return abortar(proc, leitor, log, nome, estado, 124,
                           "ESTOURO: a rodada passou do tempo limite e a Godot foi morta")
        try:
            codigo = proc.wait(timeout=min(CHECA_A_CADA_S, restante))
            break
        except subprocess.TimeoutExpired:
            pass
        mem = memoria_mb(proc.pid)
        if mem > limite_mem_mb:
            return abortar(proc, leitor, log, nome, estado, 126,
                           f"MEMÓRIA: a Godot chegou a {mem:.0f} MB (limite {limite_mem_mb} MB) e foi morta")
        # SCRIPT ERROR (erro de execução num script) e depois silêncio: a Godot fica viva
        # sem sair (um -s com erro não chega ao quit). Mata depois de GRACA_ERRO_S sem saída.
        erro = estado.get("erro_em")
        if erro is not None and time.monotonic() - estado["ultima_saida"] > GRACA_ERRO_S:
            return abortar(proc, leitor, log, nome, estado, 125,
                           f"SCRIPT ERROR e {GRACA_ERRO_S:.0f} s sem saída: a Godot ficou viva e foi morta")
    leitor.join(timeout=10)
    log.write(f"{agora()} === FIM {nome}: saída {codigo}\n")
    log.flush()
    return codigo


def main() -> int:
    parser = argparse.ArgumentParser(description="Roda a suíte com vigia de tempo, memória e log por teste (sem janela).")
    parser.add_argument("--limite-min", type=float, default=LIMITE_MIN_PADRAO,
                        help="tempo máximo da rodada inteira, em minutos (padrão 6)")
    parser.add_argument("--memoria-mb", type=int, default=LIMITE_MEM_PADRAO_MB,
                        help="memória privada máxima da Godot, em MB (padrão 2048)")
    parser.add_argument("--gdir", default="res://tests/unit", help="pasta dos testes GUT")
    grupo = parser.add_mutually_exclusive_group()
    grupo.add_argument("--so-gut", action="store_true", help="só os testes GUT")
    grupo.add_argument("--so-smoke", action="store_true", help="só os tests/smoke/*_check.gd")
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")

    ocupadas = suites_rodando()
    if ocupadas:
        lista = ", ".join(f"PID {pid}" for pid, _ in ocupadas)
        print(f"suite_vigia: RECUSADO: já há outra suíte da Godot rodando ({lista}). "
              "Uma rodada inteira por vez na máquina: espere ela terminar. Não matei nada.")
        return 3

    godot = achar_godot()
    pasta = LOG_BASE / datetime.datetime.now().strftime("%Y-%m-%d_%H%M%S")
    pasta.mkdir(parents=True, exist_ok=True)
    caminho_log = pasta / "log.txt"
    prazo = time.monotonic() + args.limite_min * 60
    estado = {"script": "-", "teste": "-", "ultima_saida": time.monotonic(), "inicio_teste": time.monotonic()}
    codigos = {}
    abortada = None

    with open(caminho_log, "w", encoding="utf-8") as log:
        log.write(f"{agora()} vigia da suíte: limite {args.limite_min:g} min; memória {args.memoria_mb} MB; godot {godot}\n")
        for nome, godot_args in passos(args):
            codigo = rodar_passo(nome, godot_args, godot, log, prazo, args.memoria_mb, estado)
            codigos[nome] = codigo
            if codigo in (124, 126):
                abortada = codigo
                break
        log.write(f"{agora()} resumo: " + ", ".join(f"{k}={v}" for k, v in codigos.items()) + "\n")

    if abortada is not None:
        motivo = "tempo limite" if abortada == 124 else f"memória acima de {args.memoria_mb} MB"
        print(f"suite_vigia: ABORTADO por {motivo}. Último script iniciado: {estado['script']}. "
              f"Último teste iniciado: {estado['teste']} (há {time.monotonic() - estado['inicio_teste']:.0f} s). "
              f"Sem saída há {time.monotonic() - estado['ultima_saida']:.0f} s. Log: {caminho_log}")
        return abortada
    falhou = any(v != 0 for v in codigos.values())
    print(f"suite_vigia: {'FALHOU' if falhou else 'passou'} "
          f"({', '.join(f'{k}={v}' for k, v in codigos.items())}). Log: {caminho_log}")
    return 1 if falhou else 0


if __name__ == "__main__":
    sys.exit(main())
