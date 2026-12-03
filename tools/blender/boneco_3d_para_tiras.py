#!/usr/bin/env python3
"""boneco_3d_para_tiras.py - modelo 3D (GLB) vira as tiras do jogo, sem janela.

Do [2] Artista Tecnico (30/11/2026), preparo do plano do Tripo
(production/tripo-plano.md): o Tripo so entrega o modelo; daqui sai o desenho.

Duas metades no mesmo arquivo:
  * dentro do Blender (`blender -b --python este.py -- ...`): abre o GLB (com
    ou sem esqueleto e animacao), poe o boneco no centro do quadro com os pes no
    pivo, gira nas 8 direcoes com a camera do jogo (ortografica, 2:1: 30 graus de
    elevacao) e renderiza tres passadas cruas a 4x: cor sem luz (a textura),
    normal no espaco da camera e profundidade;
  * no Python comum (`python este.py ...`): chama o Blender escondido (sem
    janela, com tempo limite) e faz o acabamento a 1x: luz do jogo em tres
    valores com borda dura (luz quente #FFE2A8 de cima e da frente-esquerda,
    a mesma em todas as direcoes, como o guia de arte manda), manchas de tinta
    por baixo, contorno de tinta #0B0C16 de 2 px por fora e linhas de 2 px onde
    uma parte passa na frente de outra, fundo transparente. Grava a tira de cada
    animacao e direcao e o mapa de relevo `_n` do mesmo tamanho.

Saida (nomes do jogo, design/direcao-de-arte.md secao 3; o jogo le hoje so
`se` e `ne`, e espelha as outras duas diagonais):
  char_<nome>_<animacao>_<direcao>_<quadro>.png   e   ..._<direcao>_n_<quadro>.png
  direcoes: s, se, e, ne, norte, nw, w, sw (as 8; --direcoes escolhe; "norte" por
  extenso porque "_n_" e o sufixo do mapa de relevo)

Uso (raiz do projeto):
  python tools/blender/boneco_3d_para_tiras.py --glb modelo.glb --nome cordacurta \
      --animacoes idle=idle:6,ataque=ataque:6 --quadro 256 --altura 112 \
      --saida production/qa/tripo/preparo/tiras
  python tools/blender/boneco_3d_para_tiras.py --fazer-prova production/qa/tripo/preparo/boneco_prova.glb
      (monta no Blender um boneco de cilindros e esferas, com 3 ossos e duas
      animacoes, e grava em GLB comprimido com EXT_meshopt_compression)

--animacoes: <nome no jogo>=<nome da animacao no GLB, ou parte dele>:<quadros>.
  Sem animacao no GLB, use idle=-:1 (a pose do arquivo). Sem --animacoes, vale
  cada animacao do GLB com quadros = duracao x --fps (padrao 12).
--giro <graus>: corrige para onde o modelo olha (o padrao supoe a frente do GLB
  em +Z do glTF, o costume do Tripo). --pivo x,y (padrao: centro, 32/256 do quadro
  acima da base). --altura: altura da figura na tela, em px, na direcao se.
--nitidez: reforco do detalhe da textura a 1x. Padrao "auto": cada tira e medida
  com a regua do tools/arte_qc.py (nitidez 1300 a 2900, borda dura >= 38%) e fica o
  reforco que passa mais perto do meio; a escolha vai para <saida>/acabamento.json.
  Um numero (ex.: 1.5) fixa o reforco.
--cru <pasta>: guarda as passadas a 4x (refazer so o acabamento: --so-acabamento 1).

Opcoes de 01/12/2026 (heroi do Tripo, production/qa/tripo-heroi/rodada1/):
--clipe <glb>: GLB so de animacao (o clipe do Tripo, sem malha); as acoes dele
  valem para a armadura do --glb (ossos com o mesmo nome). Repetivel.
--osso-raiz Hip: tira a deriva da animacao (a corrida do Tripo anda para a frente)
  e recentra o balanco do quadril em cima do pivo.
--paleta N --moda K --media 1 --linha-mat L --luz G --suave S: acabamento para
  textura fina (cor chapada em N cores, filtro de maioria K vezes, cor pela media
  do bloco, linha de tinta entre cores com salto de L* > L, ganho do claro G,
  desfoque das normais S). Testado no heroi do Tripo e NAO escolhido (veja o
  relatorio da rodada 1); o caminho escolhido foi o toon no proprio Blender.
"""

from __future__ import annotations

import json
import math
import os
import sys

PX = 0.01                      # 1 px da arte = 0,01 unidade do Blender
DIST = 10.0                    # distancia da camera ao pivo
ELEV = math.radians(30.0)      # projecao 2:1 do jogo (arcsen 0,5)
PROF_PERTO, PROF_FAIXA = DIST - 4.0, 8.0
# Giro do boneco (graus, em torno do eixo de cima) para cada direcao do jogo.
# A camera olha de -Y; giro 0 = de frente para a camera (s); 45 = se (desce para
# a direita na tela, na inclinacao 2:1 do piso).
# "norte" por extenso: "_n_" e o sufixo dos mapas de relevo (o arte_qc confundiria).
DIRECOES = {"s": 0, "se": 45, "e": 90, "ne": 135, "norte": 180, "nw": 225, "w": 270, "sw": 315}
BLENDER = r"E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"

TINTA = (11, 12, 22)           # #0B0C16
LUZ_COR = (255, 226, 168)      # #FFE2A8
SOMBRA_COR = (86, 108, 178)    # 566cb2, o ambiente do salao
# Luz no espaco da camera (convencao OpenGL: x direita, y cima, z para a camera):
# quase de cima, um pouco da frente e da esquerda.
LUZ_DIR = (-0.30, 0.85, 0.43)


def args_de(argv: list) -> dict:
    o = {"glb": [], "clipe": [], "osso-raiz": "", "paleta": "", "luz": "", "suave": "", "moda": "", "media": "", "linha-mat": "", "nome": "boneco", "animacoes": "", "quadro": "256", "altura": "112",
         "pivo": "", "ss": "4", "giro": "0", "direcoes": ",".join(DIRECOES), "fps": "12",
         "saida": "", "cru": "", "fazer-prova": "", "tempo": "900", "nitidez": "", "so-acabamento": ""}
    i = 0
    while i < len(argv):
        k = argv[i].lstrip("-")
        if k in o and i + 1 < len(argv):
            if k in ("glb", "clipe"):
                o[k].append(argv[i + 1])
            else:
                o[k] = argv[i + 1]
            i += 2
        else:
            i += 1
    return o


# ---------------------------------------------------------------------------
# Metade de dentro do Blender
# ---------------------------------------------------------------------------

def _cena(q: int, ss: int):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = q * ss
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.filter_size = 0.0
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.image_settings.color_depth = "8"
    sc.view_settings.look = "None"
    sc.view_settings.exposure = 0.0
    sc.view_settings.gamma = 1.0
    try:
        sc.eevee.taa_render_samples = 1
    except AttributeError:
        pass
    return sc


def _camera(sc, q: int, pivo: tuple):
    import bpy
    from mathutils import Vector
    cam_data = bpy.data.cameras.new("jogo")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = q * PX
    cam_data.clip_start = 0.1
    cam_data.clip_end = 100.0
    cam_data.shift_x = -(pivo[0] - q / 2.0) / q
    cam_data.shift_y = (pivo[1] - q / 2.0) / q
    cam = bpy.data.objects.new("jogo", cam_data)
    sc.collection.objects.link(cam)
    cam.location = Vector((0.0, -math.cos(ELEV), math.sin(ELEV))) * DIST
    cam.rotation_euler = (Vector((0.0, 0.0, 0.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    return cam


def _saidas_de_passada(mat) -> None:
    """Tres saidas em cada material: cor (a textura, sem luz), normal e profundidade."""
    import bpy  # noqa: F401
    nt = mat.node_tree
    if nt is None:
        mat.use_nodes = True
        nt = mat.node_tree
    nodes, links = nt.nodes, nt.links
    fonte = None
    cor_fixa = (0.6, 0.6, 0.6, 1.0)
    for n in nodes:
        if n.type == "BSDF_PRINCIPLED":
            s = n.inputs["Base Color"]
            if s.is_linked:
                fonte = s.links[0].from_socket
            else:
                cor_fixa = tuple(s.default_value)
            break
    for n in list(nodes):
        if n.type == "OUTPUT_MATERIAL":
            n.is_active_output = False
    # cor
    emis = nodes.new("ShaderNodeEmission")
    if fonte is not None:
        links.new(fonte, emis.inputs["Color"])
    else:
        emis.inputs["Color"].default_value = cor_fixa
    o_cor = nodes.new("ShaderNodeOutputMaterial")
    o_cor.name = "passada_cor"
    links.new(emis.outputs[0], o_cor.inputs["Surface"])
    # normal na camera (OpenGL), como em engrenagens_relevo.py
    geo = nodes.new("ShaderNodeNewGeometry")
    xf = nodes.new("ShaderNodeVectorTransform")
    xf.vector_type, xf.convert_from, xf.convert_to = "NORMAL", "WORLD", "CAMERA"
    norm = nodes.new("ShaderNodeVectorMath")
    norm.operation = "NORMALIZE"
    flip = nodes.new("ShaderNodeVectorMath")
    flip.operation = "MULTIPLY"
    flip.inputs[1].default_value = (1.0, 1.0, -1.0)
    mad = nodes.new("ShaderNodeVectorMath")
    mad.operation = "MULTIPLY_ADD"
    mad.inputs[1].default_value = (0.5, 0.5, 0.5)
    mad.inputs[2].default_value = (0.5, 0.5, 0.5)
    e_nor = nodes.new("ShaderNodeEmission")
    links.new(geo.outputs["Normal"], xf.inputs[0])
    links.new(xf.outputs[0], norm.inputs[0])
    links.new(norm.outputs[0], flip.inputs[0])
    links.new(flip.outputs[0], mad.inputs[0])
    links.new(mad.outputs[0], e_nor.inputs["Color"])
    o_nor = nodes.new("ShaderNodeOutputMaterial")
    o_nor.name = "passada_nor"
    links.new(e_nor.outputs[0], o_nor.inputs["Surface"])
    # profundidade (distancia ao longo da camera, 0..1 em PROF_PERTO..+FAIXA)
    xp = nodes.new("ShaderNodeVectorTransform")
    xp.vector_type, xp.convert_from, xp.convert_to = "POINT", "WORLD", "CAMERA"
    sep = nodes.new("ShaderNodeSeparateXYZ")
    mp = nodes.new("ShaderNodeMath")
    mp.operation = "MULTIPLY_ADD"
    mp.inputs[1].default_value = 1.0 / PROF_FAIXA
    mp.inputs[2].default_value = -PROF_PERTO / PROF_FAIXA
    # em dois canais de 8 bits: R = parte grossa (1/255), G = parte fina
    m255 = nodes.new("ShaderNodeMath")
    m255.operation = "MULTIPLY"
    m255.inputs[1].default_value = 255.0
    chao = nodes.new("ShaderNodeMath")
    chao.operation = "FLOOR"
    grosso = nodes.new("ShaderNodeMath")
    grosso.operation = "DIVIDE"
    grosso.inputs[1].default_value = 255.0
    fino = nodes.new("ShaderNodeMath")
    fino.operation = "FRACT"
    junta = nodes.new("ShaderNodeCombineXYZ")
    e_p = nodes.new("ShaderNodeEmission")
    links.new(geo.outputs["Position"], xp.inputs[0])
    links.new(xp.outputs[0], sep.inputs[0])
    links.new(sep.outputs["Z"], mp.inputs[0])
    links.new(mp.outputs[0], m255.inputs[0])
    links.new(m255.outputs[0], chao.inputs[0])
    links.new(chao.outputs[0], grosso.inputs[0])
    links.new(m255.outputs[0], fino.inputs[0])
    links.new(grosso.outputs[0], junta.inputs["X"])
    links.new(fino.outputs[0], junta.inputs["Y"])
    links.new(junta.outputs[0], e_p.inputs["Color"])
    o_p = nodes.new("ShaderNodeOutputMaterial")
    o_p.name = "passada_prof"
    links.new(e_p.outputs[0], o_p.inputs["Surface"])


def _passada(mats, nome: str) -> None:
    for m in mats:
        for n in m.node_tree.nodes:
            if n.type == "OUTPUT_MATERIAL":
                n.is_active_output = (n.name == "passada_" + nome)


def _vertices_mundo(objs):
    import bpy
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for ob in objs:
        if ob.type != "MESH":
            continue
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        mw = ev.matrix_world
        pts.extend(mw @ v.co for v in me.vertices)
        ev.to_mesh_clear()
    return pts


def _acoes_do_glb(arquivo: str):
    """Abre o GLB numa cena limpa; devolve (pivo, armaduras, malhas, acoes)."""
    import bpy
    antes = set(bpy.data.objects)
    acoes_antes = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=arquivo)
    novos = [o for o in bpy.data.objects if o not in antes]
    acoes = [a for a in bpy.data.actions if a not in acoes_antes]
    pivo = bpy.data.objects.new("pivo", None)
    bpy.context.scene.collection.objects.link(pivo)
    for o in novos:
        if o.parent is None:
            o.parent = pivo
    arms = [o for o in novos if o.type == "ARMATURE"]
    # so o que aparece no render: o importador cria uma esfera escondida para
    # desenhar os ossos, e ela nao pode entrar na medida nem na imagem
    malhas = [o for o in novos if o.type == "MESH" and not o.hide_render and o.visible_get()]
    for o in novos:
        if o.type == "MESH" and o not in malhas:
            o.hide_render = True
    for a in arms:
        if a.animation_data is not None:
            for t in a.animation_data.nla_tracks:
                t.mute = True
    return pivo, arms, malhas, acoes


def _acoes_de_clipes(arquivos) -> list:
    """GLB so de animacao (o clipe do Tripo: o mesmo esqueleto, sem malha): abre,
    fica com as acoes e apaga os objetos que vieram com ele. As acoes valem para
    a armadura do GLB principal porque os ossos tem os mesmos nomes."""
    import bpy
    acoes = []
    for arquivo in arquivos:
        antes = set(bpy.data.objects)
        acoes_antes = set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=arquivo)
        for ob in [ob for ob in bpy.data.objects if ob not in antes]:
            bpy.data.objects.remove(ob, do_unlink=True)
        novas = [a for a in bpy.data.actions if a not in acoes_antes]
        for a in novas:
            a.use_fake_user = True
        acoes += novas
    return acoes


def _por_acao(arms, acao) -> tuple:
    """Liga a acao nas armaduras (ou nos objetos) e devolve o intervalo de quadros."""
    for a in arms:
        if a.animation_data is None:
            a.animation_data_create()
        a.animation_data.action = acao
        try:
            if acao is not None and len(acao.slots) and a.animation_data.action_slot is None:
                a.animation_data.action_slot = acao.slots[0]
            if acao is not None and a.animation_data.action_slot is None:
                raise RuntimeError("acao %s sem slot na armadura %s" % (acao.name, a.name))
        except AttributeError:
            pass
    if acao is None:
        return (1.0, 1.0)
    return tuple(acao.frame_range)


def blender_renderiza(o: dict) -> None:
    import bpy
    from mathutils import Matrix, Vector
    q, ss = int(o["quadro"]), int(o["ss"])
    pv = [float(v) for v in o["pivo"].split(",")] if o["pivo"] else [q / 2.0, q - 32.0 * q / 256.0]
    cru = o["cru"]
    os.makedirs(cru, exist_ok=True)
    pedido = {}
    for item in filter(None, o["animacoes"].split(",")):
        jogo, resto = item.split("=")
        fonte, quadros = resto.rsplit(":", 1)
        pedido[jogo] = (fonte, int(quadros))
    dirs = [d for d in o["direcoes"].split(",") if d in DIRECOES]
    info = {"quadro": q, "ss": ss, "pivo": pv, "direcoes": dirs, "animacoes": {}, "glb": []}
    for arquivo in o["glb"]:
        sc = _cena(q, ss)
        cam = _camera(sc, q, pv)
        pivo, arms, malhas, acoes = _acoes_do_glb(arquivo)
        if o.get("clipe"):
            acoes = acoes + _acoes_de_clipes(o["clipe"])
        mats = {s.material for m in malhas for s in m.material_slots if s.material}
        for m in mats:
            _saidas_de_passada(m)
        info["glb"].append({"arquivo": os.path.basename(arquivo), "malhas": len(malhas),
                            "armaduras": [a.name for a in arms],
                            "ossos": [b.name for a in arms for b in a.data.bones],
                            "acoes": [a.name for a in acoes]})
        # o que renderizar deste arquivo
        lista = []
        if pedido:
            for jogo, (fonte, n) in pedido.items():
                if fonte == "-":
                    lista.append((jogo, None, n))
                    continue
                achou = [a for a in acoes if a.name == fonte] or [a for a in acoes if fonte.lower() in a.name.lower()]
                if achou:
                    lista.append((jogo, achou[0], n))
        else:
            for a in acoes:
                f0, f1 = a.frame_range
                lista.append((a.name, a, max(1, round((f1 - f0) / sc.render.fps * int(o["fps"])))))
            if not acoes:
                lista.append(("idle", None, 1))
        if not lista:
            continue
        # escala e pes no pivo: na pose de descanso (igual em todos os GLB do mesmo
        # boneco, mesmo quando cada movimento vem num arquivo), na direcao se
        _por_acao(arms, None)
        for a in arms:
            for b in a.pose.bones:
                b.location = (0.0, 0.0, 0.0)
                b.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
                b.rotation_euler = (0.0, 0.0, 0.0)
                b.scale = (1.0, 1.0, 1.0)
        sc.frame_set(1)
        pivo.rotation_euler = (0.0, 0.0, math.radians(float(o["giro"])))
        bpy.context.view_layer.update()
        pts = _vertices_mundo(malhas)
        zmin = min(p.z for p in pts)
        zmax = max(p.z for p in pts)
        # o pivo e o centro da pisada: o meio dos pontos mais baixos (5% da altura)
        pe = [p for p in pts if p.z <= zmin + 0.05 * (zmax - zmin)]
        cx = (min(p.x for p in pe) + max(p.x for p in pe)) / 2.0
        cy = (min(p.y for p in pe) + max(p.y for p in pe)) / 2.0
        pivo.location = (-cx, -cy, -zmin)
        bpy.context.view_layer.update()
        base = pivo.matrix_world.copy()
        pivo.matrix_world = Matrix.Rotation(math.radians(DIRECOES["se"]), 4, "Z") @ base
        bpy.context.view_layer.update()
        inv = cam.matrix_world.inverted()
        ys = [(inv @ p).y for p in _vertices_mundo(malhas)]
        alto = (max(ys) - min(ys)) / PX
        fator = float(o["altura"]) / max(alto, 1e-6)
        base = Matrix.Scale(fator, 4) @ base
        info["escala"] = fator
        pivo.matrix_world = Matrix.Rotation(math.radians(DIRECOES["se"]), 4, "Z") @ base
        bpy.context.view_layer.update()
        cs = [inv @ p for p in _vertices_mundo(malhas)]
        info["medida_se_px"] = {"antes": alto, "altura": (max(c.y for c in cs) - min(c.y for c in cs)) / PX,
                                "pe_abaixo_do_pivo": -min(c.y for c in cs) / PX,
                                "pivo_mundo": list(pivo.matrix_world.translation),
                                "filhos": [(c.name, c.type, list(c.matrix_world.to_scale())) for c in pivo.children]}
        loc0 = {a.name: a.location.copy() for a in arms}
        for jogo, acao, n in lista:
            f0, f1 = _por_acao(arms, acao)
            laco = n > 1
            # --osso-raiz: tira o deslocamento do clipe (o Tripo anda para a frente
            # na corrida); so a deriva linear de ponta a ponta, no chao, para o
            # balanco do quadril ficar
            deriva = {}
            raiz = o.get("osso-raiz") or ""
            for a in arms:
                a.location = loc0[a.name]
                if raiz and acao is not None and raiz in a.pose.bones:
                    sc.frame_set(int(f0))
                    bpy.context.view_layer.update()
                    h0 = a.pose.bones[raiz].head.copy()
                    sc.frame_set(int(f1))
                    bpy.context.view_layer.update()
                    h1 = a.pose.bones[raiz].head.copy()
                    dv = Vector((h1.x - h0.x, h1.y - h0.y, 0.0))
                    # e o centro do balanco volta para cima do pivo (a pose de descanso)
                    soma = Vector((0.0, 0.0, 0.0))
                    for k in range(n):
                        t = f0 + (f1 - f0) * (k / n if laco else 0.0)
                        sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
                        bpy.context.view_layer.update()
                        h = a.pose.bones[raiz].head
                        soma += Vector((h.x, h.y, 0.0)) - dv * ((t - f0) / max(f1 - f0, 1e-6))
                    rest = a.data.bones[raiz].head_local
                    centro = soma / n - Vector((rest.x, rest.y, 0.0))
                    deriva[a.name] = (dv, centro)
            if deriva:
                info.setdefault("deriva_tirada", {})[jogo] = {k: [list(v[0]), list(v[1])] for k, v in deriva.items()}
            info["animacoes"][jogo] = {"acao": acao.name if acao else None, "quadros": n,
                                       "de": f0, "ate": f1, "arquivo": os.path.basename(arquivo)}
            for d in dirs:
                pivo.matrix_world = Matrix.Rotation(math.radians(DIRECOES[d]), 4, "Z") @ base
                pasta = os.path.join(cru, jogo, d)
                os.makedirs(pasta, exist_ok=True)
                for k in range(n):
                    t = f0 + (f1 - f0) * (k / n if laco else 0.0)
                    for a in arms:
                        if a.name in deriva:
                            dv, centro = deriva[a.name]
                            a.location = loc0[a.name] - dv * ((t - f0) / max(f1 - f0, 1e-6)) - centro
                    sc.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
                    for passada, vista in (("cor", "Standard"), ("nor", "Raw"), ("prof", "Raw")):
                        _passada(mats, passada)
                        sc.view_settings.view_transform = vista
                        sc.render.filepath = os.path.join(pasta, "%02d_%s.png" % (k, passada))
                        bpy.ops.render.render(write_still=True)
            print("PASSADAS_OK", jogo, n, "quadros x", len(dirs), "direcoes")
    with open(os.path.join(cru, "info.json"), "w", encoding="utf-8") as f:
        json.dump(info, f, ensure_ascii=False, indent=1)
    print("RENDER_OK", cru)


# ---------------------------------------------------------------------------
# Boneco de prova (dentro do Blender): cilindros e esferas, 3 ossos, 2 animacoes
# ---------------------------------------------------------------------------

def _textura(nome: str, cor: tuple, pasta: str, semente: int, placa: int = 64):
    """Textura pintada de mentira (512 px): placas com junta de tinta, rebites claros
    e manchas em dois tons, para o boneco de prova ter o detalhe de uma textura do
    Tripo. So numpy, gravada em PNG ao lado do GLB."""
    import bpy
    import numpy as np
    n = 512
    rng = np.random.default_rng(semente)
    base = np.array(cor, dtype=np.float32) / 255.0
    img = np.ones((n, n, 3), np.float32) * base
    ruido = np.kron(rng.random((n // 32, n // 32)), np.ones((32, 32)))
    img[ruido > 0.62] *= 0.84
    img[ruido < 0.2] *= 1.12
    fino = np.kron(rng.random((n // 8, n // 8)), np.ones((8, 8)))
    img[fino > 0.8] *= 0.9
    yy, xx = np.mgrid[0:n, 0:n]
    junta = ((xx % placa) < 3) | ((yy % placa) < 3)
    img[junta] *= 0.42
    rx, ry = (xx % placa) - 10, (yy % placa) - 10
    rebite = (rx * rx + ry * ry) < 16
    img[rebite] = np.minimum(img[rebite] * 1.45, 1.0)
    img = np.clip(img, 0.0, 1.0)
    rgba = np.concatenate([img, np.ones((n, n, 1), np.float32)], -1)[::-1].reshape(-1)
    im = bpy.data.images.new(nome, n, n, alpha=True)
    im.pixels.foreach_set(rgba)
    caminho = os.path.join(pasta, nome + ".png")
    im.filepath_raw = caminho
    im.file_format = "PNG"
    im.save()
    return im


def _material(nome: str, im=None, cor=(0.5, 0.5, 0.5)):
    import bpy
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    if im is not None:
        tx = m.node_tree.nodes.new("ShaderNodeTexImage")
        tx.image = im
        m.node_tree.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*cor, 1.0)
    return m


def blender_faz_prova(saida: str) -> None:
    import bpy
    from mathutils import Euler, Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pasta = os.path.dirname(os.path.abspath(saida))
    os.makedirs(pasta, exist_ok=True)
    cobre = _material("cobre", _textura("prova_cobre", (165, 82, 42), pasta, 1))
    latao = _material("latao", _textura("prova_latao", (201, 162, 74), pasta, 2, 48))
    ferro = _material("ferro", _textura("prova_ferro", (92, 100, 112), pasta, 3, 40))
    olho = _material("olho", None, (0.85, 0.45, 0.08))
    sc = bpy.context.scene
    partes = []

    def peca(op, mat, grupo, **kw):
        op(**kw)
        ob = bpy.context.active_object
        ob.data.materials.append(mat)
        bpy.ops.object.shade_smooth()
        partes.append((ob, grupo))
        return ob

    # frente do boneco em -Y (o glTF guarda como +Z)
    peca(bpy.ops.mesh.primitive_cylinder_add, cobre, "corpo", vertices=32, radius=0.34, depth=0.5, location=(0, 0, 0.5))
    peca(bpy.ops.mesh.primitive_uv_sphere_add, cobre, "corpo", segments=32, ring_count=16, radius=0.24, location=(0, 0, 0.86))
    peca(bpy.ops.mesh.primitive_uv_sphere_add, olho, "corpo", segments=16, ring_count=8, radius=0.07, location=(0, -0.21, 0.9))
    peca(bpy.ops.mesh.primitive_cylinder_add, latao, "corpo", vertices=16, radius=0.04, depth=0.3, location=(0, 0.45, 0.6),
         rotation=(math.pi / 2, 0, 0))
    peca(bpy.ops.mesh.primitive_cube_add, latao, "corpo", size=1.0, location=(0, 0.6, 0.6), scale=(0.3, 0.03, 0.14))
    for x in (-0.15, 0.15):
        peca(bpy.ops.mesh.primitive_cylinder_add, ferro, "corpo", vertices=16, radius=0.08, depth=0.3, location=(x, 0, 0.15))
    peca(bpy.ops.mesh.primitive_cylinder_add, ferro, "corpo", vertices=16, radius=0.06, depth=0.3, location=(-0.4, 0, 0.55))
    peca(bpy.ops.mesh.primitive_cylinder_add, ferro, "braco", vertices=16, radius=0.09, depth=0.28, location=(0.44, 0, 0.58))
    peca(bpy.ops.mesh.primitive_cylinder_add, ferro, "antebraco", vertices=16, radius=0.08, depth=0.28, location=(0.44, -0.05, 0.31),
         rotation=(-0.35, 0, 0))
    peca(bpy.ops.mesh.primitive_uv_sphere_add, latao, "antebraco", segments=16, ring_count=8, radius=0.12, location=(0.44, -0.1, 0.15))

    bpy.ops.object.armature_add(location=(0, 0, 0))
    arm = bpy.context.active_object
    arm.name = "esqueleto"
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    corpo = eb[0]
    corpo.name, corpo.head, corpo.tail = "corpo", Vector((0, 0, 0.3)), Vector((0, 0, 0.75))
    braco = eb.new("braco")
    braco.head, braco.tail, braco.parent = Vector((0.44, 0, 0.72)), Vector((0.44, 0, 0.45)), corpo
    ante = eb.new("antebraco")
    ante.head, ante.tail, ante.parent, ante.use_connect = Vector((0.44, 0, 0.45)), Vector((0.44, -0.1, 0.15)), braco, True
    bpy.ops.object.mode_set(mode="OBJECT")
    for ob, grupo in partes:
        vg = ob.vertex_groups.new(name=grupo)
        vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
        mod = ob.modifiers.new("esqueleto", "ARMATURE")
        mod.object = arm
        ob.parent = arm

    arm.animation_data_create()
    pb = arm.pose.bones
    for b in pb:
        b.rotation_mode = "QUATERNION"

    def chave(f, corpo_z=0.0, braco_x=0.0, ante_x=0.0, corpo_rz=0.0):
        pb["corpo"].location = (0.0, corpo_z, 0.0)   # y do osso = para cima
        pb["corpo"].rotation_quaternion = Euler((0, corpo_rz, 0)).to_quaternion()
        pb["braco"].rotation_quaternion = Euler((braco_x, 0, 0)).to_quaternion()
        pb["antebraco"].rotation_quaternion = Euler((ante_x, 0, 0)).to_quaternion()
        for b in pb:
            b.keyframe_insert("location", frame=f)
            b.keyframe_insert("rotation_quaternion", frame=f)

    idle = bpy.data.actions.new("idle")
    idle.use_fake_user = True
    arm.animation_data.action = idle
    for f, z, bx in ((1, 0.0, 0.0), (7, 0.025, 0.12), (13, 0.0, 0.0), (19, -0.015, -0.08), (25, 0.0, 0.0)):
        chave(f, z, bx, 0.1)
    ataque = bpy.data.actions.new("ataque")
    ataque.use_fake_user = True
    arm.animation_data.action = ataque
    for f, bx, ax, rz in ((1, 0.0, 0.1, 0.0), (4, 1.1, 0.9, 0.15), (7, 1.5, 1.2, 0.2), (9, -1.3, 0.2, -0.25),
                          (11, -1.2, 0.1, -0.2), (13, 0.0, 0.1, 0.0)):
        chave(f, 0.0, bx, ax, rz)
    arm.animation_data.action = idle
    sc.frame_start, sc.frame_end = 1, 24
    bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", export_animations=True,
                              export_animation_mode="ACTIONS", export_meshopt_compression_enable=True,
                              export_meshopt_extension="EXT_meshopt_compression")
    print("PROVA_OK", saida)


# ---------------------------------------------------------------------------
# Metade de fora (Python comum): chama o Blender escondido e faz o acabamento
# ---------------------------------------------------------------------------

def roda_blender(argv: list, tempo: int, log: str) -> int:
    import subprocess
    cmd = [BLENDER, "-b", "--factory-startup", "--python", os.path.abspath(__file__), "--"] + argv
    si = subprocess.STARTUPINFO()
    si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    si.wShowWindow = 0
    with open(log, "w", encoding="utf-8", errors="replace") as f:
        p = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=tempo,
                           startupinfo=si, creationflags=subprocess.CREATE_NO_WINDOW)
    return p.returncode


def _rgba8(caminho: str):
    import numpy as np
    from PIL import Image
    return np.asarray(Image.open(caminho).convert("RGBA")).astype(np.float32) / 255.0


def _prof8(caminho: str):
    """Profundidade em dois canais (R grosso, G fino) de volta a 0..1."""
    a = _rgba8(caminho)
    return (a[..., 0] + a[..., 1] / 255.0)[..., None]


def _reduz(cor, nor, prof, ss: int, ponto: bool = True):
    import numpy as np
    h, w = cor.shape[0] // ss, cor.shape[1] // ss
    def blocos(a):
        return a[:h * ss, :w * ss].reshape(h, ss, w, ss, -1)
    a4 = (cor[..., 3] > 0.5).astype(np.float32)[..., None]
    cob = blocos(a4).mean(axis=(1, 3))[..., 0]
    peso = blocos(a4)
    s = np.maximum(peso.sum(axis=(1, 3)), 1e-6)
    media = (blocos(cor[..., :3]) * peso).sum(axis=(1, 3)) / s
    # cor "de ponto": a amostra do meio do bloco, quando ela cai na figura. Guarda
    # o detalhe da textura (a media de 4x4 amacia tudo e o controle reprova).
    usa_ponto = ponto
    m = ss // 2
    ponto = cor[m::ss, m::ss, :3][:h, :w]
    dentro = (cor[m::ss, m::ss, 3][:h, :w] > 0.5)[..., None]
    cor1 = np.where(dentro, ponto, media) if usa_ponto else media
    n = nor[..., :3] * 2.0 - 1.0
    n1 = (blocos(n) * peso).sum(axis=(1, 3)) / s
    n1 /= np.maximum(np.linalg.norm(n1, axis=-1, keepdims=True), 1e-6)
    p = np.where(a4[..., 0] > 0, prof[..., 0], 9.0)
    p1 = blocos(p[..., None]).min(axis=(1, 3))[..., 0]
    return cob, cor1, n1, p1


def _srgb_lin(c):
    import numpy as np
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _lin_srgb(c):
    import numpy as np
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


# Acabamento (numeros do guia de arte e do controle tools/arte_qc.py):
#   NITIDEZ   reforco do detalhe da textura a 1x (mascara de nitidez, raio 1)
#   CLARO_MIN luz L minima de tudo que nao e tinta (L < 25 encostado no contorno
#             conta como contorno grosso no controle)
#   MANCHA_LONGE manchas de tinta so a mais de N px da borda (idem)
NITIDEZ = 1.5
CLARO_MIN = 30.0
MANCHA_LONGE = 3
TETO_CANAL = 4.0  # no piso de luz, a cor que passaria de 4x o piso num canal vira a sombra do salao (ver acaba_quadro)


def _lstar(rgb):
    import numpy as np
    y = 0.2126 * _srgb_lin(rgb[..., 0]) + 0.7152 * _srgb_lin(rgb[..., 1]) + 0.0722 * _srgb_lin(rgb[..., 2])
    return np.where(y > 0.008856, 116.0 * np.cbrt(y) - 16.0, 903.3 * y)


def _moda(rotulos, n: int, figura, raio: int = 1):
    """Filtro de maioria (janela (2r+1)^2) num mapa de rotulos: tira os pontinhos
    soltos e deixa as areas lisas, como pintura chapada."""
    import numpy as np
    from scipy import ndimage
    conta = np.stack([ndimage.uniform_filter((rotulos == i).astype(np.float32), 2 * raio + 1)
                      for i in range(n)], -1)
    return np.where(figura, conta.argmax(-1), rotulos)


def paleta_kmeans(cores, n: int, semente: int = 0):
    """k-medias simples (numpy) nas cores da figura, em linear; devolve (n, 3) sRGB."""
    import numpy as np
    rng = np.random.default_rng(semente)
    x = _srgb_lin(np.asarray(cores, np.float32))
    if len(x) > 60000:
        x = x[rng.choice(len(x), 60000, replace=False)]
    c = [x[rng.integers(len(x))]]
    for _ in range(1, n):  # k-medias++ (comeco espalhado e repetivel)
        d2 = np.min(((x[:, None, :] - np.array(c)[None]) ** 2).sum(-1), 1)
        c.append(x[rng.choice(len(x), p=d2 / d2.sum())])
    c = np.array(c)
    for _ in range(30):
        r = ((x[:, None, :] - c[None]) ** 2).sum(-1).argmin(1)
        for i in range(n):
            if (r == i).any():
                c[i] = x[r == i].mean(0)
    return _lin_srgb(c)


def acaba_quadro(cor, nor, prof, ss: int, nitidez: float = NITIDEZ, estilo: dict | None = None):
    """Um quadro cru a 4x vira o desenho a 1x: (rgba uint8, normal rgb uint8).

    estilo (opcional, para modelos de textura fina como o do Tripo):
      paleta: (n, 3) sRGB - a cor da textura vira a cor mais perto da paleta, com
              filtro de maioria (superficies chapadas, sem o ruido da textura);
      luz:    ganho do valor claro (padrao 1,55; menos para cores ja claras);
      suave:  desfoque das normais a 1x (sigma), para as faixas de luz nao
              picarem no relevo fino da malha."""
    import numpy as np
    from scipy import ndimage
    estilo = estilo or {}
    cob, c1, n1, p1 = _reduz(cor, nor, prof, ss, not estilo.get("media"))
    figura = cob >= 0.5
    paleta = estilo.get("paleta")
    rot = None
    if paleta is not None:
        pal = np.asarray(paleta, np.float32)
        lin1 = _srgb_lin(c1)
        rot = ((lin1[..., None, :] - _srgb_lin(pal)[None, None]) ** 2).sum(-1).argmin(-1)
        for _ in range(int(estilo.get("moda", 2))):
            rot = _moda(rot, len(pal), figura)
        c1 = pal[rot]
    if nitidez > 0:
        borrada = np.stack([ndimage.gaussian_filter(c1[..., i], 1.0) for i in range(3)], -1)
        c1 = np.clip(c1 + nitidez * (c1 - borrada), 0.0, 1.0)
    sig = float(estilo.get("suave") or 0.0)
    if sig > 0:
        w = figura.astype(np.float32)
        ws = np.maximum(ndimage.gaussian_filter(w, sig), 1e-4)
        n1 = np.stack([ndimage.gaussian_filter(n1[..., i] * w, sig) / ws for i in range(3)], -1)
        n1 /= np.maximum(np.linalg.norm(n1, axis=-1, keepdims=True), 1e-6)
    # luz do jogo: tres valores com borda dura e mancha de tinta por baixo
    L = np.array(LUZ_DIR, np.float32)
    L /= np.linalg.norm(L)
    d = (n1 * L).sum(-1)
    if paleta is not None:
        # as faixas tambem passam pelo filtro de maioria (borda limpa)
        faixa = np.where(d > 0.62, 2, np.where(d > 0.12, 1, 0))
        faixa = _moda(faixa, 3, figura)
        d = np.where(faixa == 2, 1.0, np.where(faixa == 1, 0.4, np.minimum(d, 0.0)))
    lin = _srgb_lin(c1)
    luz = np.array(LUZ_COR, np.float32) / 255.0
    amb = np.array(SOMBRA_COR, np.float32) / 255.0
    claro = lin * (float(estilo.get("luz") or 1.55) * _srgb_lin(luz))
    base = lin * 1.0
    sombra = lin * (0.55 * (0.45 + 0.55 * _srgb_lin(amb) / _srgb_lin(amb).max()))
    out = np.where((d > 0.62)[..., None], claro, np.where((d > 0.12)[..., None], base, sombra))
    rgb = _lin_srgb(out)
    # piso de luz: o que nao e tinta fica com L >= CLARO_MIN (sobe so o brilho)
    ls = _lstar(rgb)
    baixo = ls < CLARO_MIN
    if baixo.any():
        alvo = ((CLARO_MIN + 16.0) / 116.0) ** 3
        y = np.maximum(0.2126 * _srgb_lin(rgb[..., 0]) + 0.7152 * _srgb_lin(rgb[..., 1]) + 0.0722 * _srgb_lin(rgb[..., 2]), 1e-4)
        # Teto por canal (TETO_CANAL x o piso, em linear): num pixel quase preto, depois do
        # reforco de nitidez o vermelho e o verde podem zerar e sobrar um resto de azul;
        # multiplicar so o brilho daria azul vivo (0,0,239). A cor comum sobe igual a antes
        # (nenhum canal passa do teto); a que passaria do teto (cor de um canal so) vira a
        # cor da sombra do salao (SOMBRA_COR) na luz do piso.
        lin_rgb = _srgb_lin(rgb)
        maior = np.maximum(lin_rgb.max(-1), 1e-6)
        estoura = baixo & (alvo / y > TETO_CANAL * alvo / maior)
        amb_lin = _srgb_lin(np.array(SOMBRA_COR, np.float32) / 255.0)
        amb_lin = amb_lin / (0.2126 * amb_lin[0] + 0.7152 * amb_lin[1] + 0.0722 * amb_lin[2])
        ganho = np.where(baixo, alvo / y, 1.0)[..., None]
        lin_rgb = np.where(estoura[..., None], amb_lin * alvo, lin_rgb * ganho)
        rgb = _lin_srgb(np.minimum(lin_rgb, 1.0))
    tinta = np.array(TINTA, np.float32) / 255.0
    longe = ndimage.distance_transform_edt(figura) > MANCHA_LONGE
    mancha = figura & longe & (d < -0.42)
    # linhas de dentro: onde uma parte passa na frente de outra (salto de profundidade)
    lim = 6.0 * PX / PROF_FAIXA
    linha = np.zeros_like(figura)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        viz = np.roll(np.roll(p1, dy, 0), dx, 1)
        vfig = np.roll(np.roll(figura, dy, 0), dx, 1)
        salto = figura & vfig & (np.abs(viz - p1) > lim)
        linha |= salto
    # contorno de fora: 1 px para fora e 1 px para dentro da silhueta = 2 px, contados
    # pelos 4 vizinhos (como o arte_qc conta os aneis; com os 8 vizinhos a diagonal
    # engrossa o traco para 3 px)
    cruz = ndimage.generate_binary_structure(2, 1)
    fora = ndimage.binary_dilation(figura, structure=cruz) & ~figura
    dentro = figura & ~ndimage.binary_erosion(figura, structure=cruz)
    contorno = fora | dentro
    solido = figura | fora
    if rot is not None and float(estilo.get("linha_mat") or 0) > 0:
        # linha de tinta de 1 px entre materiais de valor bem diferente (casaco e
        # calca, cinto, luva), como o contorno de dentro do desenho
        lpal = _lstar(np.asarray(paleta, np.float32))
        lr = lpal[rot]
        lim_l = float(estilo.get("linha_mat"))
        for dy, dx in ((0, 1), (1, 0)):
            viz = np.roll(np.roll(lr, dy, 0), dx, 1)
            vfig = np.roll(np.roll(figura, dy, 0), dx, 1)
            # a linha fica no lado mais escuro da junta
            linha |= figura & vfig & ((viz - lr) > lim_l)
            viz2 = np.roll(np.roll(lr, -dy, 0), -dx, 1)
            vfig2 = np.roll(np.roll(figura, -dy, 0), -dx, 1)
            linha |= figura & vfig2 & ((viz2 - lr) > lim_l)
    pinta = contorno | linha | mancha
    rgb = np.where(pinta[..., None], tinta, rgb)
    # o que ficou escuro (L < 15: junta preta da textura) vira a tinta do jogo, nunca preto puro
    rgb = np.where((_lstar(rgb) < 15.0)[..., None], tinta, rgb)
    rgba = np.zeros(rgb.shape[:2] + (4,), np.uint8)
    rgba[..., :3] = np.clip(np.round(rgb * 255.0), 0, 255).astype(np.uint8)
    rgba[..., 3] = np.where(solido, 255, 0).astype(np.uint8)
    rgba[~solido, :3] = 0
    # mapa de relevo: normal da figura; no anel de fora, a normal do vizinho de dentro
    nn = n1.copy()
    if fora.any():
        idx = ndimage.distance_transform_edt(~figura, return_distances=False, return_indices=True)
        nn[fora] = n1[idx[0][fora], idx[1][fora]]
    nrgb = np.clip(np.round((nn * 0.5 + 0.5) * 255.0), 0, 255).astype(np.uint8)
    nrgb[~solido] = (128, 128, 255)
    return rgba, nrgb


# Reforco automatico (--nitidez auto, o padrao): cada tira e feita com estes
# reforcos e medida com a regua do tools/arte_qc.py; fica a que passa com a
# nitidez mais perto do meio da faixa dos personagens (1300 a 2900).
REFORCOS = (1.0, 1.2, 1.4, 1.6, 1.8)
REFORCOS_PALETA = (0.0, 0.3, 0.6, 1.0)  # com --paleta a cor ja e chapada
NITIDEZ_ALVO = 2100.0


def _paleta_do_cru(cru: str, info: dict, n: int, media: bool = False):
    """Uma paleta so para o boneco inteiro (todas as tiras): a cor nao pisca de
    um quadro para outro nem muda entre direcoes."""
    import numpy as np
    cores = []
    for jogo, a in info["animacoes"].items():
        for d in info["direcoes"]:
            for k in range(a["quadros"]):
                pasta = os.path.join(cru, jogo, d)
                cor = _rgba8(os.path.join(pasta, "%02d_cor.png" % k))
                nor = _rgba8(os.path.join(pasta, "%02d_nor.png" % k))
                prof = _prof8(os.path.join(pasta, "%02d_prof.png" % k))
                cob, c1, _, _ = _reduz(cor, nor, prof, info["ss"], not media)
                cores.append(c1[cob >= 0.5])
    return paleta_kmeans(np.concatenate(cores), n)


def _tira(cru: str, jogo: str, d: str, n: int, q: int, ss: int, reforco: float, estilo: dict | None = None):
    import numpy as np
    pasta = os.path.join(cru, jogo, d)
    tira = np.zeros((q, q * n, 4), np.uint8)
    tira_n = np.zeros((q, q * n, 3), np.uint8)
    tira_n[:] = (128, 128, 255)
    for k in range(n):
        cor = _rgba8(os.path.join(pasta, "%02d_cor.png" % k))
        nor = _rgba8(os.path.join(pasta, "%02d_nor.png" % k))
        prof = _prof8(os.path.join(pasta, "%02d_prof.png" % k))
        rgba, nrgb = acaba_quadro(cor, nor, prof, ss, reforco, estilo)
        tira[:, k * q:(k + 1) * q] = rgba
        tira_n[:, k * q:(k + 1) * q] = nrgb
    return tira, tira_n


def acabamento(o: dict) -> list:
    from PIL import Image
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    import arte_qc
    cru, saida = o["cru"], o["saida"]
    info = json.load(open(os.path.join(cru, "info.json"), encoding="utf-8"))
    q, ss = info["quadro"], info["ss"]
    os.makedirs(saida, exist_ok=True)
    pedido = (o.get("nitidez") or "auto").strip()
    estilo = {"luz": float(o.get("luz") or 1.55), "suave": float(o.get("suave") or 0.0),
              "moda": int(o.get("moda") or 2), "media": bool(int(o.get("media") or 0)),
              "linha_mat": float(o.get("linha-mat") or 0)}
    npal = int(o.get("paleta") or 0)
    if npal > 0:
        estilo["paleta"] = _paleta_do_cru(cru, info, npal, estilo["media"])
    reforcos = (REFORCOS if npal <= 0 else REFORCOS_PALETA) if pedido == "auto" else (float(pedido),)
    feitos, escolhas = [], {}
    if npal > 0:
        escolhas["_paleta"] = ["%02x%02x%02x" % tuple(int(round(v * 255)) for v in c) for c in estilo["paleta"]]
    escolhas["_estilo"] = {"luz": estilo["luz"], "suave": estilo["suave"], "paleta": npal, "moda": estilo["moda"],
                          "media": estilo["media"], "linha_mat": estilo["linha_mat"]}
    for jogo, a in info["animacoes"].items():
        for d in info["direcoes"]:
            nome = "char_%s_%s_%s_%d.png" % (o["nome"], jogo, d, q)
            nome_n = "char_%s_%s_%s_n_%d.png" % (o["nome"], jogo, d, q)
            melhor = None
            for r in reforcos:
                tira, tira_n = _tira(cru, jogo, d, a["quadros"], q, ss, r, estilo)
                Image.fromarray(tira, "RGBA").save(os.path.join(saida, nome))
                m = arte_qc.mede(os.path.join(saida, nome))
                falhas = arte_qc.veredito(m)
                nota = (len(falhas), abs(m.get("nitidez", 0.0) - NITIDEZ_ALVO))
                if melhor is None or nota < melhor[0]:
                    melhor = (nota, r, tira, tira_n, falhas, m.get("nitidez"), m.get("borda_dura_pct"))
            _, r, tira, tira_n, falhas, nit, borda = melhor
            Image.fromarray(tira, "RGBA").save(os.path.join(saida, nome))
            Image.fromarray(tira_n, "RGB").save(os.path.join(saida, nome_n))
            escolhas[nome] = {"reforco": r, "nitidez": nit, "borda_dura_pct": borda, "falhas": falhas}
            feitos += [os.path.join(saida, nome), os.path.join(saida, nome_n)]
    with open(os.path.join(saida, "acabamento.json"), "w", encoding="utf-8") as f:
        json.dump(escolhas, f, ensure_ascii=False, indent=1)
    print("ACABAMENTO_OK", len(feitos), "arquivos em", saida)
    return feitos


def main_fora(argv: list) -> int:
    import tempfile
    o = args_de(argv)
    tempo = int(o["tempo"])
    if o["fazer-prova"]:
        log = os.path.splitext(o["fazer-prova"])[0] + "_blender.log"
        rc = roda_blender(["--fazer-prova", os.path.abspath(o["fazer-prova"])], tempo, log)
        print("blender saiu com", rc, "- log em", log)
        return rc
    if not o["glb"] or not o["saida"]:
        print(__doc__)
        return 2
    o["cru"] = o["cru"] or tempfile.mkdtemp(prefix="boneco3d_")
    if o["so-acabamento"]:
        acabamento(o)
        return 0
    resto = []
    for g in o["glb"]:
        resto += ["--glb", os.path.abspath(g)]
    for g in o["clipe"]:
        resto += ["--clipe", os.path.abspath(g)]
    for k in ("nome", "animacoes", "quadro", "altura", "pivo", "ss", "giro", "direcoes", "fps", "osso-raiz"):
        if o[k]:
            resto += ["--" + k, o[k]]
    resto += ["--cru", os.path.abspath(o["cru"])]
    os.makedirs(o["cru"], exist_ok=True)
    log = os.path.join(o["cru"], "blender.log")
    rc = roda_blender(resto, tempo, log)
    print("blender saiu com", rc, "- passadas cruas em", o["cru"])
    if rc != 0 or not os.path.exists(os.path.join(o["cru"], "info.json")):
        print(open(log, encoding="utf-8", errors="replace").read()[-3000:])
        return rc or 1
    acabamento(o)
    return 0


if __name__ == "__main__":
    try:
        import bpy  # noqa: F401
        dentro = True
    except ImportError:
        dentro = False
    if dentro:
        argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
        o = args_de(argv)
        try:
            if o["fazer-prova"]:
                blender_faz_prova(o["fazer-prova"])
            else:
                blender_renderiza(o)
        except Exception:
            import traceback
            traceback.print_exc()
            sys.exit(1)
    else:
        sys.exit(main_fora(sys.argv[1:]))
