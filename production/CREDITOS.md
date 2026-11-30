# Créditos gastos em ferramentas pagas

Registro de todo gasto em serviço pago, com a aprovação do usuário que o cobriu. Uma linha por lote.

| Data | Quem gerou | Ferramenta | Modelo e ajustes | O que | Imagens | Créditos | Aprovação |
|---|---|---|---|---|---|---|---|
| 29/11/2026 | [2] Diretor de Arte | Higgsfield (MCP) | GPT Image 2.6 (`gpt_image_2_6`), qualidade high, 2K, 16:9 (saída de 2688×1520), 2 créditos por imagem | Quadro de estilo do jogo | 6 | 12 | Usuário aprovou até 10 imagens e 20 créditos, pelo cartão "Aprovar 20 créditos" (via chefe) |

| 29/11/2026 | [2] Diretor de Arte | Higgsfield (MCP) | GPT Image 2.6 (`gpt_image_2_6`), qualidade high, fundo transparente quando o asset pede; 2K a 2 créditos por imagem e uma imagem 1K a 1,25 | Teste de animação do herói, sala 1 e moldura das cartas | 10 | 19,25 | Usuário aprovou até 100 créditos, só imagens, pelo cartão "Aprovar 100 créditos" (via chefe); teto novo, que não soma com a sobra do anterior |

**Total até agora:** 31,25 créditos em 16 imagens. Saldo da conta: 997,22 no início, 985,22 depois do primeiro lote e 965,97 depois do segundo.

## Lote de 29/11/2026: quadro de estilo

Sobraram 4 imagens e 8 créditos do teto aprovado; não foram usados. Nada de vídeo, upscale ou compra de créditos.

| Rodada | Imagens | Créditos | O que mudou no pedido | Resultado |
|---|---|---|---|---|
| 1 | 2 | 4 | pedido inicial, seguindo `design/direcao-de-arte.md` | visual pintado; uma escolhida (A) |
| 2 | 2 | 4 | tinta mais pesada, sombras sólidas, frente da sala aberta | visual de tinta; uma escolhida (B) |
| 3 | 1 | 2 | a imagem B como referência, personagens no tamanho de jogo | personagens pequenos demais; descartada |
| 4 | 1 | 2 | a imagem B como referência, escala corrigida | herói com 14% da altura da tela; escolhida (C) |

Arquivos escolhidos, em `assets/art/concept/`, reduzidos para 1920×1080:
- `concept_quadroestilo_a_pintado_1920x1080.png`
- `concept_quadroestilo_b_tinta_1920x1080.png`
- `concept_quadroestilo_c_tinta_escala_real_1920x1080.png`

As 6 imagens originais (2688×1520) estão em `C:\Users\andre\OpenBot\Agents\agent-af285493-f0bc-4fd7-beea-db80302ef8fa\quadro-estilo-brutos\` e na conta do Higgsfield do usuário. São imagens geradas por IA: arte de conceito para aprovar o estilo, não assets do jogo.

## Lote de 29/11/2026: teste do herói, sala 1 e moldura das cartas

Do teto de 100 créditos foram usados 19,25; sobraram 80,75, não usados. O teste do herói gastou 8 créditos (limite pedido pelo chefe: 40). Nada de vídeo, upscale ou compra de créditos.

| Rodada | O que | Imagens | Créditos | Pedido | Resultado |
|---|---|---|---|---|---|
| 1 | Herói, `idle` | 1 | 2 | folha com 6 quadros numa fileira, 21:9, fundo transparente, quadro B como referência | personagem igual nos 6 quadros; lâmina saiu curta |
| 2 | Herói, `ataque1` | 1 | 2 | folha com 5 figuras (a primeira parada, para acertar a escala), folha do `idle` como referência | mesmo personagem; lâmina curta |
| 3 | Herói, `idle` de novo | 1 | 2 | mesma folha, trocando a lâmina curta pela espada longa do quadro B | personagem idêntico ao da rodada 1, espada certa; usada |
| 4 | Herói, `ataque1` de novo | 1 | 2 | folhas das rodadas 3 e 2 como referência | mesmo personagem e mesma espada; usada |
| 5 | Sala 1, piso e paredes | 1 | 2 | pintura por cima de uma guia com a geometria exata da sala de 20×12 U, fundo transparente | usada; encaixada nos cantos do piso e com as paredes 16% mais baixas para caber na tela |
| 6 | Sala 1, fundo distante | 1 | 2 | só o vazio com névoa e engrenagens, opaco | usada |
| 7 | Moldura da carta | 1 | 2 | moldura vazia 2:3, janela transparente, faixa e gema brancas | usada; a faixa e a gema viraram a máscara de cor |
| 8 | Ícones das cartas | 1 | 2 | folha com 8 ícones brancos de contorno grosso | usada; 4 naipes, 3 vagas e o pino |
| 9 | Verso da carta | 1 | 2 | verso 2:3 com mostrador sem números | usado |
| 10 | Engrenagem do fundo | 1 | 1,25 | engrenagem de frente, 1K, fundo transparente | usada |

Arquivos do jogo gerados neste lote:
- `assets/art/characters/`: `char_heroi_idle_se_256.png`, `char_heroi_ataque1_se_256.png`
- `assets/art/environment/`: `env_sala_torre01_piso_1920x1080.png`, `env_fundo_torre_longe_1920x1080.png`, `env_engrenagem_grande_512.png`
- `assets/art/ui/`: `ui_carta_moldura_base_480x720.png`, `ui_carta_moldura_faixa_480x720.png`, `ui_carta_verso_480x720.png`, `ui_carta_naipe_pressa_96.png`, `ui_carta_naipe_pausa_96.png`, `ui_carta_naipe_eco_96.png`, `ui_carta_naipe_ferrugem_96.png`, `ui_carta_vaga_ataque_64.png`, `ui_carta_vaga_especial_64.png`, `ui_carta_vaga_esquiva_64.png`, `ui_carta_nivel_pino_24.png`

Provas, em `assets/art/concept/` (a Godot não importa esta pasta): `prova_heroi_idle_ataque1.gif`, `prova_heroi_folha_de_quadros.png`, `prova_sala1_montada.png`, `prova_carta_montada.png`.

As imagens originais e os roteiros de recorte estão em `C:\Users\andre\OpenBot\Agents\agent-af285493-f0bc-4fd7-beea-db80302ef8fa\` (pastas `heroi-teste`, `sala1`, `cartas` e `tools`) e na conta do Higgsfield do usuário. Todos os arquivos deste lote são imagens geradas por IA e depois recortadas, reduzidas e alinhadas.

## Teste do ilustrador — GPT Image nativo

29/11/2026: uma imagem de teste de parede gerada com a ferramenta nativa do ChatGPT, sem uso de Higgsfield ou créditos OpenBot: `assets/art/concept/teste_ilustrador_parede.png` (1536×1024, RGBA).

## Lotes do Salão — GPT Image nativo

29/11/2026: oito imagens brutas geradas pelo [2] Ilustrador com a ferramenta nativa do ChatGPT, uma tentativa por peça, sem Higgsfield ou créditos OpenBot. Arquivos em `assets/art/concept/brutos-ilustrador/`: parede lisa, piso A, pilar, arremates, decalques, piso B, mecanismos e janela (sufixo `_r1`).

## Lote 3 do Salão — GPT Image nativo

29/11/2026: seis imagens brutas geradas pelo [2] Ilustrador com a ferramenta nativa do ChatGPT, uma tentativa por peça, sem Higgsfield ou créditos OpenBot. Arquivos em `assets/art/concept/brutos-ilustrador/`: piso C, medalhão, elevador, portas, objetos A e enfeites (sufixo `_r1`).

## Teste de corrida do herói — GPT Image nativo

29/11/2026: uma folha bruta de corrida SE com oito figuras, gerada pelo [2] Ilustrador com a ferramenta nativa do ChatGPT, sem Higgsfield nem créditos OpenBot: `assets/art/concept/brutos-ilustrador/char_heroi_corrida_se_r1.png` (1536×1024, RGBA).

## Corrida do herói com guia de poses — GPT Image nativo

29/11/2026: duas folhas brutas geradas pelo [2] Ilustrador com a ferramenta nativa do ChatGPT, sem Higgsfield nem créditos OpenBot: `assets/art/concept/brutos-ilustrador/char_heroi_corrida_se_r2.png` e `char_heroi_corrida_se_r3.png` (1536×1024, RGBA).


### Lote 5 — mecanismos em partes (29/11/2026)

Cinco folhas brutas originais geradas pelo [2] Ilustrador com GPT Image nativo do ChatGPT, uma tentativa por folha, sem Higgsfield e sem gasto de créditos do OpenBot. Arquivos em `assets/art/concept/brutos-ilustrador/`: `env_torre01_mec_engrenagem_g_partes_r1.png`, `env_torre01_mec_engrenagem_m_partes_r1.png`, `env_torre01_mec_engrenagem_p_partes_r1.png`, `env_torre01_mec_guincho_partes_r1.png` e `env_torre01_mec_painel_partes_r1.png`. Todas 1536×1024, RGBA; contêm halo e sombreamento, exigindo avaliação e acabamento. Brutos preservados sem retoque.

## Mecanismos de parede em partes — acabamento do lote 5

29/11/2026: a partir dos cinco brutos do lote 5 do [2] Ilustrador (`env_torre01_mec_engrenagem_g_partes_r1.png`, `_m_partes_r1.png`, `_p_partes_r1.png`, `env_torre01_mec_guincho_partes_r1.png` e `env_torre01_mec_painel_partes_r1.png`, GPT Image nativo do ChatGPT, sem Higgsfield nem créditos OpenBot), o [2] Diretor de Arte recortou e acabou na bancada 30 arquivos `env_torre01_mec_*.png` em `assets/art/environment/`: três engrenagens (coroa, cubo, eixo, suporte e mapas de normais), guincho (base, tambor, corrente do tambor, moldura, manivela, contrapeso) e painel (chapa, dois mostradores, dois ponteiros, volante). O número de dentes e a simetria das engrenagens foram regularizados por roteiro (repetição do dente pintado); os mapas de normais (`_n`) foram calculados da silhueta, não gerados por IA. `env_torre01_lanterna_braco_74x77.png` e `env_torre01_lanterna_corpo_67x97.png` são a lanterna do lote 3 separada em duas, sem imagem nova. Provas em `assets/art/concept/`: `prova_mecanismos_partes_folha.png`, `prova_mecanismos_partes_montagem.png`, `prova_mecanismos_partes_giro.gif`. Todas as imagens são geradas por IA e depois recortadas, reduzidas e alinhadas. Custo: zero.


### Lote 6 ? her?i SE (29/11/2026)

Tr?s folhas brutas originais, uma tentativa cada, geradas pelo [2] Ilustrador com GPT Image nativo, sem Higgsfield ou cr?ditos OpenBot: `assets/art/concept/brutos-ilustrador/char_heroi_ataque2_se_r1.png`, `char_heroi_ataque3_se_r1.png`, `char_heroi_esquiva_se_r1.png`. Arquivos sem retoque; verificar poses e halo em bancada.

## Herói: corrida, ataque2, ataque3 e esquiva (SE) — acabamento

29/11/2026: a partir das folhas brutas do [2] Ilustrador (`char_heroi_corrida_se_r2.png`, `char_heroi_ataque2_se_r1.png`, `char_heroi_ataque3_se_r1.png`, `char_heroi_esquiva_se_r1.png`; GPT Image nativo do ChatGPT, sem Higgsfield nem créditos OpenBot), o [2] Diretor de Arte recortou, reduziu e alinhou as tiras `char_heroi_corrida_se_256.png`, `char_heroi_ataque2_se_256.png`, `char_heroi_ataque3_se_256.png` e `char_heroi_esquiva_se_256.png` em `assets/art/characters/`. Provas em `assets/art/concept/` (`prova_heroi_<animação>_se_folha.png` e `.gif`). Imagens geradas por IA e depois recortadas, reduzidas e alinhadas. Custo: zero.


### Lote 7 ? cen?rio e subida (29/11/2026)

Cinco brutos originais, uma tentativa por imagem, GPT Image nativo, pelo [2] Ilustrador, sem Higgsfield ou cr?ditos OpenBot: `assets/art/concept/brutos-ilustrador/env_torre01_borda_r1.png`, `env_torre01_objetos_b_r1.png`, `env_elevador_grade_partes_r1.png`, `env_poco_pendulo_r1.png`, `env_poco_pecas_r1.png`. Sem retoque; conferir emendas, transpar?ncia e halo em bancada.


### Lote 9 ? idle e ataque 1 SE (29/11/2026)

Dois brutos originais, uma tentativa cada, gerados pelo [2] Ilustrador com GPT Image nativo, sem Higgsfield ou cr?ditos OpenBot: `assets/art/concept/brutos-ilustrador/char_heroi_idle_se_r2.png` e `char_heroi_ataque1_se_r2.png`. Sem retoque.

## Lote 7 (kit e subida) e herói refeito — acabamento

29/11/2026, [2] Diretor de Arte, a partir de brutos do [2] Ilustrador (GPT Image nativo do ChatGPT, sem Higgsfield nem créditos OpenBot), recortados, reduzidos e alinhados na bancada. Custo: zero.
- De `env_torre01_borda_r1.png`, `env_torre01_objetos_b_r1.png`, `env_elevador_grade_partes_r1.png`, `env_poco_pendulo_r1.png` e `env_poco_pecas_r1.png`: em `assets/art/environment/`, `env_torre01_borda_tile_1024x512.png`, `env_contrapeso_torre01_94x120.png`, `env_automato_sentado_torre01_93x108.png`, `env_automato_caido_torre01_106x98.png`, `env_elevador_grade_tile_288x96.png`, `env_elevador_grade_poste_39x133.png`, `env_poco_pendulo_512x1536.png`, `env_poco_placa_andar_260x88.png`, `env_poco_trilho_tile_64x192.png`; em `assets/art/ui/`, `ui_hud_torre_mostrador_128.png` e `ui_hud_torre_ponteiro_128.png`.
- De `char_heroi_ataque1_se_r2.png`: `assets/art/characters/char_heroi_ataque1_se_256.png` e `char_heroi_idle_se_256.png` (o idle é o quadro 4 do ataque1 com respiração feita por deformação na bancada). `char_heroi_idle_se_r2.png` (figura única) não foi usado: saiu com outra proporção.
- **Substituídas** (geradas no Higgsfield em lote anterior, já registrado acima): as tiras antigas de idle e ataque1, guardadas em `assets/art/concept/antigo_char_heroi_idle_se_256.png` e `antigo_char_heroi_ataque1_se_256.png`. Os pisos `env_torre01_piso_tile_1024.png` e `env_torre01_piso_b_tile_1024.png` foram refeitos dos mesmos brutos, sem a junta reta a cada 8 U.


### Lote 8 ? corrida SE pose a pose (29/11/2026)

Quatro imagens brutas originais, uma tentativa por pose, geradas pelo [2] Ilustrador com GPT Image nativo, com refer?ncia de propor??o nova e guias, sem Higgsfield ou cr?ditos OpenBot: `assets/art/concept/brutos-ilustrador/char_heroi_corrida_pose_a_r1.png`, `char_heroi_corrida_pose_b_r1.png`, `char_heroi_corrida_pose_c_r1.png`, `char_heroi_corrida_pose_d_r1.png`. Sem retoque; altern?ncia anat?mica precisa de avalia??o visual.

## Herói: corrida pose por pose (SE) — acabamento

29/11/2026, [2] Diretor de Arte, a partir de `char_heroi_corrida_pose_a_r1.png`, `_b_r1.png`, `_c_r1.png` e `_d_r1.png` do [2] Ilustrador (GPT Image nativo do ChatGPT, sem Higgsfield nem créditos OpenBot), limpos, com o traço engrossado, postos na mesma escala e alinhados na bancada. Custo: zero.
- `assets/art/concept/candidata_char_heroi_corrida_se_256.png` (8 quadros de 256: contato, passagem, joelho à frente, passada, duas vezes). **No jogo desde 29/11/2026:** o chefe escolheu a corrida nova e copiou esta tira por cima de `assets/art/characters/char_heroi_corrida_se_256.png`. **Substituída:** a corrida anterior (galope, do mesmo [2] Ilustrador, já registrada acima), guardada em `assets/art/concept/antigo_char_heroi_corrida_se_256_galope.png`.
- Provas: `assets/art/concept/prova_heroi_corrida_se_r3_compara.gif` e `prova_heroi_corrida_se_r3_folha.png`.


### Lote 8b ? corrida SE, pernas trocadas (29/11/2026)

Quatro brutos gerados pelo [2] Ilustrador com GPT Image nativo, uma tentativa cada, sem Higgsfield ou cr?ditos OpenBot: `assets/art/concept/brutos-ilustrador/char_heroi_corrida_pose_a_troca_r1.png`, `char_heroi_corrida_pose_b_troca_r1.png`, `char_heroi_corrida_pose_c_troca_r1.png`, `char_heroi_corrida_pose_d_troca_r1.png`. Sem retoque; troca anat?mica sujeita ? avalia??o.


### Lote 10 ? her?i NE, parcial (29/11/2026)

GPT Image nativo, sem Higgsfield nem cr?ditos OpenBot: `assets/art/concept/brutos-ilustrador/ref_heroi_ne_1536x1024.png`, `char_heroi_ataque1_ne_r1.png`, `char_heroi_ataque2_ne_r1.png`, `char_heroi_ataque3_ne_r1.png`. Brutos, uma tentativa cada; demais imagens aguardam ap?s prioridade do lote 11.

## Corrida do herói (quadros 6 e 7) e autômatos de cenário — acabamento

29/11/2026, [2] Diretor de Arte, na bancada, custo zero.
- `assets/art/characters/char_heroi_corrida_se_256.png`: os quadros 6 e 7 passaram a vir de `char_heroi_corrida_pose_b_troca_r1.png` e `char_heroi_corrida_pose_d_troca_r1.png` (lote 8b do [2] Ilustrador, GPT Image nativo do ChatGPT). `_a_troca_` e `_c_troca_` não foram usados. Prova: `assets/art/concept/prova_heroi_corrida_se_r4.gif`.
- `assets/art/environment/env_automato_sentado_torre01_93x108.png` e `env_automato_caido_torre01_106x98.png`: mesma arte do lote 7, com a cor refeita para bronze apagado (o cobre avermelhado ficava perto do vermelho de perigo). Nenhuma imagem nova.


### Lote 11 ? Corda-Curta (29/11/2026)

Refer?ncia `assets/art/concept/brutos-ilustrador/ref_cordacurta_1536x1024.png` e seis folhas `char_cordacurta_{parado_dano,andar,aviso,ataque,brecha,morte}_se_r1.png`, brutos gerados pelo [2] Ilustrador com GPT Image nativo, uma tentativa cada, sem Higgsfield ou cr?ditos OpenBot.


### Lote 11 ? Atirador de Ponteiros (29/11/2026)

Refer?ncia `assets/art/concept/brutos-ilustrador/ref_atirador_1536x1024.png` e cinco folhas `char_atirador_{parado_dano,andar,aviso,ataque,morte}_se_r1.png`, brutos gerados pelo [2] Ilustrador com GPT Image nativo, uma tentativa cada, sem Higgsfield ou cr?ditos OpenBot.


### Lote 10 ? her?i NE, conclus?o (29/11/2026)

Cinco brutos restantes pelo [2] Ilustrador com GPT Image nativo, uma tentativa cada, sem Higgsfield ou cr?ditos OpenBot: `assets/art/concept/brutos-ilustrador/char_heroi_esquiva_ne_r1.png` e `char_heroi_corrida_ne_pose_{a,b,c,d}_r1.png`. Sem retoque.

## Inimigos Corda-Curta e Atirador de Ponteiros (SE) — acabamento

30/11/2026, [2] Diretor de Arte, a partir dos brutos do lote 11 do [2] Ilustrador (GPT Image nativo do ChatGPT, sem Higgsfield nem créditos OpenBot; geração registrada por ele acima), limpos, postos na mesma escala, alinhados pelo pé e com contorno de 1 px na bancada (`tools/inimigo.py` do Diretor de Arte). Custo: zero.
- De `char_cordacurta_{parado_dano,andar,aviso,ataque,brecha,morte}_se_r1.png`: em `assets/art/characters/`, `char_cordacurta_{idle,andar,aviso,ataque,brecha,dano,morte}_se_256.png`. Feitos na bancada, sem pose nova: o `dano` (figura parada girada para trás), o quadro 2 do `ataque` (quadro 1 sem o vermelho, girado), a ginga do `andar` e a inclinação da `brecha`. Riscos gráficos de impacto apagados da `morte`.
- De `char_atirador_{parado_dano,andar,aviso,ataque,morte}_se_r1.png`: `char_atirador_{idle,andar,aviso,ataque,dano,morte}_se_256.png`, todos 20% mais claros (o ferro sumia no piso). Fundo branco com grade e riscos gráficos apagados da `morte`.
- Referências `ref_cordacurta_1536x1024.png` e `ref_atirador_1536x1024.png` não entram no jogo.
- Provas: `assets/art/concept/prova_cordacurta_se_folha.png`, `prova_cordacurta_se_aviso_golpe.gif`, `prova_atirador_se_folha.png`, `prova_atirador_se_aviso_golpe.gif`, `prova_inimigos_no_piso.png`.

## Herói de costas (NE) — acabamento

30/11/2026, [2] Diretor de Arte, a partir dos brutos do lote 10 do [2] Ilustrador (GPT Image nativo do ChatGPT, sem Higgsfield nem créditos OpenBot; geração registrada por ele acima): `ref_heroi_ne_1536x1024.png`, `char_heroi_ataque{1,2,3}_ne_r1.png`, `char_heroi_esquiva_ne_r1.png` e `char_heroi_corrida_ne_pose_{a,b,c,d}_r1.png`, limpos, postos na mesma escala e alinhados pelo pé na bancada. Custo: zero.
- Em `assets/art/characters/`: `char_heroi_{idle,corrida,ataque1,ataque2,ataque3,esquiva}_ne_256.png`. O idle é o quadro 4 do ataque1 com respiração feita por deformação na bancada.
- Provas: `assets/art/concept/prova_heroi_conjunto_ne_folha.png`, `prova_heroi_conjunto_ne_encadeado.gif`, `prova_heroi_corrida_ne.gif`.


### Lote 10b ? corrida NE, m?o da espada (30/11/2026)

Dois brutos originais `assets/art/concept/brutos-ilustrador/char_heroi_corrida_ne_pose_b_r2.png` e `char_heroi_corrida_ne_pose_d_r2.png`, gerados pelo [2] Ilustrador com GPT Image nativo, uma tentativa cada, sem Higgsfield ou cr?ditos OpenBot, sem retoque.
- Corrida NE refeita em 30/11/2026: os quadros 2, 3, 6 e 7 agora vêm de `char_heroi_corrida_ne_pose_b_r2.png` e `char_heroi_corrida_ne_pose_d_r2.png` (lote 10b do [2] Ilustrador, mesma ferramenta, sem custo), no lugar das poses B e D do lote 10, que traziam a espada na mão esquerda. Nada apagado: os brutos antigos continuam em `brutos-ilustrador/`.

## Áudio: lote 1 do Salão (30/11/2026)

[2] Diretor de Áudio. **Substituído em parte pelo lote 1b (seção abaixo): os sons de efeito e de ambiente agora são gravações reais; só a música e o laço do projétil continuam desta seção.** 47 arquivos (37 sons) em `assets/audio/sfx/`, `assets/audio/amb/` e `assets/audio/music/`, todos gerados por síntese no próprio projeto, sem amostra de terceiros, sem Higgsfield, sem serviço pago e sem conta nova. Custo: zero.

| Autor | Fonte | Licença | Arquivos |
|---|---|---|---|
| Projeto Torre das Horas ([2] Diretor de Áudio) | `tools/audio/gerar_sons_salao.py` (Python com numpy e scipy; OGG codificado pelo ffmpeg com libvorbis, ferramentas locais e gratuitas) | CC0 1.0 (obra do projeto, <https://creativecommons.org/publicdomain/zero/1.0/>) | todos os `sfx_*.wav`, `amb_*.ogg` e `mus_*.ogg` do lote 1; lista em `design/direcao-de-audio.md`, seção 6 |

Rodar o roteiro de novo gera arquivos iguais (sementes fixas). Nenhuma biblioteca de sons de terceiros foi usada; quando for, cada arquivo entra nesta seção com autor, link e licença.

## Salão como interior de prédio — Higgsfield, teto de 50 créditos (30/11/2026)

Pedido do usuário, repassado pelo chefe: "quero imagens de alta qualidade mas tambem preciso do codigo atuando, a arena esta como se tivesse flutuando eu preciso que seja um predio ou seja com chao real [...] pode usar ate 50 creditos". Aprovação nova e explícita, só para esta tarefa; vale no lugar da suspensão anterior e **não** reabre o Higgsfield para outras tarefas. Saldo da conta antes de começar: **965,97**. Teto: parar em 915,97. Modelo `gpt_image_2_6`, qualidade high, 2K, 2 créditos por imagem de 16:9 (2688×1520), orçamento pedido com `estimate_image_cost` antes de cada geração. Imagens geradas por IA; arte original, sem personagem nem marca de outro jogo.

| # | Data | Imagem | Créditos | Acumulado | Arquivo |
|---|---|---|---|---|---|
| 1 | 30/11/2026 | Imagem-alvo do interior do Salão, vista pela câmera do jogo, com a captura `camera-6-canto-do-fundo.png` como referência | 2 | 2 | `assets/art/concept/alvo_salao_interior_2688x1520.png`; original e prévia em `salao4/` do espaço de trabalho do Diretor de Arte |
| 2 | 30/11/2026 | Parede alta, textura de pedra lisa que emenda dos lados (16:9), referência: a imagem-alvo | 2 | 4 | `assets/art/concept/brutos-higgsfield/salao_parede_a_2688x1520.png` → `env_torre01_parede_alta_a_tile_1152x1152.png` e `_b_` (a mesma imagem, outro recorte, espelhado) |
| 3 | 30/11/2026 | Janela alta em arco com céu, lua e engrenagens gigantes (9:16, fundo transparente) | 2 | 6 | `salao_janela_1520x2688.png` → `env_torre01_parede_janela_alta_320x588.png` |
| 4 | 30/11/2026 | Piso de lajes gastas com caminho mais claro (1:1) | 2 | 8 | `salao_piso_laje_2048.png` → `env_torre01_piso_laje_tile_1024.png` |
| 5 | 30/11/2026 | Piso de chapas de ferro rebitadas com tiras de latão e grades (1:1) | 2 | 10 | `salao_piso_chapa_2048.png` → `env_torre01_piso_chapa_tile_1024.png` |
| 6 | 30/11/2026 | Vigas do teto, faixa que emenda dos lados (16:9) | 2 | 12 | `salao_viga_2688x1520.png` → `env_torre01_teto_viga_tile_1024x256.png` |
| 7 | 30/11/2026 | Lustre de latão (1:1, fundo transparente) | 2 | 14 | `salao_lustre_2048.png` → `env_torre01_lustre_283x320.png` |
| 8 | 30/11/2026 | Passadeira (tapete) vista de cima (9:16, fundo transparente) | 2 | 16 | `salao_passadeira_1520x2688.png` → `env_torre01_decal_passadeira_256x1280.png` |
| 9 | 30/11/2026 | Piso de tábuas de madeira (1:1) | 2 | 18 | `salao_piso_madeira_2048.png` → `env_torre01_piso_madeira_tile_1024.png` |
| 10 | 30/11/2026 | Pilastra alta de pedra com capitel de latão (9:16, fundo transparente) | 2 | 20 | `salao_pilastra_1520x2688.png` → `env_torre01_parede_pilastra_alta_260x1152.png` |
| 11 | 30/11/2026 | Vista de fora da janela: céu, lua, engrenagens gigantes e torre ao longe, emenda dos lados (1:1, referência: a janela) | 2 | 22 | `salao_vista_2048.png` → `env_torre01_vista_tile_512.png` |
| 12 | 30/11/2026 | Quina em pé: coluna de pedra em isométrico com tampa de latão (9:16, fundo transparente) | 2 | 24 | `salao_quina_1520x2688.png` → `env_torre01_quina_128x488.png` |
| 13 | 30/11/2026 | Lanterna de parede de latão com vela (1:1, fundo transparente) | 2 | 26 | `salao_lanterna_2048.png` → `env_torre01_parede_lanterna_192x242.png` |
| 14 | 30/11/2026 | Face do parapeito da frente: fiada de blocos com placas de latão, arcada em relevo e degradê até a tinta (16:9; pedido do chefe depois de comparar a captura com a imagem-alvo) | 2 | 28 | `salao_parapeito_2688x1520.png` → `env_torre01_parede_frente_arcos_tile_768x448.png` |

**Total gasto nesta tarefa: 28 de 50 créditos; saldo da conta 937,97** (conferido com `balance` depois do parapeito). Restam 22. Nenhuma imagem foi repetida. Todos os brutos estão em `assets/art/concept/brutos-higgsfield/`. Feitos sem crédito, na bancada, a partir dessas imagens: `env_torre01_tampo_tile_1024x96.png` (lajes do piso mais claras e um friso de latão tirado da parede), `env_torre01_massa_tile_512.png` (pedra da parede escurecida, emenda nos 4 lados), `env_torre01_parede_janela_alta_moldura_320x588.png` (a janela com o vidro vazado, para a vista andar atrás) e `env_torre01_parede_alta_b_tile_1152x1152.png` (outro recorte da imagem da parede, espelhado). Ferramentas: `tools/salao4_pecas.py` (acabamento, rodar com `-I`).

## Áudio: lote 1b do Salão — gravações e amostras reais (30/11/2026)

[2] Diretor de Áudio, a pedido do usuário ("quero efeitos reais"). Os sons sintetizados do lote 1 foram trocados por **amostras reais de licença livre**, montadas por código (corte, volume, altura, camadas, reverb e laços). Custo: zero. Nenhuma conta criada, nenhum serviço pago, nada de Higgsfield. Os arquivos mantêm os **mesmos nomes** do lote 1 (o manifesto `assets/data/audio_events.json` só teve volumes reajustados). Os sintetizados antigos estão em `assets/audio/antigo/` (a Godot ignora a pasta).

Todas as fontes usadas são **CC0 1.0** (domínio público, uso comercial livre, crédito não obrigatório; o crédito abaixo é cortesia). Textos de licença e as páginas de origem salvas: `assets/audio/LICENCAS/` (`CC0-1.0-legalcode.txt`, `Kenney-License-*.txt` e `paginas-opengameart/*.html`, com a licença CC0 mostrada em cada página em 30/11/2026). As amostras originais usadas estão em `tools/audio/fontes/<pacote>/` (a Godot não importa essa pasta).

### Pacotes usados

| Pacote | Autor | Link | Licença | Amostras usadas |
|---|---|---|---|---|
| Impact Sounds 1.0 | Kenney | <https://kenney.nl/assets/impact-sounds> | CC0 1.0 | `impactBell_heavy_001.ogg`, `impactBell_heavy_002.ogg`, `impactGlass_medium_001.ogg`, `impactMetal_heavy_000.ogg`, `impactMetal_heavy_001.ogg`, `impactMetal_light_000.ogg`, `impactMetal_light_001.ogg`, `impactMetal_medium_000.ogg`, `impactMetal_medium_001.ogg`, `impactPlate_heavy_000.ogg`, `impactPlate_heavy_001.ogg`, `impactPlate_light_000.ogg`, `impactPlate_light_001.ogg`, `impactPlate_medium_000.ogg`, `impactPunch_heavy_000.ogg`, `impactPunch_heavy_001.ogg`, `impactTin_medium_000.ogg`, `impactTin_medium_001.ogg` |
| RPG Audio | Kenney | <https://kenney.nl/assets/rpg-audio> | CC0 1.0 | `bookFlip1.ogg`, `bookFlip2.ogg`, `bookFlip3.ogg`, `cloth3.ogg`, `creak1.ogg`, `creak2.ogg`, `creak3.ogg`, `metalClick.ogg`, `metalLatch.ogg` |
| Interface Sounds | Kenney | <https://kenney.nl/assets/interface-sounds> | CC0 1.0 | `click_003.ogg`, `glass_003.ogg`, `glass_005.ogg`, `tick_002.ogg` |
| Swishes Sound Pack | artisticdude | <https://opengameart.org/content/swishes-sound-pack> | CC0 1.0 | `swish-1.wav`, `swish-12.wav`, `swish-4.wav`, `swish-5.wav`, `swish-6.wav`, `swish-7.wav`, `swish-8.wav`, `swish-9.wav` |
| RPG Sound Pack | artisticdude | <https://opengameart.org/content/rpg-sound-pack> | CC0 1.0 | `chainmail1.wav`, `swing.wav` |
| 20 Sword Sound Effects (Attacks and Clashes) | StarNinjas | <https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes> | CC0 1.0 | `sword.3.ogg`, `sword.4.ogg`, `sword.7.ogg`, `sword.8.ogg`, `sword_clash.1.ogg`, `sword_clash.3.ogg`, `sword_clash.5.ogg`, `sword_clash.8.ogg` |
| 80 CC0 RPG SFX | rubberduck | <https://opengameart.org/content/80-cc0-rpg-sfx> | CC0 1.0 | `chain_01.ogg`, `chain_02.ogg`, `chain_03.ogg` |
| 100 CC0 SFX #2 | rubberduck | <https://opengameart.org/content/100-cc0-sfx-2> | CC0 1.0 | `sfx100v2_air_01.ogg`, `sfx100v2_air_02.ogg`, `sfx100v2_loop_ambient_03.ogg` |
| 100 CC0 SFX | rubberduck | <https://opengameart.org/content/100-cc0-sfx> | CC0 1.0 | `bell_01.ogg`, `bell_02.ogg`, `glass_03.ogg`, `gong_01.ogg`, `gong_02.ogg`, `spring_01.ogg`, `spring_04.ogg`, `spring_07.ogg`, `spring_08.ogg`, `spring_09.ogg` |
| 100 CC0 metal and wood SFX | rubberduck | <https://opengameart.org/content/100-cc0-metal-and-wood-sfx> | CC0 1.0 | `metal_falling_01.ogg`, `metal_falling_02.ogg`, `metal_hit_03.ogg`, `metal_open_01.ogg`, `metal_slam_01.ogg`, `metal_spring_01.ogg` |
| Mechanical Sounds | BMacZero | <https://opengameart.org/content/mechanical-sounds> | CC0 1.0 | `clank1.wav`, `lightclunk1.wav`, `rattle1.wav` |
| Ticking clock. | bart | <https://opengameart.org/content/ticking-clock> | CC0 1.0 | `ticking clock - tick1.wav`, `ticking clock - tick2.wav`, `ticking clock - tick3.wav`, `ticking clock - tick4.wav`, `ticking_clock.wav` |
| Steam release sounds | bart | <https://opengameart.org/content/steam-release-sounds> | CC0 1.0 | `steam hisses - Marker #2.wav`, `steam hisses - Marker #4.wav` |
| Steam boiler sound loop | bart | <https://opengameart.org/content/steam-boiler-sound-loop> | CC0 1.0 | `generator_loop.wav` |
| Fire Crackling | AntumDeluge | <https://opengameart.org/content/fire-crackling> | CC0 1.0 | `fire-1_0.ogg` |
| Fireplace Sound loop | PagDev | <https://opengameart.org/content/fireplace-sound-loop> | CC0 1.0 | `fire.wav` |
| Basic Sound Effects | n4 | <https://opengameart.org/content/basic-sound-effects> | CC0 1.0 | `bell3_0.mp3`, `vibrophone1_0.mp3` |

### Som por som (arquivo do jogo ← amostras)

Cada som é uma montagem; "← amostras" lista só o que é gravação real. Camadas feitas por código (a catraca que acelera no ritmo da regra de perigo, o brilho "ciano" da esquiva, reverb, o corte e o ajuste de altura) não são de terceiros.

| Arquivo | Amostras reais (pacote: arquivo) |
|---|---|
| `amb/amb_elevador_subida_loop.ogg` | 100 CC0 SFX #2: `sfx100v2_air_02.ogg`; 80 CC0 RPG SFX: `chain_02.ogg`; Steam boiler sound loop: `generator_loop.wav`; Mechanical Sounds: `lightclunk1.wav`; Impact Sounds 1.0: `impactMetal_light_000.ogg` |
| `amb/amb_relogio_tiquetaque_loop.ogg` | Ticking clock.: `ticking_clock.wav` |
| `amb/amb_salao_base_loop.ogg` | 100 CC0 SFX #2: `sfx100v2_loop_ambient_03.ogg`; 80 CC0 RPG SFX: `chain_01.ogg`; 80 CC0 RPG SFX: `chain_03.ogg`; Mechanical Sounds: `clank1.wav`; RPG Audio: `creak1.ogg`; RPG Audio: `creak2.ogg`; Steam boiler sound loop: `generator_loop.wav`; Impact Sounds 1.0: `impactMetal_heavy_000.ogg`; 100 CC0 metal and wood SFX: `metal_falling_01.ogg`; 100 CC0 SFX: `spring_01.ogg` |
| `amb/amb_salao_braseiro_loop.ogg` | Fire Crackling: `fire-1_0.ogg` |
| `amb/amb_salao_engrenagem_loop.ogg` | Mechanical Sounds: `clank1.wav`; Steam boiler sound loop: `generator_loop.wav`; 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_09.ogg` |
| `amb/amb_salao_guincho_loop.ogg` | 80 CC0 RPG SFX: `chain_01.ogg`; 80 CC0 RPG SFX: `chain_03.ogg`; RPG Audio: `creak1.ogg`; RPG Audio: `creak2.ogg`; Mechanical Sounds: `lightclunk1.wav`; RPG Audio: `metalClick.ogg` |
| `amb/amb_salao_lanterna_loop.ogg` | Fireplace Sound loop: `fire.wav` |
| `sfx/sfx_atirador_anuncio.wav` | Mechanical Sounds: `lightclunk1.wav`; RPG Audio: `metalClick.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Ticking clock.: `ticking clock - tick3.wav`; Ticking clock.: `ticking clock - tick4.wav`; Impact Sounds 1.0: `impactTin_medium_000.ogg` |
| `sfx/sfx_atirador_morte.wav` | 100 CC0 SFX: `bell_01.ogg`; 100 CC0 SFX: `glass_03.ogg`; Impact Sounds 1.0: `impactGlass_medium_001.ogg`; 100 CC0 metal and wood SFX: `metal_falling_01.ogg` |
| `sfx/sfx_atirador_tiro.wav` | 100 CC0 metal and wood SFX: `metal_hit_03.ogg`; 100 CC0 SFX: `spring_08.ogg`; Swishes Sound Pack: `swish-12.wav`; Impact Sounds 1.0: `impactTin_medium_001.ogg` |
| `sfx/sfx_cordacurta_anuncio.wav` | Steam boiler sound loop: `generator_loop.wav`; RPG Audio: `metalLatch.ogg`; 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_09.ogg` |
| `sfx/sfx_cordacurta_golpe.wav` | Mechanical Sounds: `clank1.wav`; 100 CC0 SFX: `spring_07.ogg`; Swishes Sound Pack: `swish-8.wav` |
| `sfx/sfx_cordacurta_morte.wav` | 80 CC0 RPG SFX: `chain_01.ogg`; Impact Sounds 1.0: `impactMetal_heavy_000.ogg`; 100 CC0 metal and wood SFX: `metal_falling_02.ogg`; Impact Sounds 1.0: `impactPlate_heavy_001.ogg`; 100 CC0 SFX: `spring_09.ogg` |
| `sfx/sfx_elevador_chegada.wav` | 100 CC0 SFX: `bell_02.ogg`; RPG Audio: `metalLatch.ogg`; 100 CC0 metal and wood SFX: `metal_slam_01.ogg`; Impact Sounds 1.0: `impactPlate_heavy_000.ogg` |
| `sfx/sfx_elevador_ligar.wav` | 100 CC0 SFX: `bell_02.ogg`; Steam boiler sound loop: `generator_loop.wav`; 100 CC0 metal and wood SFX: `metal_open_01.ogg`; Impact Sounds 1.0: `impactPlate_heavy_000.ogg` |
| `sfx/sfx_heroi_acerto_01.wav` | 20 Sword Sound Effects (Attacks and Clashes): `sword_clash.5.ogg`; Impact Sounds 1.0: `impactMetal_medium_000.ogg`; Impact Sounds 1.0: `impactPlate_light_000.ogg` |
| `sfx/sfx_heroi_acerto_02.wav` | 20 Sword Sound Effects (Attacks and Clashes): `sword_clash.3.ogg`; Impact Sounds 1.0: `impactMetal_light_001.ogg`; Impact Sounds 1.0: `impactPlate_medium_000.ogg` |
| `sfx/sfx_heroi_acerto_03.wav` | 20 Sword Sound Effects (Attacks and Clashes): `sword_clash.8.ogg`; Impact Sounds 1.0: `impactMetal_medium_001.ogg`; Impact Sounds 1.0: `impactPlate_light_001.ogg` |
| `sfx/sfx_heroi_acerto_pesado.wav` | 20 Sword Sound Effects (Attacks and Clashes): `sword_clash.1.ogg`; Impact Sounds 1.0: `impactBell_heavy_002.ogg`; Impact Sounds 1.0: `impactMetal_heavy_001.ogg`; Impact Sounds 1.0: `impactPlate_heavy_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_000.ogg` |
| `sfx/sfx_heroi_badalada.wav` | 100 CC0 SFX #2: `sfx100v2_air_01.ogg`; Basic Sound Effects: `bell3_0.mp3`; 100 CC0 SFX: `gong_01.ogg`; Impact Sounds 1.0: `impactBell_heavy_001.ogg`; Impact Sounds 1.0: `impactPlate_heavy_001.ogg` |
| `sfx/sfx_heroi_badalada_pronta.wav` | 100 CC0 SFX: `bell_02.ogg`; Ticking clock.: `ticking clock - tick1.wav` |
| `sfx/sfx_heroi_dano.wav` | RPG Sound Pack: `chainmail1.wav`; Impact Sounds 1.0: `impactMetal_light_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav` |
| `sfx/sfx_heroi_esquiva.wav` | RPG Audio: `cloth3.ogg`; Swishes Sound Pack: `swish-1.wav`; Swishes Sound Pack: `swish-7.wav` |
| `sfx/sfx_heroi_golpe_forte.wav` | RPG Sound Pack: `swing.wav`; Swishes Sound Pack: `swish-9.wav`; 20 Sword Sound Effects (Attacks and Clashes): `sword.8.ogg` |
| `sfx/sfx_heroi_golpe_leve_01.wav` | Swishes Sound Pack: `swish-4.wav`; 20 Sword Sound Effects (Attacks and Clashes): `sword.4.ogg` |
| `sfx/sfx_heroi_golpe_leve_02.wav` | Swishes Sound Pack: `swish-5.wav`; 20 Sword Sound Effects (Attacks and Clashes): `sword.3.ogg` |
| `sfx/sfx_heroi_golpe_leve_03.wav` | Swishes Sound Pack: `swish-6.wav`; 20 Sword Sound Effects (Attacks and Clashes): `sword.7.ogg` |
| `sfx/sfx_heroi_morte.wav` | Basic Sound Effects: `bell3_0.mp3`; 100 CC0 metal and wood SFX: `metal_falling_02.ogg`; 100 CC0 metal and wood SFX: `metal_spring_01.ogg`; Impact Sounds 1.0: `impactPlate_heavy_000.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Ticking clock.: `ticking clock - tick3.wav`; Ticking clock.: `ticking clock - tick4.wav` |
| `sfx/sfx_inimigo_anuncio_cancelado.wav` | 80 CC0 RPG SFX: `chain_02.ogg`; RPG Audio: `creak3.ogg`; Impact Sounds 1.0: `impactPlate_light_001.ogg`; 100 CC0 SFX: `spring_04.ogg` |
| `sfx/sfx_inimigo_surgimento.wav` | 100 CC0 SFX #2: `sfx100v2_air_01.ogg`; 100 CC0 SFX: `gong_02.ogg`; 100 CC0 metal and wood SFX: `metal_slam_01.ogg`; Impact Sounds 1.0: `impactPlate_heavy_001.ogg` |
| `sfx/sfx_salao_pendulo_balanco.wav` | 100 CC0 SFX #2: `sfx100v2_air_01.ogg`; RPG Audio: `creak1.ogg`; RPG Audio: `creak2.ogg` |
| `sfx/sfx_salao_vapor_ralo_01.wav` | Steam release sounds: `steam hisses - Marker #2.wav` |
| `sfx/sfx_salao_vapor_ralo_02.wav` | Steam release sounds: `steam hisses - Marker #4.wav` |
| `sfx/sfx_ui_carta_escolher.wav` | Interface Sounds: `click_003.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx/sfx_ui_carta_foco.wav` | Interface Sounds: `tick_002.ogg` |
| `sfx/sfx_ui_carta_naipe_eco.wav` | Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx/sfx_ui_carta_naipe_ferrugem.wav` | 100 CC0 SFX: `bell_01.ogg`; RPG Audio: `creak2.ogg`; Mechanical Sounds: `rattle1.wav` |
| `sfx/sfx_ui_carta_naipe_pausa.wav` | Interface Sounds: `glass_005.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Ticking clock.: `ticking clock - tick3.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx/sfx_ui_carta_naipe_pressa.wav` | 100 CC0 SFX: `bell_01.ogg`; Swishes Sound Pack: `swish-7.wav`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Ticking clock.: `ticking clock - tick3.wav`; Ticking clock.: `ticking clock - tick4.wav` |
| `sfx/sfx_ui_cartas_aparecem.wav` | RPG Audio: `bookFlip1.ogg`; RPG Audio: `bookFlip2.ogg`; RPG Audio: `bookFlip3.ogg`; Interface Sounds: `glass_003.ogg` |
| `sfx/sfx_ui_onda.wav` | Basic Sound Effects: `bell3_0.mp3`; Impact Sounds 1.0: `impactPlate_heavy_000.ogg` |
| `sfx/sfx_ui_vitoria.wav` | Basic Sound Effects: `bell3_0.mp3`; Basic Sound Effects: `vibrophone1_0.mp3` |

### O que continuou sintetizado (CC0, obra do projeto, `tools/audio/gerar_sons_salao.py`)

- `music/mus_luta_salao_*_loop.ogg` e `music/mus_subida_loop.ogg`: música provisória (o estilo é decisão do usuário e não achei faixa livre que combine; ver `design/direcao-de-audio.md`, seção 8).
- `amb/amb_atirador_projetil_loop.ogg`: zumbido de 0,5 s do projétil girando; nenhuma amostra livre serve para um laço tão curto.
- Dentro dos sons novos: a catraca e os tiques acelerando (a regra de perigo) são **amostras reais colocadas por código**; só o brilho das faíscas da esquiva e o reverb são sintéticos.

### Fontes avaliadas e não usadas

- **Sonniss GDC Game Audio Bundle 2026** (gdc.sonniss.com): grátis, sem conta, uso comercial e sem crédito, mas só vem em 5 zips que somam 7,47 GB, hospedados atrás de um bloqueio (Cloudflare) que impede baixar só uma parte por script; a licença (v2.0, 27/08/2026) **proíbe repassar os arquivos como efeitos sonoros a terceiros, mesmo editados** (um repositório público com os `.wav` violaria) e proíbe treino de IA. Como os pacotes CC0 acima cobriram o lote, não baixei. Se faltar algum som, é a próxima fonte; os arquivos nunca devem ir para um repositório público.
- **Freesound, Pixabay, Zapsplat, Epidemic Sound (Higgsfield)**: não usados (login, crédito obrigatório ou licença por vídeo), como combinado.
- **JC Sounds - Mechanical Pack Vol 1** (OpenGameArt): tem engrenagens e relógio melhores, mas é CC-BY 4.0 (exige crédito); não usado. Também não usei "Clock ticking" (christoph, CC-BY/CC-BY-SA), que baixei por engano na pesquisa e apaguei.


## ElevenLabs: sons de laço da engrenagem e do elevador (30/11/2026)

Aprovado pelo usuário com o cartão de confirmação: até 600 créditos para estes dois sons. Gerado pelo chefe, com o modelo Sound Effects v3, laço sem emenda ligado, 3 s e força do texto 0,5. Plano Starter da ElevenLabs, que permite uso comercial.

| Arquivo (production/qa/evidence/audio-elevenlabs/) | Pedido | Créditos |
|---|---|---|
| engrenagem_laco_a.mp3 | engrenagem grande de latão girando, dentes engrenando, catraca leve, zumbido de metal | 10 |
| engrenagem_laco_b.mp3 | o mesmo, segunda tentativa | 10 |
| elevador_laco_a.mp3 | elevador de grade de ferro subindo no poço, correntes, polias, estalos ritmados, ronco grave | 10 |
| elevador_laco_b.mp3 | o mesmo, segunda tentativa | 10 |

Total: 40 créditos, dos 600 liberados. O fluxo está na conta da ElevenLabs, "Torre das Horas - sons de laço (engrenagem e elevador)".

### Escolha e entrada no jogo (30/11/2026, [2] Diretor de Áudio)

Ninguém ouviu os arquivos: a escolha vem da forma de onda, do espectrograma e das medidas abaixo. Falta o ouvido humano (o chefe mostra ao usuário antes de ficar de vez).

| Som | Escolhido | Por quê | Descartado |
|---|---|---|---|
| Engrenagem (`amb/amb_salao_engrenagem_loop.ogg`, evento `amb_gear`) | **engrenagem_laco_b** | Cadência fixa de 7 dentes por segundo na volta toda, sem lacuna, e a emenda cai no meio do ritmo (degrau de 0,0009 contra 0,0043 do degrau típico). Um ambiente que fica por trás de tudo não pode lembrar o aviso de perigo. | **a**: 1,35 s de dentes que aceleram e depois 1,65 s só de zumbido; o "tique que acelera e para" é justamente a regra de perigo do jogo (um aviso falso a cada 3 s) |
| Elevador (`amb/amb_elevador_subida_loop.ogg`, evento `elevator_ascent`) | **elevador_laco_a** | Um só crescendo contínuo (estalos rítmicos, ronco) que culmina em cima da emenda e decai logo depois: a volta soa como o mesmo movimento, sem evento isolado. Estéreo mais aberto (correlação 0,27 contra 0,65). | **b**: uma pancada isolada de 0,35 s no começo, que se ouviria como "toc" a cada 3 s |

Verificação da emenda (arquivo decodificado, duas voltas): nenhum estalo na volta em nenhum dos quatro; o degrau na emenda é menor que o degrau típico de cada arquivo. Os mp3 já vieram a 44,1 kHz, 3,000 s exatos.

Processamento (`tools/audio/montar_elevenlabs.py`, igual para os dois, só neste laço):

- passa-altas em 30 Hz (o filtro roda em 2 voltas para a emenda continuar);
- compressor lento que dá a volta no laço (o ganho em volta da emenda é contínuo): achata a variação de volume, de 30 dB para uns 11 dB no elevador e quase nada na engrenagem;
- nível: o original vem uns 20 dB abaixo do resto do jogo (pico de −21 a −14 dBFS). Subi até RMS −20,6 dBFS na engrenagem e −18,5 no elevador, com limitador de antecipação de 2 ms (reduz no máximo 5,1 dB, só nos picos do elevador; engrenagem sem redução). Picos finais do OGG: −3,3 e −0,8 dBFS;
- engrenagem em mono (toca posicional), elevador em estéreo; OGG Vorbis q5, 44,1 kHz, 3,000 s, laço ligado.
- `volume_db` no manifesto: `amb_gear` −4 → −2 e `elevator_ascent` +4 → +6 (os novos ficam uns 2 e 3 dB mais baixos que os de catraca e caldeira; o elevador continua a única exceção acima de 0 dB, e fica no barramento Ambience de −12 dB).

Arquivos: as quatro tentativas ficam em `tools/audio/fontes/elevenlabs/`; a versão de catraca e caldeira do lote 1b ficou em `assets/audio/antigo/amb_lote1b/`. Prévia: `production/qa/evidence/audio-elevenlabs/previa.ogg` (subida + sala com 3 engrenagens) e `comparacao_antes_depois.ogg`.

Créditos de IA: engrenagem e elevador são áudio gerado por IA (ElevenLabs Sound Effects v3), não gravação. A licença de uso comercial vem do plano da conta (informada pelo chefe; não conferi os termos). Gerado por IA pode não ter proteção de direito autoral em alguns países, então ninguém deve contar com exclusividade sobre estes dois sons.

## Arte provisória guardada (30/11/2026)

Movidos de `assets/art/environment/` para `assets/art/concept/antigo/` (pasta com `.gdignore`: a Godot não importa nem exporta). Nada foi apagado e nenhum crédito novo foi gasto. Os autores e as ferramentas continuam registrados nos lotes acima. Saíram porque o jogo não usa mais, já que cada um tem peça final ou a sala fechada tirou a borda:
- `env_torre01_piso_tile_2464x1456_ph.png`
- `env_torre01_borda_tile_1024x256_ph.png`
- `env_torre01_borda_tile_1024x512.png`
- `env_torre01_parede_tile_1024x256_ph.png`
- `env_torre01_parede_tile_b_1536x256_ph.png`
- `env_torre01_lanterna_96x128_ph.png`
- `env_torre01_decal_engrenagem_128_ph.png`

Continuam no lugar, à espera da confirmação do [2] Diretor de Arte de que são repetidos: `env_torre01_parede_janela_alta_320x588.png` e `env_torre01_parede_pilastra_tile_84x978.png`. Os pisos laje, chapa e madeira e a passadeira entraram no Salão.

## Código de terceiros: tremor de tela do Whumpkit Lite (30/11/2026)

- **O quê:** o núcleo do tremor por trauma (somar trauma, tremor = trauma ao quadrado, queda linear e ruído suave com semente), adaptado de `addons/whumpkit_lite/whumpkit_shake_2d.gd`, para `src/gameplay/room_camera.gd` (`shake`, `add_trauma`, `_shake_sample`, `_shake_step`). A rotação e o componente de editor ficaram de fora. Da pausa no impacto (`whumpkit_hit_stop.gd`) veio só a ideia do teto de 0,4 s (`hitstop_max` em `combat_hero.json`); o código da nossa pausa continua o nosso.
- **Fonte:** Whumpkit Lite, https://github.com/pnscripts/godot-whumpkit-lite
- **Autor:** ПН СКРИПТС ЕООД (PN Scripts), 2026.
- **Licença:** MIT. O aviso completo está no topo de `room_camera.gd`.
- **Custo:** nenhum.

## Ferramentas de arte fora do jogo: Blender, Laigter e Material Maker (30/11/2026, [2] Artista Técnico)

Nenhum crédito gasto: os três são programas gratuitos, portáteis, em `E:\ferramentas` (instalados pelo chefe a pedido do usuário). Nada deles vai dentro do jogo; só o que eles geram.

| Ferramenta | Versão | Licença do programa | O que geramos com ela | De quem é o resultado |
|---|---|---|---|---|
| Blender | 5.2.5 LTS | GPL (v2 ou posterior) | quadros das engrenagens G, M e P (cor e normais), por `tools/blender/engrenagens.py`; ainda não estão no jogo (prévia em `production/qa/evidence/engrenagens-blender/`) | nosso: o que o Blender renderiza não é coberto pela GPL |
| Laigter | 1.14 | GPLv3 | mapas de normais do herói `assets/art/characters/char_heroi_*_n_256.png`, por `tools/normais/normais_personagem.py laigter` | nosso: o mapa gerado não é coberto pela GPL |
| Material Maker | 1.8 | MIT | nada: a exportação sem janela falhou (ver `production/FERRAMENTAS.md`) | — |

O script de modelagem (`tools/blender/engrenagens.py`) só usa a API Python do Blender e roda dentro dele; fica no repositório como ferramenta, fora do .exe do jogo.
