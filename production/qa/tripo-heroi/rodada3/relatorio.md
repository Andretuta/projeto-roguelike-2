# Herói 3D (Tripo), rodada 3: correção do aspecto pixelado e escuro

**Autor:** RESERVA (cobrindo `[2] Artista Técnico`, que está em limite de uso) · **01/12/2026**.
**Nada foi alterado nos arquivos do jogo (`assets/art/characters/`):** todas as provas e tiras ficam isoladas em `production/qa/tripo-heroi/rodada3/`. **Zero créditos pagos gastos.**

## 1. Diagnóstico: por que o 3D parecia horrível e pixelado

A medição direta dos arquivos existentes (`char_heroi_idle_se_256.png` vs rodadas 1 e 2) provou quatro causas acumuladas:

1. **Zero anti-aliasing no Blender e alfa binário (0/255) no pós-processamento:**
   - `tools/blender/boneco_3d_para_tiras.py` travava `filter_size = 0.0` e `taa_render_samples = 1` (EEVEE sem suavização nenhuma).
   - `pos_r2.py` e `pos_toon2.py` destruíam o anti-aliasing na redução com `dura = al >= 0.5` (`semi_alpha = 0,00%`, contra **24,0% a 42,0%** no herói 2D desenhado!), `tinta >= 0.5` binária e contorno por dilatação binária `np.roll` a 1× (256×256) — gerando escadinha pura de pixel art.
2. **Sujeira do casco `SOLIDIFY` em tecido fino:**
   - Na rodada 2, o modificador `SOLIDIFY` atravessava as abas finas do casaco e mangas, criando manchas e pontos pretos serrilhados mesmo a 1024×1024.
3. **Triplo escurecimento (casaco cinza-roxo no jogo):**
   - A textura do Tripo já vem com sombreamento; multiplicada pela sombra `0.55` no Blender (luminância média `85–88` e `p90 = 192`, contra `112–118` e `p90 = 225–228` no herói 2D) e depois pelo ambiente azul `#566cb2` da Godot, o casaco ficava sujo e apagado na sala.
4. **Folhas de prévia com `Image.NEAREST` e Protótipo B com `filter_nearest`:**
   - `folha_r2.py` ampliou a prévia 2× com `Image.NEAREST` (blocos quadrados de 2×2).
   - O Protótipo B (3D ao vivo) desligou `msaa_3d` e usou `TEXTURE_FILTER_NEAREST` no sprite e `filter_nearest` na textura do shader.

## 2. O que foi corrigido na rodada 3 (`ferramentas/render_r3.py` e `pos_r3.py`)

- **Blender EEVEE com anti-aliasing real** na passada de cor (`taa_render_samples = 16`, `filter_size = 1.5`, interpolação `Cubic`), mantendo `filter_size = 0` apenas na passada de profundidade 16-bit para não corromper a codificação `R + G/255`.
- **Fim do casco `SOLIDIFY`:** contorno externo de **2,0 px `#0B0C16`** calculado por campo de distância euclidiano (**SDF**) a 4× (1024×1024), com transição suave nos dois lados da linha de tinta + linhas internas limpas a 4× (saltos de profundidade + vincos fortes de normais + bordas de material).
- **Redução em float32 com alfa pré-multiplicado + `Image.LANCZOS`** (preservando `~21,8%` de borda suave, igual ao 2D) + nitidez leve apenas no miolo sólido, sem tocar no alfa externo.
- **Brilho e pose calibrados:** marfim de volta ao nível do 2D (`mean_lum = 112–121`, `p90_lum = 222–227`), cabeça levemente erguida para os olhos aparecerem na câmera 30° e espada mais larga e clara (lâmina de aço-marfim + guarda de latão + ponta ciano) para não virar pontilhado.
- **Mapas de normais `_n_`** gerados nas duas direções (`se` e `ne`) e versão alternativa **512×512 (2× HD)** pronta para comparação (escala `0,5` no jogo).

## 3. Controle de qualidade (`tools/arte_qc.py`)

**6 de 6 arquivos aprovados (0 reprovações):**
- `char_heroi_idle_se_256.png`, `char_heroi_idle_ne_256.png`, `char_heroi_corrida_se_256.png`, `char_heroi_corrida_ne_256.png`:
  - Contorno: **2,0 px** · Fecha: **100,0%** · Preto puro: **0,0%** · Tinta B−R: **+11,3** · Auréola: **−1,7 (0,0%)** · Degradê: **26,2%** · Borda dura: **60,5%** · Nitidez: **2062,7** (faixa 1300–2900; 2D atual mede ~2003) · Margem: **13,5 px**.
- `char_heroi_corrida_se_n_256.png` e `char_heroi_corrida_ne_n_256.png`: **2 de 2 passam**.

## 4. Arquivos produzidos

- `lado_a_lado_r3_1x.png` — comparativo em tamanho real 1× (2D vs R2 vs R3 256px vs R3 HD 512px)
- `lado_a_lado_r3_2x.png` — comparativo ampliado 2× com Lanczos (sem blocos `NEAREST`)
- `lado_a_lado_jogo_opengl3.png` e `lado_a_lado_jogo_opengl3_angle.png` — capturas reais dentro da Casa dos Pesos (centro e perto da lanterna)
- `tiras/` (256×256 + `_n_`) e `tiras_512/` (512×512 + `_n_`)
- `ferramentas/render_r3.py`, `ferramentas/pos_r3.py`, `ferramentas/folha_r3.py`, `ferramentas/folha_jogo_r3.py`
