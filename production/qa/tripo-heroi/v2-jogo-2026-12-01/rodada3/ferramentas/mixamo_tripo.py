"""mixamo_tripo.py - mapa de ossos Mixamo -> herói Tripo (rodada 6, etapa 3, [2] Artista Técnico).

Os nomes do Mixamo vêm com prefixo ("mixamorig:", às vezes "mixamorig1:", "mixamorig2:"...);
`sem_prefixo()` tira o prefixo. Lados: no Mixamo, Left é a esquerda do personagem, como o L_ do Tripo.
O le_fbx_mixamo.py confere isso pela pose de repouso de cada arquivo. Se o lado vier trocado,
use `espelhado()`.

Ossos do Tripo sem par no Mixamo (ficam na pose de repouso, como hoje com o KayKit):
  Pelvis, NeckTwist02, *Twist01/02 (antebraço, braço, coxa, canela), *ShareBone (joelho, cotovelo),
  FacialBone, olhos.
O giro do antebraço no próprio eixo pode ser repartido entre ForearmTwist01/02 (1/3 e 2/3) se aparecer
"pulso de bala" (candy-wrapper); isso é para conferir no primeiro golpe real.
"""
import re

# tronco, cabeça e braços (mesma ordem do MAPA do render: raiz primeiro)
TRONCO = [
    ("Hips", "Hip"), ("Spine", "Waist"), ("Spine1", "Spine01"), ("Spine2", "Spine02"),
    ("Neck", "NeckTwist01"), ("Head", "Head"),
]
BRACOS = [
    ("LeftShoulder", "L_Clavicle"), ("LeftArm", "L_Upperarm"), ("LeftForeArm", "L_Forearm"), ("LeftHand", "L_Hand"),
    ("RightShoulder", "R_Clavicle"), ("RightArm", "R_Upperarm"), ("RightForeArm", "R_Forearm"), ("RightHand", "R_Hand"),
]
PERNAS = [
    ("LeftUpLeg", "L_Thigh"), ("LeftLeg", "L_Calf"), ("LeftFoot", "L_Foot"), ("LeftToeBase", "L_ToeBase"),
    ("RightUpLeg", "R_Thigh"), ("RightLeg", "R_Calf"), ("RightFoot", "R_Foot"), ("RightToeBase", "R_ToeBase"),
]
_DEDOS = [("Thumb", "Thumb"), ("Index", "Index"), ("Middle", "Mid"), ("Ring", "Ring"), ("Pinky", "Pinky")]
DEDOS = [(f"{lm}Hand{dm}{i}", f"{lt}_{dt}{i}") for lm, lt in (("Left", "L"), ("Right", "R"))
         for dm, dt in _DEDOS for i in (1, 2, 3)]
MAPA = TRONCO + BRACOS + PERNAS + DEDOS
# pontas do Mixamo (sem osso correspondente; servem só para medir direção/comprimento)
PONTAS = ["HeadTop_End", "LeftToe_End", "RightToe_End"] + [f"{l}Hand{d}4" for l in ("Left", "Right") for d, _ in _DEDOS]
SEM_PAR_NO_TRIPO = ["Pelvis", "NeckTwist02", "L_ThighTwist01", "L_ThighTwist02", "L_CalfTwist01", "L_CalfTwist02",
                    "R_ThighTwist01", "R_ThighTwist02", "R_CalfTwist01", "R_CalfTwist02", "L_UpperarmTwist01",
                    "L_UpperarmTwist02", "L_ForearmTwist01", "L_ForearmTwist02", "R_UpperarmTwist01",
                    "R_UpperarmTwist02", "R_ForearmTwist01", "R_ForearmTwist02", "L_KneeShareBone", "R_KneeShareBone",
                    "L_ElbowShareBone", "R_ElbowShareBone", "FacialBone", "L_Eye", "R_Eye", "BoneRoot"]

_PREFIXO = re.compile(r"^mixamorig\d*[:_]")


def sem_prefixo(nome: str) -> str:
    return _PREFIXO.sub("", nome)


def espelhado(mapa=None):
    """Mesmo mapa com Left<->Right trocados no lado do Mixamo (para arquivo com lado invertido)."""
    out = []
    for m, t in (mapa or MAPA):
        mm = m.replace("Left", "\0").replace("Right", "Left").replace("\0", "Right")
        out.append((mm, t))
    return out


if __name__ == "__main__":
    import json
    print(json.dumps({"mapa": MAPA, "pontas": PONTAS, "sem_par_no_tripo": SEM_PAR_NO_TRIPO}, indent=1))
