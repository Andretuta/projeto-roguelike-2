# Desenhos de origem para o Tripo: TIQUE e VIGIA (frente e costas)

De: [2] Diretor de Arte · 02/12/2026 · ordem geral do chefe ("3D em tudo"). Os desenhos viram a origem do modelo 3D no Tripo (só o chefe opera o Tripo). Quem desenha: [2] Ilustrador Gemini (quando a cota voltar; **prioridade acima das cartas do lote 2**) e, em paralelo se responder, o [2] Ilustrador do GPT Image. Sem créditos do OpenBot nem do Higgsfield. Conferência: `tools/arte_origem3d.py` e `tools/arte_qc.py` (modo peça) e o meu olho; o meu visto vem ANTES de o chefe mandar ao Tripo.

## Formato (os dois bonecos)

- **Dois desenhos por boneco: frente e costas**, o mesmo boneco (mesma altura de enquadramento, mesmas peças, mesmas cores), cada um num arquivo. Nomes: `tique_frente_origem_<ilustrador>.png`, `tique_costas_origem_<ilustrador>.png`, `vigia_frente_origem_<...>.png`, `vigia_costas_origem_<...>.png` (`<ilustrador>` = `gemini` ou `gpt`), em `assets/art/concept/tripo-origem/` (pasta com `.gdignore`; nada sobrescrito: refeitos entram com `_r2`).
- **Fundo cinza claro liso** `#ECECEC` (sem degradê, sem moldura, sem chão, **sem sombra no chão**, sem brilho, sem texto). **Um boneco só, inteiro**, centrado, sem corte, luz chapada.
- **Vigia: retrato 3:4**, pelo menos 1792×2400 (gere 896×1200 e amplie 2x só com Lanczos, como no herói v2b), boneco com **88 a 94% da altura** e no máximo 88% da largura.
- **Tique: paisagem 4:3** (2400×1792, ou 1200×896 ampliado 2x), porque o besouro é largo e baixo: o lado maior do bicho enche **88 a 94% da largura** e fica centrado. Confira com `python -I tools/arte_origem3d.py --paisagem <arquivo>`.
- Traço do jogo: tinta `#0B0C16` de uma espessura só, três valores por superfície, borda dura, sem degradê, sem granulado; luz de cima e da frente-esquerda. Referência de estilo e de proporção: `assets/art/concept/tripo-origem/heroi_v2b_frente_gemini.png` e as folhas aprovadas do Corda-Curta e do Atirador (`assets/art/concept/brutos-ilustrador/ref_cordacurta_1536x1024.png`, `ref_atirador_1536x1024.png`).
- **Cores (inimigo):** ferro `#4A4F5C` e `#6B7285`, latão escuro `#8A6A2A` e `#6B4A1E`, cobre queimado `#A5522A` (pouco). **Sem ouro `#F2C94C`. Nada mais claro que `#B9B2A0`** (o marfim é do herói). **Sem ciano. Sem vermelho** (nos desenhos de origem os olhos ficam âmbar apagado `#8A6A2A`). **Proibido mostrar:** nenhum XIII, data, algarismo, letra, porta, luz do dia.

## TIQUE (besouro de bando, 56×40 px no jogo)

Besouro achatado de latão escuro do tamanho de um prato, **6 patas de arame**, mandíbulas, **a chave de corda nas costas é o único espinho vertical**. Todos os Tiques têm a mesma silhueta.
- **Frente** (a câmera olha o bicho de frente, ao nível do corpo, vendo de cima um pouco): cabeça com mandíbulas **fechadas**, olhos apagados, **as 6 patas abertas** em leque (3 de cada lado, a uns 45° do corpo, todas visíveis e separadas, sem se cruzar), corpo baixo e simétrico. É a "pose em A" do Tripo: patas bem separadas, nada cobrindo as juntas.
- **Costas** (de trás): o casco de latão, a **chave de corda vertical** bem visível no meio, as 6 patas abertas do mesmo jeito, mesma altura de enquadramento.
- Cuidado: patas finas de arame ficam grossas o bastante para o Tripo ler (mesma espessura em todas, ~2,5% da largura do corpo); nada de patas fundidas no corpo.

## VIGIA (guardião do nível 1, 300 px de altura no jogo)

Autômato de latão e aço escuro, **ombros largos**, corpo de caixa de engrenagens (torso **fechado**), **a cabeça é um mostrador de relógio com vidro** (cabeça grande, redonda; 1/4 a 1/3 da altura do boneco; **12 marcas pequenas, nada de número**); os dois ponteiros pequenos no rosto são os olhos (apagados). **Braço direito: um pêndulo** (haste longa e fina, presa ao ombro, com o peso em forma de lente na ponta). **Braço esquerdo: termina num cubo** com **dois ponteiros-lâmina** (hora curto e grosso, minuto longo e fino). Mostrador em marfim envelhecido e acinzentado, nunca o marfim do herói.
- **Pose para esqueleto:** em pé, pernas levemente afastadas, ombros largos, **o pêndulo preso no ombro direito com a haste caindo a uns 20° do corpo SEM tocá-lo**, o braço esquerdo a uns 30 a 45° do corpo e **os dois ponteiros-lâmina abertos em V para baixo e para fora**, sem cruzar o corpo. Ele é assimétrico de propósito (a máquina vai reclamar do equilíbrio; vale o olho).
- **Frente:** rosto-mostrador para a câmera, peito liso, **sem chave de corda à vista**, sem número, sem porta.
- **Costas:** a **chave de corda gigante** de latão no meio das costas (maior que a cabeça), os dois braços como na frente (o pêndulo do lado esquerdo de quem olha, porque é a vista de trás), mesma altura e enquadramento.
- Diferença das outras silhuetas: o Pêndulo inimigo é um bruto compacto com esfera no lugar da cabeça; o Atirador é esguio. O Vigia: ombros largos + cabeça redonda grande + haste vertical longa de um lado e duas lâminas do outro.

## Entrega e conferência

1. Gere frente e costas de um boneco **juntos, no mesmo pedido, se o modelo deixar**, para sairem iguais; senão gere a frente e use a frente como referência para as costas.
2. Rode `python -I tools/arte_origem3d.py <arquivo>` (Tique com `--paisagem`) e `python -I tools/arte_qc.py <arquivo>` (só o aviso "nome sem tamanho" é esperado) e me mande os números. Registre em `production/CREDITOS.md` (custo zero). Sem nome nem e-mail do usuário em arquivo ou imagem.
3. Eu dou o visto (sim / sim com consertos / não, com a lista curta) e aviso o chefe, que só então manda ao Tripo. **Cota 429:** avise o chefe e a mim na hora, dizendo quantos faltam.
