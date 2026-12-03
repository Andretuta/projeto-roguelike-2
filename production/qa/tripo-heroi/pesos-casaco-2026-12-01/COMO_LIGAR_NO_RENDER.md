# Conserto de pesos do casaco do herói 3D — como ligar no render

Entrega de `[2] Animador Técnico 3D` (01/12/2026) — **0 créditos**, sem alterar nada em `assets/art/characters/` nem em `production/qa/tripo-heroi/rodada6-golpes/`.

## Arquivos nesta pasta

| Arquivo | O que é |
|---|---|
| `heroi_casaco_consertado_v1_meshopt.glb` | Cópia consertada do GLB do herói (2,65 MB, `EXT_meshopt_compression`, 84 ossos: os 78 originais do Tripo intactos + 6 ossos de casaco filhos de `Pelvis`) |
| `liga_casaco.py` | Módulo leve (sem dependências) que liga as restrições direcionais nos 6 ossos do casaco após importar o GLB no Blender |
| `conserta_pesos_casaco.py` | Roteiro reproduzível (Blender 5.2 sem janela) que gera o GLB consertado a partir do original do Tripo (aceita `--modo ossos` padrão ou `--modo 78ossos`) |
| `gera_provas_casaco.py` | Roteiro que reimporta o GLB original e o consertado do disco, mede pesos/esticamento e renderiza todas as provas |
| `relatorio_conserto.json` e `medidas_antes_depois.json` | Medições quantitativas antes/depois (invariantes de peso e esticamento de aresta) |
| `folha_poses_esforco_{frente,tres_quartos,costas}.png` | Prova ANTES vs DEPOIS nas 4 poses de esforço em 3 ângulos |
| `folha_golpe_slash_antes_depois.png` | Prova ANTES vs DEPOIS no clipe real `slash` (f35 preparo, f45 alto, f48 descida/acerto, f51 impacto) em três quartos e costas |
| `folha_corrida_real_antes_depois.png` | Prova ANTES vs DEPOIS no clipe real `run` (f12, f15, f19, f24) em três quartos e costas |
| `folha_mascara_segmentacao.png` | Conferência em cor falsa da máscara sem buracos (casaco E/D + forro, calça/botas, cinto/fivela, luvas/antebraços, tronco) |

---

## Como o `[2] Artista Técnico` liga no render dele (2 passos)

1. **Troque o GLB de entrada** no comando ou script de render:
   - De: `assets/art/concept/tripo-heroi/heroi_capa_esqueleto_tripo_v1_meshopt.glb`
   - Para: `production/qa/tripo-heroi/pesos-casaco-2026-12-01/heroi_casaco_consertado_v1_meshopt.glb`
   - Todos os 78 ossos originais do Tripo mantiveram o mesmo nome, hierarquia e eixos locais — **todos os clipes do Tripo (`idle`, `run`, `slash`, `chop`, `dive`, `fall`) e poses procedurais continuam funcionando sem mudar nenhum nome de osso** (no Blender 5.2, continuar ligando `ad.action_slot = act.slots[0]`).

2. **Chame `liga_ossos_casaco(arm)` logo após importar o GLB** (por exemplo, dentro de `_acoes_do_glb` em `tools/blender/boneco_3d_para_tiras.py` ou no script da rodada atual):

```python
import sys
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-heroi\pesos-casaco-2026-12-01")
from liga_casaco import liga_ossos_casaco

# logo apos bpy.ops.import_scene.gltf(filepath=...):
for a in arms:
    liga_ossos_casaco(a)
```

> **Por que a chamada de 1 linha é obrigatória no modo de 84 ossos:** o formato glTF/GLB guarda os 6 ossos novos (`Coat_FL`, `Coat_L`, `Coat_BL`, `Coat_FR`, `Coat_R`, `Coat_BR`) e todos os pesos suavizados, mas o padrão glTF não grava restrições (`Constraints`) do Blender. A função `liga_ossos_casaco(arm)` anexa 3 restrições nativas `TRANSFORM` (`LOCAL -> LOCAL`) em cada osso de casaco para a aba abrir e acompanhar só a coxa do seu lado (empurrada para frente pela coxa da frente, para trás pela coxa de trás e para fora na abdução, sem encolhimento de volume). É segura em qualquer armadura (se não houver `Coat_*`, retorna `0` sem erro) e idempotente.
>
> **Alternativa sem alterar código:** se precisar testar um GLB puro de 78 ossos sem chamar `liga_ossos_casaco(arm)`, o mesmo roteiro gera com `--modo 78ossos` (remove 100% das asas e riscos de luva, mas ainda deixa um pequeno ponto de calça atravessando na coxa traseira em passo extremo).

---

## Medidas principais (ANTES vs DEPOIS, GLB reimportado do disco)

- **Vértices do corpo inferior com peso de braço/dedo:** `13.035` → **`0`** (`R_Pinky3`/`L_Pinky3` longe demais: `3.291` → **`0`**).
- **Vértices das luvas/antebraços contaminados por casaco/perna:** **`0`** (intocados por separação topológica abaixo de `z = 0,64`).
- **Invariantes glTF:** `0` vértices sem peso, `0` vértices com mais de 4 ossos, desvio máximo da soma de pesos `0,000000`.
- **Maior aresta esticada no casaco (boneco de 1.000 mm de altura):**
  - `bracos_no_alto`: `333,0 mm` (`239,2×`, 5.619 arestas > 3×) → **`18,6 mm`** (**`1,00×`**, **0** arestas > 2×).
  - `torcao`: `198,3 mm` (`64,2×`, 1.020 > 3×) → **`18,6 mm`** (**`2,69×`**, **0** > 3×).
  - `passo_fundo`: `86,0 mm` (`60,6×`) → **`22,1 mm`** (`13,3×` só em micro-arestas escondidas na dobra interna).
  - `corrida` (pose): `172,3 mm` (`129,1×`, 1.505 > 3×) → **`18,6 mm`** (`8,86×`, 174 > 3× na dobra interna).
  - `slash` real `f45` (braços no alto): `290,6 mm` (`214,1×`, 3.307 > 3×) → **`18,5 mm`** (`5,24×`, 28 > 3×).
  - `slash` real `f48` (descida/acerto): `257,6 mm` (`198,3×`, 2.802 > 3×) → **`18,3 mm`** (`10,13×`, 214 > 3×).
  - `run` real `f12`/`f19`: `237,9–269,8 mm` (`137,9–182,9×`) → **`19,5–21,1 mm`**.

---

## O que ficou imperfeito e o que não foi conferido

- **Micro-arestas na costura interna casaco/calça (`z = 0,47..0,58`):** a malha do Tripo é fechada numa peça só; dentro da cavidade escura onde o forro superior do casaco encosta na parte alta da coxa existem micro-triângulos de `0,5–1,3 mm` que chegam a `18–22 mm` em passos fundos e na curva de impacto (`slash f51`). Não ficam visíveis por fora em nenhum dos ângulos testados, mas existem na malha interna.
- **Quantização do `EXT_meshopt_compression`:** ao exportar com meshopt, o exportador do Blender 5.2 reindexa 9 vértices (`82.925` → `82.934`) e gera pequena diferença de quantização (`max_diff_costura_uv = 0,052`) em poucos pares de costura UV, sem abrir buraco visível em nenhuma pose. Se um render futuro exigir `0,000` absoluto, rodar `conserta_pesos_casaco.py` com `--sem-meshopt` (gera GLB de ~6,8 MB).
- **Ossos folha no `inspeciona_modelo.py`:** ao reimportar o GLB, os 6 ossos `Coat_*` (ossos folha) perdem o comprimento da cauda no formato glTF; por isso o medidor automático `inspeciona_modelo.py` acusa distância > 0,20 m entre a cabeça no quadril e a barra baixa do casaco (`2.452` vértices em `Coat_*`), o que é esperado (a distância real do quadril à barra é `0,257 m`).
- **Não conferido:** render completo pelo acabamento toon do `tools/blender/boneco_3d_para_tiras.py`, pose de esquiva `dive` em tela de jogo e testes da Godot (não foi mexido em `assets/art/characters/` nem em `rodada6-golpes/`).
