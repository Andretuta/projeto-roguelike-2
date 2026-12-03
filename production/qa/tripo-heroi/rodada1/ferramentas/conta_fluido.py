"""conta_fluido.py - quanto custa o "fluido" pelo caminho A (tiras prontas de 3D).

[2] Artista Tecnico, 01/12/2026 (pedido do chefe f95c939f item 1 e do [2]
Diretor Tecnico, production/decisao-bonecos-3d.md). Mede o peso real de um
quadro do heroi 3D (rodada1/tiras, cor RGBA e relevo RGB) em WebP sem perda
(o que a Godot grava no .ctex com compress/mode=0, o modo das tiras hoje) e em
WebP com perda (q 90, so a cor), e multiplica pelos quadros de cada animacao
(duracao x qps) x direcoes x bonecos. Memoria de video: RGBA8 sem compressao
(256x256x4 = 256 KB por quadro; relevo RGB8 contado como 4 bytes, que e como a
maioria dos drivers guarda; meia resolucao = 1/4).

Uso (raiz do projeto): python -I production/qa/tripo-heroi/rodada1/ferramentas/conta_fluido.py
"""
import io
import json
import math
import os
import sys

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TIRAS = os.path.join(RAIZ, "tiras")

# duracoes (s) de cada animacao; "laco" so muda a conta de nada (o quadro final
# nao repete). Fontes: combat_hero.json, combat_enemies.json e os quadros de
# hoje em actor_sprites.json; o que nao tem dado esta marcado como suposto.
BONECOS = {
    "heroi": {"quadro": 256, "dirs": 2, "anims": {
        "idle": (1.0, "suposto: laco de 1 s (hoje 0,5 s)"), "corrida": (0.667, "hoje: 8 q a 12"),
        "ataque1": (0.30, "0,07+0,08+0,15"), "ataque2": (0.30, "0,07+0,08+0,15"),
        "ataque3": (0.55, "0,14+0,10+0,31"), "especial": (0.55, "0,18+0,10+0,27"),
        "esquiva": (0.22, "dodge.duration"), "morte": (0.8, "0,8 s do jogo")}},
    "corda_curta": {"quadro": 256, "dirs": 2, "anims": {
        "idle": (0.67, "hoje"), "andar": (0.5, "hoje"), "aviso": (0.6, "telegraph"),
        "ataque": (0.4, "suposto"), "brecha": (0.6, "laco de hoje"), "dano": (0.17, "hoje"),
        "morte": (0.8, "suposto")}},
    "atirador": {"quadro": 256, "dirs": 2, "anims": {
        "idle": (0.67, "hoje"), "andar": (0.5, "hoje"), "aviso": (0.8, "telegraph"),
        "ataque": (0.3, "suposto"), "dano": (0.17, "hoje"), "morte": (0.8, "suposto")}},
    "tique": {"quadro": 256, "dirs": 2, "anims": {
        "idle": (0.67, "suposto"), "andar": (0.5, "suposto"), "aviso": (0.5, "telegraph"),
        "ataque": (0.4, "suposto"), "brecha": (0.6, "suposto"), "dano": (0.17, "suposto"),
        "morte": (0.8, "suposto")}},
    "vigia": {"quadro": 512, "dirs": 1, "anims": {
        "idle": (1.0, "suposto"), "andar": (0.67, "suposto"),
        "aviso_varre": (0.8, "suposto"), "aviso_pendulo": (0.8, "suposto"), "aviso_sino": (0.8, "suposto"),
        "golpe_varre": (0.5, "suposto"), "golpe_pendulo": (0.5, "suposto"), "golpe_sino": (0.5, "suposto"),
        "fase2": (1.0, "suposto"), "dano": (0.17, "suposto"), "queda": (1.5, "suposto")}},
}
# grupos de qps: rapido = golpes, esquiva, aviso, dano, morte; lento = idle, corrida/andar, brecha
LENTOS = {"idle", "corrida", "andar", "brecha"}


def peso_quadros():
    """Bytes medios por quadro de 256 (cor sem perda, cor com perda, relevo, relevo meia res)."""
    sem, com, rel, rel_meia, n = 0, 0, 0, 0, 0
    for d in ("se", "ne"):
        cor = Image.open(os.path.join(TIRAS, "char_heroi_corrida_%s_256.png" % d)).convert("RGBA")
        nor = Image.open(os.path.join(TIRAS, "char_heroi_corrida_%s_n_256.png" % d)).convert("RGB")
        for k in range(cor.width // 256):
            c = cor.crop((k * 256, 0, k * 256 + 256, 256))
            r = nor.crop((k * 256, 0, k * 256 + 256, 256))
            for img, lossless, q, alvo in ((c, True, 100, "sem"), (c, False, 90, "com"),
                                           (r, True, 100, "rel"), (r.resize((128, 128), Image.BOX), True, 100, "meia")):
                b = io.BytesIO()
                img.save(b, "WEBP", lossless=lossless, quality=q, method=6)
                v = len(b.getvalue())
                if alvo == "sem":
                    sem += v
                elif alvo == "com":
                    com += v
                elif alvo == "rel":
                    rel += v
                else:
                    rel_meia += v
            n += 1
    return sem / n, com / n, rel / n, rel_meia / n


def conta(fps_lento, fps_rapido, pq, relevo, meia, perda):
    sem, com, rel, rel_meia = pq
    tot_dl, tot_vram, tot_q = 0.0, 0.0, 0
    por = {}
    larg_max = 0
    for nome, b in BONECOS.items():
        esc = (b["quadro"] / 256.0) ** 2
        q_boneco = 0
        for anim, (dur, _) in b["anims"].items():
            fps = fps_lento if anim in LENTOS else fps_rapido
            q = max(1, math.ceil(dur * fps - 1e-6))
            larg_max = max(larg_max, q * b["quadro"])
            q_boneco += q * b["dirs"]
        cor_b = (com if perda else sem) * esc
        dl = q_boneco * cor_b
        vram = q_boneco * b["quadro"] ** 2 * 4
        if relevo:
            dl += q_boneco * (rel_meia if meia else rel) * esc
            vram += q_boneco * b["quadro"] ** 2 * 4 * (0.25 if meia else 1.0)
        por[nome] = {"quadros": q_boneco, "download_MB": dl / 1e6, "vram_MB": vram / 2 ** 20}
        tot_dl += dl
        tot_vram += vram
        tot_q += q_boneco
    return {"quadros": tot_q, "download_MB": tot_dl / 1e6, "vram_MB": tot_vram / 2 ** 20,
            "maior_tira_px": larg_max, "por_boneco": por}


def main():
    pq = peso_quadros()
    print("peso medio de 1 quadro 256 (herói 3D, corrida): cor sem perda %.1f KB, cor com perda q90 %.1f KB, "
          "relevo %.1f KB, relevo meia res %.1f KB" % tuple(v / 1024 for v in pq))
    linhas = []
    cenarios = [("12 / 12", 12, 12), ("12 / 16", 12, 16), ("16 / 16", 16, 16), ("12 / 24", 12, 24),
                ("16 / 24", 16, 24), ("24 / 24", 24, 24)]
    for rot, fl, fr in cenarios:
        for relevo, meia in ((False, False), (True, False), (True, True)):
            for perda in (False, True):
                r = conta(fl, fr, pq, relevo, meia, perda)
                linhas.append({"qps": rot, "relevo": "não" if not relevo else ("meia" if meia else "cheio"),
                               "cor": "com perda" if perda else "sem perda", **{k: r[k] for k in ("quadros", "download_MB", "vram_MB", "maior_tira_px")},
                               "por_boneco": r["por_boneco"]})
    print("qps (parado-andando / golpes) | relevo | cor | quadros | download MB | memoria de video MB | maior tira px")
    for l in linhas:
        print("%s | %s | %s | %d | %.1f | %.0f | %d" % (l["qps"], l["relevo"], l["cor"], l["quadros"], l["download_MB"], l["vram_MB"], l["maior_tira_px"]))
    with open(os.path.join(RAIZ, "conta_fluido.json"), "w", encoding="utf-8") as f:
        json.dump({"peso_quadro_KB": [v / 1024 for v in pq], "bonecos": {k: {"quadro": v["quadro"], "dirs": v["dirs"], "anims": v["anims"]} for k, v in BONECOS.items()},
                   "linhas": linhas}, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    sys.exit(main())
