# Especificação do formato de tiras em grade e atlas recortado (Herói 3D — Rodada 5)

**Para:** `[2] Programador Líder` (cópia `[2] Diretor Técnico`, `[2] Artista Técnico`, `CHEFAO COPIAS`)  
**Autor:** RESERVA · **Data:** 01/12/2026  
**Estado:** Proposta pronta e validada em `production/qa/tripo-heroi/rodada5/` (nenhum arquivo oficial do jogo foi alterado ainda — aguarda OK do `CHEFAO COPIAS` após aprovação dos movimentos pelo usuário).

---

## 1. O que NÃO muda no combate
- `assets/data/combat_hero.json`: **inalterado** (mesmos `windup`, `active`, `recovery`, `dodge.duration` e `hit_feedback`).
- `src/gameplay/hero.gd`: **inalterado** (`_DEATH_ANIM_TIME = 0.8`, `_STEP_SECONDS_DEFAULT = 1/3 s` = exatamente metade do ciclo de `corrida` de `10 / 15 = 0,667 s`).
- `src/shaders/actor_sprite.gdshader`: **inalterado** (0 linhas mudam! O shader já lê `normal_tex` pela mesma `UV` normalizada `[0..1]`, logo o relevo em meia resolução casa pixel a pixel sem código novo de shader, e já usa `frame_uv` para isolar a borda de cada quadro!).

---

## 2. Novos quadros e `actor_sprites.json` (bloco `actors.heroi`)
| Animação | R4 (atual) | R5 (fluido) | Duração no jogo | qps efetivo | Entrada em `actor_sprites.json` |
|---|---:|---:|---:|---:|---|
| `idle` | 6 | **12** | 1,00 s (laço) | 12,0 | `{"fps": 12, "loop": true}` |
| `corrida` | 8 | **10** | 0,667 s (laço) | 15,0 | `{"fps": 15, "loop": true}` |
| `ataque1` | 4 | **8** | 0,30 s (`0.07+0.08+0.15`) | 26,7 | `{"phases": [2, 2, 4]}` |
| `ataque2` | 4 | **8** | 0,30 s (`0.07+0.08+0.15`) | 26,7 | `{"phases": [2, 2, 4]}` |
| `ataque3` | 6 | **14** | 0,55 s (`0.14+0.10+0.31`) | 25,5 | `{"phases": [4, 3, 7]}` |
| `especial` | (fallback `ataque3`) | **14** | 0,55 s (`0.18+0.10+0.27`) | 25,5 | `{"phases": [4, 3, 7], "fallback": "ataque3"}` |
| `esquiva` | 4 | **6** | 0,22 s (`invuln 0.18`) | 27,3 | `{}` |
| `morte` | 6 | **20** | 0,80 s | 25,0 | `{"seconds": 0.8}` |

---

## 3. Dois formatos suportados em `src/gameplay/actor_sprite.gd` (retrocompatíveis)

### A. Atlas recortado único + relevo em meia resolução (RECOMENDADO por `fluido_memoria.md`)
Arquivos em `assets/art/characters/`:
- `char_heroi_atlas_unico.png` (cor RGBA recortada, todas as 156 poses empacotadas em coordenadas e tamanhos **pares**, margem mínima de 2 px por quadro, dimensão estritamente `<= 2048 px`);
- `char_heroi_atlas_unico_n.png` (relevo RGB em **exatamente 1/2× largura e 1/2× altura**);
- `char_heroi_atlas_unico.json`:
```json
{
  "schema": "trimmed_atlas_v1",
  "art": "heroi",
  "frame_px": 256,
  "pivot_px": [128, 224],
  "size": [W, H],
  "normal_scale": 0.5,
  "animations": {
    "idle": {
      "se": [{"x": 4, "y": 4, "w": 116, "h": 164, "ox": 72, "oy": 68}, ...],
      "ne": [...]
    }
  }
}
```
Mudança exata em `ActorSprite._show` (~25 linhas, mantendo 100% compatibilidade com os inimigos em tira):
1. Se existir `char_<art>_atlas_unico.json`, `ActorSprite` carrega uma única vez a cor, o `_n` e o dicionário de retângulos `animations[anim][dir]`.
2. Para o quadro `rec = {x, y, w, h, ox, oy}` e pivô `(px, py)`:
   ```gdscript
   region_rect = Rect2(rec.x, rec.y, rec.w, rec.h)
   offset = Vector2(px - rec.ox - rec.w if flip_h else rec.ox - px, rec.oy - py)
   _material.set_shader_parameter("frame_uv", Vector4(
       rec.x / size.x, rec.y / size.y, (rec.x + rec.w) / size.x, (rec.y + rec.h) / size.y))
   ```
   - `local_px = VERTEX` no `actor_sprite.gdshader` continua exatamente relativo ao pé `(0, 0)` com ou sem `flip_h`, preservando `head_px`, `light_pos` e `trim_glint`!
   - `normal_tex` usa a mesma `UV`, então o mapa `_n` em 1/2 resolução alinha sem mudar 1 linha do shader.

### B. Tiras em grade `<= 4096 px` (fallback simples, 4 linhas em `ActorSprite`)
Caso prefira primeiro entrar com tiras em grade (ex.: `morte` com 20 quadros = grade `10×2` = `2560×512 px`), basta atualizar `_count` e `_show` em `src/gameplay/actor_sprite.gd`:
```gdscript
var cols: int = maxi(1, strip.get_width() / _frame_px)
var rows: int = maxi(1, strip.get_height() / _frame_px)
# _count: devolve int(spec.get("frames", cols * rows))
var c: int = index % cols
var r: int = index / cols
var area: Rect2 = Rect2(float(c * _frame_px), float(r * _frame_px), float(_frame_px), float(_frame_px))
_material.set_shader_parameter("frame_uv", Vector4(
    area.position.x / size.x, area.position.y / size.y, area.end.x / size.x, area.end.y / size.y))
```
Nota: `tools/arte_qc.py` já aceita tiras em grade `w % 256 == 0 and h % 256 == 0` nativamente; para relevo em meia resolução (`_n` com metade de largura/altura), basta ajustar a checagem de tamanho em `mede_normais()` para aceitar `(h, w) == (cor_h, cor_w)` ou `(h*2, w*2) == (cor_h, cor_w)`.
