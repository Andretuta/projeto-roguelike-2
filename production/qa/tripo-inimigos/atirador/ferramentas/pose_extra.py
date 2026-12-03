# -*- coding: utf-8 -*-
"""pose_extra.py - extras de pose em espaço de mundo (Atirador): translada, apunta, ik2, besta rígida na mão."""
import math
import bpy
from mathutils import Matrix, Vector
from pose_lib import cabeca, ponta, gira, VF, VL, VZ, VX, VY  # noqa: F401


def _aplica_rot(arm, nome, h, q):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    M = AW @ pb.matrix
    pb.matrix = AW.inverted() @ (Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ M)
    bpy.context.view_layer.update()


def translada(arm, nome, v):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    pb.matrix = AW.inverted() @ (Matrix.Translation(Vector(v)) @ (AW @ pb.matrix))
    bpy.context.view_layer.update()


def apunta(arm, nome, filho, alvo, frac=1.0):
    """Gira 'nome' (e filhos) em torno do head dele para que head(filho) fique na direção de alvo (ponto de mundo)."""
    h = cabeca(arm, nome)
    f = cabeca(arm, filho)
    d = (f - h).normalized()
    t = (Vector(alvo) - h).normalized()
    q = d.rotation_difference(t)
    if frac != 1.0:
        q = Matrix.Identity(3).to_quaternion().slerp(q, frac)
    _aplica_rot(arm, nome, h, q)


def ik2(arm, sup, med, fim, alvo, polo):
    """IK de dois ossos: sup (ombro) -> med (cotovelo) -> fim (pulso) até alvo; polo = para onde aponta o cotovelo."""
    S = cabeca(arm, sup)
    E = cabeca(arm, med)
    W = cabeca(arm, fim)
    l1 = (E - S).length
    l2 = (W - E).length
    T = Vector(alvo)
    d = (T - S).length
    d = max(min(d, l1 + l2 - 1e-4), abs(l1 - l2) + 1e-4)
    dirv = (T - S).normalized()
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(l1 * l1 - a * a, 0.0))
    pol = Vector(polo)
    perp = pol - dirv * pol.dot(dirv)
    perp = perp.normalized() if perp.length > 1e-6 else Vector((0, 0, 1))
    Ep = S + dirv * a + perp * h
    apunta(arm, sup, med, Ep)
    apunta(arm, med, fim, T)


def eixo_besta(arm, eixo_rest, osso="L_Hand"):
    pb = arm.pose.bones[osso]
    rest = arm.data.bones[osso].matrix_local
    return ((pb.matrix.to_3x3() @ rest.to_3x3().inverted()) @ Vector(eixo_rest)).normalized()


def alinha_besta(arm, eixo_rest, alvo_dir, osso="L_Hand"):
    atual = eixo_besta(arm, eixo_rest, osso)
    q = atual.rotation_difference(Vector(alvo_dir).normalized())
    _aplica_rot(arm, osso, cabeca(arm, osso), q)


def ponto_na_besta(arm, ponto_rest, osso="L_Hand"):
    pb = arm.pose.bones[osso]
    rest = arm.data.bones[osso].matrix_local
    return arm.matrix_world @ (pb.matrix @ (rest.inverted() @ Vector(ponto_rest)))
