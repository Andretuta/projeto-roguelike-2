"""Conserto da memória que só cresce no pacote web ([2] Diretor Técnico, 02/12/2026). Roda DEPOIS de exportar, no
index.js do pacote; não toca em nada do projeto.

A causa (medida em production/qa/evidence/memoria-web/LEIA-ME.md): a cola WebGL do Emscripten dá número a cada objeto
GL com UM contador global (GL.counter) e, a cada número novo, enche a tabela daquele tipo com null até o contador.
O Godot cria e apaga ~49 VAOs e ~11 cercas (fence) por quadro (desenhos de polígono, círculo e arco da UI refeitos a
cada quadro). O contador sobe ~60 por quadro e as tabelas (buffers, texturas, VAOs, cercas) crescem juntas para
sempre: ~26 MB por minuto de heap JS a 120 qps, sem nunca devolver.

O conserto troca só GL.getNewId: cada tabela reaproveita o primeiro buraco (null) a partir de um cursor que gira, e só
cresce quando não há buraco. É o mesmo que o OpenGL de verdade faz (um nome apagado volta a ser usado). O índice 0
nunca é devolvido.

Uso: python -I tools/web_conserta_gl_ids.py <pasta_do_pacote_ou_index.js> [--conferir]
  --conferir: só diz se o pacote já está consertado (saída 0) ou não (saída 1); não escreve nada.
O index.js original fica fora do pacote, em <pasta_do_pacote>_antes_gl_ids/ (regra do estúdio: nada é apagado).
"""
import sys
from pathlib import Path

ORIGINAL = "getNewId:table=>{var ret=GL.counter++;for(var i=table.length;i<ret;i++){table[i]=null}return ret}"
CONSERTO = ("getNewId:table=>{var n=table.length,c=table.__gl_cursor||1,i;"
            "for(i=c;i<n;i++){if(table[i]===null){table.__gl_cursor=i+1;return i}}"
            "for(i=1;i<c&&i<n;i++){if(table[i]===null){table.__gl_cursor=i+1;return i}}"
            "if(n===0){table[0]=null;n=1}table.__gl_cursor=n+1;GL.counter++;return n}")
MARCA = "table.__gl_cursor"


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    alvo = Path(sys.argv[1])
    js = alvo / "index.js" if alvo.is_dir() else alvo
    with js.open(encoding="utf-8", newline="") as entrada:
        texto = entrada.read()
    if MARCA in texto:
        print(f"[gl_ids] já consertado: {js}")
        return 0
    if texto.count(ORIGINAL) != 1:
        print(f"[gl_ids] ERRO: o trecho original de GL.getNewId não está no {js} exatamente 1 vez "
              f"(achado {texto.count(ORIGINAL)}). A versão do Emscripten mudou: conferir à mão antes de publicar.")
        return 1
    if "--conferir" in sys.argv:
        print(f"[gl_ids] NÃO consertado: {js}")
        return 1
    # A cópia fica FORA da pasta do pacote (para não ir junto no zip do itch.io).
    copia = js.parent.parent / f"{js.parent.name}_antes_gl_ids" / js.name
    copia.parent.mkdir(parents=True, exist_ok=True)
    if not copia.exists():
        copia.write_bytes(js.read_bytes())
    with js.open("w", encoding="utf-8", newline="") as saida:
        saida.write(texto.replace(ORIGINAL, CONSERTO))
    print(f"[gl_ids] consertado: {js} (original em {copia})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
