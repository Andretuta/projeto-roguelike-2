"""arte_qc aceita o relevo em METADE da largura e da altura da cor (atlas recortado do heroi,
01/12/2026) e recusa um tamanho que nao e igual nem metade. Sem janela e sem Godot: imagens sinteticas
numa pasta temporaria. Rodar: python -I -m unittest discover -s tests/tools -p "test_*.py"
"""
import importlib.util
import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location("arte_qc", RAIZ / "tools" / "arte_qc.py")
arte_qc = importlib.util.module_from_spec(spec)
spec.loader.exec_module(arte_qc)


def cor_com_quadrado(w, h):
    a = np.zeros((h, w, 4), dtype=np.uint8)
    a[h // 4: 3 * h // 4, w // 4: 3 * w // 4] = (200, 190, 180, 255)
    return a


def relevo(w, h, cor):
    """Relevo reto (128,128,255) com alfa cheio onde a cor tem figura, e vetor ok dentro."""
    a = np.zeros((h, w, 4), dtype=np.uint8)
    a[..., :3] = (128, 128, 255)
    a[..., 3] = 255
    return a


class AtlasMeiaResolucao(unittest.TestCase):
    def mede(self, w_cor, h_cor, w_n, h_n, nome="char_teste_atlas_unico"):
        with tempfile.TemporaryDirectory() as tmp:
            pasta = Path(tmp)
            Image.fromarray(cor_com_quadrado(w_cor, h_cor)).save(pasta / (nome + ".png"))
            Image.fromarray(relevo(w_n, h_n, None)).save(pasta / (nome + "_n.png"))
            return arte_qc.mede_normais(str(pasta / (nome + "_n.png")))

    def test_half_resolution_normals_are_accepted(self):
        r = self.mede(64, 64, 32, 32)
        self.assertEqual(r["erros_nome"], [])
        self.assertTrue(r.get("relevo_meia_resolucao"))

    def test_same_size_normals_are_accepted(self):
        r = self.mede(64, 64, 64, 64, nome="char_teste_atlas_unico")
        self.assertEqual(r["erros_nome"], [])
        self.assertFalse(r.get("relevo_meia_resolucao", False))

    def test_other_sizes_are_refused(self):
        r = self.mede(64, 64, 48, 48)
        self.assertTrue(any("tamanho diferente" in e for e in r["erros_nome"]), r["erros_nome"])

    def test_atlas_name_needs_no_frame_size(self):
        erros, quadro = arte_qc.confere_nome("char_heroi_atlas_unico.png", 1020, 2884)
        self.assertEqual(erros, [])
        self.assertIsNone(quadro)
        erros, quadro = arte_qc.confere_nome("char_heroi_atlas_unico_n.png", 510, 1442)
        self.assertEqual(erros, [])

    def test_a_strip_name_without_size_still_fails(self):
        erros, _ = arte_qc.confere_nome("char_heroi_idle_se.png", 256, 256)
        self.assertTrue(any("nome sem tamanho" in e for e in erros))

    def test_the_real_hero_atlas_passes(self):
        cor = RAIZ / "assets" / "art" / "characters" / "char_heroi_atlas_unico.png"
        normal = RAIZ / "assets" / "art" / "characters" / "char_heroi_atlas_unico_n.png"
        if not cor.exists() or not normal.exists():
            self.skipTest("o atlas do heroi ainda nao esta na pasta")
        r = arte_qc.mede_normais(str(normal))
        self.assertEqual(r["erros_nome"], [])
        self.assertTrue(r.get("relevo_meia_resolucao"))
        self.assertGreaterEqual(r.get("vetor_ok_pct", 0.0), 99.0)


if __name__ == "__main__":
    unittest.main()
