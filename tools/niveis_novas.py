"""Bancada: brutos do Higgsfield (assets/art/concept/brutos-higgsfield/) -> pecas acabadas do nivel em
production/qa/arte-qc/niveis/n{N}/novas/. Nao toca em assets/art/environment (entrada e do chefe).
Uso (da raiz do projeto):  python -I tools/niveis_novas.py parede|peso|corda|riscos|N2-... [--previa]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage

from acabamento import blend_wrap, clean_alpha, dehalo, seam_error

RAIZ = "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/"
BRUTOS = RAIZ + "assets/art/concept/brutos-higgsfield/"
SAIDA = RAIZ + "production/qa/arte-qc/niveis/"


def saida(nivel):
    d = SAIDA + "n%d/novas/" % nivel
    os.makedirs(d, exist_ok=True)
    return d


def grade(im, ganho):
    """ganho (r, g, b) nos pixels visiveis: acerta matiz/luz para a faixa do nivel (bancada, sem custo)."""
    a = np.array(im.convert("RGBA")).astype(np.float32)
    a[:, :, :3] = np.clip(a[:, :, :3] * np.array(ganho, np.float32), 0, 255)
    return Image.fromarray(a.round().astype(np.uint8), "RGBA")


def limpa_recorta(im, largura, lo=20, hi=248, pad=2, escala=None, ganho=None, altura=None):
    """alfa limpo, borda sem brilho, recorte justo e reducao para `largura` px (ou `escala`)."""
    im = dehalo(clean_alpha(im.convert("RGBA"), lo, hi))
    if ganho is not None:
        im = grade(im, ganho)
    a = np.array(im)[:, :, 3]
    ys, xs = np.where(a > 128)
    box = (max(xs.min() - pad, 0), max(ys.min() - pad, 0), min(xs.max() + 1 + pad, im.width), min(ys.max() + 1 + pad, im.height))
    im = im.crop(box)
    if escala is None:
        escala = (altura / im.height) if altura else (largura / im.width)
    w = max(1, round(im.width * escala))
    h = max(1, round(im.height * escala))
    return im.resize((w, h), Image.LANCZOS)


def parede(nivel=1):
    src = np.array(Image.open(BRUTOS + "n%d_parede_vigas_2688x1520.png" % nivel).convert("RGB")).astype(np.float32)
    H, W = src.shape[:2]
    # postes de madeira: colunas mais "marrons" (R - B), no miolo da parede
    band_rows = src[300:900]
    marrom = (band_rows[:, :, 0] - band_rows[:, :, 2]).mean(0)
    k = np.ones(25) / 25
    m = np.convolve(marrom, k, mode="same")
    picos = [x for x in range(40, W - 40) if m[x] == m[max(x - 150, 0):x + 150].max() and m[x] > m.mean() + 4]
    # junta picos vizinhos
    cs = []
    for x in picos:
        if not cs or x - cs[-1] > 150:
            cs.append(x)
    print("centros de poste:", cs)
    P = float(np.mean(np.diff(cs)))
    print("periodo", round(P, 1))
    band = 80
    # dois postes seguidos de cada lado: o periodo exato de 2 baias (cs[1] -> cs[3])
    c0 = cs[1]
    P2 = int(cs[3] - cs[1])
    x0 = int(c0 - band / 2)
    c = src[:, x0:x0 + P2 + band]
    c = blend_wrap(c, band, 1).round().astype(np.uint8)  # H x 2P
    print("recorte", c.shape)
    im = Image.fromarray(c).resize((1152, 1152), Image.LANCZOS)
    a = np.array(im)
    lr, tb, nx, ny = seam_error(a)
    print("emenda esq/dir %.1f  cima/baixo %.1f  (vizinhos %.1f / %.1f)" % (lr, tb, nx, ny))
    nome = "env_n%d_parede_vigas_tile_1152x1152.png" % nivel
    im.save(saida(nivel) + nome, optimize=True)
    print(nome)


def sprite(nivel, bruto, nome, largura, ganho=None):
    im = Image.open(BRUTOS + bruto)
    out = limpa_recorta(im, largura, ganho=ganho)
    f = "env_n%d_%s_%dx%d.png" % (nivel, nome, out.width, out.height)
    out.save(saida(nivel) + f, optimize=True)
    print(f, out.size)


def riscos(nivel=1, escala=0.13, ganho_grupo=(0.96, 0.99, 1.04), ganho_fresco=(0.90, 0.90, 0.92)):
    im = Image.open(BRUTOS + "n%d_riscos_folha_2688x1520.png" % nivel).convert("RGBA")
    a = np.array(im)[:, :, 3]
    mask = ndimage.binary_dilation(a > 60, iterations=12)
    lab, n = ndimage.label(mask)
    print("componentes", n)
    objs = ndimage.find_objects(lab)
    itens = []
    for i, sl in enumerate(objs):
        ys, xs = sl
        itens.append(((ys.start + ys.stop) / 2, (xs.start + xs.stop) / 2, sl, i + 1))
    H = a.shape[0]
    grupos = [t for t in itens if t[0] < 0.64 * H]
    soltos = [t for t in itens if t[0] >= 0.64 * H]
    # linhas dos grupos
    grupos.sort(key=lambda t: (round(t[0] / (0.3 * H)), t[1]))
    soltos.sort(key=lambda t: t[1])
    print("grupos", len(grupos), "soltos", len(soltos))
    assert len(grupos) == 8 and len(soltos) == 5, "contagem inesperada"
    for tag, lista, nome, ganho in (("abcdefgh", grupos, "decal_riscos", ganho_grupo), ("abcde", soltos, "decal_risco_fresco", ganho_fresco)):
        for t, (cy, cx, sl, idx) in zip(tag, lista):
            ys, xs = sl
            sub = im.crop((xs.start, ys.start, xs.stop, ys.stop))
            # so os pixels do componente
            ma = (lab[sl] == idx)
            arr = np.array(sub)
            arr[:, :, 3] = np.where(ndimage.binary_dilation(ma, iterations=2), arr[:, :, 3], 0)
            sub = Image.fromarray(arr, "RGBA")
            out = limpa_recorta(sub, 0, escala=escala, ganho=ganho)
            out, _ = ajusta(out, nivel)
            f = "env_n%d_%s_%s_%dx%d.png" % (nivel, nome, t, out.width, out.height)
            out.save(saida(nivel) + f, optimize=True)
            print(f, out.size)


def partes(nivel, bruto, nomes_larguras, ordem="linhas", it=10, minimo=20000):
    """folha 1:1 com varios objetos separados: um arquivo por objeto, na ordem de leitura (cima->baixo, esq->dir)."""
    im = Image.open(BRUTOS + bruto).convert("RGBA")
    a = np.array(im)[:, :, 3]
    lab, n = ndimage.label(ndimage.binary_dilation(a > 60, iterations=it))
    objs = ndimage.find_objects(lab)
    itens = []
    for i, sl in enumerate(objs):
        area = int((lab[sl] == i + 1).sum())
        if area < minimo:
            continue
        ys, xs = sl
        itens.append(((ys.start + ys.stop) / 2, (xs.start + xs.stop) / 2, sl, i + 1))
    print("objetos", len(itens), "esperados", len(nomes_larguras))
    assert len(itens) == len(nomes_larguras), "contagem inesperada"
    H = a.shape[0]
    itens.sort(key=lambda t: (round(t[0] / (0.5 * H)), t[1]))
    for (cy, cx, sl, idx), (nome, largura) in zip(itens, nomes_larguras):
        ys, xs = sl
        sub = im.crop((xs.start, ys.start, xs.stop, ys.stop))
        arr = np.array(sub)
        ma = ndimage.binary_dilation(lab[sl] == idx, iterations=3)
        arr[:, :, 3] = np.where(ma, arr[:, :, 3], 0)
        out = limpa_recorta(Image.fromarray(arr, "RGBA"), largura)
        out, g = ajusta(out, nivel)
        print("  ajuste (luz, sat, verde):", g)
        f = "env_n%d_%s_%dx%d.png" % (nivel, nome, out.width, out.height)
        out.save(saida(nivel) + f, optimize=True)
        print(f, out.size)


def inteiro(nivel, bruto, nome, largura=None, altura=None, claros=None, ajustar=True):
    im = Image.open(BRUTOS + bruto)
    out = limpa_recorta(im, largura or 0, altura=altura)
    if claros:  # papel envelhecido: o marfim do heroi tem de ser o mais claro (corta os claros acima de `thr`)
        thr, k = claros
        a = np.array(out.convert("RGBA")).astype(np.float32)
        m = a[:, :, :3].max(2) > thr
        a[m, :3] *= k
        out = Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8), "RGBA")
    if ajustar:
        out, g = ajusta(out, nivel)
        print("  ajuste (luz, sat, verde):", g)
    f = "env_n%d_%s_%dx%d.png" % (nivel, nome, out.width, out.height)
    out.save(saida(nivel) + f, optimize=True)
    print(f, out.size)


def ajusta(out, nivel):
    """acerta luz, croma e matiz da peca para a faixa do nivel pelo menor ajuste possivel (bancada, sem custo).
    Testa luz (x k), saturacao (x s) e matiz (ganho do verde h) em ordem de custo e fica com o primeiro que passa."""
    import itertools
    import arte_qc as Q
    tmp = SAIDA + "recortes/_ajusta_tmp.png"
    os.makedirs(SAIDA + "recortes", exist_ok=True)

    def aplica(k, sat, h):
        a = np.array(out.convert("RGBA")).astype(np.float32)
        rgb = a[:, :, :3]
        gray = rgb.mean(2, keepdims=True)
        rgb = gray + (rgb - gray) * sat
        rgb = rgb * k
        rgb[:, :, 1] *= h
        a[:, :, :3] = np.clip(rgb, 0, 255)
        return Image.fromarray(a.round().astype(np.uint8), "RGBA")

    regras = dict(Q.carrega_regras_niveis()[str(nivel)])

    def passa(im):
        im.save(tmp)
        return not Q.veredito_tela_nivel(Q.mede_tela_nivel(tmp), regras)

    if passa(out):
        return out, (1, 1, 1)
    cand = sorted(itertools.product([1, .96, .92, .88, .84, .8], [1, .9, .8, .7, .6], [1, 1.03, 1.06, 1.1, 1.15, .97]),
                  key=lambda t: (1 - t[0]) + (1 - t[1]) + 2 * abs(t[2] - 1))
    for k, sat, h in cand:
        im = aplica(k, sat, h)
        if passa(im):
            return im, (k, sat, h)
    return out, None


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "parede":
        parede(1)
    elif cmd == "peso":
        sprite(1, "n1_peso_grande_2048.png", "peso_grande", 224)
    elif cmd == "corda":
        sprite(1, "n1_monte_corda_2048.png", "monte_corda", 192, ganho=(0.58, 0.82, 0.90))
    elif cmd == "riscos":
        riscos(1)
    elif cmd == "fornalha":
        inteiro(2, "n2_fornalha_2048.png", "fornalha", largura=320)
    elif cmd == "forja":
        partes(2, "n2_forja_folha_2048.png", [("bigorna", 128), ("molde_sino", 160), ("sino_pequeno_a", 64), ("sino_pequeno_b", 72)])
    elif cmd == "placas":
        partes(2, "n2_placa_respiro_folha_2048.png", [("placa_mola", 102), ("respiro_vapor", 90)], minimo=100000)
    elif cmd == "mola":
        inteiro(2, "n2_mola_mestra_2048.png", "mola_mestra", altura=384)
    elif cmd == "arena":
        inteiro(2, "n2_arena_ferreiro_piso_2048.png", "arena_ferreiro", largura=896)
    elif cmd == "livro":
        inteiro(3, "n3_livro_horas_2048.png", "livro_horas", largura=128, claros=(200, 0.92), ajustar=False)
    else:
        raise SystemExit("comando desconhecido")
