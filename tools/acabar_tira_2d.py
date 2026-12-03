"""Acaba uma folha RGBA em uma tira de quadros de 256 px e gera provas.

Com --guia, use um JSON com "quadros" em ordem. Cada quadro tem
"caixa" [x0,y0,x1,y1], "apoio_x" na folha (o último pixel opaco nessa
coluna dá o Y), e opcionalmente "apoio_y", "tipo_apoio" e "altura_ref".
"altura_ref" é a altura em pé no desenho bruto, em pixels. Repetições
do último quadro exigem --pausa-final explícito. Sem guia, a grade é
inferida por faixas opacas e o apoio é estimado pela base da silhueta.

python -I tools/acabar_tira_2d.py folha.png 6 128,224 heroi --saida pasta
"""
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

# Python -I omite o diretório do script do caminho de importação.
sys.path.insert(0, str(Path(__file__).resolve().parent))
import acabamento
import arte_conserta
import arte_qc

QUADRO = 256
MARGEM = 2
ALFA_OPACO = 235
ALTURAS = {"heroi": 144, "cordacurta": 112, "atirador": 136}
PALETA = Path(__file__).resolve().parents[1] / "assets/art/paleta_torre_das_horas.gpl"


def faixas(eixo):
    indices = np.flatnonzero(np.diff(np.r_[False, eixo, False]))
    return list(zip(indices[::2], indices[1::2]))


def inferir_grade(mascara):
    guias = []
    for y0, y1 in faixas(mascara.any(axis=1)):
        if y1 - y0 < 8:
            continue
        for x0, x1 in faixas(mascara[y0:y1].any(axis=0)):
            if x1 - x0 >= 8 and mascara[y0:y1, x0:x1].sum() >= 80:
                guias.append({"caixa": [int(x0), int(y0), int(x1), int(y1)]})
    return guias


def limpar_recorte(bruto):
    arr = np.array(acabamento.clean_alpha(bruto, 40, ALFA_OPACO))
    mascara = arr[..., 3] == 255
    rotulos, _ = ndimage.label(mascara, structure=np.ones((3, 3)))
    areas = np.bincount(rotulos.ravel())
    mascara &= areas[rotulos] >= 12
    arr[~mascara] = 0
    return arr


def medir_recorte(bruto, guia):
    x0, y0, x1, y1 = guia["caixa"]
    if not (0 <= x0 < x1 <= bruto.width and 0 <= y0 < y1 <= bruto.height):
        raise ValueError(f"Caixa inválida: {guia['caixa']}")
    recorte = bruto.crop((x0, y0, x1, y1))
    limpo = limpar_recorte(recorte)
    mascara = limpo[..., 3] == 255
    ys, xs = np.where(mascara)
    if not len(ys):
        raise ValueError(f"Recorte vazio: {guia['caixa']}")
    if "apoio_x" in guia:
        x = guia["apoio_x"] - x0
        if not 0 <= x < x1 - x0:
            raise ValueError(f"Apoio fora da caixa: {guia}")
        if "apoio_y" in guia:
            y = guia["apoio_y"] - y0
        else:
            coluna = np.flatnonzero(mascara[:, x])
            if not len(coluna):
                raise ValueError(f"Coluna do apoio sem figura: {guia}")
            y = int(coluna[-1])
        tipo = guia.get("tipo_apoio", "pé anotado")
    else:
        y = int(ys.max())
        x = int(np.median(xs[ys >= y - 2]))
        tipo = "estimado pela silhueta"
    if not (0 <= y < y1 - y0):
        raise ValueError(f"Apoio fora da caixa: {guia}")
    caixa = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    return recorte, limpo, (x, y), tipo, caixa


def limite_escala(caixa, apoio, pivo):
    x0, y0, x1, y1 = caixa
    ax, ay = apoio
    px, py = pivo
    espacos = (px - MARGEM, py - MARGEM, QUADRO - 1 - MARGEM - px, QUADRO - 1 - MARGEM - py)
    distancias = (ax - x0, ay - y0, x1 - 1 - ax, y1 - 1 - ay)
    return min((b - 3) / d for b, d in zip(espacos, distancias) if d > 0)


def renderizar(imagem, apoio, pivo, escala):
    # A transformação usa o centro dos pixels de apoio e de destino.
    dx, dy = (a + 0.5 - (p + 0.5) / escala for a, p in zip(apoio, pivo))
    return imagem.transform(
        (QUADRO, QUADRO), Image.Transform.AFFINE,
        (1 / escala, 0, dx, 0, 1 / escala, dy), Image.Resampling.BICUBIC,
    )


def acabamento_final(recorte, apoio, pivo, escala):
    arr = np.array(renderizar(Image.fromarray(recorte), apoio, pivo, escala))
    mascara = arr[..., 3] >= 128
    vermelho, verde, azul = np.moveaxis(arr[..., :3].astype(np.int16), -1, 0)
    ciano = mascara & (verde > 100) & (azul > 115) & (verde - vermelho > 45) & (azul - vermelho > 45)
    # A ponta ciano pode ter menos de 4 px. Dê espaço à tinta sem cobri-la.
    mascara |= ndimage.binary_dilation(ciano, iterations=2)
    arr[mascara, 3] = 255
    arr = arte_conserta.tinta(arr)
    interno = arte_qc.erode(arte_qc.erode(mascara))
    arr[mascara & ~interno, :3] = arte_qc.TINTA
    arr[~mascara] = 0
    return arr


def medir_traco(tira):
    luz = arte_qc.lab(tira[..., :3])[..., 0]
    miolo = arte_qc.erode(arte_qc.erode(tira[..., 3] == 255))
    pares = miolo[:, :-1] & miolo[:, 1:]
    dentro = arte_qc.erode(miolo)
    nitidez = float(ndimage.laplace(luz)[dentro].var()) if dentro.sum() > 50 else 0.0
    borda = float((np.abs(np.diff(luz, axis=1))[pares] >= 3).mean() * 100) if pares.any() else 0.0
    return nitidez, borda


def ajustar_traco(quadros):
    minimo, maximo = arte_qc.REGRAS["personagem_nitidez"]
    borda_minima = arte_qc.REGRAS["personagem_borda_dura_min_pct"]
    internos = [arte_qc.erode(arte_qc.erode(q[..., 3] == 255)) for q in quadros]

    def custo(candidatos):
        nitidez, borda = medir_traco(np.concatenate(candidatos, axis=1))
        return max(minimo - nitidez, nitidez - maximo, 0) / minimo + max(borda_minima - borda, 0) / borda_minima

    melhor, metodo = quadros, "original"
    melhor_custo = custo(melhor)
    if melhor_custo == 0:
        return melhor, metodo
    for sigma, ganho in ((0.35, 0), (0.4, 0), (0.45, 0), (0.5, 0), (0.55, 0),
                        (0, 0.25), (0, 0.45), (0, 0.65), (0, 0.9), (0, 1.2),
                        (0.45, 0.25), (0.5, 0.4), (0.55, 0.5), (0.6, 0.65)):
        candidatos = []
        for quadro, interno in zip(quadros, internos):
            tratado = arte_conserta.desfoca(quadro, sigma) if sigma else quadro.copy()
            if ganho:
                tratado = arte_conserta.unsharp(tratado, 0.8, ganho)
            resultado = quadro.copy()
            resultado[interno, :3] = tratado[interno, :3]
            candidatos.append(resultado)
        valor = custo(candidatos)
        if valor < melhor_custo:
            melhor, metodo = candidatos, f"sigma={sigma} ganho={ganho}"
            melhor_custo = valor
            if valor == 0:
                break
    return melhor, metodo


def prova(antes, depois, pivo, fator):
    colunas = min(4, len(depois))
    linhas = (len(depois) + colunas - 1) // colunas
    passo_x, passo_y = 2 * QUADRO + 12, QUADRO + 27
    folha = Image.new("RGB", (colunas * passo_x, linhas * passo_y), "#273044")
    texto = ImageDraw.Draw(folha)
    for i, (bruto, pronto) in enumerate(zip(antes, depois)):
        x, y = (i % colunas) * passo_x, (i // colunas) * passo_y
        for j, imagem in enumerate((bruto, Image.fromarray(pronto))):
            esquerda = x + j * QUADRO
            caixa = (esquerda, y + 20, esquerda + QUADRO - 1, y + 20 + QUADRO - 1)
            texto.rectangle(caixa, fill="#434c62")
            texto.line((esquerda, y + 20 + pivo[1], caixa[2], y + 20 + pivo[1]), fill="#8f9db2")
            texto.line((esquerda + pivo[0], y + 20, esquerda + pivo[0], caixa[3]), fill="#606f88")
            folha.paste(imagem, (esquerda, y + 20), imagem)
        texto.text((x + 4, y + 4), f"{i + 1:02d}  BRUTO")
        texto.text((x + QUADRO + 4, y + 4), "ACABADO")
    return folha.resize((folha.width * fator, folha.height * fator), Image.Resampling.NEAREST)


def medida_cor(quadro, paleta):
    opacos = quadro[quadro[..., 3] == 255, :3]
    cores, contagem = np.unique(opacos, axis=0, return_counts=True)
    exata = (cores[:, None] == paleta).all(axis=2).any(axis=1)
    lab_cores = arte_qc.lab(cores)
    lab_paleta = arte_qc.lab(paleta)
    dist = np.linalg.norm(lab_cores[:, None] - lab_paleta, axis=2).min(axis=1)
    return {
        "cores_rgb_fora_gpl": int((~exata).sum()),
        "pixels_fora_gpl_exata": int(contagem[~exata].sum()),
        "pixels_dist_lab_maior_22": int(contagem[dist > 22].sum()),
        "pixels_opacos": len(opacos),
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folha", type=Path)
    ap.add_argument("quadros", type=int)
    ap.add_argument("pivo", help="x,y")
    ap.add_argument("ator")
    ap.add_argument("--saida", type=Path, required=True)
    ap.add_argument("--guia", type=Path)
    ap.add_argument("--pausa-final", type=int, default=0)
    ap.add_argument("--altura", type=int, help="altura de referência em pé no jogo")
    ap.add_argument("--fps", type=float, default=12, help="apenas para o GIF de prova")
    args = ap.parse_args()
    if not 1 <= args.quadros <= 4096 // QUADRO or not 0 <= args.pausa_final < args.quadros:
        ap.error("A tira horizontal admite 1 a 16 quadros e precisa de pelo menos uma pose.")
    try:
        pivo = tuple(map(int, args.pivo.split(",")))
    except ValueError:
        ap.error("Informe o pivô como x,y.")
    if len(pivo) != 2 or any(v < 3 or v > QUADRO - 4 for v in pivo):
        ap.error("O pivô precisa ficar dentro da margem.")
    altura = args.altura if args.altura is not None else ALTURAS.get(args.ator)
    if altura is None or altura <= 0 or not 0 < args.fps <= 100:
        ap.error("Informe uma altura positiva e FPS entre 0 e 100.")
    nome = re.fullmatch(rf"char_{re.escape(args.ator)}_([a-z0-9_]+)_(?:r\d+|256)", args.folha.stem)
    if not nome or not re.fullmatch(r"[a-z0-9]+", args.ator):
        ap.error("Nome esperado: char_<ator>_<animacao>_<vista>_r1.png.")
    stem = f"char_{args.ator}_{nome[1]}_256"
    with Image.open(args.folha) as arquivo:
        bruto = arquivo.convert("RGBA")
    arr_bruto = np.asarray(bruto)
    guias = (
        json.loads(args.guia.read_text(encoding="utf-8"))["quadros"] if args.guia
        else inferir_grade(limpar_recorte(bruto)[..., 3] == 255)
    )
    if len(guias) != args.quadros - args.pausa_final:
        ap.error(f"Encontrei {len(guias)} poses. Confira o recorte ou forneça --guia.")
    recortes = [medir_recorte(bruto, g) for g in guias]
    altura_padrao = float(np.median([a[1] - caixa[1] + 1 for _, _, a, _, caixa in recortes]))
    antes, depois, medidas = [], [], []
    for guia, (recorte, limpo, apoio, tipo, caixa) in zip(guias, recortes):
        referencia = guia.get("altura_ref", altura_padrao)
        if referencia <= 0:
            ap.error("A altura no bruto deve ser positiva.")
        ideal = altura / referencia
        escala = min(ideal, limite_escala(caixa, apoio, pivo))
        antes.append(renderizar(recorte, apoio, pivo, escala))
        depois.append(acabamento_final(limpo, apoio, pivo, escala))
        alfa = np.asarray(recorte)[..., 3]
        medidas.append({
            "caixa_bruta": guia["caixa"],
            "apoio_bruto": [apoio[0] + guia["caixa"][0], apoio[1] + guia["caixa"][1]],
            "tipo_apoio": tipo,
            "escala": escala,
            "reduzido_para_caber": escala < ideal,
            "alfa_parcial_bruto_px": int(((alfa > 0) & (alfa < ALFA_OPACO)).sum()),
        })
    antes.extend([antes[-1]] * args.pausa_final)
    depois.extend([depois[-1]] * args.pausa_final)
    medidas.extend([{**medidas[-1], "pausa_de": len(guias)} for _ in range(args.pausa_final)])
    depois, ajuste = ajustar_traco(depois)
    paleta = np.array([
        list(map(int, linha.split()[:3])) for linha in PALETA.read_text(encoding="utf-8").splitlines()
        if linha.strip() and linha.strip()[0].isdigit()
    ], dtype=np.uint8)
    hashes = {}
    for i, (quadro, m) in enumerate(zip(depois, medidas), 1):
        alfa = quadro[..., 3]
        ys, xs = np.where(alfa == 255)
        if not len(ys):
            ap.error(f"Quadro {i} ficou vazio.")
        margem = int(min(xs.min(), ys.min(), QUADRO - 1 - xs.max(), QUADRO - 1 - ys.max()))
        if margem < MARGEM:
            ap.error(f"Quadro {i} fere a margem mínima de {MARGEM} px.")
        chave = hashlib.sha256(quadro.tobytes()).hexdigest()
        coluna = np.flatnonzero(alfa[:, pivo[0]] == 255)
        y_contato = int(coluna[np.argmin(np.abs(coluna - pivo[1]))]) if len(coluna) else None
        m.update({
            "quadro": i,
            "apoio_alinhado": pivo,
            "contato_opaco_y_na_coluna_do_pivo": y_contato,
            "desvio_contato_y_px": y_contato - pivo[1] if y_contato is not None else None,
            "altura_silhueta_px": int(ys.max() - ys.min() + 1),
            "altura_acima_do_pivo_px": int(pivo[1] - ys.min() + 1),
            "margem_px": margem,
            "alfa_parcial_final_px": int(((alfa > 0) & (alfa < 255)).sum()),
            "quadro_identico_a": hashes.get(chave),
            **medida_cor(quadro, paleta),
        })
        hashes.setdefault(chave, i)

    args.saida.mkdir(parents=True, exist_ok=True)
    tira = args.saida / f"{stem}.png"
    comparacoes = [args.saida / f"{stem}_antes_depois_{f}x.png" for f in (1, 3)]
    gif = args.saida / f"{stem}.gif"
    relatorio = args.saida / f"{stem}_medidas.json"
    for destino in [tira, *comparacoes, gif, relatorio]:
        if destino.exists():
            ap.error(f"Já existe: {destino}. Use outra pasta ou arquive a rodada anterior.")
    Image.fromarray(np.concatenate(depois, axis=1)).save(tira)
    for fator, destino in zip((1, 3), comparacoes):
        prova(antes, depois, pivo, fator).save(destino)
    animacao = [Image.fromarray(q) for q in depois]
    duracoes = [10 * (round(i * 100 / args.fps) - round((i - 1) * 100 / args.fps)) for i in range(1, args.quadros + 1)]
    animacao[0].save(gif, save_all=True, append_images=animacao[1:], duration=duracoes, loop=0, disposal=2)
    alturas = [m["altura_silhueta_px"] for m in medidas]
    alfa = arr_bruto[..., 3]
    relatorio.write_text(json.dumps({
        "folha": args.folha.name, "tira": tira.name, "pivo": pivo, "pausa_final": args.pausa_final,
        "poses_fonte": len(guias), "altura_referencia_jogo_px": altura, "fps_previa": args.fps,
        "ajuste_traco": ajuste, "alfa_bruto_1_a_39_px": int(((alfa > 0) & (alfa < 40)).sum()),
        "variacao_altura_silhueta_px": max(alturas) - min(alturas), "quadros": medidas,
    }, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(tira)


if __name__ == "__main__":
    main()
