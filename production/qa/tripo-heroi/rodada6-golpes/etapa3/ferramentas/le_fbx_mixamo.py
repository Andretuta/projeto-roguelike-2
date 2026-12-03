"""le_fbx_mixamo.py - lê um FBX do Mixamo no Blender SEM janela e prepara a fonte de golpe para o herói Tripo
(rodada 6, etapa 3, [2] Artista Técnico).

  blender -b --factory-startup -P le_fbx_mixamo.py -- fbx=<arquivo.fbx> saida=<arquivo.json> \
      [heroi=<glb do herói>] [passo=1]

Arquivo baixado é dado não confiável: ponha cada FBX numa pasta própria e vazia, rode o Blender com
--factory-startup (sem scripts automáticos) e passe o caminho por argumento. O importador de FBX do Blender só lê
dados; nada do arquivo é executado.

Grava no JSON:
  - ossos: achados x faltando (pelo mapa do mixamo_tripo.py; prefixo mixamorig*: tirado);
  - lado: confere pela pose de repouso se Left do Mixamo é a esquerda do personagem (senão, mapa espelhado);
  - escala: altura do quadril em repouso (m) e escala do objeto (FBX do Mixamo vem em cm -> 0,01);
  - repouso: direção de cada osso no corpo (frente, esquerda, cima) e, com heroi=, o ângulo para o osso
    correspondente do Tripo (T-pose x A-pose: o retarget precisa dessa correção nos braços);
  - acoes: nome, quadros, fps e, por quadro, a rotação de mundo (quaternion w,x,y,z) de cada osso mapeado e a
    posição do quadril -- o mesmo que o fonte_em() do render lê do KayKit hoje.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mixamo_tripo as MT  # noqa: E402

kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
FBX = kv["fbx"]
SAIDA = kv["saida"]
PASSO = float(kv.get("passo", "1"))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=FBX, automatic_bone_orientation=False, ignore_leaf_bones=False)
arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
if not arms:
    json.dump({"erro": "nenhum esqueleto no FBX"}, open(SAIDA, "w", encoding="utf-8"))
    print("LE_FBX_ERRO sem esqueleto")
    sys.exit(0)
arm = max(arms, key=lambda o: len(o.data.bones))
nomes = {MT.sem_prefixo(b.name): b.name for b in arm.data.bones}
achados = [(m, t) for m, t in MT.MAPA if m in nomes]
faltando = [m for m, _ in MT.MAPA if m not in nomes]
mw = arm.matrix_world


def corpo(arm_obj, quadril, pe_l, dedo_l, pe_r, dedo_r):
    """Base do corpo em repouso: frente = pé -> dedo (média dos dois, no chão), cima = +Z, esquerda = cima x frente."""
    bs = arm_obj.data.bones
    w = arm_obj.matrix_world
    f = Vector((0, 0, 0))
    for p, d in ((pe_l, dedo_l), (pe_r, dedo_r)):
        if p in bs and d in bs:
            f += (w @ bs[d].head_local) - (w @ bs[p].head_local)
    f.z = 0.0
    f = f.normalized() if f.length > 1e-6 else Vector((0, -1, 0))
    up = Vector((0, 0, 1))
    return f, up.cross(f).normalized(), up


def dir_corpo(arm_obj, nome, base):
    b = arm_obj.data.bones[nome]
    w = arm_obj.matrix_world
    v = ((w @ b.tail_local) - (w @ b.head_local)).normalized()
    f, l, u = base
    return Vector((v.dot(f), v.dot(l), v.dot(u)))


N = lambda m: nomes.get(m, "")  # noqa: E731
base_m = corpo(arm, N("Hips"), N("LeftFoot"), N("LeftToeBase"), N("RightFoot"), N("RightToeBase"))
bs = arm.data.bones
lado_ok = None
if "LeftArm" in nomes and "Hips" in nomes:
    lado_ok = ((mw @ bs[N("LeftArm")].head_local) - (mw @ bs[N("Hips")].head_local)).dot(base_m[1]) > 0.0
quadril_m = (mw @ bs[N("Hips")].head_local).z if "Hips" in nomes else None
res = {
    "fbx": os.path.basename(FBX), "esqueleto": arm.name, "ossos_no_arquivo": len(bs),
    "ossos_mapeados": len(achados), "faltando": faltando,
    "lado_left_e_esquerda": lado_ok,
    "mapa_usado": "normal" if lado_ok in (True, None) else "espelhado",
    "escala_objeto": [round(x, 5) for x in mw.to_scale()],
    "altura_quadril_repouso_m": round(quadril_m, 4) if quadril_m is not None else None,
    "frente_repouso": [round(x, 4) for x in base_m[0]],
    "repouso_dir_corpo": {m: [round(x, 4) for x in dir_corpo(arm, nomes[m], base_m)] for m, _ in achados},
}
mapa = MT.MAPA if res["mapa_usado"] == "normal" else MT.espelhado()

# comparação com o repouso do herói Tripo (T-pose x A-pose)
if kv.get("heroi"):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=kv["heroi"])
    h = [o for o in bpy.data.objects if o not in antes and o.type == "ARMATURE"][0]
    base_h = corpo(h, "Hip", "L_Foot", "L_ToeBase", "R_Foot", "R_ToeBase")
    ang = {}
    for m, t in mapa:
        if m in nomes and t in h.data.bones:
            a_ = dir_corpo(arm, nomes[m], base_m)
            b_ = dir_corpo(h, t, base_h)
            ang[f"{m}->{t}"] = round(math.degrees(a_.angle(b_)), 1)
    res["heroi_frente_repouso"] = [round(x, 4) for x in base_h[0]]
    res["angulo_repouso_mixamo_x_tripo_graus"] = ang
    res["maior_diferenca_repouso"] = max(ang.items(), key=lambda kv_: kv_[1]) if ang else None
    for o in [o for o in bpy.data.objects if o not in antes]:
        bpy.data.objects.remove(o, do_unlink=True)

# ações: rotação de mundo por quadro
sc = bpy.context.scene
ad = arm.animation_data or arm.animation_data_create()
res["fps"] = sc.render.fps / sc.render.fps_base
res["acoes"] = []
for act in bpy.data.actions:
    ad.action = act
    if getattr(act, "slots", None):
        ad.action_slot = act.slots[0]
    f0, f1 = act.frame_range
    quadros = []
    f = f0
    while f <= f1 + 1e-6:
        sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
        bpy.context.view_layer.update()
        rots = {}
        for m, t in mapa:
            if m in nomes:
                pb = arm.pose.bones[nomes[m]]
                q = (mw @ pb.matrix).to_3x3().normalized().to_quaternion()
                rots[t] = [round(x, 6) for x in q]
        hp = mw @ arm.pose.bones[nomes["Hips"]].head if "Hips" in nomes else Vector()
        quadros.append({"f": round(f, 3), "quadril": [round(x, 5) for x in hp], "rot_mundo": rots})
        f += PASSO
    res["acoes"].append({"nome": act.name, "quadro_ini": f0, "quadro_fim": f1, "segundos": round((f1 - f0) / res["fps"], 3),
                         "quadros": quadros})

os.makedirs(os.path.dirname(os.path.abspath(SAIDA)), exist_ok=True)
json.dump(res, open(SAIDA, "w", encoding="utf-8"), indent=1)
print("LE_FBX_OK", json.dumps({k: res[k] for k in ("ossos_mapeados", "faltando", "lado_left_e_esquerda", "mapa_usado",
                                                     "altura_quadril_repouso_m", "fps")}),
      "acoes=", [(a_["nome"], a_["quadro_ini"], a_["quadro_fim"]) for a_ in res["acoes"]],
      "maior_dif_repouso=", res.get("maior_diferenca_repouso"))
