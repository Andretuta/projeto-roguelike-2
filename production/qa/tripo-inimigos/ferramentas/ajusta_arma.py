# Ajuste de arma do Tripo no Blender, sem janela (chefe, 01/12/2026).
# Uso: blender -b --factory-startup --python ajusta_arma.py -- <entrada.glb> <saida.glb> <textura_saida.png> <espada|ponteiro>
# espada:   afina a lâmina (só abaixo da guarda) e leva o azul da lâmina para aço claro (até #DCE6F2), sem ciano.
# ponteiro: clareia o ferro para a base #4A4F5C (luz até #6B7285) e segura o latão em #8A6A2A.
import sys
import json
import bpy
import numpy as np

args = sys.argv[sys.argv.index("--") + 1:]
src, dst, tex_out, modo = args[0], args[1], args[2], args[3]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

info = {"modo": modo}


def rgb_to_hsv(rgb):
    r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
    mx = rgb.max(axis=1)
    mn = rgb.min(axis=1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rm = m & (mx == r)
    gm = m & (mx == g) & ~rm
    bm = m & ~rm & ~gm
    h[rm] = ((g[rm] - b[rm]) / d[rm]) % 6.0
    h[gm] = (b[gm] - r[gm]) / d[gm] + 2.0
    h[bm] = (r[bm] - g[bm]) / d[bm] + 4.0
    h = h / 6.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0.0)
    return h, s, mx


def hsv_to_rgb(h, s, v):
    i = np.floor(h * 6.0).astype(int) % 6
    f = h * 6.0 - np.floor(h * 6.0)
    p = v * (1 - s)
    q = v * (1 - f * s)
    t = v * (1 - (1 - f) * s)
    out = np.zeros((h.shape[0], 3), dtype=np.float32)
    for k, (a, b, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        m = i == k
        out[m, 0] = a[m]
        out[m, 1] = b[m]
        out[m, 2] = c[m]
    return out


if modo == "espada":
    for o in meshes:
        me = o.data
        n = len(me.vertices)
        co = np.zeros(n * 3, dtype=np.float32)
        me.vertices.foreach_get("co", co)
        co = co.reshape(n, 3)
        # eixo comprido = maior extensão; guarda = eixo onde a largura é máxima
        ext = co.max(axis=0) - co.min(axis=0)
        longo = int(np.argmax(ext))
        outros = [a for a in range(3) if a != longo]
        largo = outros[0] if ext[outros[0]] >= ext[outros[1]] else outros[1]
        fino = outros[1] if largo == outros[0] else outros[0]
        z = co[:, longo]
        fatias = np.linspace(z.min(), z.max(), 201)
        larg = np.zeros(200)
        for k in range(200):
            m = (z >= fatias[k]) & (z < fatias[k + 1])
            if m.any():
                larg[k] = co[m, largo].max() - co[m, largo].min()
        guarda = np.where(larg > 0.7 * larg.max())[0]
        centro = 0.5 * (fatias[guarda.min()] + fatias[guarda.max() + 1])
        # a lâmina é o lado mais comprido a partir da guarda
        if (centro - z.min()) > (z.max() - centro):
            limite = fatias[guarda.min()] - 0.01
            lamina = z < limite
        else:
            limite = fatias[guarda.max() + 1] + 0.01
            lamina = z > limite
        antes = float(co[lamina, fino].max() - co[lamina, fino].min())
        meio = float(0.5 * (co[lamina, fino].max() + co[lamina, fino].min()))
        co[lamina, fino] = meio + (co[lamina, fino] - meio) * 0.32
        depois = float(co[lamina, fino].max() - co[lamina, fino].min())
        # ponta: tira os "ombros" e fecha em losango estreito e reto (pedido do Diretor de Arte)
        ponta_z = z.min() if (centro - z.min()) > (z.max() - centro) else z.max()
        t = np.abs(co[:, longo] - ponta_z)
        cl = float(np.median(co[lamina, largo]))
        bordas = np.linspace(0.0, 0.30, 61)
        centros = 0.5 * (bordas[:-1] + bordas[1:])
        env = np.zeros(60)
        for k in range(60):
            m = lamina & (t >= bordas[k]) & (t < bordas[k + 1])
            if m.any():
                env[k] = np.abs(co[m, largo] - cl).max()
        ref = float(np.median(env[(centros > 0.20) & (centros < 0.30)]))
        L_PONTA = 0.11
        alvo = ref * np.clip(centros / L_PONTA, 0.0, 1.0)
        fator_fatia = np.where(env > 1e-6, np.minimum(1.0, alvo / np.maximum(env, 1e-6)), 1.0)
        zona = lamina & (t < 0.30)
        fator = np.interp(t[zona], centros, fator_fatia)
        co[zona, largo] = cl + (co[zona, largo] - cl) * fator
        info.update({"ponta_largura_ref": ref, "ponta_fator_min": float(fator_fatia.min())})
        me.vertices.foreach_set("co", co.reshape(-1))
        me.update()
        info.update({"eixo_longo": longo, "eixo_largo": largo, "eixo_fino": fino,
                     "limite_guarda": float(limite), "espessura_lamina_antes": antes,
                     "espessura_lamina_depois": depois,
                     "largura_lamina": float(co[lamina, largo].max() - co[lamina, largo].min())})

if modo == "ponteiro":
    import bmesh
    import math
    from mathutils import Vector
    for o in meshes:
        me = o.data
        if "custom_normal" in me.attributes:
            me.attributes.remove(me.attributes["custom_normal"])
        n = len(me.vertices)
        co = np.zeros(n * 3, dtype=np.float32)
        me.vertices.foreach_get("co", co)
        co = co.reshape(n, 3)
        ext = co.max(axis=0) - co.min(axis=0)
        longo = int(np.argmax(ext))
        outros = [a for a in range(3) if a != longo]
        largo = outros[0] if ext[outros[0]] >= ext[outros[1]] else outros[1]
        fino = outros[1] if largo == outros[0] else outros[0]
        y = co[:, longo]
        y0, y1 = float(y.min()), float(y.max())
        comp = y1 - y0
        bordas = np.linspace(y0, y1, 201)
        raio = np.hypot(co[:, largo], co[:, fino])
        envr = np.array([raio[(y >= bordas[k]) & (y < bordas[k + 1])].max() if ((y >= bordas[k]) & (y < bordas[k + 1])).any() else 0.0 for k in range(200)])
        r0 = float(np.percentile(envr[envr > 0], 15))
        haste = envr < 1.6 * r0
        melhor, ini = (0, 0), None
        for k in range(201):
            dentro = k < 200 and haste[k]
            if dentro and ini is None:
                ini = k
            if not dentro and ini is not None:
                if k - ini > melhor[1] - melhor[0]:
                    melhor = (ini, k)
                ini = None
        ponta_sinal = 1.0 if envr[150:].max() > envr[:50].max() else -1.0
        idx = np.clip(np.digitize(y, bordas) - 1, 0, 199)
        mh = (idx >= melhor[0]) & (idx < melhor[1])
        cx = float(np.median(co[mh, largo])); cz = float(np.median(co[mh, fino]))
        co[:, largo] -= cx; co[:, fino] -= cz
        # haste 1,5x mais grossa
        co[mh, largo] *= 1.5
        co[mh, fino] *= 1.5
        rs = r0 * 1.5
        me.vertices.foreach_set("co", co.reshape(-1))
        me.update()

        # pontos da textura para as peças novas: um de ferro (valor mediano) e um de latão
        img0 = [i for i in bpy.data.images if i.size[0] >= 16][0]
        w, h = img0.size
        px0 = np.zeros(w * h * 4, dtype=np.float32)
        img0.pixels.foreach_get(px0)
        px0 = px0.reshape(h, w, 4)
        nl = len(me.loops)
        uv = np.zeros(nl * 2, dtype=np.float32)
        me.uv_layers.active.data.foreach_get("uv", uv)
        uv = uv.reshape(nl, 2)
        ui = np.clip((uv[:, 0] % 1.0) * w, 0, w - 1).astype(int)
        vi = np.clip((uv[:, 1] % 1.0) * h, 0, h - 1).astype(int)
        cor = px0[vi, ui, :3]
        lh, ls, lv = rgb_to_hsv(cor)
        ferro_l = np.where(ls < 0.28)[0]
        alvo_v = float(np.median(lv[ferro_l]))
        uv_ferro = uv[ferro_l[np.argmin(np.abs(lv[ferro_l] - alvo_v))]].copy()
        latao_l = np.where((lh > 0.05) & (lh < 0.20) & (ls >= 0.45) & (lv > 0.25))[0]
        uv_latao = uv[latao_l[np.argmin(np.abs(lv[latao_l] - np.median(lv[latao_l])))]].copy()

        # tira a ponta antiga (cabeça picada, anéis e farpas de trás) e monta uma limpa
        if ponta_sinal > 0:
            y_corte = float(bordas[melhor[1]]) - 0.004 * comp
            y_ponta = y1
        else:
            y_corte = float(bordas[melhor[0]]) + 0.004 * comp
            y_ponta = y0
        d = -ponta_sinal  # sentido da ponta para a cauda
        bm = bmesh.new()
        bm.from_mesh(me)
        uvl = bm.loops.layers.uv.active
        fora = [v for v in bm.verts if (v.co[longo] - y_corte) * ponta_sinal > 0.0]
        bmesh.ops.delete(bm, geom=fora, context="VERTS")

        def P(a, t, b):
            v = [0.0, 0.0, 0.0]
            v[largo] = a
            v[longo] = y_ponta + d * t * comp
            v[fino] = b
            return bm.verts.new(Vector(v))

        def face(vs, uvp):
            try:
                f = bm.faces.new(vs)
            except ValueError:
                return
            f.smooth = False
            for lp in f.loops:
                lp[uvl].uv = (float(uvp[0]), float(uvp[1]))

        # cabeça: losango com 2 farpas retas e simétricas
        A = (0.0, 0.0)
        BR = (0.070, 0.150); NR = (0.024, 0.122); NL = (-0.024, 0.122); BL = (-0.070, 0.150)
        cont = [P(a, t, 0.0) for a, t in (A, BR, NR, NL, BL)]
        topo = P(0.0, 0.092, 0.020)
        base = P(0.0, 0.092, -0.020)
        for k in range(5):
            face([cont[k], cont[(k + 1) % 5], topo], uv_ferro)
            face([cont[(k + 1) % 5], cont[k], base], uv_ferro)

        def prisma(t0, t1, r, lados, uvp, tampas=True):
            a0, a1 = [], []
            for k in range(lados):
                ang = 2.0 * math.pi * (k + 0.5) / lados
                a0.append(P(r * math.cos(ang), t0, r * math.sin(ang)))
                a1.append(P(r * math.cos(ang), t1, r * math.sin(ang)))
            for k in range(lados):
                face([a0[k], a0[(k + 1) % lados], a1[(k + 1) % lados], a1[k]], uvp)
            if tampas:
                face(a0[::-1], uvp)
                face(a1, uvp)

        t_corte = abs(y_corte - y_ponta) / comp
        prisma(0.105, t_corte + 0.012, rs, 8, uv_ferro)           # pescoço e emenda com a haste
        prisma(0.172, 0.186, rs * 1.75, 10, uv_latao)             # anel de latão 1
        prisma(0.204, 0.218, rs * 1.75, 10, uv_latao)             # anel de latão 2
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.to_mesh(me)
        bm.free()
        me.update()
        info.update({"eixo_longo": longo, "eixo_largo": largo, "raio_haste_antes": r0, "raio_haste_depois": rs,
                     "ponta_sinal": ponta_sinal, "corte_t": t_corte, "vertices_tirados": len(fora),
                     "trecho_haste": [float(bordas[melhor[0]]), float(bordas[melhor[1]])],
                     "uv_ferro": [float(uv_ferro[0]), float(uv_ferro[1])], "uv_latao": [float(uv_latao[0]), float(uv_latao[1])]})

for img in list(bpy.data.images):
    if img.size[0] < 16 or img.name.endswith("_ajustada"):
        continue
    w, h = img.size
    px = np.zeros(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    hh, ss, vv = rgb_to_hsv(px[:, :3])
    if modo == "espada":
        azul = (hh > 0.45) & (hh < 0.75) & (ss > 0.06)
        ss2, vv2, hh2 = ss.copy(), vv.copy(), hh.copy()
        # lâmina: luz até #DCE6F2 (V 0,95, S 0,09), sombra #8FA0B8 (V 0,72, S 0,22); sem estourar
        claro = np.clip((vv[azul] - 0.45) / 0.45, 0.0, 1.0)
        hh2[azul] = 0.60
        ss2[azul] = 0.22 - 0.13 * claro
        vv2[azul] = np.minimum(vv[azul] * 0.94, 0.86)
        # guarda e pomo: latão #B8862F (luz #D0A24A no máximo, sombra #7A5A20), nunca ouro
        ouro = (hh > 0.06) & (hh < 0.19) & (ss > 0.35)
        hh2[ouro] = 0.106
        ss2[ouro] = np.clip(ss[ouro], 0.68, 0.78)
        vv2[ouro] = np.minimum(vv[ouro] * 0.72, 0.62)
        info["pixels_azuis"] = int(azul.sum())
        info["pixels_ouro"] = int(ouro.sum())
    else:
        ferro = ss < 0.28
        latao = (hh > 0.05) & (hh < 0.20) & (ss >= 0.28)
        med = float(np.median(vv[ferro & (vv > 0.02)]))
        ganho = 0.36 / max(med, 0.02)
        ss2, vv2, hh2 = ss.copy(), vv.copy(), hh.copy()
        vv2[ferro] = np.minimum(vv[ferro] * ganho, 0.56)
        hh2[ferro] = 0.62
        ss2[ferro] = 0.20
        hh2[latao] = 0.111
        ss2[latao] = np.clip(ss[latao], 0.60, 0.72)
        vv2[latao] = np.minimum(vv[latao], 0.56)
        info.update({"mediana_ferro_antes": med, "ganho": float(ganho),
                     "mediana_ferro_depois": float(np.median(vv2[ferro & (vv > 0.02)]))})
    px[:, :3] = hsv_to_rgb(hh2, ss2, vv2)
    # a imagem do GLB vem empacotada e o exportador reusa o pacote antigo:
    # grava numa imagem nova e troca nos materiais
    nova = bpy.data.images.new(img.name + "_ajustada", w, h, alpha=True)
    nova.pixels.foreach_set(px.reshape(-1))
    nova.filepath_raw = tex_out
    nova.file_format = "PNG"
    nova.save()
    for mat in bpy.data.materials:
        if mat.node_tree:
            for node in mat.node_tree.nodes:
                if node.type == "TEX_IMAGE" and node.image == img:
                    node.image = nova
    info["textura"] = [w, h]

bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="AUTO")
print("AJUSTE_OK " + json.dumps(info))
