# HERÓI v2 (Tripo v2b) — relatório da tarefa (2026-12-01)

Tudo em cópia. Nada foi trocado em assets/, src/, tests/, actor_sprites.json. Sem commit. Sem crédito gasto.

## 1. Malha
- 976.998 → 149.999 triângulos (Decimate collapse). 78 ossos, mesmos nomes. Soma de pesos 1,0 em todos os vértices, 0 sem peso, máx. 4 influências.
- Osso dominante igual ao do vértice mais próximo: 99,77%. Distância à malha original: média 0,3 mm, máx. 2 mm. Textura 2048 mantida.
- `malha/confere_reducao.json`, `malha/heroi_v2b_150k_esqueleto_tex.glb` (final, com textura retocada).

## 2. Textura (Python, sem IA)
- Cabelo branco; ciano só na mecha da frente (lado esquerdo do herói, frente da coroa). Traço preto de trás/lados: fios finos em #0B0C16, massas pretas viram sombra azul-acinzentada. Luvas: roxo escuro de trás → marrom da frente. Costas do casaco e cinto intocados.
- `textura/tex_v2_retocada_2048.png` x `tex_v2_original_2048.png`, `provas/textura_cabecas_depois.png`.

## 3. Pesos / clipes
- Clipes (corrida, parado, 3 golpes Mixamo, esquiva, queda) rodam no esqueleto v2. O braço do v2 desce 32° abaixo da horizontal (v1: 58°), então os clipes feitos para o v1 abriam os braços: compensação de descanso `rest_braco=26` (rotação extra no ombro, sinal testado, o contrário piora).
- Receita dos 6 ossos do casaco: NÃO foi necessária e, testada, deu resultado pior (mais esticamento) porque os limiares são do v1. Pesos crus mantidos (`pesos/medidas_antes_depois.json`, `pesos/relatorio_conserto_v2.json`). Observado: leve bojo da aba distante nos quadros de corrida de costas (o mesmo que o v1 oficial tem).

## 4. Espada
- Presa na mão como no v1, mesma escala relativa ao corpo (escala dos ossos F=1,0 no v2).

## 5. Render
- 176 quadros, parâmetros da etapa 5, `ALTURA=143` px na pose de guarda (mesma altura TOTAL). Medidas no jogo (caixa do herói parado): se 146–147 px (v2) x 147–148 (hoje); ne 156–157 x 157–158. Largura do v2 +7 a +18 px (cabeça maior, casaco mais cheio).
- `render/atlas/char_heroi_atlas_unico.png|.json|_n.png` (1788x2144; normal a meia resolução). `provas/comp/medidas_render_jogo.json`.
- Quadros a 2 px da borda de 256: ataque1 ne q5, morte se q17/q19, morte ne q8–11/17–19 (hoje: morte se q14/15/17). Nada cortado.
- Ciano: mecha pequena na frente, ausente nas costas (como no desenho de costas).

## 6. Prova
- `provas/folha_1x_*.png`, `provas/folha_3x_*.png` (idle, corrida, ataque1–3, esquiva, morte; frente e costas, em cima hoje, embaixo v2).
- `provas/comp/gifs/combo_hoje_x_v2.gif` (e `_lento4x`), também corrida/esquiva/morte.
- `tools/arte_qc.py` no atlas v2: PASSA (0 reprovados) — `provas/qc_v2/arte_qc.json`; hoje: `provas/qc_hoje/`.

## Como refazer
`render/ferramentas/roda_tudo_v2.sh <pasta_E>` (flags `v2=1 rest_braco=26`, F=1,0, `--protege-ciano 0.7`). Rascunhos pesados em `E:\TIMERUSH-rascunhos-anim3d\v2jogo\`. A troca do oficial é do Artista Técnico/chefe.

## Não conferido
- Foto do jogo real (Godot) com o atlas v2; suíte de testes numa cópia do projeto; olhar do Diretor de Arte.
- Consumo de VRAM um pouco acima do oficial numa rodada anterior (18,25 MB x 17,62 MB); a final não foi remedida.

## Veredito
Ver mensagem ao chefe: v2 ganha em limpeza de cabelo/rosto e luvas; perde em identidade de cor (mecha ciano menor), silhueta mais larga e margem apertada em alguns quadros.
