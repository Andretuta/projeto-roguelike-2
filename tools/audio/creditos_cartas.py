"""Gera a seção de origem (amostra por amostra) dos sons de carta e de inimigo para production/CREDITOS.md.
Lê os relatórios relatorio_cartas.json, relatorio_cartas2.json e relatorio_inimigos.json (campo fontes_usadas) e a
tabela de pacotes de montar_lote1b.py. Uso (raiz do projeto): python -I tools/audio/creditos_cartas.py saida.md
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_jam as J  # noqa: E402  (acrescenta os apelidos do jam a L.A)
L = J.L

EXTRA = len(sys.argv) > 2          # python -I creditos_cartas.py saida.md relatorio_polimento.json: só esses relatórios
REL = sys.argv[2:] if EXTRA else ["relatorio_cartas2.json", "relatorio_inimigos.json"]
usados = {}
# montar_cartas.py foi rodado em partes e o relatório guarda só a última: refaço a lista de fontes sem gravar nada
import montar_cartas as MC  # noqa: E402


def _sem_gravar(nome, y, tail_trim=True):
    usados[nome] = sorted(set(L.CUR))
    L.CUR.clear()


if not EXTRA:
    MC.save_sfx = _sem_gravar
    MC.efeitos()
    MC.oferta()
for r in REL:
    p = os.path.join("tools", "audio", r)
    if os.path.exists(p):
        usados.update(json.load(open(p, encoding="utf-8"))["fontes_usadas"])
por_pacote = {}
linhas = []
for arq in sorted(usados):
    partes = []
    for al in sorted(set(usados[arq])):
        rel = L.A[al]
        pre, meta = L.pack_of(rel)
        nome = os.path.basename(rel)
        por_pacote.setdefault(pre, set()).add(nome)
        partes.append("%s: `%s`" % (meta[1], nome))
    linhas.append("| `%s.wav` | %s |" % (arq, "; ".join(partes)))
SAIDA = []


def print(*a):
    SAIDA.append(" ".join(str(x) for x in a))


print("## Áudio: sons de carta e de inimigo (02/12/2026, [2] Diretor de Áudio)\n")
print("%d arquivos (%s), montados por código com "
      "**amostras reais CC0 1.0** (domínio público, uso comercial livre; crédito de cortesia). **Nenhum som gerado por IA**, "
      "nenhum serviço pago, nenhuma conta nova. Camadas feitas por código (afinação por reamostragem, filtros, reverb, "
      "corte, vibrato) não são de terceiros. Roteiros: `tools/audio/montar_cartas.py`, `montar_cartas2.py`, "
      "`montar_inimigos.py`; medidas e amostras de cada arquivo: `tools/audio/relatorio_cartas.json`, "
      "`relatorio_cartas2.json`, `relatorio_inimigos.json`. Textos de licença e páginas de origem: `assets/audio/LICENCAS/`.\n"
      % (len(usados), "novos, de amostras já baixadas e creditadas acima; os sons de impacto novos (nome com v2) são camadas novas sobre o mesmo banco, os arquivos antigos continuam em assets/audio/sfx/ e não são mais usados pelo manifesto" if EXTRA else "cartas do jam, tela de oferta, 7 cartas novas, 4 combos e 4 sons de inimigo"))
print("### Pacotes usados\n")
print("| Pacote | Autor | Link | Licença | Amostras |\n|---|---|---|---|---|")
for pre, nomes in sorted(por_pacote.items()):
    m = L.PACOTES[pre]
    print("| %s | %s | <%s> | %s | %s |" % (m[1], m[2], m[3], m[4], ", ".join("`%s`" % n for n in sorted(nomes))))
print("\n### Som por som (arquivo do jogo ← amostras)\n")
print("| Arquivo (`assets/audio/sfx/`) | Amostras reais (pacote: arquivo) |\n|---|---|")
print("\n".join(linhas))

open(sys.argv[1], "w", encoding="utf-8", newline="\n").write("\n".join(SAIDA) + "\n")
