#!/usr/bin/env python3
"""run_hidden.py - roda o jogo com render de verdade SEM janela na tela do usuario.

Por que existe: o usuario nao quer nenhuma janela do jogo aparecendo nem
roubando o foco. `--headless` resolve o que nao depende de imagem, mas troca o
renderer por um falso, entao nao serve para screenshot. Este script abre a
Godot numa "area de trabalho" separada do Windows (CreateDesktop): a janela
existe e renderiza com OpenGL de verdade, mas fica numa area que nunca e
mostrada, entao nao aparece na tela, nem na barra de tarefas, e nao pode pegar
o foco. O som sai mudo.

Uso (na raiz do projeto):

  Screenshot de uma cena depois de N quadros (60 quadros = 1 s de jogo).
  A imagem sai em 1280x720, o tamanho da janela de teste do projeto:
    python tools/run_hidden.py --shot production/qa/evidence/sala/01-inicio.png --frames 120
    python tools/run_hidden.py --shot saida.png --frames 90 --scene res://scenes/rooms/combat_room.tscn

  Qualquer outra linha de comando da Godot, com render mas sem janela visivel:
    python tools/run_hidden.py -- --windowed --resolution 1280x720 --quit-after 300

Teste que nao depende de imagem nao precisa deste script: use `--headless`.

A saida da Godot e impressa no fim. A ultima linha (`run_hidden: ...`) diz
quantas janelas do processo apareceram na tela do usuario e se ele pegou o
foco: o esperado e sempre `janelas_na_tela=0 pegou_foco=nao`. O codigo de saida
e o da Godot (124 se estourar o tempo limite, 125 se a tela foi invadida).
So funciona no Windows.
"""

from __future__ import annotations

import argparse
import ctypes
import glob
import msvcrt
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from ctypes import wintypes
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

user32 = ctypes.WinDLL("user32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)


class STARTUPINFOW(ctypes.Structure):
    _fields_ = [
        ("cb", wintypes.DWORD),
        ("lpReserved", wintypes.LPWSTR),
        ("lpDesktop", wintypes.LPWSTR),
        ("lpTitle", wintypes.LPWSTR),
        ("dwX", wintypes.DWORD),
        ("dwY", wintypes.DWORD),
        ("dwXSize", wintypes.DWORD),
        ("dwYSize", wintypes.DWORD),
        ("dwXCountChars", wintypes.DWORD),
        ("dwYCountChars", wintypes.DWORD),
        ("dwFillAttribute", wintypes.DWORD),
        ("dwFlags", wintypes.DWORD),
        ("wShowWindow", wintypes.WORD),
        ("cbReserved2", wintypes.WORD),
        ("lpReserved2", ctypes.c_void_p),
        ("hStdInput", wintypes.HANDLE),
        ("hStdOutput", wintypes.HANDLE),
        ("hStdError", wintypes.HANDLE),
    ]


class PROCESS_INFORMATION(ctypes.Structure):
    _fields_ = [
        ("hProcess", wintypes.HANDLE),
        ("hThread", wintypes.HANDLE),
        ("dwProcessId", wintypes.DWORD),
        ("dwThreadId", wintypes.DWORD),
    ]


user32.CreateDesktopW.restype = wintypes.HANDLE
user32.CreateDesktopW.argtypes = [
    wintypes.LPCWSTR, wintypes.LPCWSTR, ctypes.c_void_p,
    wintypes.DWORD, wintypes.DWORD, ctypes.c_void_p,
]
user32.CloseDesktop.argtypes = [wintypes.HANDLE]
user32.GetForegroundWindow.restype = wintypes.HWND
user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
user32.IsWindowVisible.argtypes = [wintypes.HWND]
ENUM_PROC = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
user32.EnumWindows.argtypes = [ENUM_PROC, wintypes.LPARAM]
kernel32.CreateProcessW.argtypes = [
    wintypes.LPCWSTR, wintypes.LPWSTR, ctypes.c_void_p, ctypes.c_void_p,
    wintypes.BOOL, wintypes.DWORD, ctypes.c_void_p, wintypes.LPCWSTR,
    ctypes.POINTER(STARTUPINFOW), ctypes.POINTER(PROCESS_INFORMATION),
]
kernel32.WaitForSingleObject.argtypes = [wintypes.HANDLE, wintypes.DWORD]
kernel32.GetExitCodeProcess.argtypes = [wintypes.HANDLE, ctypes.POINTER(wintypes.DWORD)]
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]

GENERIC_ALL = 0x10000000
STARTF_USESTDHANDLES = 0x00000100
CREATE_NO_WINDOW = 0x08000000
WAIT_TIMEOUT = 0x00000102


def find_godot() -> str:
    """O executavel da Godot: variavel GODOT, senao engine.path do project.yaml.

    Usa o .exe sem console quando ele existe ao lado: o `_console.exe` so
    repassa a chamada e abriria um segundo processo.
    """
    path = os.environ.get("GODOT", "")
    if not path:
        text = (ROOT / "project.yaml").read_text(encoding="utf-8")
        match = re.search(r'^\s+path:\s*"([^"]+)"', text, re.MULTILINE)
        if not match:
            sys.exit("run_hidden: engine.path nao esta no project.yaml e GODOT nao foi definida")
        path = match.group(1)
    plain = path.replace("_console.exe", ".exe")
    if plain != path and os.path.isfile(plain):
        path = plain
    if not os.path.isfile(path):
        sys.exit(f"run_hidden: executavel da Godot nao encontrado: {path}")
    return path


def windows_on_user_desktop(pid: int) -> int:
    """Quantas janelas do processo `pid` existem na area de trabalho do usuario."""
    found = 0

    def visit(hwnd: int, _lparam: int) -> bool:
        nonlocal found
        owner = wintypes.DWORD(0)
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        if owner.value == pid:
            found += 1
        return True

    user32.EnumWindows(ENUM_PROC(visit), 0)
    return found


def foreground_pid() -> int:
    owner = wintypes.DWORD(0)
    hwnd = user32.GetForegroundWindow()
    if hwnd:
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
    return owner.value


def run_hidden(godot_args: list[str], timeout_s: float) -> tuple[int, str, int, bool]:
    """Roda a Godot na area de trabalho oculta.

    Devolve (codigo de saida, saida de texto, maximo de janelas vistas na tela
    do usuario, se o processo chegou a ficar com o foco).
    """
    godot = find_godot()
    desktop_name = f"TorreDasHorasOculto{os.getpid()}"
    desktop = user32.CreateDesktopW(desktop_name, None, None, 0, GENERIC_ALL, None)
    if not desktop:
        sys.exit(f"run_hidden: CreateDesktop falhou (erro {ctypes.get_last_error()})")

    log_fd, log_path = tempfile.mkstemp(prefix="run_hidden_", suffix=".log")
    os.close(log_fd)
    log_file = open(log_path, "wb")
    nul_file = open(os.devnull, "rb")
    out_handle = msvcrt.get_osfhandle(log_file.fileno())
    in_handle = msvcrt.get_osfhandle(nul_file.fileno())
    os.set_handle_inheritable(out_handle, True)
    os.set_handle_inheritable(in_handle, True)

    startup = STARTUPINFOW()
    startup.cb = ctypes.sizeof(STARTUPINFOW)
    startup.lpDesktop = f"WinSta0\\{desktop_name}"
    startup.dwFlags = STARTF_USESTDHANDLES
    startup.hStdInput = in_handle
    startup.hStdOutput = out_handle
    startup.hStdError = out_handle
    info = PROCESS_INFORMATION()
    command = ctypes.create_unicode_buffer(subprocess.list2cmdline([godot, *godot_args]))

    max_windows = 0
    took_focus = False
    exit_code = 1
    try:
        created = kernel32.CreateProcessW(
            None, command, None, None, True, CREATE_NO_WINDOW, None, str(ROOT),
            ctypes.byref(startup), ctypes.byref(info),
        )
        if not created:
            sys.exit(f"run_hidden: CreateProcess falhou (erro {ctypes.get_last_error()})")
        deadline = time.monotonic() + timeout_s
        timed_out = False
        while kernel32.WaitForSingleObject(info.hProcess, 25) == WAIT_TIMEOUT:
            max_windows = max(max_windows, windows_on_user_desktop(info.dwProcessId))
            took_focus = took_focus or foreground_pid() == info.dwProcessId
            if time.monotonic() > deadline:
                timed_out = True
                subprocess.run(
                    ["taskkill", "/PID", str(info.dwProcessId), "/T", "/F"],
                    capture_output=True, creationflags=CREATE_NO_WINDOW, check=False,
                )
                kernel32.WaitForSingleObject(info.hProcess, 5000)
                break
        code = wintypes.DWORD(0)
        kernel32.GetExitCodeProcess(info.hProcess, ctypes.byref(code))
        exit_code = 124 if timed_out else code.value
        kernel32.CloseHandle(info.hThread)
        kernel32.CloseHandle(info.hProcess)
    finally:
        log_file.close()
        nul_file.close()
        user32.CloseDesktop(desktop)

    output = Path(log_path).read_text(encoding="utf-8", errors="replace")
    os.unlink(log_path)
    return exit_code, output, max_windows, took_focus


def main() -> int:
    if sys.platform != "win32":
        sys.exit("run_hidden: so funciona no Windows")
    parser = argparse.ArgumentParser(
        description="Roda a Godot com render de verdade, sem janela na tela do usuario.",
    )
    parser.add_argument("--shot", metavar="ARQUIVO.png", help="salva um screenshot neste caminho e sai")
    parser.add_argument("--frames", type=int, default=90, help="quadros antes do screenshot (60 = 1 s de jogo); padrao 90")
    parser.add_argument("--scene", default="", help="cena a abrir no modo --shot; padrao: a cena inicial do projeto")
    parser.add_argument("--timeout", type=float, default=180.0, help="tempo limite em segundos; padrao 180")
    parser.add_argument("godot_args", nargs="*", help="depois de `--`: argumentos passados direto para a Godot")
    options = parser.parse_args()

    args = ["--path", str(ROOT), "--audio-driver", "Dummy"]
    movie_dir = ""
    if options.shot:
        if options.frames < 1:
            sys.exit("run_hidden: --frames precisa ser 1 ou mais")
        movie_dir = tempfile.mkdtemp(prefix="run_hidden_shot_")
        args += [
            "--windowed", "--resolution", "1280x720", "--disable-vsync",
            "--write-movie", str(Path(movie_dir) / "frame.png"),
            "--quit-after", str(options.frames),
        ]
        args += options.godot_args
        if options.scene:
            args.append(options.scene)
    else:
        if not options.godot_args:
            parser.error("passe --shot ARQUIVO.png, ou os argumentos da Godot depois de `--`")
        args += options.godot_args

    exit_code, output, max_windows, took_focus = run_hidden(args, options.timeout)
    sys.stdout.write(output)
    if output and not output.endswith("\n"):
        sys.stdout.write("\n")

    shot_note = ""
    if options.shot:
        frames = sorted(glob.glob(str(Path(movie_dir) / "frame*.png")))
        if frames:
            target = Path(options.shot)
            if not target.is_absolute():
                target = Path.cwd() / target
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(frames[-1], target)
            shot_note = f" screenshot={target} quadros_gravados={len(frames)}"
        else:
            shot_note = " screenshot=NAO_GERADO"
            exit_code = exit_code or 1
        shutil.rmtree(movie_dir, ignore_errors=True)

    invaded = max_windows > 0 or took_focus
    sys.stdout.flush()
    print(
        f"run_hidden: saida={exit_code} janelas_na_tela={max_windows} "
        f"pegou_foco={'SIM' if took_focus else 'nao'}{shot_note}",
        file=sys.stderr,
    )
    if invaded and exit_code == 0:
        return 125
    return exit_code


if __name__ == "__main__":
    sys.exit(main())
