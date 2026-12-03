# -*- coding: utf-8 -*-
"""pose_tiro.py - pose de mira do Atirador (rodada do Diretor de Arte, 01/12/2026).
Duas mãos na besta (a esquerda no cabo de trás, onde a besta está soldada; a direita de apoio no fuste, na frente do cabo),
joelhos dobrados, pés afastados (~1,5 ombro) um à frente do outro, peso na perna da frente, tronco girado ~16° para a mira.
Uma função por assunto: pernas_tiro (IK dos pés no chão), bracos_tiro (IK das mãos na besta)."""
import math
import bpy
import numpy as np
from mathutils import Vector
import pose_lib as P
import pose_extra as X

EIXO_BESTA = (0.657, -0.129, -0.743)
PONTO_FUSTE = (0.079, 0.095, 0.475)      # no repouso da L_Hand: t = -0.02 do eixo da besta (atrás do arco, onde a direita segura)
DIR_PE = None                             # direção do osso do pé no repouso (preenchida em guarda_repouso)
REPOUSO = {}


def z_minimo_malha():
    """Z mais baixo da malha na pose atual (solas dos pés), em metros."""
    ob = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    n = len(me.vertices)
    co = np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", co)
    ev.to_mesh_clear()
    z = co.reshape(n, 3)[:, 2]
    return float(z.min()) * float(ob.matrix_world.to_scale()[2])


def guarda_repouso(arm):
    """Chame logo depois de P.zera(arm): memoriza tornozelos e direção dos pés do repouso."""
    REPOUSO["z_sola"] = z_minimo_malha()
    for l in ("L", "R"):
        REPOUSO[l + "_tornozelo"] = P.cabeca(arm, f"{l}_Foot").copy()
        REPOUSO[l + "_pedir"] = (P.ponta(arm, f"{l}_Foot") - P.cabeca(arm, f"{l}_Foot")).normalized()


def pernas_tiro(arm, e, frente="R", a=0.075, b=0.05, dy=0.025, queda=0.013, desloca=(0.02, -0.02)):
    """e: 0 = repouso, 1 = postura de tiro. O quadril desce (queda) e vai um pouco para a perna da frente (peso nela);
    os pés ficam no chão (IK dos dois ossos): o da frente a 'a' m à frente do quadril, o de trás 'b' m atrás, e ambos
    mais abertos (dy por lado). Quanto maior a queda, mais os joelhos dobram."""
    atras = "L" if frente == "R" else "R"
    lado = {"L": 1.0, "R": -1.0}
    X.translada(arm, "Hip", (desloca[0] * e, desloca[1] * e, -queda * e))
    hx = P.cabeca(arm, "Hip").x
    for l, alvo_x in ((frente, hx + a), (atras, hx - b)):
        t = REPOUSO[l + "_tornozelo"].copy()
        t.x = t.x + (alvo_x - t.x) * e
        t.y += lado[l] * dy * e
        X.ik2(arm, f"{l}_Thigh", f"{l}_Calf", f"{l}_Foot", t, Vector((1.0, 0.0, 0.0)))
        P.rot_para(arm, f"{l}_Foot", REPOUSO[l + "_pedir"])


def flexao_joelho(arm, l):
    """Ângulo de dobra do joelho em graus (0 = perna esticada)."""
    a = P.cabeca(arm, f"{l}_Thigh"); b = P.cabeca(arm, f"{l}_Calf"); c = P.cabeca(arm, f"{l}_Foot")
    u = (b - a).normalized(); v = (c - b).normalized()
    return math.degrees(math.acos(max(-1.0, min(1.0, u.dot(v)))))


def dist_mao_besta(arm, ob, idx_besta):
    """Menor distância (m) de cada ponto da mão direita (pulso, meio, nós dos dedos) à malha da besta, na pose atual."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = ev.to_mesh()
    V = np.array([ob.matrix_world @ v.co for v in me.vertices])[idx_besta]
    ev.to_mesh_clear()
    h = P.cabeca(arm, "R_Hand"); t = P.ponta(arm, "R_Hand")
    out = {}
    for nome, p in (("pulso", h), ("meio", (h + t) * 0.5), ("nos", t)):
        out[nome] = float(np.linalg.norm(V - np.array(p), axis=1).min())
    return out


def guarda_repouso_se_preciso(arm):
    """Os tornozelos do repouso são lidos UMA vez, com o esqueleto zerado (antes de qualquer pose)."""
    if not REPOUSO:
        raise RuntimeError("chame pose_tiro.guarda_repouso(arm) logo depois de P.zera(arm), em aplica()")
