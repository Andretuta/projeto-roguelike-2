# -*- coding: utf-8 -*-
"""render_vigia_guia.py - roda o render_vigia.py do Vigia v3 (mesma camera, escala e pivo [256,468]) com poses retargetadas (anim_guia.py) no lugar do anim_vigia.py.
blender -b --factory-startup --python render_vigia_guia.py -- ferr=... saida=... glb=... anims=g_parado,... dirs=se ss=2 taa=4   (env VIGIA_GUIA_CFG=<json>)"""
import os, sys, runpy
AQUI = os.path.dirname(os.path.abspath(__file__))
FERR = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\vigia\ferramentas"
sys.path.insert(0, FERR)
sys.path.insert(0, AQUI)
import anim_guia
sys.modules["anim_vigia"] = anim_guia
runpy.run_path(os.path.join(FERR, "render_vigia.py"), run_name="__main__")
