# Desenho de origem do ATIRADOR DE PONTEIROS em pose aberta (frente e costas) — só se o chefe liberar o 2º modelo

De: [2] Diretor de Arte · 02/12/2026 · motivo: o modelo 3D v2 do Atirador saiu de um recorte da ilustração (pose fechada, pernas finas e retas, pouca massa); o herói deu certo porque nasceu de um desenho de origem em pose aberta. O modelo v2 fica de reserva (nada apagado). Mesmo formato do Tique e do Vigia (`2026-12-02_origem-tique-vigia.md`): leia as regras lá (fundo, nomes, conferência, créditos). Prioridade: DEPOIS do Vigia e do Tique. Quem desenha: [2] Ilustrador do GPT Image (não usa a cota do Gemini); o Gemini só se o do GPT não puder.

## Formato
- Dois arquivos: `atirador_frente_origem_<ilustrador>.png` e `atirador_costas_origem_<ilustrador>.png` em `assets/art/concept/tripo-origem/` (sufixo `_r2` se refeito). Retrato 3:4, pelo menos 1792×2400 (gerar 896×1200 e ampliar 2x só com Lanczos, como no herói v2b). Fundo `#ECECEC` liso, um boneco inteiro, centrado, sem corte, sem sombra no chão, sem moldura, sem texto. Boneco com **88 a 94% da altura** e no máximo 88% da largura. Luz chapada de cima e frente-esquerda.
- Traço do jogo: tinta `#0B0C16` de uma espessura só, 3 valores por superfície, borda dura, sem degradê.
- Conferir: `python -I tools/arte_origem3d.py <arquivo>` e `python -I tools/arte_qc.py <arquivo>` e mandar os números.

## O boneco (o mesmo da ilustração de hoje: `assets/art/concept/brutos-ilustrador/ref_atirador_1536x1024.png`)
Autômato esguio de ferro e latão com casaco longo rasgado e **cabeça de mostrador de relógio**. O que muda é só a **pose e a massa**:
- **Pose aberta (como o herói v2b):** em pé, **pés afastados a ~1,5 largura de ombro**, joelhos **levemente dobrados** (~20°), peso na perna de trás, tronco girado ~15° para a frente-direita. **Braços afastados do corpo** (uns 30 a 35°), sem tocar o casaco, mãos visíveis e separadas.
- **Besta na MÃO ESQUERDA do boneco** (a que fica à direita de quem olha na frente), segurada **baixa, ao lado da coxa, apontando para a frente e para baixo**, **sem cruzar o corpo e sem tocar nele**; a **mão direita livre e aberta**, a uns 35° do corpo (é a mão que vai apoiar no fuste na animação). Nada na frente do peito: o torso e as juntas ficam todos visíveis (o Tripo precisa ler braço, tronco e perna separados).
- **Massa (o ponto que falta no modelo v2):** coxas e canelas **mais grossas** (pelo menos 1,6x a largura de hoje nas pernas finas), **botas pesadas** de ferro com cano alto, **ombreiras largas** (ombros ~1,3x a largura da cintura), casaco com **três abas** abertas (frente-esquerda, frente-direita, atrás) que **não fundem com as pernas** (pernas visíveis entre as abas). Silhueta lendo "investida": pernas em A, besta à frente.
- **Cabeça:** mostrador de relógio redondo, com vidro e **12 marcas pequenas, nenhum número**, dois ponteiros curtos apagados (olhos). Cabeça ~1/6,5 da altura (a regra de 4 a 4,5 cabeças é do herói; o Atirador é esguio, ~6,5 cabeças, então a cabeça fica menor que a do herói).
- **Frente:** mostrador para a câmera, peito com placa de ferro e uma engrenagem de latão pequena, cinto de latão com 2 fivelas, joelheiras e cotoveleiras de latão.
- **Costas (mesmo boneco, mesma altura e enquadramento):** o **aro de latão** da cabeça por trás (costura onde o mostrador encaixa) com 3 parafusos; ombreiras com costura; **cinto com as 2 fivelas**; **costura central do casaco**; a besta continua na mão esquerda do boneco (na vista de trás fica à esquerda de quem olha); nada de chave de corda (o Atirador não tem).

## Cores (inimigo)
Ferro `#4A4F5C` e `#6B7285`, latão escuro `#8A6A2A` e `#6B4A1E` (no máximo `#A8803A` nas luzes), cobre queimado `#A5522A` (pouco), mostrador envelhecido acinzentado `#AEA793`. **Sem ouro `#F2C94C`. Nada mais claro que `#B9B2A0`. Sem ciano. Sem vermelho** (o olho vermelho do aviso é efeito do jogo). **Proibido mostrar:** XIII, data, algarismo, letra, porta, luz do dia.

## Depois do desenho
Eu dou o visto (sim / sim com consertos / não) e aviso o chefe, que só então manda ao Tripo. O modelo atual (v2) continua de reserva e entra no jogo se o novo não ficar melhor.
