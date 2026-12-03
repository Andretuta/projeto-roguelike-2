# Desenhos de origem para o Tripo: como o Diretor de Arte confere (02/12/2026)

Pedido do chefe (msg 9a039b50): 5 desenhos de frente com proporção de jogo + a arma do herói, em `assets/art/concept/tripo-origem/` (pasta nova com `.gdignore`), nomes `<boneco>_frente_proporcao_jogo_v1.png`. Fila: herói, Corda-Curta, Tique, Atirador, Vigia. O Ilustrador faz; eu dou o visto de cada um **antes** de o chefe mandar ao Tripo.

## Passo 1: a máquina (`tools/arte_origem3d.py`)

`python -I tools/arte_origem3d.py <desenho.png>` mede: retrato 3:4 e altura mínima 1536 px; fundo liso cinza claro (bordas: luz 85 a 97, croma ≤ 12, desvio ≤ 4, sem moldura nem degradê); um só boneco, centrado (±6%), enchendo 85 a 97% da altura e no máximo 92% da largura; sem sombra no chão; pose em A (largura ≥ 38% da altura) e equilibrada esquerda/direita (0,7 a 1,4); estimativa de cabeças de altura (aproximada); preto puro ≤ 1%. Depois `python -I tools/arte_qc.py <desenho.png>` (modo peça: preto puro, azul da tinta, claros, vermelho de perigo, ciano de tempo).

Calibração: o desenho antigo do herói (`heroi_capa_frente_fundo_liso_1744x2336.png`) dá **7,3 cabeças** (a falha que o chefe viu); o sprite do jogo (`char_heroi_idle_se_256.png`) dá **4,6**. O alvo do chefe é 4 a 4,5; a máquina aceita 3,6 a 5,2 porque o cabelo em espetos e o chapéu mexem na conta. **A máquina não substitui o olho.**

## Passo 2: o olho (cada item é "sim" ou "refazer")

1. **Proporção:** cabeça, mãos e botas grandes como no sprite; cabeça com cerca de 1/4 da altura; sem pescoço longo.
2. **Pose para esqueleto:** em pé, pernas levemente afastadas, braços a uns 45° do corpo, mãos abertas e vazias; nada cobrindo as axilas, as virilhas ou os cotovelos; casaco e capa caídos, sem voar, sem cobrir o braço.
3. **Frente de verdade:** rosto e peito para a câmera, sem 3/4 e sem torção (o Tripo lê mal o que é torcido).
4. **Fundo e luz:** cinza claro liso, luz chapada, sem sombra no chão, sem brilho, sem texto, sem moldura.
5. **Estilo do jogo:** tinta `#0B0C16` de uma só espessura, três valores por superfície, sem degradê; paleta da ficha.
6. **Um boneco só**, inteiro, sem corte na imagem.

## O que é específico de cada um (para decidir já)

| Boneco | Cuidado |
|---|---|
| Herói | casaco marfim, cabelo branco com mecha ciano (como na capa), **só muda a proporção**. Ciano só na mecha (e na arma, no jogo). **Arma (decisão do chefe/usuário, 02/12): a ESPADA da capa, não a chave-lança.** Referências: `production/release/vibejam-dev/capa/capa_I_editada_so_titulo_1280x720.png` e `capa_K_letra_veloz_salto_1280x720.png`: lâmina longa e reta, clara, guarda de latão com motivo de relógio, empunhadura curta. Desenho separado, de lado, fundo liso, **sem brilho ciano pintado** (o brilho entra no jogo), sem sangue/vermelho, sem ouro `#F2C94C` na guarda (latão `#B8862F`). A chave-lança fica guardada. Mão do herói aberta e vazia no desenho do corpo. |
| Corda-Curta | barril de cobre; **não tem "braços abertos e mãos vazias"**: a garra enorme tem de ficar aberta e para baixo-fora a 45°, a outra mão aberta. Chave de corda nas costas **não aparece de frente**: pedir o desenho com a chave visível por cima da cabeça, como no sprite. |
| Tique | besouro de 6 patas: a "pose em A" é **as 6 patas abertas** e as mandíbulas fechadas; a máquina vai reprovar por "estreita" ou "desequilibrada" se ele vier de frente, olhar o item 2 e a simetria. Corpo na vertical em retrato 3:4 fica pequeno: aceitar maior largura que altura e 85% de largura. |
| Atirador | esguio; a besta é parte do braço, então "mão vazia" não se aplica. Combinar: besta no braço direito apontando para baixo-fora a 45°, o outro braço aberto a 45° com a mão aberta. |
| Vigia | cabeça é o mostrador (olhos = ponteiros, **12 marcas, nada de número**); braço direito é o pêndulo (haste que não toca o corpo), braço esquerdo termina no cubo com os dois ponteiros-lâmina abertos em V para baixo-fora. É assimétrico de propósito: a máquina vai reclamar do equilíbrio, vale o olho. Sem chave de corda de frente, sem número, sem porta. |

## Regras da cor do jogo (valem para os 5)

Inimigos: nada de ouro `#F2C94C`, nada mais claro que `#B9B2A0` (marfim é do herói), ciano só para poder de tempo, vermelho só em aviso (então nos desenhos de origem: **sem vermelho**, olhos apagados). "Proibido mostrar" (história): nenhum XIII, data, porta, luz do dia.

## Veredito por desenho

(preenchido na medida em que chegam; nenhum chegou até o fechamento deste arquivo)

| Desenho | Chegou | Máquina | Olho | Veredito |
|---|---|---|---|---|
| `heroi_frente_proporcao_jogo_v1.png` | — | — | — | — |
| `heroi_arma_lado_v1.png` (nome a combinar) | — | — | — | — |
| `corda_curta_frente_proporcao_jogo_v1.png` | — | — | — | — |
| `tique_frente_proporcao_jogo_v1.png` | — | — | — | — |
| `atirador_frente_proporcao_jogo_v1.png` | — | — | — | — |
| `vigia_frente_proporcao_jogo_v1.png` | — | — | — | — |
