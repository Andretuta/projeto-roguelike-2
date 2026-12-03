"""ambiente3d.py - pecas de cenario da Casa dos Pesos modeladas e renderizadas no Blender, sem janela.

[2] Artista Tecnico, 01/12/2026. Prova 1 do "ambiente em 3D" (design/ambiente-3d.md, do [2] Diretor de Arte).

Rodar (na raiz do projeto; sempre -b, escondido, com tempo limite):
  blender.exe -b --factory-startup --python production/qa/ambiente-3d/prova1/ferramentas/ambiente3d.py -- \
      peca=chao|chao_b|chao_c|parede|pilar|portao|peso|corda saida=<pasta> [escala=2] \
      fontes=assets/art/concept/ambiente-3d/fontes

Para cada peca grava 4 passes em <saida>/<peca>/, no tamanho do jogo x escala, sem transformacao de cor (Raw):
  luz.png     luz direta (difusa branca + relevo da textura CC0 + sombra do sol), 16 bits, alfa = cobertura
  tipo.png    material de cada pixel (R = codigo/16), sem antisserrilhado
  normal.png  normal no espaco da camera (OpenGL: R direita, G cima, B para a camera), 16 bits
  linhas.png  so o contorno (Freestyle), alfa = traco
e info.json (tamanho, escala, pivo, tipos). A cor final (rampa de 3 tons da paleta, borda dura) e o mapa de
normal em 1x saem de pos_ambiente3d.py: a foto CC0 so da relevo, nunca cor (design/ambiente-3d.md, (a)).

Projecao (production/TIME.md, "Chao, mundo e camera"; a mesma do render do heroi e de tools/blender/engrenagens.py):
- pecas em pe (pilar, peso, corda): camera ortografica, elevacao 30, giro 45; o mundo e esticado em Z por 1/cos 30
  (na Godot 1 px de altura = 1 px de tela). Mundo: X = gx, Y = -gy, Z = altura; 1 BU = 100 px do jogo.
- chao: visto de cima (u = gx, v = gy), 64 px por U; parede e portao: de frente (x = gx, y = altura).
- Luz: sol da frente-esquerda e de cima (para a luz: gx -0,35, gy +1, z 1,0 a 1,4), a mesma do kit e do heroi.
Tiles (chao e parede) emendam: o desenho e periodico e a cena leva copias dos dois lados; a camera enquadra so
o tile do meio, entao nada (nem o contorno) para na borda.
"""

from __future__ import annotations

import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

PX = 0.01                      # BU por px do jogo
U = 0.64                       # BU por U (64 px)
STRETCH_Z = 1.0 / math.cos(math.radians(30.0))
TO_LIGHT = Vector((-0.35, -1.0, 1.0)).normalized()

KINDS = ["vazio", "junta", "pedra", "pedra2", "madeira", "ferro", "ferro2", "latao", "corda", "mostrador", "tinta",
         "pedra3", "pintura", "pedra4", "pedra5"]
KIND_CODE = {k: i + 1 for i, k in enumerate(KINDS)}

ARGS = dict(a.split("=", 1) for a in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if "=" in a)
PECA = ARGS.get("peca", "pilar")
SAIDA = os.path.abspath(os.path.join(ARGS.get("saida", "E:/TIMERUSH-rascunhos-at/ambiente3d/render"), PECA))
ESCALA = float(ARGS.get("escala", "2"))
FONTES = os.path.abspath(ARGS.get("fontes", "assets/art/concept/ambiente-3d/fontes"))
SEED = int(ARGS.get("semente", "7"))
DIAL_ESC = float(ARGS.get("dial_esc", "1.0"))

# relevo de cada material: (imagem de altura, periodo em BU, forca, mapeamento)
RELEVO = {
    "pedra": ("polyhaven_dark_rock/dark_rock_disp_1k.png", 2.4, 0.08, "obj"),
    "pedra2": ("polyhaven_dark_rock/dark_rock_disp_1k.png", 2.4, 0.08, "obj"),
    "pedra3": ("polyhaven_dark_rock/dark_rock_disp_1k.png", 2.4, 0.08, "obj"),
    "pedra4": ("polyhaven_dark_rock/dark_rock_disp_1k.png", 2.4, 0.08, "obj"),
    "pedra5": ("polyhaven_dark_rock/dark_rock_disp_1k.png", 2.4, 0.08, "obj"),
    "pintura": ("polyhaven_green_metal_rust/green_metal_rust_disp_1k.png", 1.2, 0.20, "obj"),
    "madeira": ("polyhaven_dark_wood/dark_wood_disp_1k.png", 1.6, 0.45, "obj"),
    "ferro": ("polyhaven_green_metal_rust/green_metal_rust_disp_1k.png", 1.2, 0.30, "obj"),
    "ferro2": ("polyhaven_green_metal_rust/green_metal_rust_disp_1k.png", 1.2, 0.20, "obj"),
    "latao": ("polyhaven_green_metal_rust/green_metal_rust_disp_1k.png", 1.2, 0.10, "obj"),
    "corda": ("ambientcg_Rope001/Rope001_1K-PNG_Displacement.png", 0.0, 1.6, "uv"),
}


# nos tiles o periodo do relevo divide o tile (16 U = 10,24 BU no chao; 1152 px = 11,52 BU na parede): emenda
PERIODO_TILE = {
    "chao": {"pedra": 2.56, "pedra2": 2.56, "pedra3": 2.56, "pedra4": 2.56, "pedra5": 2.56, "latao": 2.56},
    "mostrador_iv": {"pedra": 2.56, "pedra2": 2.56, "pedra3": 2.56, "pedra4": 2.56, "pedra5": 2.56, "latao": 2.56},
    "parede": {"pedra": 2.88, "pedra2": 2.88, "madeira": 1.44, "ferro": 1.44, "ferro2": 1.44},
}

# ------------------------------------------------------------------ materiais

class Mats:
    """Tres jogos de materiais por tipo: luz (difusa branca com relevo), tipo (emissao chapada), normal."""

    def __init__(self, origem):
        self.origem = origem  # empty na origem: coordenada de objeto = coordenada do mundo (relevo emenda)
        self.cache = {}

    def _relevo(self, nt, kind, passe="luz"):
        """Devolve o socket de normal perturbada (ou None)."""
        if kind not in RELEVO:
            return None
        img_rel, periodo, forca, modo = RELEVO[kind]
        chave_p = "chao" if PECA.startswith("chao") else PECA
        periodo = PERIODO_TILE.get(chave_p, {}).get(kind, periodo)
        # No chao e mostrador: bump bem leve no passe de luz (evita manchas de camuflagem na rampa de 3 tons),
        # mas mantem granulado suave de pedra no mapa de normal para a luz da Godot.
        if (PECA.startswith("chao") or PECA == "mostrador_iv") and kind.startswith("pedra"):
            forca = 0.022 if passe == "luz" else 0.065
        elif (PECA.startswith("chao") or PECA == "mostrador_iv") and kind == "latao":
            forca = 0.03 if passe == "luz" else 0.08
        n = nt.nodes
        tc = n.new("ShaderNodeTexCoord")
        tex = n.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(os.path.join(FONTES, img_rel), check_existing=True)
        tex.image.colorspace_settings.name = "Non-Color"
        tex.interpolation = "Cubic"
        mp = n.new("ShaderNodeMapping")
        if modo == "obj":
            tc.object = self.origem
            tex.projection = "BOX"
            tex.projection_blend = 0.3
            s = 1.0 / periodo
            mp.inputs["Scale"].default_value = (s, s, s)
            nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
        else:
            nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], tex.inputs["Vector"])
        bump = n.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = forca
        bump.inputs["Distance"].default_value = 0.02
        nt.links.new(tex.outputs["Color"], bump.inputs["Height"])
        return bump.outputs["Normal"]

    def get(self, kind, passe):
        key = (kind, passe)
        if key in self.cache:
            return self.cache[key]
        m = bpy.data.materials.new(f"{kind}_{passe}")
        m.use_nodes = True
        nt = m.node_tree
        for nd in list(nt.nodes):
            nt.nodes.remove(nd)
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        if passe == "linhas":
            sh = nt.nodes.new("ShaderNodeHoldout")
            nt.links.new(sh.outputs[0], out.inputs["Surface"])
        elif passe == "tipo":
            em = nt.nodes.new("ShaderNodeEmission")
            c = KIND_CODE[kind] / 16.0
            em.inputs["Color"].default_value = (c, c, c, 1.0)
            nt.links.new(em.outputs[0], out.inputs["Surface"])
        elif passe == "luz":
            df = nt.nodes.new("ShaderNodeBsdfDiffuse")
            df.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)
            nrm = self._relevo(nt, kind, "luz")
            if nrm is not None:
                nt.links.new(nrm, df.inputs["Normal"])
            nt.links.new(df.outputs[0], out.inputs["Surface"])
        else:  # normal
            nrm = self._relevo(nt, kind, "normal")
            if nrm is None:
                geo = nt.nodes.new("ShaderNodeNewGeometry")
                nrm = geo.outputs["Normal"]
            vt = nt.nodes.new("ShaderNodeVectorTransform")
            vt.vector_type = "NORMAL"
            vt.convert_from = "WORLD"
            vt.convert_to = "CAMERA"
            nt.links.new(nrm, vt.inputs["Vector"])
            # camera do Blender olha para -Z: a normal virada para a camera tem z > 0 (OpenGL)
            mul = nt.nodes.new("ShaderNodeVectorMath")
            mul.operation = "MULTIPLY_ADD"
            mul.inputs[1].default_value = (0.5, 0.5, -0.5)  # o espaco de camera do Blender tem +Z para a frente
            mul.inputs[2].default_value = (0.5, 0.5, 0.5)
            nt.links.new(vt.outputs["Vector"], mul.inputs[0])
            em = nt.nodes.new("ShaderNodeEmission")
            nt.links.new(mul.outputs["Vector"], em.inputs["Color"])
            nt.links.new(em.outputs[0], out.inputs["Surface"])
        self.cache[key] = m
        return m


# ------------------------------------------------------------------ geometria

OBJS = []  # (objeto, tipo)


def _obj_from_bm(bm, nome, kind, parent=None, bevel=0.0, segs=2, smooth=False):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
    if bevel > 0:
        md = ob.modifiers.new("chanfro", "BEVEL")
        md.width = bevel
        md.segments = segs
        md.limit_method = "ANGLE"
        md.angle_limit = math.radians(40)
        md.harden_normals = False
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    OBJS.append((ob, kind))
    return ob


def caixa(nome, kind, centro, tam, parent=None, bevel=0.0, rot=(0, 0, 0), segs=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    m = Matrix.Translation(centro) @ (Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y")
                                      @ Matrix.Rotation(rot[0], 4, "X")) @ Matrix.Diagonal((*tam, 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return _obj_from_bm(bm, nome, kind, parent, bevel, segs)


def cilindro(nome, kind, centro, r, h, parent=None, lados=40, bevel=0.0, r_topo=None, eixo="Z"):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lados, radius1=r, radius2=r if r_topo is None else r_topo,
                          depth=h)
    rot = Matrix.Identity(4)
    if eixo == "Y":
        rot = Matrix.Rotation(math.radians(90), 4, "X")
    elif eixo == "X":
        rot = Matrix.Rotation(math.radians(90), 4, "Y")
    bmesh.ops.transform(bm, matrix=Matrix.Translation(centro) @ rot, verts=bm.verts)
    return _obj_from_bm(bm, nome, kind, parent, bevel, smooth=True)


def toro(nome, kind, centro, R, r, parent=None, rot=(0, 0, 0), esc=(1, 1, 1)):
    bm = bmesh.new()
    n1, n2 = 24, 10
    vs = []
    for i in range(n1):
        a = 2 * math.pi * i / n1
        ring = []
        for j in range(n2):
            b = 2 * math.pi * j / n2
            p = Vector(((R + r * math.cos(b)) * math.cos(a) * esc[0], (R + r * math.cos(b)) * math.sin(a) * esc[1],
                        r * math.sin(b)))
            ring.append(bm.verts.new(p))
        vs.append(ring)
    for i in range(n1):
        for j in range(n2):
            bm.faces.new((vs[i][j], vs[(i + 1) % n1][j], vs[(i + 1) % n1][(j + 1) % n2], vs[i][(j + 1) % n2]))
    m = Matrix.Translation(centro) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ \
        Matrix.Rotation(rot[0], 4, "X")
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return _obj_from_bm(bm, nome, kind, parent, smooth=True)


def tubo(nome, kind, pontos, r, parent=None, lados=12, periodo_u=0.25):
    """Tubo varrido ao longo de pontos (transporte paralelo), com UV: u = comprimento / periodo, v = volta."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    tang = []
    for i, p in enumerate(pontos):
        a = pontos[max(0, i - 1)]
        b = pontos[min(len(pontos) - 1, i + 1)]
        tang.append((b - a).normalized())
    n0 = tang[0].orthogonal().normalized()
    frames = []
    n = n0
    for t in tang:
        n = (n - t * n.dot(t)).normalized()
        frames.append((n, t.cross(n).normalized()))
    s = [0.0]
    for i in range(1, len(pontos)):
        s.append(s[-1] + (pontos[i] - pontos[i - 1]).length)
    rings = []
    for p, (nn, bb) in zip(pontos, frames):
        rings.append([bm.verts.new(p + r * (math.cos(2 * math.pi * j / lados) * nn
                                            + math.sin(2 * math.pi * j / lados) * bb)) for j in range(lados)])
    for i in range(len(pontos) - 1):
        for j in range(lados):
            f = bm.faces.new((rings[i][j], rings[i + 1][j], rings[i + 1][(j + 1) % lados], rings[i][(j + 1) % lados]))
            us = (s[i] / periodo_u, s[i + 1] / periodo_u)
            vv = (j / lados, (j + 1) / lados)
            for lp, (a, b) in zip(f.loops, ((us[0], vv[0]), (us[1], vv[0]), (us[1], vv[1]), (us[0], vv[1]))):
                lp[uv].uv = (a, b)
    bmesh.ops.contextual_create(bm, geom=rings[0])
    bmesh.ops.contextual_create(bm, geom=rings[-1])
    return _obj_from_bm(bm, nome, kind, parent, smooth=True)


def rebite(nome, kind, centro, r, parent=None, eixo=None):
    """Cabeca de rebite: meia esfera virada para -Y (parede) ou para fora do eixo dado."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=r)
    for v in bm.verts:
        v.co.y = min(v.co.y, 0.0) * 0.8
    d = Vector((0, -1, 0)) if eixo is None else eixo.normalized()
    rot = Vector((0, -1, 0)).rotation_difference(d).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation(centro) @ rot, verts=bm.verts)
    return _obj_from_bm(bm, nome, kind, parent, smooth=True)


def tronco_piramide(nome, kind, base, topo, h, parent=None, bevel=0.0):
    bm = bmesh.new()
    vb = [bm.verts.new((sx * base / 2, sy * base / 2, 0)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    vt = [bm.verts.new((sx * topo / 2, sy * topo / 2, h)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    bm.faces.new(vb[::-1])
    bm.faces.new(vt)
    for i in range(4):
        bm.faces.new((vb[i], vb[(i + 1) % 4], vt[(i + 1) % 4], vt[i]))
    return _obj_from_bm(bm, nome, kind, parent, bevel)


def elo_corrente(nome, kind, centro, rot, parent=None, tam=1.0):
    return toro(nome, kind, centro, 0.055 * tam, 0.017 * tam, parent, rot=rot, esc=(1.0, 0.62, 1.0))


# ------------------------------------------------------------------ pecas

# ------------------------------------------------------------------ chao da prova 3 (lajes de verdade)
import mathutils.noise as mnoise  # noqa: E402


def _area(poly):
    return 0.5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
                     for i in range(len(poly)))


def _corta(poly, nx, ny, d):
    """Mantem a parte do poligono convexo com nx*x + ny*y <= d (Sutherland-Hodgman)."""
    out = []
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        da = nx * a[0] + ny * a[1] - d
        db = nx * b[0] + ny * b[1] - d
        if da <= 0:
            out.append(a)
        if (da < 0 < db) or (db < 0 < da):
            t = da / (da - db)
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def particao(rnd, W, H, lado_min, lado_max, passo=0.25, parar=0.35):
    """Divide o retangulo W x H (U) em lajes irregulares (guilhotina). As bordas do tile coincidem: emenda."""
    saida = []

    def rec(x, y, w, h):
        grande = w > lado_max or h > lado_max
        if not grande and (w < 2 * lado_min and h < 2 * lado_min or rnd.random() < parar):
            saida.append((x, y, w, h))
            return
        if w >= h * (1.0 + rnd.uniform(-0.25, 0.25)):
            if w - lado_min < lado_min:
                saida.append((x, y, w, h))
                return
            c = round(rnd.uniform(lado_min, w - lado_min) / passo) * passo
            c = min(max(c, lado_min), w - lado_min)
            rec(x, y, c, h)
            rec(x + c, y, w - c, h)
        else:
            if h - lado_min < lado_min:
                saida.append((x, y, w, h))
                return
            c = round(rnd.uniform(lado_min, h - lado_min) / passo) * passo
            c = min(max(c, lado_min), h - lado_min)
            rec(x, y, w, c)
            rec(x, y + c, w, h - c)

    rec(0.0, 0.0, W, H)
    return saida


def _prisma_fino(nome, kind, poly, ztop, zbase, lim, disp, parent=None, bevel=0.018):
    """Prisma convexo (poly em BU, mundo x,y) com o topo subdividido e deslocado por disp(x, y) -> dz."""
    if _area(poly) < 0:
        poly = poly[::-1]
    bm = bmesh.new()
    top = [bm.verts.new((x, y, ztop)) for x, y in poly]
    bot = [bm.verts.new((x, y, zbase)) for x, y in poly]
    n = len(poly)
    bm.faces.new(top)
    bm.faces.new(bot[::-1])
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([top[i], bot[i], bot[j], top[j]][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for _ in range(7):
        longos = [e for e in bm.edges if e.calc_length() > lim and all(v.co.z > ztop - 1e-6 for v in e.verts)]
        if not longos:
            break
        bmesh.ops.subdivide_edges(bm, edges=longos, cuts=1, use_grid_fill=True)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for v in bm.verts:
        if v.co.z > ztop - 1e-6:
            v.co.z = ztop + disp(v.co.x, v.co.y)
    bm.normal_update()
    return _obj_from_bm(bm, nome, kind, parent, bevel, 1)


# variantes do chao: tile em U (16 U = 1024x1024, limite do orcamento para pecas que repetem), lados min e max das lajes
CHAO_VAR = {
    "chao": dict(U=16, lmin=1.25, lmax=3.75, junta=0.10, rach=0.22, gasto=1.0, semente=101, parar=0.42,
                 tons=(("pedra", 0.54), ("pedra2", 0.16), ("pedra3", 0.10), ("pedra4", 0.10), ("pedra5", 0.10))),
    "chao_b": dict(U=16, lmin=1.0, lmax=2.5, junta=0.08, rach=0.16, gasto=1.5, semente=203, parar=0.52,
                   tons=(("pedra", 0.48), ("pedra2", 0.24), ("pedra3", 0.06), ("pedra4", 0.14), ("pedra5", 0.08))),
    "chao_c": dict(U=16, lmin=1.5, lmax=3.75, junta=0.10, rach=0.18, gasto=0.8, semente=307, parar=0.42,
                   tons=(("pedra", 0.60), ("pedra2", 0.12), ("pedra3", 0.12), ("pedra4", 0.06), ("pedra5", 0.10))),
}


def _escolhe(rnd, tons):
    r = rnd.random()
    acc = 0.0
    for k, p in tons:
        acc += p
        if r < acc:
            return k
    return tons[0][0]


def laje_corpo(retang, cfg, rnd):
    """Descreve uma laje (retangulo em U) como fragmentos {poly, kind, z, disp}; coordenadas locais (x, gy) em BU."""
    x, y, w, h = retang
    gap = cfg["junta"] * U / 2
    cx, cy = (x + w / 2) * U, (y + h / 2) * U
    hw, hh = w * U / 2 - gap, h * U / 2 - gap
    base_poly = [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]
    kind = _escolhe(rnd, cfg["tons"])
    ztop = 0.060 + rnd.gauss(0, 0.012)
    sorte = rnd.random()
    if sorte < 0.07:
        ztop -= 0.030
    elif sorte < 0.14:
        ztop += 0.022
    off = Vector((rnd.uniform(0, 500), rnd.uniform(0, 500), rnd.uniform(0, 500)))
    g = cfg["gasto"]
    chips = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            if rnd.random() < 0.34 * g and min(hw, hh) > 0.25:
                chips.append((sx * hw, sy * hh, rnd.uniform(0.10, 0.34) * min(1.0, min(hw, hh) * 2.2),
                              rnd.uniform(0.020, 0.042)))
    bordas = []
    for lado in range(4):
        if rnd.random() < 0.28 * g:
            bordas.append((lado, rnd.uniform(0.04, 0.12), rnd.uniform(0.012, 0.028)))
    covas = []
    if rnd.random() < 0.18 * g and min(hw, hh) > 0.3:
        covas.append((rnd.uniform(-hw * 0.6, hw * 0.6), rnd.uniform(-hh * 0.6, hh * 0.6),
                      rnd.uniform(0.12, 0.30), rnd.uniform(0.012, 0.024)))
    tilt_max = math.radians(4.5)
    polys = [base_poly]
    if rnd.random() < cfg["rach"] and min(hw, hh) > 0.28:
        for ncr in range(1 + (rnd.random() < 0.25)):
            novos = []
            for p in polys:
                if _area(p) < 0.06 or (ncr == 1 and rnd.random() < 0.3):
                    novos.append(p)
                    continue
                ang = rnd.uniform(0, math.pi)
                nx, ny = math.cos(ang), math.sin(ang)
                d0 = rnd.uniform(-0.3, 0.3) * min(hw, hh)
                gc = rnd.uniform(0.006, 0.016)
                a = _corta(p, nx, ny, d0 - gc)
                b = _corta(p, -nx, -ny, -d0 - gc)
                if len(a) >= 3 and len(b) >= 3 and abs(_area(a)) > 0.01 and abs(_area(b)) > 0.01:
                    novos += [a, b]
                else:
                    novos.append(p)
            polys = novos
    frags = []
    for poly in polys:
        zf = ztop + (rnd.uniform(-0.014, 0.010) if len(polys) > 1 else 0.0)
        kf = kind if (rnd.random() > 0.15 or len(polys) == 1) else _escolhe(rnd, cfg["tons"])
        ax = rnd.gauss(0, tilt_max * 0.55)
        ay = rnd.gauss(0, tilt_max * 0.55)
        if rnd.random() < 0.12:
            ax = rnd.choice([-1, 1]) * rnd.uniform(1.8, 4.0) * math.pi / 180
        frags.append({"poly": poly, "kind": kf, "z": zf, "ax": ax, "ay": ay})

    def faz_disp(frag):
        def disp(lx, lgy):
            d = 0.0
            p = Vector((lx * 3.4 + off.x, lgy * 3.4 + off.y, off.z))
            d += 0.0042 * mnoise.noise(p) + 0.0022 * mnoise.noise(p * 2.7)
            for (qx, qy, r, dep) in chips:
                dist = math.hypot(lx - qx, lgy - qy)
                rr = r * (0.8 + 0.3 * mnoise.noise(Vector((lx * 9 + off.x, lgy * 9, 1.7))))
                if dist < rr:
                    d -= dep * (0.55 + 0.45 * (1 - dist / rr) ** 0.5)
            for (lado, larg, dep) in bordas:
                dist = (lx + hw, hw - lx, lgy + hh, hh - lgy)[lado]
                lw = larg * (0.6 + 0.8 * (mnoise.noise(Vector((lx * 5 + off.x, lgy * 5 + off.y, 4.1))) * 0.5 + 0.5))
                if dist < lw:
                    d -= dep * (1 - dist / lw) ** 0.7
            for (qx, qy, r, dep) in covas:
                dist = math.hypot(lx - qx, lgy - qy)
                if dist < r:
                    d -= dep * (1 - (dist / r) ** 2)
            return d + frag["ax"] * lx + frag["ay"] * lgy
        return disp

    for f in frags:
        f["disp"] = faz_disp(f)
    lim = 0.045 if (chips or bordas or covas) else 0.10
    return {"cx": cx, "cy": cy, "hw": hw, "hh": hh, "frags": frags, "lim": lim}


def peca_chao(variante):
    """Lajes de verdade: guilhotina irregular, junta funda, tilt, cantos quebrados, rachaduras, tiras de latao."""
    cfg = CHAO_VAR[variante]
    T_U = cfg["U"]
    T = T_U * U
    rnd = random.Random(cfg["semente"])
    lajes = particao(rnd, T_U, T_U, cfg["lmin"], cfg["lmax"], parar=cfg["parar"])
    descr = [laje_corpo(r, cfg, random.Random(cfg["semente"] * 1000 + i)) for i, r in enumerate(lajes)]
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=T * 1.6)
    bmesh.ops.translate(bm, vec=Vector((T / 2, -T / 2, -0.035)), verts=bm.verts)
    _obj_from_bm(bm, "junta", "junta")
    marg = 0.9
    for cxx in (-1, 0, 1):
        for cyy in (-1, 0, 1):
            ox, oy = cxx * T, cyy * T
            for i, d in enumerate(descr):
                gx, gy = d["cx"] + ox, d["cy"] + oy
                ext = max(d["hw"], d["hh"]) + 0.1
                if not (-marg - ext < gx < T + marg + ext and -marg - ext < gy < T + marg + ext):
                    continue
                for fi, f in enumerate(d["frags"]):
                    poly = [(gx + px, -(gy + py)) for (px, py) in f["poly"]]

                    def disp(wx, wy, f=f, gx=gx, gy=gy):
                        return f["disp"](wx - gx, -wy - gy)
                    _prisma_fino(f"laje_{cxx}_{cyy}_{i}_{fi}", f["kind"], poly, f["z"], -0.02, d["lim"], disp)
    # tiras de latao embutidas nas juntas (sutis no chao base; ricas com cantoneiras no chao_c)
    rt = random.Random(cfg["semente"] + 5)
    if variante == "chao":
        for k in range(int(T_U * 0.45)):
            d = descr[rt.randrange(len(descr))]
            lado = rt.randrange(4)
            L = rt.uniform(0.8, 2.2) * U
            for cxx in (-1, 0, 1):
                for cyy in (-1, 0, 1):
                    gx, gy = d["cx"] + cxx * T, d["cy"] + cyy * T
                    if not (-marg < gx < T + marg and -marg < gy < T + marg):
                        continue
                    hw, hh = d["hw"] + cfg["junta"] * U / 2, d["hh"] + cfg["junta"] * U / 2
                    if lado < 2:
                        px, py = gx + (-hw if lado == 0 else hw), gy
                        tam = (0.08 * U, min(L, 2 * hh), 0.045)
                    else:
                        px, py = gx, gy + (-hh if lado == 2 else hh)
                        tam = (min(L, 2 * hw), 0.08 * U, 0.045)
                    caixa(f"latao_{k}_{cxx}_{cyy}", "latao", Vector((px, -py, 0.028)), tam, bevel=0.008)
    elif variante == "chao_c":
        # chao C (miolo com incrustacoes de latao): trilhos e cantoneiras rebitadas nas juntas
        for k in range(int(T_U * 1.9)):
            d = descr[rt.randrange(len(descr))]
            lado = rt.randrange(4)
            hw, hh = d["hw"] + cfg["junta"] * U / 2, d["hh"] + cfg["junta"] * U / 2
            for cxx in (-1, 0, 1):
                for cyy in (-1, 0, 1):
                    gx, gy = d["cx"] + cxx * T, d["cy"] + cyy * T
                    if not (-marg < gx < T + marg and -marg < gy < T + marg):
                        continue
                    if lado < 2:
                        px, py = gx + (-hw if lado == 0 else hw), gy
                        tam = (0.095 * U, 2 * hh + 0.04 * U, 0.052)
                        canto_a = (px, py - hh)
                        canto_b = (px, py + hh)
                    else:
                        px, py = gx, gy + (-hh if lado == 2 else hh)
                        tam = (2 * hw + 0.04 * U, 0.095 * U, 0.052)
                        canto_a = (px - hw, py)
                        canto_b = (px + hw, py)
                    caixa(f"latao_c_{k}_{cxx}_{cyy}", "latao", Vector((px, -py, 0.032)), tam, bevel=0.009)
                    if k % 2 == 0:
                        for ci, (cxp, cyp) in enumerate((canto_a, canto_b)):
                            caixa(f"pino_c_{k}_{ci}_{cxx}_{cyy}", "latao", Vector((cxp, -cyp, 0.042)),
                                  (0.22 * U, 0.22 * U, 0.058), bevel=0.012)
    return {"tipo": "chao", "tam": (T_U * 64, T_U * 64), "camera": ("cima", T / 2, -T / 2, T), "linhas_alfa": 0.72,
            "luz": Vector((-0.35, -1.0, 1.1)), "lajes": len(lajes)}


def _anel_bloco(nome, kind, r0, r1, a0, a1, ztop, zbase=-0.02, segs_arc=6, bevel=0.020, tilt=(0.0, 0.0)):
    """Bloco em setor de anel (visto de cima, plano XY), com chanfro e inclinacao leve."""
    bm = bmesh.new()
    top_in, top_out, bot_in, bot_out = [], [], [], []
    am = 0.5 * (a0 + a1)
    rm = 0.5 * (r0 + r1)
    cx, cy = rm * math.sin(am), rm * math.cos(am)
    for i in range(segs_arc + 1):
        a = a0 + (a1 - a0) * i / segs_arc
        sa, ca = math.sin(a), math.cos(a)
        xi, yi = r0 * sa, r0 * ca
        xo, yo = r1 * sa, r1 * ca
        zi = ztop + tilt[0] * (xi - cx) + tilt[1] * (yi - cy)
        zo = ztop + tilt[0] * (xo - cx) + tilt[1] * (yo - cy)
        top_in.append(bm.verts.new((xi, yi, zi)))
        top_out.append(bm.verts.new((xo, yo, zo)))
        bot_in.append(bm.verts.new((xi, yi, zbase)))
        bot_out.append(bm.verts.new((xo, yo, zbase)))
    for i in range(segs_arc):
        bm.faces.new((top_in[i], top_out[i], top_out[i + 1], top_in[i + 1]))
        bm.faces.new((bot_in[i + 1], bot_out[i + 1], bot_out[i], bot_in[i]))
        bm.faces.new((top_out[i], bot_out[i], bot_out[i + 1], top_out[i + 1]))
        bm.faces.new((top_in[i + 1], bot_in[i + 1], bot_in[i], top_in[i]))
    bm.faces.new((top_in[0], bot_in[0], bot_out[0], top_out[0]))
    bm.faces.new((top_out[-1], bot_out[-1], bot_in[-1], top_in[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj_from_bm(bm, nome, kind, bevel=bevel, segs=1)


def _anel_continuo(nome, kind, r0, r1, ztop, zbase=-0.02, lados=96, bevel=0.018):
    """Aro circular continuo em 3D (latao moldado)."""
    bm = bmesh.new()
    ti, to, bi, bo = [], [], [], []
    for i in range(lados):
        a = 2 * math.pi * i / lados
        sa, ca = math.sin(a), math.cos(a)
        ti.append(bm.verts.new((r0 * sa, r0 * ca, ztop)))
        to.append(bm.verts.new((r1 * sa, r1 * ca, ztop)))
        bi.append(bm.verts.new((r0 * sa, r0 * ca, zbase)))
        bo.append(bm.verts.new((r1 * sa, r1 * ca, zbase)))
    for i in range(lados):
        j = (i + 1) % lados
        bm.faces.new((ti[i], to[i], to[j], ti[j]))
        bm.faces.new((bi[j], bo[j], bo[i], bi[i]))
        bm.faces.new((to[i], bo[i], bo[j], to[j]))
        bm.faces.new((ti[j], bi[j], bi[i], ti[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj_from_bm(bm, nome, kind, bevel=bevel, segs=1)


def _algarismo_3d(nome, texto, font_data, raio, ang_rad, tam_bu, zbase, extrude, bevel, kind="latao", rot_radial=False, offset=0.042):
    """Cria um algarismo romano em 3D extrudado e chanfrado com a fonte Cinzel, convertido em malha."""
    cu = bpy.data.curves.new(name=nome + "_cu", type="FONT")
    cu.body = texto
    if font_data is not None:
        cu.font = font_data
    cu.size = tam_bu
    cu.offset = offset
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.extrude = extrude
    cu.bevel_depth = bevel
    cu.bevel_resolution = 2
    cu.resolution_u = 8
    ob_tmp = bpy.data.objects.new(nome + "_tmp", cu)
    bpy.context.scene.collection.objects.link(ob_tmp)
    x = raio * math.sin(ang_rad)
    y = raio * math.cos(ang_rad)
    rot_z = -ang_rad if rot_radial else 0.0
    ob_tmp.location = (x, y, zbase + extrude)
    ob_tmp.rotation_euler = (0.0, 0.0, rot_z)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob_tmp.evaluated_get(dg))
    bpy.data.objects.remove(ob_tmp, do_unlink=True)
    bpy.data.curves.remove(cu, do_unlink=True)
    ob = bpy.data.objects.new(nome, me)
    ob.matrix_world = Matrix.Translation((x, y, zbase + extrude)) @ Matrix.Rotation(rot_z, 4, "Z")
    # aplica a transformacao na malha para as normais e o mapeamento de objeto ficarem no espaco do mundo
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.transform(bm, matrix=ob.matrix_world, verts=bm.verts)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob.matrix_world = Matrix.Identity(4)
    bpy.context.scene.collection.objects.link(ob)
    OBJS.append((ob, kind))
    return ob


def peca_mostrador_iv():
    """Chao da arena do Vigia (mostrador_iv): mostrador circular monumental 32 x 32 U (2048 x 2048 px) visto de cima,
    com lajes radiais em 3D, aros de latao rebitados, engrenagem central e os 12 algarismos romanos I..XII (SEM XIII),
    com destaque no IV (Quarta Hora)."""
    T_U = 32
    T = T_U * U
    rnd = random.Random(4105)
    tons = (("pedra", 0.50), ("pedra2", 0.18), ("pedra3", 0.12), ("pedra4", 0.10), ("pedra5", 0.10))
    tons_coroa = (("pedra2", 0.50), ("pedra4", 0.30), ("pedra", 0.20))

    # base circular de junta escura (alfa=0 fora de R=15.65 U)
    cilindro("base_junta", "junta", Vector((0, 0, -0.055)), 15.65 * U, 0.04, lados=128)

    # 1. Anel externo de aduelas de pedra (R = 14.38..15.55 U, 48 blocos)
    n_ext = 48
    for i in range(n_ext):
        a0 = 2 * math.pi * i / n_ext + 0.004
        a1 = 2 * math.pi * (i + 1) / n_ext - 0.004
        zt = 0.062 + rnd.uniform(-0.012, 0.012)
        tl = (rnd.uniform(-0.025, 0.025), rnd.uniform(-0.025, 0.025))
        _anel_bloco(f"aduela_ext_{i}", _escolhe(rnd, tons), 14.38 * U, 15.55 * U, a0, a1, zt, segs_arc=3, bevel=0.024, tilt=tl)

    # 2. Aro externo de latao moldado (R = 13.85..14.35 U) + 48 rebites + 60 tracos de minuto
    _anel_continuo("aro_ext", "latao", 13.85 * U, 14.35 * U, 0.105, lados=128, bevel=0.022)
    for i in range(48):
        a = 2 * math.pi * (i + 0.5) / 48
        r_reb = 14.10 * U
        rebite(f"reb_ext_{i}", "latao", Vector((r_reb * math.sin(a), r_reb * math.cos(a), 0.102)), 0.055, eixo=Vector((0, 0, 1)))
    for i in range(60):
        a = 2 * math.pi * i / 60
        eh_hora = (i % 5 == 0)
        comp = 0.34 * U if eh_hora else 0.18 * U
        larg = 0.09 * U if eh_hora else 0.05 * U
        rm = 13.85 * U - comp * 0.52
        caixa(f"minuto_{i}", "latao", Vector((rm * math.sin(a), rm * math.cos(a), 0.078)),
              (larg, comp, 0.036), rot=(0, 0, -a), bevel=0.007)

    # 3. Coroa das horas em 12 lajes grandes de pedra (1 por hora: sem junta cortando atras dos algarismos!)
    for h in range(12):
        a0 = math.radians(-15.0 + h * 30.0) + 0.006
        a1 = math.radians(-15.0 + (h + 1) * 30.0) - 0.006
        zt = 0.054 + rnd.uniform(-0.009, 0.009)
        kind = "pedra4" if h == 4 else _escolhe(rnd, tons_coroa)
        tl = (rnd.uniform(-0.014, 0.014), rnd.uniform(-0.014, 0.014))
        _anel_bloco(f"coroa_{h}", kind, 10.40 * U, 13.80 * U, a0, a1, zt, segs_arc=6, bevel=0.022, tilt=tl)
        # divisoria radial de ferro entre as horas
        adiv = math.radians(-15.0 + h * 30.0)
        rm = 12.10 * U
        caixa(f"div_hora_{h}", "ferro2", Vector((rm * math.sin(adiv), rm * math.cos(adiv), 0.068)),
              (0.08 * U, 3.35 * U, 0.036), rot=(0, 0, -adiv), bevel=0.008)

    # Destaque do setor IV (Quarta Hora, h=4, ang=120 deg): moldura dupla de latao em volta do bloco do IV
    a_iv0 = math.radians(105.0 + 1.8)
    a_iv1 = math.radians(135.0 - 1.8)
    _anel_bloco("iv_borda_ext", "latao", 13.44 * U, 13.74 * U, a_iv0, a_iv1, 0.094, segs_arc=8, bevel=0.014)
    _anel_bloco("iv_borda_int", "latao", 10.46 * U, 10.76 * U, a_iv0, a_iv1, 0.094, segs_arc=8, bevel=0.014)
    for side_i, asd in enumerate((a_iv0, a_iv1)):
        rm = 12.10 * U
        caixa(f"iv_lado_{side_i}", "latao", Vector((rm * math.sin(asd), rm * math.cos(asd), 0.090)),
              (0.20 * U, 3.22 * U, 0.044), rot=(0, 0, -asd), bevel=0.012)
        for rr in (10.60 * U, 13.60 * U):
            rebite(f"iv_reb_{side_i}_{rr:.1f}", "latao", Vector((rr * math.sin(asd), rr * math.cos(asd), 0.096)),
                   0.058, eixo=Vector((0, 0, 1)))

    # 4. Os 12 algarismos romanos em 3D (I a XII, NUNCA XIII!), de pe como o medalhao oficial, grossos e chanfrados
    font_path = os.path.abspath(os.path.join(os.path.dirname(FONTES), "..", "..", "fonts", "cinzel", "Cinzel[wght].ttf"))
    if not os.path.exists(font_path):
        font_path = "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/assets/fonts/cinzel/Cinzel[wght].ttf"
    font_data = bpy.data.fonts.load(font_path) if os.path.exists(font_path) else None
    romanos = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
    assert "XIII" not in romanos and len(romanos) == 12
    for idx, txt in enumerate(romanos):
        ang = math.radians(idx * 30.0)
        tam_l = 2.45 * U if len(txt) <= 2 else (2.10 * U if len(txt) == 3 else 1.80 * U)
        z_extra = 0.018 if txt == "IV" else 0.0
        _algarismo_3d(f"romano_{txt}", txt, font_data, 12.08 * U, ang, tam_l, 0.058 + z_extra,
                      extrude=0.052 + z_extra * 0.5, bevel=0.018, kind="latao", rot_radial=False, offset=0.046)

    # 5. Aro intermediario de latao (R = 9.90..10.35 U) + 24 rebites
    _anel_continuo("aro_mid", "latao", 9.90 * U, 10.35 * U, 0.098, lados=128, bevel=0.020)
    for i in range(24):
        a = 2 * math.pi * (i + 0.5) / 24
        rm = 10.125 * U
        rebite(f"reb_mid_{i}", "latao", Vector((rm * math.sin(a), rm * math.cos(a), 0.096)), 0.048, eixo=Vector((0, 0, 1)))

    # 6. Pista de combate: 3 aneis concentricos de lajes curvas irregulares em 3D (R = 4.30..9.86 U)
    aneis_pista = [
        (8.05, 9.84, 28, 0.12),
        (6.18, 7.98, 22, 0.04),
        (4.32, 6.10, 16, 0.19),
    ]
    for ai, (r0_u, r1_u, nb, off_a) in enumerate(aneis_pista):
        # larguras angulares ligeiramente irregulares para nao parecer grade mecanica
        pesos = [rnd.uniform(0.75, 1.35) for _ in range(nb)]
        soma = sum(pesos)
        acc = off_a
        for i, pw in enumerate(pesos):
            da = 2 * math.pi * pw / soma
            a0 = acc + 0.0055
            a1 = acc + da - 0.0055
            acc += da
            zt = 0.058 + rnd.gauss(0, 0.010)
            tl = (rnd.uniform(-0.022, 0.022), rnd.uniform(-0.022, 0.022))
            _anel_bloco(f"pista_{ai}_{i}", _escolhe(rnd, tons), r0_u * U, r1_u * U, a0, a1, zt, segs_arc=4, bevel=0.024, tilt=tl)
        if ai < 2:
            _anel_continuo(f"filete_pista_{ai}", "latao" if ai == 0 else "ferro2",
                           (r0_u - 0.055) * U, (r0_u - 0.010) * U, 0.062, lados=96, bevel=0.006)

    # 7. Aro interno de latao (R = 3.88..4.28 U) + 16 rebites
    _anel_continuo("aro_int", "latao", 3.88 * U, 4.28 * U, 0.092, lados=96, bevel=0.018)
    for i in range(16):
        a = 2 * math.pi * i / 16
        rm = 4.08 * U
        rebite(f"reb_int_{i}", "latao", Vector((rm * math.sin(a), rm * math.cos(a), 0.090)), 0.045, eixo=Vector((0, 0, 1)))

    # 8. Nucleo central (R = 0..3.85 U): lajes de pedra escura + engrenagem de latao em baixo-relevo
    for i in range(12):
        a0 = 2 * math.pi * i / 12 + 0.008
        a1 = 2 * math.pi * (i + 1) / 12 - 0.008
        _anel_bloco(f"miolo_pedra_{i}", "pedra2" if i % 2 == 0 else "pedra4", 1.25 * U, 3.82 * U, a0, a1,
                    0.048 + rnd.uniform(-0.005, 0.005), segs_arc=4, bevel=0.018)
    cilindro("miolo_disco", "pedra2", Vector((0, 0, 0.022)), 1.22 * U, 0.06, lados=32, bevel=0.016)
    _anel_continuo("eng_aro", "latao", 2.05 * U, 2.65 * U, 0.088, lados=64, bevel=0.016)
    for i in range(16):
        a = 2 * math.pi * i / 16
        rm = 2.86 * U
        caixa(f"eng_dente_{i}", "latao", Vector((rm * math.sin(a), rm * math.cos(a), 0.056)),
              (0.32 * U, 0.46 * U, 0.068), rot=(0, 0, -a), bevel=0.014)
    for i in range(8):
        a = 2 * math.pi * i / 8
        rm = 1.42 * U
        caixa(f"eng_raio_{i}", "latao", Vector((rm * math.sin(a), rm * math.cos(a), 0.054)),
              (0.24 * U, 1.48 * U, 0.064), rot=(0, 0, -a), bevel=0.012)
    _anel_continuo("eng_cubo_aro", "latao", 0.55 * U, 0.98 * U, 0.095, lados=48, bevel=0.016)
    cilindro("eng_eixo", "ferro2", Vector((0, 0, 0.045)), 0.52 * U, 0.09, lados=32, bevel=0.016)
    for i in range(8):
        a = 2 * math.pi * i / 8
        rm = 2.35 * U
        rebite(f"eng_reb_{i}", "latao", Vector((rm * math.sin(a), rm * math.cos(a), 0.088)), 0.044, eixo=Vector((0, 0, 1)))

    return {"tipo": "chao", "tam": (T_U * 64, T_U * 64), "camera": ("cima", 0.0, 0.0, T), "linhas_alfa": 0.80,
            "luz": Vector((-0.35, -1.0, 1.1)), "romanos": romanos}


def peca_parede():
    """Pedra azul-esverdeada com vigas e postes de carvalho; tile 1152 x 1152 de frente, emenda nos lados."""
    W = 1152 * PX
    H = 1152 * PX
    rnd = random.Random(5)
    # argamassa atras dos blocos (a junta)
    bmj = bmesh.new()
    bmesh.ops.create_grid(bmj, x_segments=1, y_segments=1, size=W * 1.6)
    bmesh.ops.transform(bmj, matrix=Matrix.Translation((W / 2, 0.005, H / 2)) @ Matrix.Rotation(math.radians(90), 4, "X"),
                        verts=bmj.verts)
    _obj_from_bm(bmj, "argamassa", "junta")
    # parede de blocos (y = 0 e a face; o relevo sai para -Y, para a sala); o desenho e sorteado uma vez e
    # repetido nas 3 copias, entao as bordas do tile batem
    blocos = []
    z = 0.95
    while z < H + 0.4:
        hb = rnd.choice([0.42, 0.48, 0.55, 0.60])
        x0 = rnd.uniform(0, 0.8)
        x = x0
        while x < x0 + W - 0.01:
            wb = rnd.choice([0.7, 0.9, 1.1, 1.3])
            resto = x0 + W - x
            if resto - wb < 0.45:
                wb = resto
            blocos.append((x, z, wb, hb, rnd.uniform(0.03, 0.07), "pedra" if rnd.random() > 0.18 else "pedra2"))
            x += wb
        z += hb
    for cx in (-1, 0, 1):
        for i, (x, z, wb, hb, prof, kind) in enumerate(blocos):
            caixa(f"bloco_{cx}_{i}", kind, Vector((cx * W + x + wb / 2, -prof / 2, z + hb / 2)),
                  (wb - 0.045, prof, hb - 0.045), bevel=0.02)
        # fiada de pedra do pe (sai mais)
        x = 0.0
        while x < W - 0.01:
            wb = 1.44
            caixa(f"base_{cx}_{x:.2f}", "pedra2", Vector((cx * W + x + wb / 2, -0.13, 0.44)), (wb - 0.05, 0.26, 0.86),
                  bevel=0.05, segs=1)
            caixa(f"capa_{cx}_{x:.2f}", "pedra", Vector((cx * W + x + wb / 2, -0.17, 0.93)), (wb - 0.03, 0.34, 0.14),
                  bevel=0.045, segs=1)
            x += wb
        # postes, vigas e mao-francesa de carvalho; chapas de ferro nas juntas
        for px_ in (0.45, 0.45 + W / 2):
            X = cx * W + px_
            caixa(f"poste_{cx}_{px_:.2f}", "madeira", Vector((X, -0.22, H / 2 + 0.45)), (0.66, 0.40, H + 1.0), bevel=0.085,
                  segs=1)
            caixa(f"chapa_poste_{cx}_{px_:.2f}", "ferro", Vector((X, -0.43, 1.12)), (0.74, 0.05, 0.32), bevel=0.016, segs=1)
            caixa(f"chapa_topo_{cx}_{px_:.2f}", "ferro", Vector((X, -0.44, H - 0.90)), (0.80, 0.05, 0.62), bevel=0.016, segs=1)
            for k in (-1, 1):
                for zz in (0.97, 1.13, H - 1.07, H - 0.73):
                    rebite(f"rebite_{cx}_{px_:.2f}_{k}_{zz:.2f}", "ferro2", Vector((X + k * 0.27, -0.46, zz)), 0.05)
        if cx == 0:
            caixa("viga", "madeira", Vector((W / 2, -0.25, H - 0.9)), (3 * W, 0.40, 0.60), bevel=0.085, segs=1)
        for zz in (H - 5.4, H - 8.0):
            if cx == 0:
                caixa(f"cinta_{zz:.2f}", "ferro", Vector((W / 2, -0.07, zz)), (3 * W, 0.07, 0.16), bevel=0.02, segs=1)
            for k in range(16):
                rebite(f"reb_c_{cx}_{zz:.2f}_{k}", "ferro2", Vector((cx * W + (k + 0.5) * W / 16, -0.105, zz)), 0.04)
        # mao-francesa curva entre os postes (arco sob a viga)
        for px_ in (0.45, 0.45 + W / 2):
            X0 = cx * W + px_ + 0.33
            X1 = X0 + W / 2 - 0.66
            R = 1.55
            pts = []
            for i in range(25):
                a = math.radians(180 - 90 * i / 24)
                pts.append(Vector((X0 + R + R * math.cos(a), -0.18, H - 1.20 - R + R * math.sin(a))))
            for i in range(25):
                a = math.radians(90 - 90 * i / 24)
                pts.append(Vector((X1 - R + R * math.cos(a), -0.18, H - 1.20 - R + R * math.sin(a))))
            arco_tabua(f"arco_{cx}_{px_:.2f}", "madeira", pts, 0.34, 0.28)
    return {"tipo": "parede", "tam": (1152, 1152), "camera": ("frente", W / 2, H / 2, W), "linhas_alfa": 0.65,
            "luz": Vector((-0.35, -1.0, 1.0))}


def arco_tabua(nome, kind, pts, larg, prof):
    """Tabua curva no plano da parede (perfil retangular ao longo de pontos em XZ)."""
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(pts):
        a = pts[max(0, i - 1)]
        b = pts[min(len(pts) - 1, i + 1)]
        t = (b - a).normalized()
        n = Vector((-t.z, 0, t.x))  # perpendicular no plano XZ
        y0, y1 = p.y - prof / 2, p.y + prof / 2
        q = [p + n * (larg / 2), p - n * (larg / 2)]
        rings.append([bm.verts.new((q[0].x, y0, q[0].z)), bm.verts.new((q[1].x, y0, q[1].z)),
                      bm.verts.new((q[1].x, y1, q[1].z)), bm.verts.new((q[0].x, y1, q[0].z))])
    for i in range(len(rings) - 1):
        for j in range(4):
            bm.faces.new((rings[i][j], rings[i + 1][j], rings[i + 1][(j + 1) % 4], rings[i][(j + 1) % 4]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj_from_bm(bm, nome, kind, bevel=0.05, segs=1)


def mundo_esticado():
    e = bpy.data.objects.new("mundo", None)
    bpy.context.scene.collection.objects.link(e)
    # prova 2: escala da peca inteira em volta do pe (o pivo nao anda), para casar a silhueta com a de hoje
    exy = float(ARGS.get("esc_xy", "1"))
    e.scale = (exy, exy, STRETCH_Z * float(ARGS.get("esc_z", "1")))
    return e


def setor(nome, kind, z0, h, r_in, r_out, a0, a1, parent=None, lados=10, bevel=0.0):
    """Bloco curvo (pedaco de anel) de a0 a a1 radianos, de z0 a z0 + h."""
    bm = bmesh.new()
    ring = []
    for i in range(lados + 1):
        a = a0 + (a1 - a0) * i / lados
        ring.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z)) for r, z in
                     ((r_in, z0), (r_out, z0), (r_out, z0 + h), (r_in, z0 + h))])
    for i in range(lados):
        for j in range(4):
            bm.faces.new((ring[i][j], ring[i + 1][j], ring[i + 1][(j + 1) % 4], ring[i][(j + 1) % 4]))
    bm.faces.new(ring[0])
    bm.faces.new(ring[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _obj_from_bm(bm, nome, kind, parent, bevel)
    for pl in ob.data.polygons:
        pl.use_smooth = True
    return ob


def rebites_anel(prefixo, kind, z, r, n, parent, rr=0.028):
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=rr)
        bmesh.ops.translate(bm, vec=Vector((r * math.cos(a), r * math.sin(a), z)), verts=bm.verts)
        _obj_from_bm(bm, f"{prefixo}{k}", kind, parent, smooth=True)


def peca_pilar():
    """Pilar de pedra em tambores de blocos, com cintas rebitadas e coroa de latao; 192 x 448, pivo (96, 416)."""
    m = mundo_esticado()
    rnd = random.Random(4)
    # plinto em 8 blocos e degrau
    for k in range(8):
        setor(f"plinto{k}", "pedra" if k % 2 else "pedra2", 0.0, 0.17, 0.0, 0.47, 2 * math.pi * k / 8 + 0.012,
              2 * math.pi * (k + 1) / 8 - 0.012, m, bevel=0.018)
    for k in range(6):
        setor(f"degrau{k}", "pedra", 0.17, 0.12, 0.0, 0.39, 2 * math.pi * k / 6 + 0.015 + 0.3,
              2 * math.pi * (k + 1) / 6 - 0.015 + 0.3, m, bevel=0.015)
    z = 0.29
    for i, h in enumerate((0.40, 0.38, 0.42, 0.40, 0.39, 0.41, 0.40)):
        n = 3
        off = rnd.uniform(0, 2 * math.pi)
        for k in range(n):
            setor(f"tambor{i}_{k}", "pedra" if (i + k) % 3 else "pedra2", z + 0.008, h - 0.016, 0.0,
                  0.30 - rnd.uniform(0, 0.008), off + 2 * math.pi * k / n + 0.02, off + 2 * math.pi * (k + 1) / n - 0.02,
                  m, lados=14, bevel=0.03)
        z += h
    for i, zz in enumerate((0.88, 1.69, 2.50)):
        cilindro(f"cinta{i}", "latao", Vector((0, 0, zz)), 0.34, 0.13, m, bevel=0.02, lados=48)
        rebites_anel(f"reb{i}_", "latao", zz, 0.345, 10, m, rr=0.034)
    cilindro("colarinho", "latao", Vector((0, 0, z + 0.06)), 0.34, 0.12, m, bevel=0.02, lados=48)
    for k in range(8):
        a = 2 * math.pi * k / 8
        caixa(f"mao{k}", "latao", Vector((0.33 * math.cos(a), 0.33 * math.sin(a), z + 0.20)), (0.10, 0.09, 0.18),
              m, bevel=0.012, rot=(0, 0, a))
    cilindro("coroa", "latao", Vector((0, 0, z + 0.33)), 0.40, 0.12, m, bevel=0.02, lados=48)
    rebites_anel("reb_coroa_", "latao", z + 0.33, 0.405, 12, m, rr=0.025)
    cilindro("degrau_topo", "latao", Vector((0, 0, z + 0.43)), 0.30, 0.08, m, bevel=0.015, lados=48)
    cilindro("pescoco", "latao", Vector((0, 0, z + 0.52)), 0.10, 0.10, m, lados=24)
    cilindro("ponta_baixo", "latao", Vector((0, 0, z + 0.64)), 0.0, 0.14, m, r_topo=0.15, lados=4)
    cilindro("ponta_cima", "latao", Vector((0, 0, z + 0.78)), 0.15, 0.14, m, r_topo=0.0, lados=4)
    return {"tipo": "iso", "tam": (192, 448), "pivo": (96, 416), "linhas_alfa": 1.0, "luz": TO_LIGHT}


def peca_peso():
    """Peso grande de ferro (tronco de piramide, cintas nas quinas, argola e corrente); 224 x 239."""
    m = mundo_esticado()
    tronco_piramide("corpo", "ferro", 1.30, 0.80, 1.05, m, bevel=0.03)
    cilindro("tampo", "ferro2", Vector((0, 0, 1.10)), 0.47, 0.10, m, bevel=0.02, lados=4)
    bpy.data.objects["tampo"].rotation_euler = (0, 0, math.radians(45))
    # cintas nas 4 quinas verticais
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        p0 = Vector((sx * 0.65, sy * 0.65, 0.0))
        p1 = Vector((sx * 0.40, sy * 0.40, 1.05))
        d = p1 - p0
        c = (p0 + p1) / 2
        ang_z = math.atan2(sy, sx)
        incl = math.atan2((p0.xy.length - p1.xy.length), d.z)
        caixa(f"cinta_{sx}_{sy}", "ferro2", c, (0.16, 0.16, d.length + 0.04), m, bevel=0.012,
              rot=(0, -incl, ang_z))
        for t in (0.15, 0.5, 0.85):
            q = p0.lerp(p1, t)
            rebite(f"reb_{sx}_{sy}_{t}", "ferro2", Vector((q.x * 1.10, q.y * 1.10, q.z)), 0.05, m, eixo=Vector((sx, sy, 0.35)))
    caixa("faixa_base", "ferro2", Vector((0, 0, 0.06)), (1.34, 1.34, 0.12), m, bevel=0.015)
    # argola e manilha
    cilindro("olhal", "ferro2", Vector((0, 0, 1.22)), 0.11, 0.18, m, bevel=0.01)
    toro("argola", "ferro2", Vector((0, 0, 1.50)), 0.20, 0.055, m, rot=(math.radians(90), 0, math.radians(45)))
    # corrente: sai da argola e cai pela quina da direita da tela (+gx, -gy no Blender = +X +Y)
    cam = [Vector((0.12, 0.12, 1.66)), Vector((0.34, 0.34, 1.55)), Vector((0.50, 0.50, 1.25)), Vector((0.58, 0.58, 0.85)),
           Vector((0.62, 0.62, 0.45))]
    corrente("elo", cam, m)
    return {"tipo": "iso", "tam": (224, 239), "pivo": (112, 178), "linhas_alfa": 1.0, "luz": TO_LIGHT}


def corrente(prefixo, cam, m, passo=0.13, R=0.075, r=0.022, kind="ferro2"):
    """Elos iguais ao longo do caminho cam (pontos), alternando 90 graus."""
    dens = []
    for i in range(len(cam) - 1):
        for k in range(20):
            dens.append(cam[i].lerp(cam[i + 1], k / 20))
    dens.append(cam[-1])
    acc = 0.0
    elos = [dens[0]]
    for i in range(1, len(dens)):
        acc += (dens[i] - dens[i - 1]).length
        if acc >= passo:
            elos.append(dens[i])
            acc = 0.0
    for i, pnt in enumerate(elos):
        q = elos[min(i + 1, len(elos) - 1)] - elos[max(i - 1, 0)]
        rotm = q.normalized().to_track_quat("X", "Z").to_matrix().to_4x4()
        if i % 2:
            rotm = rotm @ Matrix.Rotation(math.radians(90), 4, "X")
        bm = bmesh.new()
        n1, n2 = 20, 8
        vs = []
        for a1 in range(n1):
            aa = 2 * math.pi * a1 / n1
            vs.append([bm.verts.new(Vector(((R + r * math.cos(2 * math.pi * j / n2)) * math.cos(aa),
                                             (R + r * math.cos(2 * math.pi * j / n2)) * math.sin(aa) * 0.6,
                                             r * math.sin(2 * math.pi * j / n2)))) for j in range(n2)])
        for a1 in range(n1):
            for j in range(n2):
                bm.faces.new((vs[a1][j], vs[(a1 + 1) % n1][j], vs[(a1 + 1) % n1][(j + 1) % n2], vs[a1][(j + 1) % n2]))
        bmesh.ops.transform(bm, matrix=Matrix.Translation(pnt) @ rotm, verts=bm.verts)
        _obj_from_bm(bm, f"{prefixo}{i}", kind, m, smooth=True)


def _reamostrar(pts, ds):
    out = [pts[0]]
    acc = 0.0
    for i in range(1, len(pts)):
        a, b = pts[i - 1], pts[i]
        seg = (b - a).length
        t = ds - acc
        while t <= seg:
            out.append(a.lerp(b, t / seg))
            t += ds
        acc = seg - (t - ds)
    if (out[-1] - pts[-1]).length > ds * 0.3:
        out.append(pts[-1])
    return out


def _quadros(pts):
    tang = []
    for i in range(len(pts)):
        a = pts[max(0, i - 1)]
        b = pts[min(len(pts) - 1, i + 1)]
        tang.append((b - a).normalized())
    n = tang[0].orthogonal().normalized()
    out = []
    for t in tang:
        n = (n - t * n.dot(t)).normalized()
        out.append((t, n, t.cross(n).normalized()))
    return out


def corda_torcida(nome, pts, m, r_fio=0.030, d=0.031, passo=0.21, desfia=(True, True), kind="corda"):
    """Corda de 3 pernas torcidas (com alma), pontas desfiadas: as pernas se abrem nos ultimos 0,11 BU e saem fios."""
    pts = _reamostrar(pts, 0.012)
    fr = _quadros(pts)
    s = [0.0]
    for i in range(1, len(pts)):
        s.append(s[-1] + (pts[i] - pts[i - 1]).length)
    L = s[-1]
    tubo(f"{nome}_alma", kind, pts, d * 1.15, m, lados=10, periodo_u=0.3)
    rnd = random.Random(len(pts))
    for j in range(3):
        perna = []
        for i, p in enumerate(pts):
            t, n, b = fr[i]
            abre = 0.0
            if desfia[1] and L - s[i] < 0.11:
                abre = (0.11 - (L - s[i])) * 0.55
            if desfia[0] and s[i] < 0.11:
                abre = (0.11 - s[i]) * 0.55
            th = 2 * math.pi * s[i] / passo + 2 * math.pi * j / 3
            perna.append(p + (d + abre) * (math.cos(th) * n + math.sin(th) * b))
        tubo(f"{nome}_perna{j}", kind, perna, r_fio, m, lados=10, periodo_u=0.3)
    for lado, ok in ((0, desfia[0]), (1, desfia[1])):
        if not ok:
            continue
        i = 0 if lado == 0 else len(pts) - 1
        t, n, b = fr[i]
        t = -t if lado == 0 else t
        p = pts[i]
        for k in range(9):
            a = 2 * math.pi * k / 9 + rnd.uniform(-0.3, 0.3)
            ab = 0.03 + rnd.uniform(0.0, 0.07)
            q1 = p + t * 0.07 + (math.cos(a) * n + math.sin(a) * b) * (d + ab * 0.5)
            q2 = p + t * rnd.uniform(0.15, 0.22) + (math.cos(a) * n + math.sin(a) * b) * (d + ab)
            q1.z = max(q1.z, 0.012)
            q2.z = max(q2.z, 0.012)
            tubo(f"{nome}_fio{lado}_{k}", kind, [p + (math.cos(a) * n + math.sin(a) * b) * d * 0.6, q1, q2], 0.013, m,
                 lados=6, periodo_u=0.3)
    return pts, s


def abracadeira(nome, pts, s, s0, m, larg=0.10, r=0.082):
    trecho = [p for p, si in zip(pts, s) if s0 - larg / 2 <= si <= s0 + larg / 2]
    if len(trecho) >= 2:
        tubo(nome, "latao", trecho, r, m, lados=20, periodo_u=1.0)


def peca_corda():
    """Monte de corda verde-acinzentada: 3 pernas torcidas em espiral, 2 pontas desfiadas com abracadeiras de
    latao, corrente com gancho por cima; 192 x 153, pivo (96, 102)."""
    m = mundo_esticado()
    rnd = random.Random(3)
    r_c = 0.064
    k_esc = 0.99
    a0 = math.radians(250)
    pts = []
    z = r_c
    voltas = a0
    camadas = [(0.84, 0.30, 3.4), (0.74, 0.26, 2.6), (0.56, 0.22, 1.6)]
    for (Rmax, Rmin, nv) in camadas:
        n = int(nv * 64)
        fase = rnd.uniform(0, 6.28)
        for i in range(n):
            t = i / n
            a = 2 * math.pi * nv * t + voltas
            R = (Rmax - (Rmax - Rmin) * t) * k_esc
            R += 0.045 * math.sin(a * 2.0 + fase) + 0.02 * math.sin(a * 5.0 + fase * 2)
            pts.append(Vector((R * math.cos(a), R * math.sin(a) * 0.94, z + 0.03 * math.sin(a * 1.5 + fase))))
        voltas += 2 * math.pi * nv
        z += 2 * r_c * 0.80
    z_topo = z
    # ponta A: sai da volta de baixo para a frente e a esquerda
    p0, p1 = pts[0], pts[1]
    tg = (p0 - p1).normalized()
    cauda_a = []
    for i in range(14, 0, -1):
        t = i / 14
        d = Vector((tg.x * 0.6 - 0.25, tg.y * 0.6 - 0.45, 0)).normalized()
        cauda_a.append(Vector((p0.x + d.x * 0.24 * t, p0.y + d.y * 0.24 * t, r_c)))
    # ponta B: desce do topo para a frente e a direita
    last = pts[-1]
    cauda_b = []
    for i in range(1, 30):
        t = i / 29
        cauda_b.append(Vector((last.x + 0.10 * t + 0.05 * math.sin(t * 6), last.y - 0.78 * t,
                               max(r_c, last.z * (1 - t) ** 2))))
    tudo = cauda_a + pts + cauda_b
    pr, s = corda_torcida("corda", tudo, m)
    # abracadeiras de latao perto de cada ponta
    L = s[-1]
    abracadeira("abracadeira_a", pr, s, 0.22, m)
    abracadeira("abracadeira_b", pr, s, L - 0.24, m)
    # corrente por cima do monte, caindo pela frente, e gancho no chao
    zt = z_topo + 0.02
    cam = [Vector((-0.62, 0.05, zt * 0.55)), Vector((-0.35, 0.02, zt + 0.02)), Vector((0.0, 0.0, zt + 0.06)),
           Vector((0.36, -0.02, zt)), Vector((0.62, -0.04, zt * 0.5)), Vector((0.74, -0.06, 0.04))]
    corrente("elo", cam, m, passo=0.13, R=0.075, r=0.024, kind="ferro2")
    fim = cam[-1]
    gancho = [fim + Vector((0.02, -0.03, 0))]
    for i in range(1, 7):
        gancho.append(fim + Vector((0.02 + 0.012 * i, -0.03 - 0.035 * i, 0.0)))
    c = gancho[-1] + Vector((-0.085, -0.02, 0))
    base_ang = math.atan2(gancho[-1].y - c.y, gancho[-1].x - c.x)
    for i in range(1, 15):
        a = base_ang + math.radians(200) * i / 14
        gancho.append(Vector((c.x + 0.085 * math.cos(a), c.y + 0.085 * math.sin(a), 0.035)))
    tubo("gancho", "ferro2", gancho, 0.032, m, lados=12, periodo_u=1.0)
    cilindro("gancho_olhal", "ferro", fim + Vector((0.02, -0.01, 0.0)), 0.048, 0.05, m, lados=16)
    return {"tipo": "iso", "tam": (192, 153), "pivo": (96, 102), "linhas_alfa": 0.6, "luz": TO_LIGHT, "vinco": False}


def peca_portao():
    """Portao do elevador de frente (416 x 398): arco de pedra, grade de ferro e latao, relogio so com marcas,
    correntes dos lados, vazio escuro atras (sem luz de dia, sem porta, sem numero)."""
    Wp, Hp = 416 * PX, 398 * PX
    base = 0.05
    ab_l = 2.66          # largura do vao
    ab_h = 1.40          # altura ate o comeco do arco
    cx = Wp / 2
    # fundo escuro do poco
    bmv = bmesh.new()
    contorno = [(cx - ab_l / 2 - 0.05, base), (cx + ab_l / 2 + 0.05, base)]
    for i in range(33):
        a = math.pi * i / 32
        contorno.append((cx + (ab_l / 2 + 0.05) * math.cos(a), base + ab_h + (ab_l / 2 + 0.05) * math.sin(a)))
    bmv.faces.new([bmv.verts.new((x, 0.35, z)) for x, z in contorno])
    _obj_from_bm(bmv, "vazio", "vazio")
    # arco de aduelas de pedra
    R_in, R_out = ab_l / 2, ab_l / 2 + 0.60
    zc = base + ab_h
    n = 11
    for i in range(n):
        a0 = math.pi * i / n
        a1 = math.pi * (i + 1) / n
        am = (a0 + a1) / 2
        rm = (R_in + R_out) / 2
        c = Vector((cx + rm * math.cos(am), 0.0, zc + rm * math.sin(am)))
        g = 0.025 / rm
        bmw = bmesh.new()
        cantos = [(R_in, a0 + g), (R_out, a0 + g), (R_out, a1 - g), (R_in, a1 - g)]
        fr = [bmw.verts.new((cx + r * math.cos(t), -0.26, zc + r * math.sin(t))) for r, t in cantos]
        tr = [bmw.verts.new((cx + r * math.cos(t), 0.17, zc + r * math.sin(t))) for r, t in cantos]
        bmw.faces.new(fr)
        bmw.faces.new(tr[::-1])
        for j in range(4):
            bmw.faces.new((fr[(j + 1) % 4], fr[j], tr[j], tr[(j + 1) % 4]))
        bmesh.ops.recalc_face_normals(bmw, faces=bmw.faces)
        _obj_from_bm(bmw, f"aduela{i}", "pedra2" if i % 2 else "pedra", bevel=0.05, segs=1)
    # ombreiras em blocos
    for s in (-1, 1):
        z = base
        for k, hb in enumerate((0.48, 0.44, 0.46, 0.42)):
            caixa(f"ombreira_{s}_{k}", "pedra" if k % 2 == 0 else "pedra2",
                  Vector((cx + s * (R_in + 0.32), -0.045, z + hb / 2)), (0.64 - 0.05, 0.43, hb - 0.05), bevel=0.05, segs=1)
            z += hb
        caixa(f"pe_{s}", "ferro", Vector((cx + s * (R_in + 0.32), -0.29, base + 0.08)), (0.70, 0.08, 0.16), bevel=0.02,
              segs=1)
        for zz in (0.65, 1.25):
            rebite(f"bolt_{s}_{zz}", "latao", Vector((cx + s * (R_in + 0.32), -0.27, base + zz)), 0.07)
    # moldura de latao por dentro do arco e nas ombreiras (com rebites)
    bmb = bmesh.new()
    nseg = 40
    ri, ro = R_in - 0.10, R_in + 0.02
    fr_ = []
    tr_ = []
    for i in range(nseg + 1):
        t = math.pi * i / nseg
        fr_.append([bmb.verts.new((cx + r * math.cos(t), -0.14, zc + r * math.sin(t))) for r in (ri, ro)])
        tr_.append([bmb.verts.new((cx + r * math.cos(t), 0.06, zc + r * math.sin(t))) for r in (ri, ro)])
    for i in range(nseg):
        a, b = fr_[i], fr_[i + 1]
        c_, d_ = tr_[i], tr_[i + 1]
        bmb.faces.new((a[0], b[0], b[1], a[1]))
        bmb.faces.new((c_[1], d_[1], d_[0], c_[0]))
        bmb.faces.new((a[1], b[1], d_[1], c_[1]))
        bmb.faces.new((c_[0], d_[0], b[0], a[0]))
    bmesh.ops.recalc_face_normals(bmb, faces=bmb.faces)
    _obj_from_bm(bmb, "moldura_arco", "latao", bevel=0.025, segs=1)
    for i in range(13):
        t = math.pi * (i + 0.5) / 13
        rebite(f"reb_arco{i}", "latao", Vector((cx + (R_in - 0.04) * math.cos(t), -0.15, zc + (R_in - 0.04) * math.sin(t))),
               0.024)
    for s_ in (-1, 1):
        caixa(f"moldura_lado_{s_}", "latao", Vector((cx + s_ * (R_in - 0.04), -0.04, (base + zc) / 2)), (0.12, 0.20, zc - base),
              bevel=0.025, segs=1)
        for k in range(5):
            rebite(f"reb_lado_{s_}_{k}", "latao", Vector((cx + s_ * (R_in - 0.04), -0.15, base + 0.2 + k * 0.28)), 0.024)
    # grade: trilhos, barras verticais e treliça em X (latao); recortada no arco
    caixa("trilho_baixo", "latao", Vector((cx, 0.05, base + 0.09)), (ab_l, 0.10, 0.16), bevel=0.03, segs=1)
    caixa("trilho_meio", "latao", Vector((cx, 0.05, base + ab_h)), (ab_l, 0.10, 0.13), bevel=0.03, segs=1)
    nb = 8
    for k in range(nb + 1):
        x = cx - ab_l / 2 + 0.06 + (ab_l - 0.12) * k / nb
        dx = abs(x - cx)
        topo = zc + math.sqrt(max(R_in * R_in - dx * dx, 0.0)) - 0.03
        caixa(f"barra{k}", "latao", Vector((x, 0.05, (base + topo) / 2)), (0.095, 0.09, topo - base), bevel=0.025, segs=1)
    passo = (ab_l - 0.12) / nb

    def topo_col(x):
        dx = abs(x - cx)
        return zc + math.sqrt(max(R_in * R_in - dx * dx, 0.0)) - 0.05
    for k in range(nb):
        x0 = cx - ab_l / 2 + 0.06 + passo * k
        lim = min(topo_col(x0), topo_col(x0 + passo))
        for j in range(9):
            z0 = base + 0.14 + j * 0.31
            ztop = min(z0 + 0.31, lim)
            if ztop - z0 < 0.12:
                continue
            dl = math.hypot(passo, ztop - z0)
            ang = math.atan2(ztop - z0, passo)
            for sgn in (1, -1):
                caixa(f"x_{k}_{j}_{sgn}", "latao", Vector((x0 + passo / 2, 0.02, (z0 + ztop) / 2)), (dl, 0.04, 0.075),
                      rot=(0, -sgn * ang, 0), bevel=0.012, segs=1)
    # relogio: disco de latao, mostrador escuro, 12 marcas e ponteiros na IV
    zr = zc + R_out - 0.06
    rr = 0.47
    cilindro("relogio_aro", "latao", Vector((cx, -0.36, zr)), rr, 0.18, eixo="Y", lados=64, bevel=0.035)
    cilindro("relogio_face", "mostrador", Vector((cx, -0.46, zr)), rr - 0.09, 0.04, eixo="Y", lados=64)
    rebites_frente = 16
    for k in range(rebites_frente):
        a = 2 * math.pi * (k + 0.5) / rebites_frente
        rebite(f"reb_rel{k}", "latao", Vector((cx + (rr - 0.045) * math.sin(a), -0.45, zr + (rr - 0.045) * math.cos(a))),
               0.022)
    for k in range(12):
        a = 2 * math.pi * k / 12
        caixa(f"marca{k}", "tinta", Vector((cx + (rr - 0.17) * math.sin(a), -0.485, zr + (rr - 0.17) * math.cos(a))),
              (0.04, 0.01, 0.11 if k % 3 == 0 else 0.06), rot=(0, a, 0))
    # ponteiros na IV (hora) e no XII (minuto): 4:00, nunca 1:00
    for nome, ang, comp in (("hora", math.radians(120), 0.17), ("minuto", 0.0, 0.26)):
        caixa(f"ponteiro_{nome}", "tinta", Vector((cx + comp / 2 * math.sin(ang), -0.495, zr + comp / 2 * math.cos(ang))),
              (0.045, 0.01, comp), rot=(0, ang, 0))
    cilindro("eixo_rel", "latao", Vector((cx, -0.5, zr)), 0.04, 0.03, eixo="Y", lados=16)
    # correntes dos lados, por dentro do vao
    for s in (-1, 1):
        for i in range(13):
            z = base + 0.25 + i * 0.105
            elo_corrente(f"corr_{s}_{i}", "ferro2", Vector((cx + s * (ab_l / 2 - 0.12), -0.06, z)),
                         (math.radians(90), 0, math.radians(90) if i % 2 else 0), tam=1.0)
    return {"tipo": "frente", "tam": (416, 398), "camera": ("frente", Wp / 2, Hp / 2, max(Wp, Hp)), "linhas_alfa": 1.0,
            "luz": Vector((-0.35, -1.0, 1.0))}


# ------------------------------------------------------------------ cena, camera, passes

def montar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    origem = bpy.data.objects.new("origem", None)
    sc.collection.objects.link(origem)
    if PECA.startswith("chao"):
        info = peca_chao(PECA)
    else:
        info = {"parede": peca_parede, "pilar": peca_pilar, "peso": peca_peso, "corda": peca_corda,
                "portao": peca_portao, "mostrador_iv": peca_mostrador_iv}[PECA]()
    if PECA == "mostrador_iv" and DIAL_ESC != 1.0:
        # ajuste do DA (r1): mostrador menor (raio 15,65 U x DIAL_ESC), a placa de chegada nao cobre o VI.
        # Tudo filho de um empty escalado em XY; o relevo usa o empty "origem", sem escala (coordenada de mundo).
        dial = bpy.data.objects.new("dial", None)
        sc.collection.objects.link(dial)
        dial.scale = (DIAL_ESC, DIAL_ESC, 1.0)
        for ob, _k in OBJS:
            ob.parent = dial
        info["dial_escala"] = DIAL_ESC
    W, H = info["tam"]
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = int(round(W * ESCALA))
    sc.render.resolution_y = int(round(H * ESCALA))
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Raw"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("mundo")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0, 0, 0, 1)
    bg.inputs["Strength"].default_value = 0.0
    sc.world = world
    cam_data = bpy.data.cameras.new("camera")
    cam_data.type = "ORTHO"
    cam_data.clip_start = 0.01
    cam_data.clip_end = 400.0
    cam = bpy.data.objects.new("camera", cam_data)
    sc.collection.objects.link(cam)
    sc.camera = cam
    if info["tipo"] == "iso":
        cam_data.ortho_scale = max(W, H) * PX
        e = math.radians(30.0)
        view = Vector((math.cos(e) * math.cos(math.radians(45)), -math.cos(e) * math.sin(math.radians(45)), math.sin(e)))
        cam.location = view * 60.0
        cam.rotation_euler = (-view).to_track_quat("-Z", "Y").to_euler()
        px, py = info["pivo"]
        cam_data.shift_x = (W / 2 - px) / max(W, H)
        cam_data.shift_y = (py - H / 2) / max(W, H)
    else:
        modo, cxx, cyy, lado = info["camera"]
        cam_data.ortho_scale = lado
        if modo == "cima":
            cam.location = (cxx, cyy, 60.0)
            cam.rotation_euler = (0, 0, 0)
        else:  # frente: olha para +Y
            cam.location = (cxx, -60.0, cyy)
            cam.rotation_euler = (math.radians(90), 0, 0)
    sun_data = bpy.data.lights.new("sol", "SUN")
    sun_data.energy = math.pi  # difusa branca de frente para o sol = 1,0
    sun_data.angle = math.radians(1.0)
    sun = bpy.data.objects.new("sol", sun_data)
    sc.collection.objects.link(sun)
    to_light = info["luz"].normalized()
    sun.rotation_euler = (-to_light).to_track_quat("-Z", "Y").to_euler()
    info["luz_dir"] = list(to_light)
    # contorno (Freestyle): silhueta, borda, vinco e contorno externo
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = "ABSOLUTE"
    sc.render.line_thickness = 1.0
    vl = sc.view_layers[0]
    vl.use_freestyle = False
    fs = vl.freestyle_settings
    fs.crease_angle = math.radians(120.0)
    ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("contorno")
    ls.select_by_visibility = True
    ls.visibility = "VISIBLE"
    ls.select_by_edge_types = True
    ls.select_silhouette = True
    ls.select_border = True
    ls.select_crease = info.get("vinco", True)
    ls.select_external_contour = True
    lst = ls.linestyle or bpy.data.linestyles.new("tinta")
    ls.linestyle = lst
    lst.color = (0.0, 0.0, 0.0)
    lst.thickness = 2.0 * ESCALA
    lst.thickness_position = "CENTER"
    lst.caps = "ROUND"
    return sc, vl, origem, info


def render(sc, vl, mats, passe, caminho):
    for ob, kind in OBJS:
        ob.data.materials.clear()
        ob.data.materials.append(mats.get(kind, passe))
    vl.use_freestyle = passe == "linhas"
    ee = sc.eevee
    if passe == "tipo":
        ee.taa_render_samples = 1
        sc.render.filter_size = 0.0
    else:
        ee.taa_render_samples = 16
        sc.render.filter_size = 1.0
    sc.render.image_settings.color_depth = "16" if passe in ("luz", "normal") else "8"
    sc.render.filepath = caminho
    bpy.ops.render.render(write_still=True)
    print("AMB3D_PASSE", passe, caminho, flush=True)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    sc, vl, origem, info = montar()
    try:
        sc.eevee.use_shadows = True
    except AttributeError:
        pass
    mats = Mats(origem)
    for passe in ("luz", "tipo", "normal", "linhas"):
        render(sc, vl, mats, passe, os.path.join(SAIDA, passe + ".png"))
    info.pop("luz", None)
    info.update({"peca": PECA, "escala": ESCALA, "tipos": KIND_CODE, "objetos": len(OBJS)})
    json.dump(info, open(os.path.join(SAIDA, "info.json"), "w", encoding="utf-8"), indent=1, default=str)
    print("AMB3D_OK", PECA, len(OBJS), "objetos", flush=True)


main()
