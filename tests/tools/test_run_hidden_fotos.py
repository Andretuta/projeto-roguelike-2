# -*- coding: utf-8 -*-
"""Teste da trava de fotos do tools/run_hidden.py (01/12/2026, [2] Programador Lider).

A trava recusa gravar fotos onde ja ha fotos (--shot em arquivo que existe, --shots=PASTA com .png), a menos
que venha --sobrescrever. Nao abre a Godot: a recusa acontece antes. Rodar, na raiz do projeto:
    python -I -m unittest discover -s tests/tools -p "test_*.py"
"""
import os
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "tools"))

import run_hidden  # noqa: E402  (so define funcoes; nada roda sem __main__)


def foto(caminho: Path) -> None:
    caminho.parent.mkdir(parents=True, exist_ok=True)
    caminho.write_bytes(b"\x89PNG\r\n\x1a\n")


class TravaDeFotos(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.pasta = Path(self.tmp.name) / "fotos"
        self.pasta.mkdir()

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_pasta_vazia_ou_inexistente_passa(self) -> None:
        self.assertEqual(run_hidden.photo_refusal([f"--shots={self.pasta}"], "", False), "")
        self.assertEqual(run_hidden.photo_refusal([f"--shots={self.pasta / 'nova'}"], "", False), "")

    def test_pasta_com_foto_e_recusada_com_mensagem_clara(self) -> None:
        foto(self.pasta / "01-inicio.png")
        mensagem = run_hidden.photo_refusal(["--windowed", "--", "--autoplay=idle", f"--shots={self.pasta}"], "", False)
        self.assertIn("RODADA RECUSADA", mensagem)
        self.assertIn("01-inicio.png", mensagem)
        self.assertIn("--sobrescrever", mensagem)
        self.assertIn("pasta nova", mensagem)

    def test_sobrescrever_libera(self) -> None:
        foto(self.pasta / "01-inicio.png")
        self.assertEqual(run_hidden.photo_refusal([f"--shots={self.pasta}"], "", True), "")

    def test_subpasta_e_outros_arquivos_nao_contam(self) -> None:
        foto(self.pasta / "antigo" / "velha.png")
        (self.pasta / "LEIAME.txt").write_text("nota", encoding="utf-8")
        self.assertEqual(run_hidden.photo_refusal([f"--shots={self.pasta}"], "", False), "")

    def test_shot_em_arquivo_que_existe_e_recusado(self) -> None:
        alvo = self.pasta / "01.png"
        self.assertEqual(run_hidden.photo_refusal([], str(alvo), False), "")
        foto(alvo)
        self.assertIn("ja existe", run_hidden.photo_refusal([], str(alvo), False))
        self.assertEqual(run_hidden.photo_refusal([], str(alvo), True), "")

    def test_res_barra_barra_resolve_para_a_raiz_do_projeto(self) -> None:
        self.assertEqual(run_hidden.resolve_photo_path("res://production/x"), RAIZ / "production" / "x")
        self.assertIsNone(run_hidden.resolve_photo_path("user://fotos"))

    def test_linha_de_comando_recusa_com_codigo_2_sem_abrir_a_godot(self) -> None:
        foto(self.pasta / "01-inicio.png")
        inicio = time.monotonic()
        resultado = subprocess.run(
            [sys.executable, "-I", str(RAIZ / "tools" / "run_hidden.py"), "--timeout", "5", "--",
             "--windowed", "--", "--autoplay=idle", f"--shots={self.pasta}"],
            capture_output=True, text=True, encoding="utf-8", errors="replace", cwd=str(RAIZ), check=False)
        self.assertEqual(resultado.returncode, 2, resultado.stderr)
        self.assertIn("RODADA RECUSADA", resultado.stderr)
        self.assertLess(time.monotonic() - inicio, 5.0, "a recusa tem de vir antes de abrir a Godot")
        self.assertEqual([p.name for p in self.pasta.glob("*.png")], ["01-inicio.png"])


if __name__ == "__main__":
    unittest.main()
