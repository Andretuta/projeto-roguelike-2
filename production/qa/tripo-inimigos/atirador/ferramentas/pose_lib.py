# -*- coding: utf-8 -*-
"""pose_lib.py - funções de pose por rotação em espaço de mundo (Blender, esqueleto Tripo; frente do boneco = +X, esquerda = +Y, cima = +Z)."""
import math
import bpy
from mathutils import Matrix, Vector

VF = Vector((1, 0, 0)); VL = Vector((0, 1, 0)); VZ = Vector((0, 0, 1))


def carrega(glb):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    malhas = [o for o in bpy.data.objects if o.type == "MESH" and len(o.vertex_groups) > 0 and len(o.data.vertices) > 1000]
    if arm.animation_data:
        arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    # esconde as formas de osso do importador
    for o in bpy.data.objects:
        if o.type == "MESH" and o not in malhas:
            o.hide_render = True; o.hide_viewport = True
    bpy.context.view_layer.update()
    return arm, malhas[0]


def zera(arm):
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def gira(arm, nome, eixo, graus, pivo=None):
    """Gira o osso (e os filhos) em torno de um eixo de MUNDO, passando pelo head do osso (ou pivo)."""
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    M = AW @ pb.matrix
    c = M.translation.copy() if pivo is None else pivo
    pb.matrix = AW.inverted() @ (Matrix.Translation(c) @ Matrix.Rotation(math.radians(graus), 4, eixo) @ Matrix.Translation(-c) @ M)
    bpy.context.view_layer.update()


def ponta(arm, nome):
    return arm.matrix_world @ arm.pose.bones[nome].tail


def cabeca(arm, nome):
    return arm.matrix_world @ arm.pose.bones[nome].head


def gira_ate(arm, nome, eixo, graus, teste):
    """Gira pelo lado em que 'teste(ponta)' cresce."""
    pb = arm.pose.bones[nome]
    base = pb.matrix.copy()
    gira(arm, nome, eixo, graus)
    a = teste(ponta(arm, nome))
    pb.matrix = base; bpy.context.view_layer.update()
    gira(arm, nome, eixo, -graus)
    if a > teste(ponta(arm, nome)):
        pb.matrix = base; bpy.context.view_layer.update()
        gira(arm, nome, eixo, graus)


def rot_para(arm, nome, alvo_dir, frac=1.0):
    """Aponta o osso (head->tail) para alvo_dir (vetor de mundo) com fração frac, por rotação mínima."""
    pb = arm.pose.bones[nome]
    h = cabeca(arm, nome); t = ponta(arm, nome)
    d = (t - h).normalized()
    q = d.rotation_difference(Vector(alvo_dir).normalized())
    if frac != 1.0:
        q = Matrix.Identity(3).to_quaternion().slerp(q, frac)
    AW = arm.matrix_world
    M = AW @ pb.matrix
    pb.matrix = AW.inverted() @ (Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ M)
    bpy.context.view_layer.update()


def prepara_render(res=(440, 560), bg=(0.55, 0.57, 0.6), ortho=1.45):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
    sc.world = bpy.data.worlds.new("w"); sc.world.color = bg
    cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = ortho
    cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam
    return sc, cam


def aponta_cam(cam, centro, az, elev=0.0, dist=4.0):
    d = (Matrix.Rotation(math.radians(az), 3, "Z") @ Vector((1, 0, 0))).normalized()
    pos = centro + d * dist + Vector((0, 0, dist * math.tan(math.radians(elev))))
    cam.location = pos
    cam.rotation_euler = (centro - pos).to_track_quat("-Z", "Y").to_euler()

VX = Vector((1, 0, 0))
VY = Vector((0, 1, 0))
