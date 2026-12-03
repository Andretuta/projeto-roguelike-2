"""Acabamento das peças de UI do polimento (menu, carregamento, HUD), a partir dos brutos *_r1 do Ilustrador.
Chefe, 02/12/2026 (no lugar do Acabador de Sprites), pelas instruções do Diretor de Arte (mensagem f2e94f70).
Uso: python -I -X utf8 tools/acabar_ui_polimento.py <pasta de saída>
     (depois: tools/arte_qc.py nas saídas; a instalação em assets/art/ui/ é à parte)

O que faz em todas as peças transparentes: tira o halo (pixel quase transparente some; a cor da borda semitransparente
passa a ser a do corpo vizinho), preto puro vira a tinta do jogo (#0B0C16) e a redução é feita com alfa pré-multiplicado.
- Menu (1536x1024 -> corte 16:9 -> 2112x1188): torre e vigas perdem 160 px de BAIXO, frente perde 160 px de CIMA; as vigas
  são escurecidas (multiplicar por #1E2A55 a 35%) e perdem o LUSTRE e a corrente do meio, que caíam atrás do nome do jogo
  (visto do Diretor de Arte, 02/12 18:50): fica a viga com a placa central e o copo. O céu é o r2 (sem moldura): perde
  160 px de BAIXO e a coluna de arcos da direita é escurecida 30%.
- Carregamento: mostrador aparado pelo aro e centrado em 512; ponteiros = o quadro inteiro reduzido a 512; engrenagens
  centradas pelo cubo, com o raio de fora proporcional ao número de dentes (19, 16, 10 -> 304, 256, 160 px): o dente fica
  do mesmo tamanho nas três. A pequena é clareada 15%.
- Relógio do HUD (pedido do usuário, 02/12 20:50; `design/hud-relogio-espec.md`): `ui_hud_relogio_caixa_384` = só o aro de
  latão de fora do mostrador (com os 12 rebites), furo transparente, com linha de tinta nova na beira de dentro.
- HUD: cargas 32x32; vaga 96x96; molduras de vida (480x56) e do especial (320x32) SEM esticar o desenho: o bruto é
  reduzido pela altura e a metade esquerda (canto + trilho) é espelhada para fazer a direita.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
BRUTOS = ROOT / "assets/art/concept/brutos-ilustrador"
TINTA = np.array([0x0B, 0x0C, 0x16], np.float32)


def le(nome, rodada="r1"):
    return np.array(Image.open(BRUTOS / f"{nome}_{rodada}.png").convert("RGBA"))


def sem_halo(a, corte=40):
    """Alfa abaixo de `corte` some; a borda semitransparente recebe a cor do pixel opaco mais próximo."""
    a = a.copy()
    alfa = a[..., 3]
    a[alfa < corte] = 0
    opaco = alfa >= 250
    if opaco.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~opaco, return_indices=True)
        borda = (alfa >= corte) & ~opaco
        a[borda, :3] = a[iy[borda], ix[borda], :3]
    return a


def tinta(a):
    """Preto puro e quase puro (maior canal até 14) vira #0B0C16; escuros até 40 caminham para ela."""
    a = a.copy()
    c = a[..., :3].astype(np.float32)
    maior = c.max(-1)
    vis = a[..., 3] > 0
    puro = vis & (maior <= 14)
    c[puro] = TINTA
    perto = vis & (maior > 14) & (maior <= 40)
    c[perto] = np.maximum(c[perto], TINTA)
    a[..., :3] = np.clip(c, 0, 255).astype(np.uint8)
    return a


def reduz(a, tamanho):
    """Redimensiona (largura, altura) com alfa pré-multiplicado (sem franja clara)."""
    f = a.astype(np.float32) / 255.0
    f[..., :3] *= f[..., 3:4]
    canais = [np.array(Image.fromarray(f[..., i], mode="F").resize(tamanho, Image.Resampling.LANCZOS)) for i in range(4)]
    f = np.clip(np.stack(canais, -1), 0.0, 1.0)
    alfa = f[..., 3:4]
    f[..., :3] = np.where(alfa > 1e-4, f[..., :3] / np.maximum(alfa, 1e-4), 0.0)
    out = (np.clip(f, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    out[out[..., 3] < 8] = 0
    return out


def caixa(a, limiar=127):
    ys, xs = np.where(a[..., 3] > limiar)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def quadrado_centrado(a, cx, cy, meio, lado):
    """Recorta o quadrado de meio-lado `meio` em volta de (cx, cy) (com folga transparente) e reduz a lado x lado."""
    m = int(np.ceil(meio))
    grande = np.zeros((a.shape[0] + 2 * m, a.shape[1] + 2 * m, 4), np.uint8)
    grande[m:m + a.shape[0], m:m + a.shape[1]] = a
    x, y = int(round(cx)) + m, int(round(cy)) + m
    return reduz(grande[y - m:y + m, x - m:x + m], (lado, lado))


def menu(nome, tira, relato, multiplica=None):
    a = le(nome)
    if a[..., 3].min() < 255:
        a = tinta(sem_halo(a))
    a = a[:864] if tira == "baixo" else a[160:]
    if multiplica is not None:
        cor, quanto = multiplica
        c = a[..., :3].astype(np.float32)
        a[..., :3] = np.clip(c * (1.0 - quanto) + c * (np.array(cor, np.float32) / 255.0) * quanto, 0, 255).astype(np.uint8)
    out = reduz(a, (2112, 1188))
    relato[nome] = {"corte": tira, "tamanho": [2112, 1188]}
    return out


def sem_lustre(out, relato):
    """Apaga o lustre e a corrente que o segura (camada das vigas já em 2112x1188). Corta logo abaixo do copo da placa
    central e tira a peça solta que fica pendurada; a base do copo ganha a linha de tinta."""
    corte, x0, x1 = 131, 1000, 1116
    out = out.copy()
    out[corte:corte + 2, x0:x1] = 0
    rot, _ = ndimage.label(out[..., 3] > 0)
    k = rot[400, 1056]  # o aro do lustre
    assert k != 0, "não achei o lustre"
    ys, xs = np.where(rot == k)
    assert ys.min() >= corte and xs.min() > 800 and xs.max() < 1320, (ys.min(), xs.min(), xs.max())
    out[rot == k] = 0
    base = out[corte - 2:corte, x0:x1]
    base[base[..., 3] > 0, :3] = TINTA.astype(np.uint8)
    relato["lustre_apagado"] = {"caixa": [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1], "pixels": int(len(ys))}
    return out


def ceu(relato):
    """Céu r2 (1536x1024, sem moldura): tira 160 px de baixo, amplia a 2112x1188 e escurece 30% a coluna de arcos da direita."""
    a = le("ui_menu_fundo_ceu_2112x1188", "r2")[:864]
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    borda = 1340.0 - 0.17 * yy  # a beira esquerda da coluna, que é curva
    t = np.clip((xx - (borda - 40.0)) / 60.0, 0.0, 1.0)
    mascara = t * t * (3.0 - 2.0 * t)
    a[..., :3] = np.clip(a[..., :3].astype(np.float32) * (1.0 - 0.30 * mascara[..., None]), 0, 255).astype(np.uint8)
    out = reduz(a, (2112, 1188))
    out[..., 3] = 255
    relato["ui_menu_fundo_ceu_2112x1188"] = {"folha": "r2", "corte": "baixo", "coluna_da_direita": "escurecida 30%"}
    return out


def ceu_provisorio(relato):
    a = le("ui_menu_fundo_ceu_2112x1188")
    h, w = a.shape[:2]
    dx, dy = int(round(w * 0.09)), int(round(h * 0.09))
    a = a[dy:h - dy, dx:w - dx]
    alvo_h = int(round(a.shape[1] * 9 / 16))
    sobra = a.shape[0] - alvo_h
    a = a[sobra // 2: sobra // 2 + alvo_h]
    out = reduz(a, (2112, 1188))
    out[..., 3] = 255
    relato["ui_menu_fundo_ceu_2112x1188"] = {"PROVISORIO": "r1 com moldura: cortado 9% de cada lado e ampliado; trocar pelo r2"}
    return out


def mostrador(relato):
    a = tinta(sem_halo(le("ui_carga_mostrador_512")))
    x0, y0, x1, y1 = caixa(a)
    cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    meio = max(x1 - x0, y1 - y0) / 2.0 / 0.985  # 4 px de folga em 512
    relato["ui_carga_mostrador_512"] = {"centro_no_bruto": [cx, cy], "aro_px_no_bruto": [x1 - x0, y1 - y0]}
    return quadrado_centrado(a, cx, cy, meio, 512)


def caixa_relogio(mostrador_512, relato, corte=221.0, lado=384):
    """A caixa do relógio do HUD: o aro de fora do mostrador pronto (512 px). Corta no vinco entre a faixa de fora (com os
    rebites) e o lábio de dentro (raio `corte` do arquivo de 512), pinta 2,5 px de tinta na beira nova e reduz de modo que
    o raio de fora fique em lado/2 - 1."""
    a = mostrador_512.copy()
    yy, xx = np.mgrid[0:512, 0:512].astype(np.float32)
    r = np.sqrt((xx - 255.5) ** 2 + (yy - 255.5) ** 2)
    fora = float(r[a[..., 3] > 127].max())
    tinta_k = np.clip((corte + 3.0 - r) / 1.0, 0.0, 1.0)[..., None]  # 1 na beira de dentro, 0 a partir de corte+3
    a[..., :3] = (a[..., :3].astype(np.float32) * (1.0 - tinta_k) + TINTA * tinta_k + 0.5).astype(np.uint8)
    alfa = a[..., 3].astype(np.float32) * np.clip(r - corte + 0.5, 0.0, 1.0)
    a[..., 3] = alfa.astype(np.uint8)
    a[a[..., 3] == 0] = 0
    meio_alvo = lado / 2.0 - 1.0
    out = quadrado_centrado(a, 255.5, 255.5, fora * (lado / 2.0) / meio_alvo, lado)
    y2, x2 = np.mgrid[0:lado, 0:lado].astype(np.float32)
    r2 = np.sqrt((x2 - (lado - 1) / 2.0) ** 2 + (y2 - (lado - 1) / 2.0) ** 2)
    vis = out[..., 3] > 0
    relato["ui_hud_relogio_caixa_384"] = {"corte_no_512": corte, "raio_de_fora_no_512": round(fora, 1),
                                          "raio_de_dentro_px": round(float(r2[vis].min()), 1), "raio_de_fora_px": round(float(r2[out[..., 3] > 127].max()), 1)}
    return out


def ponteiro(nome, relato):
    a = tinta(sem_halo(le(nome)))
    out = reduz(a, (512, 512))
    x0, y0, x1, y1 = caixa(out)
    relato[nome] = {"caixa_em_512": [x0, y0, x1, y1], "ponta_ao_centro_px": 256 - y0}
    return out


def engrenagem(nome_bruto, nome_saida, lado, relato, clareia=1.0):
    a = tinta(sem_halo(le(nome_bruto)))
    alfa = a[..., 3] > 127
    x0, y0, x1, y1 = caixa(a)
    # o cubo = o buraco do meio: a mancha transparente que contém o centro da caixa
    rot, _ = ndimage.label(~alfa)
    k = rot[(y0 + y1) // 2, (x0 + x1) // 2]
    assert k != 0, "o centro da engrenagem não é um buraco"
    ys, xs = np.where(rot == k)
    cx, cy = xs.mean(), ys.mean()
    yy, xx = np.where(alfa)
    raio = float(np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2).max())
    if clareia != 1.0:
        c = a[..., :3].astype(np.float32)
        claro = (a[..., 3] > 0) & (c.max(-1) > 40)
        c[claro] = np.clip(c[claro] * clareia, 0, 255)
        a[..., :3] = c.astype(np.uint8)
    out = quadrado_centrado(a, cx, cy, raio / 0.48, lado)  # raio de fora = 48% do lado nas três
    relato[nome_saida] = {"cubo_no_bruto": [round(cx, 1), round(cy, 1)], "raio_no_bruto": round(raio, 1), "raio_px": round(0.48 * lado, 1)}
    return out


def aparada(nome, lado, relato, folga=0.97):
    a = tinta(sem_halo(le(nome)))
    x0, y0, x1, y1 = caixa(a)
    cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    out = quadrado_centrado(a, cx, cy, max(x1 - x0, y1 - y0) / 2.0 / folga, lado)
    relato[nome] = {"caixa_no_bruto": [x0, y0, x1, y1]}
    return out


def moldura(nome, largura, altura, relato):
    """Reduz pela altura (sem esticar) e monta: metade esquerda (canto + trilho) + o espelho dela."""
    a = tinta(sem_halo(le(nome)))
    x0, y0, x1, y1 = caixa(a)
    a = a[y0:y1, x0:x1]
    escala = altura / float(a.shape[0])
    red = reduz(a, (int(round(a.shape[1] * escala)), altura))
    meia = largura // 2
    assert red.shape[1] >= meia, (red.shape, meia)
    esquerda = red[:, :meia]
    out = np.concatenate([esquerda, esquerda[:, ::-1]], axis=1)
    # o buraco livre: a maior mancha transparente de dentro
    rot, _ = ndimage.label(out[..., 3] < 40)
    k = rot[altura // 2, largura // 2]
    ys, xs = np.where(rot == k)
    relato[nome] = {"escala": round(escala, 4), "largura_do_desenho_reduzido": int(red.shape[1]),
                    "buraco": {"x": int(xs.min()), "y": int(ys.min()), "largura": int(xs.max() - xs.min() + 1), "altura": int(ys.max() - ys.min() + 1)}}
    return out


def main():
    pasta = Path(sys.argv[1])
    pasta.mkdir(parents=True, exist_ok=True)
    relato = {}
    saidas = {
        "ui_menu_fundo_ceu_2112x1188": ceu(relato),
        "ui_menu_fundo_torre_2112x1188": menu("ui_menu_fundo_torre_2112x1188", "baixo", relato),
        "ui_menu_fundo_vigas_2112x1188": sem_lustre(menu("ui_menu_fundo_vigas_2112x1188", "baixo", relato, multiplica=((0x1E, 0x2A, 0x55), 0.35)), relato),
        "ui_menu_fundo_frente_2112x1188": menu("ui_menu_fundo_frente_2112x1188", "cima", relato),
        "ui_carga_mostrador_512": mostrador(relato),
        "ui_carga_ponteiro_minuto_512": ponteiro("ui_carga_ponteiro_minuto_512", relato),
        "ui_carga_ponteiro_hora_512": ponteiro("ui_carga_ponteiro_hora_512", relato),
        "ui_carga_engrenagem_grande_304": engrenagem("ui_carga_engrenagem_grande_384", "ui_carga_engrenagem_grande_304", 304, relato),
        "ui_carga_engrenagem_media_256": engrenagem("ui_carga_engrenagem_media_256", "ui_carga_engrenagem_media_256", 256, relato),
        "ui_carga_engrenagem_pequena_160": engrenagem("ui_carga_engrenagem_pequena_160", "ui_carga_engrenagem_pequena_160", 160, relato, clareia=1.15),
        "ui_hud_carga_cheia_32": aparada("ui_hud_carga_cheia_32", 32, relato),
        "ui_hud_carga_vazia_32": aparada("ui_hud_carga_vazia_32", 32, relato),
        "ui_hud_vaga_moldura_96": aparada("ui_hud_vaga_moldura_96", 96, relato),
        "ui_hud_vida_moldura_480x56": moldura("ui_hud_vida_moldura_480x56", 480, 56, relato),
        "ui_hud_especial_moldura_320x32": moldura("ui_hud_especial_moldura_320x32", 320, 32, relato),
    }
    saidas["ui_hud_relogio_caixa_384"] = caixa_relogio(saidas["ui_carga_mostrador_512"], relato)
    for nome, a in saidas.items():
        Image.fromarray(tinta(a)).save(pasta / f"{nome}.png")
        print(nome, a.shape[1], "x", a.shape[0], relato.get(nome, ""))
    (pasta / "medidas.json").write_text(json.dumps(relato, indent=1, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
