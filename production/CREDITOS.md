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

## Torre de 3 níveis — Higgsfield, teto de 48 créditos (30/11/2026, [2] Diretor de Arte)

Aprovação do usuário, repassada pelo chefe (mensagem LIBERADO): "comece a geracao de imagens para fazer os niveis"; teto de **48 créditos** no total, só imagens, só `gpt_image_2_6` (qualidade high, 2K, 2 créditos por imagem), no máximo 2 tentativas por imagem, plano em `production/higgsfield-plano-3-niveis.md`. Teto novo, não soma com o anterior. Saldo da conta antes de começar: **937,97**. Parar em 889,97.

| # | Data | Imagem | Tentativa | Créditos | Acumulado | Saldo da conta | Arquivo |
|---|---|---|---|---|---|---|---|
| A1 | 30/11/2026 | Quadro da Casa dos Pesos (N1), 16:9 opaco; referências: imagem-alvo do Salão + sala limpa do N1 | 1 | 2 | 2 | 935,97 (soma dos dois: 933,97 conferido) | `assets/art/concept/brutos-higgsfield/n1_sala_quadro_2688x1520.png` |
| A2 | 30/11/2026 | Quadro da Casa das Molas (N2), 16:9 opaco; referências: imagem-alvo do Salão + sala limpa do N2 | 1 | 2 | 4 | 933,97 (conferido com `balance`) | `assets/art/concept/brutos-higgsfield/n2_sala_quadro_2688x1520.png` |
| B1 | 30/11/2026 | Parede com vigas do N1, textura de frente que emenda dos lados (16:9 opaco); referências: quadro A1 + parede de hoje trocada de cor | 1 | 2 | 6 | 931,97 | `.../brutos-higgsfield/n1_parede_vigas_2688x1520.png` |
| B2 | 30/11/2026 | Peso grande de ferro do N1 (1:1, fundo transparente); referências: imagem-alvo + contrapeso de hoje | 1 | 2 | 8 | 929,97 | `.../n1_peso_grande_2048.png` |
| B3 | 30/11/2026 | Monte de corda com elos e gancho do N1 (1:1, fundo transparente); referências: imagem-alvo + guincho | 1 | 2 | 10 | 927,97 | `.../n1_monte_corda_2048.png` |
| B4 | 30/11/2026 | Folha de riscos de contagem em grupos de 5 e traços frescos soltos do N1 (16:9, fundo transparente); referência: sala limpa do N1 | 1 | 2 | 12 | 925,97 (conferido com `balance` depois dos quatro) | `.../n1_riscos_folha_2688x1520.png` |
| C1 | 30/11/2026 | Fornalha do N2 (1:1, fundo transparente); referências: imagem-alvo + quadro A2 + braseiro de hoje | 1 | 2 | 14 | 923,97 | `.../brutos-higgsfield/n2_fornalha_2048.png` |
| C2 | 30/11/2026 | Folha da forja do N2: bigorna, molde de sino, 2 sinos pequenos (1:1, fundo transparente); referências: imagem-alvo + quadro A2 | 1 | 2 | 16 | 921,97 | `.../n2_forja_folha_2048.png` |
| C3 | 30/11/2026 | Folha de decalques de piso do N2: placa de mola e grade de respiro, vistas de cima (1:1, fundo transparente); referências: imagem-alvo + chapa do piso | 1 | 2 | 18 | 919,97 | `.../n2_placa_respiro_folha_2048.png` |
| C4 | 30/11/2026 | Mola mestra remendada do N2, de frente (1:1, fundo transparente); referências: imagem-alvo + quadro A2 | 1 | 2 | 20 | 917,97 | `.../n2_mola_mestra_2048.png` |
| C5 | 30/11/2026 | Arena do ferreiro, decalque de piso redondo visto de cima (1:1, fundo transparente); referências: imagem-alvo + chapa do piso | 1 | 2 | 22 | 915,97 (conferido com `balance` depois dos cinco) | `.../n2_arena_ferreiro_piso_2048.png` |
| D1 | 30/11/2026 | Livro de horas num atril, páginas iguais sem texto, só linhas e um carimbo de relógio (1:1, fundo transparente); referência: imagem-alvo do Salão | 1 | 2 | 24 | 913,97 (conferido com `balance`) | `.../brutos-higgsfield/n3_livro_horas_2048.png` |

**Total gasto neste lote: 24 de 48 créditos (12 imagens × 2); saldo da conta 913,97** (937,97 − 24, conferido com `balance` depois de cada etapa). Nenhuma imagem foi repetida (todas passaram de primeira); nenhum preço saiu diferente de 2. Restam 24 do teto, sem uso. Brutos em `assets/art/concept/brutos-higgsfield/` (a pasta é ignorada pelo Godot). Acabamento de bancada, sem custo: `tools/niveis_novas.py` (recorte, alfa limpo, ajuste de luz/croma/matiz, emenda da parede, separação das folhas); peças acabadas em `production/qa/arte-qc/niveis/n1/novas/`, `n2/novas/` e `n3/novas/`, **ainda fora de `assets/art/environment/` (a entrada é aprovação do chefe)**. `arte_qc.py` em modo peça: 26 de 26 passam. Em modo `--nivel`: N1 16 de 16 passam; N2 7 de 9 passam (placa de mola e sino pequeno A ficam acima do croma/luz da faixa por serem peças de latão: a faixa mede pedra, e escurecer o latão deixaria a placa, que precisa ler como plataforma de lançamento, sem brilho); o livro de horas não cabe na faixa de cenário do Salão (papel e madeira), então vale o modo peça, com os claros do papel já cortados abaixo do marfim do herói. Texto, número e data: nenhum no arquivo; relógios do carimbo do livro sem numerais.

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

**FORA DO JOGO desde 01/12/2026** (decisão do chefe: os termos do plano grátis só permitem uso não comercial e o jam tem prêmio em dinheiro). Os arquivos estão em `assets/audio/antigo/amb_elevenlabs/` e as tentativas em `production/qa/evidence/audio-elevenlabs/` e `tools/audio/fontes/elevenlabs/`; a versão do jam usa os laços CC0 do lote 1b (ver o fim deste arquivo). O texto abaixo fica como registro do que foi gerado e gasto.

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

## Tripo AI (30/11/2026, chefe)

Conta do usuário ligada em 30/11/2026. Saldo: 0 créditos. Nenhuma geração feita. Cada geração será anotada aqui: data, o que foi, modelo, créditos e arquivo.

| Data | O que foi | Modelo | Créditos | Arquivo |
|---|---|---|---|---|

## Letras do jogo: Cinzel e Alegreya Sans (30/11/2026)

Fontes de licença livre, baixadas sem custo e sem conta (nenhum crédito gasto), pelo [2] Programador Líder, a pedido do chefe. Arquivos e `OFL.txt` em `assets/fonts/`; origem, conferência e uso em `production/FERRAMENTAS.md`, seção 14.

| Fonte | Autoria | Licença | Origem |
|---|---|---|---|
| Cinzel (variável, usado em peso 700) | Natanael Gama, © 2020 The Cinzel Project Authors | SIL Open Font License 1.1 | https://github.com/google/fonts, `ofl/cinzel/` (projeto original: https://github.com/NDISCOVER/Cinzel) |
| Alegreya Sans Regular e Bold | Juan Pablo del Peral, Huerta Tipográfica, © 2013 The Alegreya Sans Project Authors | SIL Open Font License 1.1 | https://github.com/google/fonts, `ofl/alegreyasans/` (projeto original: https://github.com/huertatipografica/Alegreya-Sans) |

Crédito para a tela de créditos do jogo: "Cinzel, de Natanael Gama, e Alegreya Sans, de Juan Pablo del Peral (Huerta Tipográfica), sob a SIL Open Font License 1.1."

## Capa do Vibe Jam — Higgsfield (01/12/2026, chefe)

Aprovação do usuário em 01/12/2026: "preciso que voce faça uma imagem do jogo com o nome dela e um titulo [...] pode fazer a geraçao com higghsfield coloque como prioridade 1". Depois de ver as capas montadas sem custo: "ficou horrivel a capa preciso de coisa mais bonita". Leitura do chefe: até 8 créditos para a capa, só `gpt_image_2_6`.

| # | Data | Imagem | Créditos | Saldo da conta | Arquivo |
|---|---|---|---|---|---|
| K1 | 01/12/2026 | Capa ilustrada 16:9, 2K, qualidade high, título TIMERUSH e a frase "A MEIA-NOITE NUNCA PASSOU."; referências: imagem-alvo do Salão, herói, folha do Corda-Curta | 2 | 911,97 | `assets/art/concept/brutos-higgsfield/jam_capa_C_gerada_relogio_lua_2688x1520.png` |
| K2 | 01/12/2026 | Segunda variação do mesmo pedido | 2 | 909,97 (conferido com `balance`) | `assets/art/concept/brutos-higgsfield/jam_capa_D_gerada_titulo_centro_2688x1520.png` |

**Total: 4 créditos; saldo 909,97.** Versões de 1280x720 em `production/release/vibejam-dev/capa/` (PNG de 1,8 MB e JPG de 0,4 MB; o limite do site é 3 MB). Conferido: título e frase sem erro de letra; sem treze, sem data, sem porta, sem luz do dia. Os algarismos de baixo do mostrador saem espelhados ou tortos, como num mostrador visto por dentro; não se leem em miniatura.

## Áudio: versão do jam, sons novos (01/12/2026, [2] Diretor de Áudio)

30 sons novos para o Vibe Jam (Hora Parada, Tique, o Vigia, sino de morte e do final, contador do dia, título), montados por código com **amostras reais CC0 1.0** (domínio público, uso comercial livre, crédito não obrigatório; o crédito abaixo é cortesia). **Nenhum autor novo**: todas as amostras vêm de pacotes e autores já creditados no lote 1b (Kenney, artisticdude, rubberduck, BMacZero, bart e n4); só entraram amostras novas desses pacotes (a lista acima marca com * as que já eram do lote 1b). Textos de licença e páginas de origem: `assets/audio/LICENCAS/`. Custo zero, nenhuma IA, nenhuma conta nova. Roteiro: `tools/audio/montar_jam.py`; medidas e amostras de cada arquivo: `tools/audio/relatorio_jam.json`.

### Pacotes (só as amostras usadas nestes 30 sons; as que já eram do lote 1b estão marcadas com *)

| Pacote | Autor | Link | Licença | Amostras |
|---|---|---|---|---|
| Impact Sounds 1.0 | Kenney | <https://kenney.nl/assets/impact-sounds> | CC0 1.0 | `impactBell_heavy_000.ogg`, `impactBell_heavy_001.ogg`*, `impactBell_heavy_003.ogg`, `impactGlass_heavy_000.ogg`, `impactGlass_heavy_001.ogg`, `impactGlass_heavy_004.ogg`, `impactMetal_heavy_000.ogg`*, `impactMetal_heavy_001.ogg`*, `impactMetal_light_001.ogg`*, `impactPlate_heavy_001.ogg`*, `impactPunch_heavy_000.ogg`*, `impactPunch_heavy_001.ogg`*, `impactTin_medium_000.ogg`*, `impactTin_medium_001.ogg`* |
| Interface Sounds | Kenney | <https://kenney.nl/assets/interface-sounds> | CC0 1.0 | `click_001.ogg`, `glass_001.ogg`, `glass_002.ogg`, `glass_003.ogg`*, `glass_004.ogg`, `glass_005.ogg`* |
| RPG Audio | Kenney | <https://kenney.nl/assets/rpg-audio> | CC0 1.0 | `creak1.ogg`*, `creak2.ogg`*, `creak3.ogg`*, `knifeSlice2.ogg`, `metalClick.ogg`*, `metalLatch.ogg`* |
| 100 CC0 metal and wood SFX | rubberduck | <https://opengameart.org/content/100-cc0-metal-and-wood-sfx> | CC0 1.0 | `metal_falling_01.ogg`*, `metal_hit_03.ogg`*, `metal_slam_01.ogg`*, `metal_spring_01.ogg`*, `wood_cracking_02.ogg`, `wood_cracking_03.ogg`, `wood_cracking_04.ogg` |
| 100 CC0 SFX | rubberduck | <https://opengameart.org/content/100-cc0-sfx> | CC0 1.0 | `gong_01.ogg`*, `gong_02.ogg`*, `spring_01.ogg`*, `spring_03.ogg`, `spring_09.ogg`* |
| 100 CC0 SFX #2 | rubberduck | <https://opengameart.org/content/100-cc0-sfx-2> | CC0 1.0 | `sfx100v2_air_02.ogg`*, `sfx100v2_glass_02.ogg`, `sfx100v2_glass_05.ogg` |
| Basic Sound Effects | n4 | <https://opengameart.org/content/basic-sound-effects> | CC0 1.0 | `bell3_0.mp3`*, `tom4_0.mp3`, `vibrophone1_0.mp3`* |
| Mechanical Sounds | BMacZero | <https://opengameart.org/content/mechanical-sounds> | CC0 1.0 | `lightclunk1.wav`*, `rattle1.wav`*, `squeakyclick1.wav` |
| Steam boiler sound loop | bart | <https://opengameart.org/content/steam-boiler-sound-loop> | CC0 1.0 | `generator_loop.wav`* |
| Swishes Sound Pack | artisticdude | <https://opengameart.org/content/swishes-sound-pack> | CC0 1.0 | `swish-1.wav`*, `swish-12.wav`* |
| Ticking clock. | bart | <https://opengameart.org/content/ticking-clock> | CC0 1.0 | `ticking clock - tick1.wav`*, `ticking clock - tick2.wav`*, `ticking clock - tick3.wav`*, `ticking clock - tick4.wav`* |

### Som por som (arquivo do jogo ← amostras)

Camadas feitas por código (a catraca que acelera no ritmo da regra de perigo, afinação dos sinos em Ré por reamostragem, reverb, filtros, corte) não são de terceiros.

| Arquivo (`assets/audio/sfx/`) | Amostras reais (pacote: arquivo) |
|---|---|
| `sfx_hora_parada_estalo.wav` | Impact Sounds 1.0: `impactGlass_heavy_000.ogg`; Impact Sounds 1.0: `impactGlass_heavy_004.ogg`; Interface Sounds: `glass_004.ogg`; Impact Sounds 1.0: `impactBell_heavy_001.ogg`; RPG Audio: `knifeSlice2.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg` |
| `sfx_hora_parada_estalo_pulso.wav` | Interface Sounds: `glass_005.ogg`; RPG Audio: `knifeSlice2.ogg`; 100 CC0 metal and wood SFX: `metal_spring_01.ogg` |
| `sfx_hora_parada_fim.wav` | 100 CC0 metal and wood SFX: `metal_spring_01.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav` |
| `sfx_hora_parada_ligar.wav` | Impact Sounds 1.0: `impactBell_heavy_003.ogg`; Impact Sounds 1.0: `impactMetal_heavy_001.ogg`; Impact Sounds 1.0: `impactPunch_heavy_000.ogg`; Ticking clock.: `ticking clock - tick4.wav` |
| `sfx_hora_parada_marca_01.wav` | Interface Sounds: `glass_003.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_hora_parada_marca_02.wav` | Interface Sounds: `glass_005.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_hora_parada_marca_03.wav` | Interface Sounds: `glass_002.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_hora_parada_negada.wav` | Mechanical Sounds: `lightclunk1.wav`; Impact Sounds 1.0: `impactTin_medium_000.ogg` |
| `sfx_hora_parada_pronta.wav` | RPG Audio: `metalLatch.ogg`; 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_09.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_tique_anuncio.wav` | RPG Audio: `metalClick.ogg`; Ticking clock.: `ticking clock - tick2.wav` |
| `sfx_tique_mordida.wav` | Mechanical Sounds: `squeakyclick1.wav`; Impact Sounds 1.0: `impactTin_medium_001.ogg` |
| `sfx_tique_morte_01.wav` | Interface Sounds: `glass_003.ogg`; 100 CC0 SFX: `spring_03.ogg` |
| `sfx_tique_morte_02.wav` | Interface Sounds: `glass_005.ogg`; 100 CC0 SFX: `spring_03.ogg` |
| `sfx_ui_clique.wav` | Interface Sounds: `click_001.ogg`; RPG Audio: `metalClick.ogg` |
| `sfx_ui_comecar.wav` | RPG Audio: `metalLatch.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_dia_contador.wav` | RPG Audio: `metalLatch.ogg`; 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_09.ogg` |
| `sfx_ui_sino_final.wav` | Basic Sound Effects: `bell3_0.mp3`; 100 CC0 SFX: `gong_01.ogg`; Impact Sounds 1.0: `impactBell_heavy_000.ogg` |
| `sfx_ui_sino_morte.wav` | Basic Sound Effects: `bell3_0.mp3`; Impact Sounds 1.0: `impactBell_heavy_001.ogg`; Ticking clock.: `ticking clock - tick1.wav` |
| `sfx_vigia_anel.wav` | 100 CC0 SFX #2: `sfx100v2_air_02.ogg`; Impact Sounds 1.0: `impactBell_heavy_003.ogg` |
| `sfx_vigia_anuncio_badalada.wav` | Impact Sounds 1.0: `impactBell_heavy_001.ogg`; RPG Audio: `metalLatch.ogg`; Ticking clock.: `ticking clock - tick3.wav` |
| `sfx_vigia_anuncio_estocada.wav` | RPG Audio: `metalClick.ogg`; Ticking clock.: `ticking clock - tick2.wav` |
| `sfx_vigia_anuncio_pendulo.wav` | RPG Audio: `creak2.ogg`; RPG Audio: `metalLatch.ogg`; Ticking clock.: `ticking clock - tick3.wav` |
| `sfx_vigia_anuncio_varredura.wav` | Steam boiler sound loop: `generator_loop.wav`; RPG Audio: `metalLatch.ogg`; Ticking clock.: `ticking clock - tick3.wav` |
| `sfx_vigia_badalada.wav` | 100 CC0 SFX: `gong_02.ogg`; Impact Sounds 1.0: `impactBell_heavy_000.ogg`; Impact Sounds 1.0: `impactBell_heavy_001.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg` |
| `sfx_vigia_entrada.wav` | 100 CC0 SFX: `gong_02.ogg`; Impact Sounds 1.0: `impactBell_heavy_001.ogg` |
| `sfx_vigia_fase2.wav` | 100 CC0 metal and wood SFX: `wood_cracking_02.ogg`; 100 CC0 metal and wood SFX: `wood_cracking_03.ogg`; 100 CC0 metal and wood SFX: `wood_cracking_04.ogg`; RPG Audio: `creak3.ogg`; Interface Sounds: `glass_001.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Mechanical Sounds: `rattle1.wav` |
| `sfx_vigia_golpe_estocada.wav` | RPG Audio: `knifeSlice2.ogg`; Impact Sounds 1.0: `impactMetal_light_001.ogg` |
| `sfx_vigia_golpe_pendulo.wav` | RPG Audio: `creak1.ogg`; Swishes Sound Pack: `swish-1.wav`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_vigia_golpe_varredura.wav` | 100 CC0 metal and wood SFX: `metal_hit_03.ogg`; Swishes Sound Pack: `swish-12.wav` |
| `sfx_vigia_queda.wav` | 100 CC0 SFX #2: `sfx100v2_glass_02.ogg`; 100 CC0 SFX #2: `sfx100v2_glass_05.ogg`; Impact Sounds 1.0: `impactGlass_heavy_000.ogg`; Impact Sounds 1.0: `impactGlass_heavy_001.ogg`; Interface Sounds: `glass_004.ogg`; Impact Sounds 1.0: `impactMetal_heavy_000.ogg`; 100 CC0 metal and wood SFX: `metal_falling_01.ogg`; 100 CC0 metal and wood SFX: `metal_slam_01.ogg`; Impact Sounds 1.0: `impactPlate_heavy_001.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Mechanical Sounds: `rattle1.wav` |

### Retirado da versão do jam: ElevenLabs

Decisão do chefe em 01/12/2026, depois de o [2] Release Manager ler os termos da ElevenLabs: no plano grátis o uso é só não comercial, e um jam com prêmio em dinheiro é zona cinzenta. Os dois laços gerados lá (engrenagem e elevador, seção acima) **saem da versão do jam**. Voltaram ao jogo os dois laços CC0 do lote 1b (catraca e mola reais, no `amb_salao_engrenagem_loop.ogg`; caldeira e trilhos reais, no `amb_elevador_subida_loop.ogg`; fontes na seção "Áudio: lote 1b"), e os da ElevenLabs foram para `assets/audio/antigo/amb_elevenlabs/` (nada foi apagado; a pasta `antigo/` não entra no pacote do jogo). Os 40 créditos gastos ficam registrados acima.

### Capa, segunda rodada (01/12/2026)

Pedido do usuário depois de ver a capa C: "a mao dele esta bugada" e "o relojoeiro tem que estar atras dele tipo um semi deus flutuando a frente do relogio". Dentro da leitura de até 8 créditos para a capa.

| # | Data | Imagem | Créditos | Saldo da conta | Arquivo |
|---|---|---|---|---|---|
| K3 | 01/12/2026 | Capa com o Relojoeiro de frente, segurando os ponteiros no XII; mãos do herói refeitas (punho fechado e cabo de espada visível); referências: capa D e herói | 2 | 907,97 | `assets/art/concept/brutos-higgsfield/jam_capa_E_gerada_relojoeiro_frente_2688x1520.png` |
| K4 | 01/12/2026 | Segunda variação: Relojoeiro de três quartos, chave de corda à mostra | 2 | 905,97 (conferido com `balance`) | `assets/art/concept/brutos-higgsfield/jam_capa_F_gerada_relojoeiro_chave_2688x1520.png` |

**Capa: 8 de 8 créditos; saldo 905,97.** Conferido com ampliação: mãos do herói e do Relojoeiro com cinco dedos; título e frase sem erro; sem XIII, sem porta. `arte_qc.py --tela --com-hud`: as duas passam.

### Capa, terceira rodada: teste no Seedream 5.5 (01/12/2026)

Pedido do usuário: "tenta fazer no seedream 5.5 para ver como fica, a espada tem que ser um pouco maior". Modelo `seedream_5_5`, 16:9, 2K, 1,5 crédito por imagem; referências: capa E e herói.

| # | Data | Imagem | Créditos | Saldo da conta | Arquivo |
|---|---|---|---|---|---|
| K5 | 01/12/2026 | Mesma cena da capa E, espada um pouco maior (lâmina dourada com ponta ciano) | 1,5 | 904,47 | `assets/art/concept/brutos-higgsfield/jam_capa_G_seedream_espada_maior_2720x1536.png` |
| K6 | 01/12/2026 | Mesma cena, espadão largo com cristal ciano grande | 1,5 | 902,97 (conferido com `balance`) | `assets/art/concept/brutos-higgsfield/jam_capa_H_seedream_espadao_2720x1536.png` |

**Capa: 11 créditos no total (8 no GPT Image, 3 no Seedream); saldo 902,97.** Conferido com ampliação: mãos certas, título e frase sem erro, sem XIII e sem porta. `arte_qc.py --tela --com-hud`: as duas passam.

### Capa, quarta rodada: edição por instrução no Seedream 5.5 (01/12/2026)

Pedido do usuário, sobre uma versão dele da capa F (`assets/art/concept/brutos-higgsfield/jam_capa_base_do_usuario_1376x768.png`): tirar a frase e deixar só o nome, Relojoeiro mais apresentável, sem a chave de corda, menos ruído; "melhorar aspectos mínimos sem recriar toda hora". Edição com a imagem como referência, `seedream_5_5`, 1,5 crédito por imagem.

| # | Data | Imagem | Créditos | Saldo da conta | Arquivo |
|---|---|---|---|---|---|
| K7 | 01/12/2026 | Edição: só o título, Relojoeiro de barba aparada e rosto limpo, sem chave, sem poeira dourada | 1,5 | 901,47 | `assets/art/concept/brutos-higgsfield/jam_capa_I_editada_so_titulo_2720x1536.png` |
| K8 | 01/12/2026 | Segunda variação da mesma edição (Relojoeiro um pouco maior) | 1,5 | 899,97 (conferido com `balance`) | `assets/art/concept/brutos-higgsfield/jam_capa_J_editada_so_titulo_relojoeiro_maior_2720x1536.png` |

**Capa: 14 créditos no total; saldo 899,97.** `arte_qc.py --tela --com-hud`: as duas passam por foto; a média de latão (4,4%, mínimo 6%) reprova, e o chefe aceita: essa média é a régua do passeio do Salão, e o latão caiu porque o usuário pediu para tirar a frase dourada e a poeira dourada.

### Capa, quinta rodada: letra e pose novas (01/12/2026)

Pedido do usuário: "mude a fonte da capa, mude a posiçao do boneco faça ele fazer outra pose". Edição por instrução no `seedream_5_5` sobre a capa I, 1,5 crédito por imagem.

| # | Data | Imagem | Créditos | Saldo da conta | Arquivo |
|---|---|---|---|---|---|
| K9 | 01/12/2026 | Letra dourada inclinada, de velocidade; herói no centro, saltando com a espada erguida | 1,5 | 898,47 | `assets/art/concept/brutos-higgsfield/jam_capa_K_letra_veloz_salto_2720x1536.png` |
| K10 | 01/12/2026 | Letra marfim clássica; herói de costas, à esquerda, apontando a espada para o Relojoeiro | 1,5 | 896,97 | `assets/art/concept/brutos-higgsfield/jam_capa_L_letra_marfim_desafio_2720x1536.png` |

**Capa: 17 créditos no total; saldo 896,97 (a conferir com `balance`).**

## Herói em 3D no Tripo: prova (01/12/2026, chefe)

Pedido do usuário em 01/12/2026: "vamos usar o tripo para mudar o personagem principal e fazer animaçao dele". Respostas dele na pergunta do chefe: visual = o herói da capa; limite = **prova de até 55 créditos do Tripo** (modelo, esqueleto e 1 movimento) mais até 4 créditos do Higgsfield para o desenho de frente; entra no jam só se estiver pronto até 08/12, senão o herói atual segue.

| # | Data | Serviço | O quê | Créditos | Arquivo ou id |
|---|---|---|---|---|---|
| T0 | 01/12/2026 | Higgsfield, `gpt_image_2_6`, 3:4, 2K, high | Desenho de frente do herói da capa, pose em A, sem espada | 2 (saldo 894,97) | `assets/art/concept/brutos-higgsfield/heroi_capa_frente_pose_A_1744x2336.png`; versão de fundo liso enviada ao Tripo: `assets/art/concept/tripo-heroi/heroi_capa_frente_fundo_liso_1744x2336.png` |
| T1 | 01/12/2026 | Tripo, imagem para modelo, HD v3.1, textura 2K, sem PBR | Modelo 3D do herói | 25 (tabela) | tarefa `01a22fdf-5587-7524-8d37-8729593008fb` |
| T2 | 01/12/2026 | Tripo, esqueleto (bípede, padrão do Tripo, 78 ossos) | Modelo com esqueleto | 20 (tabela) | tarefa `01a22fe1-e2ff-7a74-a38d-638695cc4369`; modelo `01a22fe2-2f9e-7cc5-ae99-5003219512ef`; `assets/art/concept/tripo-heroi/heroi_capa_esqueleto_tripo_v1_meshopt.glb` |
| T3 | 01/12/2026 | Tripo, movimento pronto `preset:biped:run` | Corrida, 1,25 s, 39 quadros | 10 (tabela) | tarefa `01a22fe2-e616-71df-9f87-a05983061352`; `assets/art/concept/tripo-heroi/heroi_capa_corrida_tripo_v1_clip.glb` |

Modelo T1: `01a22fe0-4e59-781b-8314-e031ca903659`, 148.512 triângulos, `assets/art/concept/tripo-heroi/heroi_capa_modelo_tripo_v1_meshopt.glb`.

**Prova do herói no Tripo: 55 de 55 créditos (pela tabela do Tripo; o saldo real só se lê na página dele) e 2 de 4 do Higgsfield. Limite esgotado: nada mais se gera sem novo sim do usuário.**

## Herói em 3D no Tripo: limite novo, bonecos em 3D (decisão de 01/12)

- Limite liberado pelo usuário em 01/12/2026: **até 130 créditos do Tripo, só para o herói** (modelo novo com proporção de jogo 25, esqueleto 20, até 8 animações a 10 cada).
- Gasto deste limite até agora: 0. A prova anterior (55) está fechada e não entra nesta conta.
- Inimigos e Vigia em 3D: sem limite liberado.

### 5 movimentos do herói no Tripo (01/12/2026, chefe)

Dentro do limite de 130 liberado pelo usuário em 01/12. Modelo com esqueleto `01a22fe2-2f9e-7cc5-ae99-5003219512ef`, movimentos prontos do Tripo, 10 créditos cada (valor de tabela).

| # | Movimento | Arquivo em `assets/art/concept/tripo-heroi/` | Duração | Créditos |
|---|---|---|---|---|
| T4 | idle | `heroi_capa_parado_idle_tripo_v1_clip.glb` | 15,33 s | 10 |
| T5 | slash | `heroi_capa_golpe_slash_tripo_v1_clip.glb` | 6,58 s | 10 |
| T6 | chop | `heroi_capa_golpe_chop_tripo_v1_clip.glb` | 6,58 s | 10 |
| T7 | fall | `heroi_capa_queda_fall_tripo_v1_clip.glb` | 3,00 s | 10 |
| T8 | dive | `heroi_capa_esquiva_dive_tripo_v1_clip.glb` | 2,71 s | 10 |

Gasto do limite de 130: **50**. Sobra: **80**. Total do Tripo no projeto: 105 (55 da prova + 50).

## Movimentos livres para o herói 3D (01/12/2026)

| Pacote | Autor | Origem | Licença | Uso |
|---|---|---|---|---|
| Universal Animation Library 2 (Standard) | Quaternius | <https://quaternius.itch.io/universal-animation-library-2> | CC0 1.0 (texto em `assets/art/concept/movimento-livre/quaternius-ual2/License.txt`) | Fonte dos golpes de espada do herói (Sword_Regular_A/B/C, combos), levados para o esqueleto do Tripo no Blender; os arquivos originais não entram no pacote do jogo (pasta com `.gdignore`). Baixado em 01/12/2026, versão gratuita, sem conta e sem pagamento. |
| KayKit : Adventurers Character Pack 1.0 (cavaleiro) | Kay Lousberg | <https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0> | CC0 1.0 (texto em `assets/art/concept/movimento-livre/kaykit-adventurers/LICENSE.txt`) | Fonte de golpes simples de espada para o herói (fatiada diagonal, horizontal, golpe de cima), levados para o esqueleto do Tripo no Blender; o arquivo original não entra no pacote do jogo. Baixado em 01/12/2026, sem conta e sem pagamento. |

### Mixamo, golpes do Mixamo baixados (01/12/2026, chefe)

| Item | Autor | Origem | Licença | Uso |
|---|---|---|---|---|
| 9 animações de espada (Stable Sword Inward/Outward Slash, Standing Melee Attack Horizontal/Backhand/Downward, Great Sword Slash Downward/Power, One Hand Sword Combo, Two Hand Sword Combo) | Adobe Mixamo (captura de movimento de atores) | <https://www.mixamo.com/>, conta Adobe do usuário | Uso livre de royalties em projetos pessoais e comerciais, incluindo jogos; crédito não exigido; não redistribuir os arquivos crus (FAQ oficial lida em 01/12/2026; trecho em `assets/art/concept/movimento-livre/mixamo/LEIA-mixamo.md`) | Fonte dos golpes realistas do herói, levados para o esqueleto dele no Blender; os FBX não entram no pacote do jogo nem devem ser publicados. Custo: 0. |

Recusado no mesmo dia: MoCap Online "T.C. Sword" grátis, porque a licença proíbe qualquer uso de IA com os dados (multa de 10.000 dólares).

## Herói v2 para origem 3D — Gemini nativo (01/12/2026, [2] Ilustrador Gemini)

| Data | Quem gerou | Ferramenta | Modelo | O quê | Arquivos | Créditos |
|---|---|---|---|---|---|---|
| 01/12/2026 | [2] Ilustrador Gemini | Geração nativa do Gemini (`image-generator` / `generate_image`) | `gemini-3.1-flash-image` (família Nano Banana, 3:4, 896×1200) | Herói v2 frente e costas em pose A aberta (4,5 cabeças) para modelagem/esqueleto 3D | `assets/art/concept/tripo-origem/heroi_v2_frente_gemini.png`, `assets/art/concept/tripo-origem/heroi_v2_costas_gemini.png` | 0 (assinatura Gemini, sem OpenBot nem Higgsfield) |
| 01/12/2026 | [2] Ilustrador Gemini | Geração nativa do Gemini (`image-generator` / `generate_image`) + ampliação simples 2× (Lanczos), ajuste de tinta `#0B0C16` e troca de bancada das luvas das costas para dorso liso da frente (`r1` com palmas arquivada em `tripo-origem/antigo/`) | `gemini-3.1-flash-image` (família Nano Banana, nativo 896×1200 → 1792×2400) | Herói v2b frente e costas com os 3 consertos do Diretor de Arte (~4,2 cabeças com espetos, rosto jovem 16–18 anos, enquadramento 89,2% altura × 87,0% largura, dorso das luvas à mostra e 5 dedos em ambas as vistas) | `assets/art/concept/tripo-origem/heroi_v2b_frente_gemini.png`, `assets/art/concept/tripo-origem/heroi_v2b_costas_gemini.png` | 0 (assinatura Gemini, sem OpenBot nem Higgsfield) |

## Ambiente em 3D, prova 1: texturas de relevo CC0 (01/12/2026, [2] Artista Técnico)

Fonte só de relevo e de mapa de normal das peças de cenário renderizadas no Blender (`design/ambiente-3d.md`): a cor das peças sai da rampa de 3 tons da paleta, não da foto. Baixadas em `assets/art/concept/ambiente-3d/fontes/` (pasta com `.gdignore`, fora do pacote), cada fonte na sua pasta; nenhum script que veio junto foi rodado. Licença conferida na página do site antes de baixar (01/12/2026). Sem conta, sem pagamento.

| Item | Autor | Origem | Licença | Arquivos usados | Uso |
|---|---|---|---|---|---|
| Dark Rock | Amal Kumar | <https://polyhaven.com/a/dark_rock> | CC0 1.0 (<https://polyhaven.com/license>: qualquer uso, inclusive comercial; sem atribuição obrigatória) | `dark_rock_nor_gl_1k.png`, `dark_rock_disp_1k.png` | relevo da pedra das lajes, da parede e do pilar |
| Dark Wood | Dario Barresi (bake), Dimitrios Savva (foto), Rico Cilliers (emenda) | <https://polyhaven.com/a/dark_wood> | CC0 1.0 (idem) | `dark_wood_nor_gl_1k.png`, `dark_wood_disp_1k.png` | veio das vigas e postes de carvalho |
| Green Metal Rust | Rob Tuytel | <https://polyhaven.com/a/green_metal_rust> | CC0 1.0 (idem) | `green_metal_rust_nor_gl_1k.png`, `green_metal_rust_disp_1k.png` | relevo do ferro (peso grande, grade do portão) |
| Rope 001 | ambientCG (o site não dá autor por peça) | <https://ambientcg.com/view?id=Rope001> | CC0 1.0 (<https://ambientcg.com/license>: copiar, modificar e distribuir, inclusive em jogo comercial, sem pedir permissão) | `Rope001_1K-PNG_NormalGL.png`, `_Displacement.png` (o zip original fica guardado na pasta) | trança da corda do monte de corda |

Modelos prontos (Kenney, Quaternius, KayKit; licenças CC0 conferidas em kenney.nl/support e quaternius.com/faq): não baixados nesta prova. As 6 peças são do kit da Casa dos Pesos (laje, parede com vigas, pilar, portão, peso grande, monte de corda) e foram modeladas no Blender por script (`production/qa/ambiente-3d/prova1/ferramentas/`).

## Herói v2 no Tripo (01/12/2026, chefe)

Dentro do limite de 130 créditos liberado pelo usuário em 01/12 só para o herói (sobravam 80). O usuário foi avisado do custo (25 do modelo e 20 do esqueleto) e respondeu "ok comece a fazer isso". O Diretor de Arte aprovou o desenho de frente v2b (do Ilustrador Gemini, sem custo). O desenho de costas não chegou; o modelo saiu só da frente, como o v1.

| # | Data | Ferramenta | O que | Créditos | Pedido |
|---|---|---|---|---|---|
| T9 | 01/12/2026 | Tripo, imagem para modelo, HD v3.1, textura 2K, sem PBR | Modelo 3D do herói v2 a partir de `assets/art/concept/tripo-origem/heroi_v2b_frente_gemini.png` | 25 (tabela) | chave `timerush-heroi-v2b-modelo-hd31-2k-20261201`; tarefa `01a23267-1ee0-7d19-8e8e-8df29590f71c` |

Gasto do limite de 130: **75**. Sobra: **55**. Total do Tripo no projeto: 130 (valores de tabela; o saldo real só se lê na página do Tripo). O esqueleto (20) só depois de eu olhar as costas do modelo.

Modelo T9: `01a23268-52dd-71a4-aeea-f91ec87ce3be`, 976.998 triângulos (o pedido saiu sem limite de faces; reduzir no Blender antes do render), textura 2048, `assets/art/concept/tripo-heroi/heroi_v2b_modelo_tripo_v1_meshopt.glb`. Costas conferidas pelo chefe antes do esqueleto: lisas, cinto sem engrenagem; cabelo com ciano e traço preto demais atrás e nos lados (consertar na textura, sem novo pedido).

| # | Data | Ferramenta | O que | Créditos | Pedido |
|---|---|---|---|---|---|
| T10 | 01/12/2026 | Tripo, esqueleto (bípede, padrão do Tripo) | Modelo v2 com esqueleto | 20 (tabela) | chave `timerush-heroi-v2b-esqueleto-biped-tripo-20261201`; tarefa `01a23269-c2e2-7623-8a7d-d37f1dd720af` |

Gasto do limite de 130: **95**. Sobra: **35**. Total do Tripo no projeto: 150 (valores de tabela).

Modelo T10: `01a2326a-bf97-7215-bceb-6a6af0a8232d`, 78 ossos com os mesmos nomes do v1, `assets/art/concept/tripo-heroi/heroi_v2b_esqueleto_tripo_v1_meshopt.glb` (sem esqueleto: `heroi_v2b_modelo_tripo_v1_meshopt.glb`).

## Ilustrações de cartas — Gemini nativo (01/12/2026, [2] Ilustrador Gemini)

| Data | Quem gerou | Ferramenta | Modelo | O quê | Arquivos | Créditos |
|---|---|---|---|---|---|---|
| 01/12/2026 | [2] Ilustrador Gemini | Geração nativa do Gemini (`image-generator` / `generate_image`) + espelho horizontal (luz cima-esquerda), margem de fundo `#0E152F` para zona segura, corte `392:256` em `1568×1024`, redução Lanczos `392×256` e montagem `480×720` | `gemini-3.1-flash-image` (família Nano Banana, 3:2, nativo `1264×848`) | Carta 1 de 5 do Lote 1: `eco_especial` (Badalada Dupla) — sino de latão com anel marfim e anel roxo `#9B6BFF` (cota bateu em HTTP 429 na 2ª carta; reset ~1h01m) | `assets/art/concept/carta_arte_eco_especial_grande_1568x1024.png`, `assets/art/ui/prova-cartas/ui_carta_arte_eco_especial_392x256.png`, `assets/art/ui/prova-cartas/prova_carta_montada_eco_especial_480x720.png` | 0 (assinatura Gemini, sem OpenBot nem Higgsfield) |

## Inimigos no Tripo (01/12/2026, chefe)

Liberação do usuário em 01/12/2026: Tripo sem limite para inimigos e armas (cenário não). Cada gasto fica nesta tabela. Valores de tabela; o saldo real só se lê na página do Tripo.

| # | Data | Serviço | Para quê | Créditos | Chave e tarefa |
|---|---|---|---|---|---|
| T11 | 01/12/2026 | Tripo, imagem para modelo, HD v3.1, textura 2K, sem PBR, limite de 150 mil faces | Corda-Curta, a partir de `assets/art/concept/tripo-inimigos/cordacurta_ref_recorte_2x.png` (recorte da referência do Ilustrador) | 25 (tabela) | chave `timerush-inimigo-cordacurta-modelo-v1-20261201`; tarefa `01a232fa-a27d-7274-9ebf-201e062aeb06`; modelo `01a232fb-7402-7120-98e0-e47e26763557` (148.154 triângulos) |
| T12 | 01/12/2026 | idem | Atirador, a partir de `assets/art/concept/tripo-inimigos/atirador_ref_recorte_2x.png` | 25 (tabela) | chave `timerush-inimigo-atirador-modelo-v1-20261201`; tarefa `01a232fa-aff6-7363-9816-edb77916d5d8`; modelo `01a232fb-ba50-78df-9d48-908361814036` (144.278 triângulos) |
| T13 | 01/12/2026 | Tripo, esqueleto (bípede, padrão do Tripo) | Corda-Curta com esqueleto (78 ossos) | 20 (tabela) | chave `timerush-inimigo-cordacurta-rig-v1-20261201`; tarefa `01a232fd-4967-7781-8580-b9ec38f123e7`; modelo `01a232fd-a1c3-73d0-a052-e49425f1524d` |
| T14 | 01/12/2026 | idem | Atirador com esqueleto (78 ossos) | 20 (tabela) | chave `timerush-inimigo-atirador-rig-v1-20261201`; tarefa `01a232fd-4b51-7c5e-817a-da799e7d5c2d`; modelo `01a232fd-9748-7974-8238-17b6cac6ad75` |

Gasto com inimigos: **90**. Total do Tripo no projeto: **240** (150 do herói e da prova + 90). Arquivos em `assets/art/concept/tripo-inimigos/` (fora do pacote do jogo).

## Armas no Tripo (01/12/2026, chefe)

| # | Data | Serviço | Para quê | Créditos | Chave e tarefa |
|---|---|---|---|---|---|
| T15 | 01/12/2026 | Tripo, texto para modelo, HD v3.1, textura 2K, sem PBR, limite de 30 mil faces | Espada do herói (candidata; o herói do jogo já tem a espada do atlas) | 25 (tabela) | chave `timerush-arma-espada-heroi-v1-20261201`; tarefa `01a23303-bbb2-71a9-bd4d-13cfdbc15a83`; modelo `01a23304-5144-7ec7-a3a9-f3359d31baba` (28.678 triângulos) |
| T16 | 01/12/2026 | idem, limite de 20 mil faces | Ponteiro de Besta, o tiro do Atirador | 25 (tabela) | chave `timerush-arma-ponteiro-atirador-v1-20261201`; tarefa `01a23303-c841-79ec-a6c0-f18ce56e29de`; modelo `01a23304-5bb4-7bca-bfca-945c226f667a` (19.616 triângulos) |

Gasto com armas: **50**. Total do Tripo no projeto: **290** (240 + 50). Arquivos: `assets/art/concept/tripo-inimigos/espada_heroi_modelo_tripo_v1_meshopt.glb` e `ponteiro_atirador_modelo_tripo_v1_meshopt.glb`; folhas em `production/qa/tripo-inimigos/modelos-2026-12-01/`. O ponteiro veio inclinado: alinhar o eixo no Blender antes de renderizar as 16 direções.

Segunda rodada das armas (01/12/2026, depois do visto do Diretor de Arte: espada refazer, ponteiro simplificar e clarear):

| # | Data | Serviço | Para quê | Créditos | Chave e tarefa |
|---|---|---|---|---|---|
| T17 | 01/12/2026 | Tripo, texto para modelo, HD v3.1, textura 2K, sem PBR, limite de 30 mil faces | Espada do herói v2, com o texto do Diretor de Arte (longa, fina, latão, sem pedra e sem ciano) | 25 (tabela) | chave `timerush-arma-espada-heroi-v2-20261201`; tarefa `01a2330a-2ad8-78f2-acb4-366c3ba6435b` |
| T18 | 01/12/2026 | idem, limite de 20 mil faces | Ponteiro de Besta v2, com o texto do Diretor de Arte (ferro mais claro, cauda lisa) | 25 (tabela) | chave `timerush-arma-ponteiro-atirador-v2-20261201`; tarefa `01a2330a-34d6-72f6-b1a9-88860a4583b8` |

Gasto com armas: **100**. Total do Tripo no projeto: **340**. As v1 estão em `assets/art/concept/tripo-inimigos/antigo/`.

Vigia e Tique por texto (01/12/2026, 17:28): os dois ilustradores estavam parados (Gemini no limite de uso; GPT com 15 pedidos na fila), então tentei o modelo direto por texto, em paralelo aos desenhos de origem.

| # | Data | Serviço | Para quê | Créditos | Chave e tarefa |
|---|---|---|---|---|---|
| T19 | 01/12/2026 | Tripo, texto para modelo, HD v3.1, textura 2K, sem PBR, limite de 150 mil faces | Vigia (chefe do nível 1), tentativa por texto | 25 (tabela) | chave `timerush-inimigo-vigia-modelo-texto-v1-20261201`; tarefa `01a2334a-e9d3-7ee8-8013-9e97063ad681` |
| T20 | 01/12/2026 | idem, limite de 80 mil faces | Tique (besouro), tentativa por texto | 25 (tabela) | chave `timerush-inimigo-tique-modelo-texto-v1-20261201`; tarefa `01a2334a-f6ec-742a-991f-be06b56fb928` |

Total do Tripo no projeto: **390** (340 + 50).

| T21 | 01/12/2026 | Tripo, texto para modelo, HD v3.1, textura 2K, sem PBR, limite de 150 mil faces | Vigia, 2ª tentativa por texto (pedido mais firme: corpo pesado, ombros largos) | 25 (tabela) | chave `timerush-inimigo-vigia-modelo-texto-v2-20261201`; tarefa `01a23350-ddf5-7055-997d-007a5a8c3531`; modelo `01a23352-103c-7819-a22c-dc276dd0fc8b` |

Resultado de T19 a T21 (01/12, 17:40): Tique (T20, modelo `01a2334b-a3a4-7b8e-b9fe-97e712a3324a`) virou candidato depois de ajuste no Blender (`production/qa/tripo-inimigos/ferramentas/ajusta_tique.py`); Vigia v1 (T19, modelo `01a2334b-a09a-73b6-835f-c5183f28ee6c`) descartado; Vigia v2 (T21) tem o corpo certo mas não segue o desenho pedido. Nenhum entrou no jogo; esperam o visto do Diretor de Arte.

Total do Tripo no projeto: **415** (390 + 25).

## Desenhos de origem 3D do Vigia — Gemini nativo (01/12/2026, [2] Ilustrador Gemini)

| Data | Quem gerou | Ferramenta | Modelo | O quê | Arquivos | Créditos |
|---|---|---|---|---|---|---|
| 01/12/2026 | [2] Ilustrador Gemini | Geração nativa do Gemini (`image-generator` / `generate_image`) + limpeza simétrica do peito, espelho horizontal das costas para consistência 3D, uniformização `#ECECEC`, tinta `#0B0C16` e ampliação Lanczos 2× alinhada (`0 px` de diferença) | `gemini-3.1-flash-image` (família Nano Banana, 3:4, nativo `896×1200` → `1792×2400`) | Vigia (guardião do nível 1), frente e costas em pose aberta para o Tripo (`arte_origem3d.py`: `2 desenhos, 0 com falha`) | `assets/art/concept/tripo-origem/vigia_frente_origem_gemini.png`, `assets/art/concept/tripo-origem/vigia_costas_origem_gemini.png` | 0 (assinatura Gemini, sem OpenBot nem Higgsfield) |

| T22 | 01/12/2026 | Tripo, multivista (frente + costas) para modelo, HD v3.1, textura 2K, sem PBR, limite de 150 mil faces | Vigia, a partir dos desenhos de origem do Ilustrador Gemini aprovados pelo Diretor de Arte (`assets/art/concept/tripo-origem/vigia_frente_origem_gemini.png`, `vigia_costas_origem_gemini.png`) | 25 (tabela) | chave `timerush-inimigo-vigia-modelo-multivista-v1-20261201`; tarefa `01a233f3-c876-753f-ade0-8855bfc43671`; modelo `01a233f4-eb9a-7b0d-97a6-ed38feed8006` |

Total do Tripo no projeto: **440** (415 + 25).


### Lote 12 ? her?i SE e NE
Seis brutos gerados pelo [2] Ilustrador com GPT Image nativo, uma tentativa por folha, sem cr?ditos OpenBot/Higgsfield: especial, dano e morte nas dire??es SE e NE. Arquivos em `assets/art/concept/brutos-ilustrador/`: `char_heroi_especial_se_r1.png`, `char_heroi_especial_ne_r1.png`, `char_heroi_dano_se_r1.png`, `char_heroi_dano_ne_r1.png`, `char_heroi_morte_se_r1.png`, `char_heroi_morte_ne_r1.png`. Brutos aguardam avalia??o e acabamento da dire??o de arte.


### Lote 13 ? pe?as do Corda-Curta
Tr?s folhas brutas geradas pelo [2] Ilustrador com GPT Image nativo, uma tentativa por folha, sem cr?ditos OpenBot/Higgsfield: `char_cordacurta_rig_corpo_r1.png`, `char_cordacurta_rig_bracogarra_r1.png`, `char_cordacurta_rig_bracinho_pes_r1.png`, em `assets/art/concept/brutos-ilustrador/`. Aguardam avalia??o e acabamento da dire??o de arte.


### Lote 14 ? pe?as do her?i SE
Tr?s folhas brutas geradas pelo [2] Ilustrador com GPT Image nativo, uma tentativa por folha, sem cr?ditos OpenBot/Higgsfield: `char_heroi_rig_corpo_r1.png`, `char_heroi_rig_bracos_r1.png`, `char_heroi_rig_pernas_r1.png`, em `assets/art/concept/brutos-ilustrador/`. Aguardam avalia??o e acabamento da dire??o de arte.


### TIMERUSH ? modelos Tique e Vigia
`ref_tique_1536x1024.png` e `ref_vigia_1536x1024.png`, em `assets/art/concept/brutos-ilustrador/`: gerados pelo [2] Ilustrador com GPT Image nativo, uma tentativa cada, sem cr?ditos OpenBot/Higgsfield. O Tique 2D foi interrompido ap?s aviso da dire??o; o modelo do Vigia aguarda parecer.


### TIMERUSH ? desenhos de origem dos inimigos
Quatro brutos em `assets/art/concept/tripo-origem/`, gerados pelo [2] Ilustrador com GPT Image nativo, uma tentativa cada, sem cr?ditos OpenBot/Higgsfield: `corda_curta_frente_proporcao_jogo_v1.png`, `tique_frente_proporcao_jogo_v1.png`, `atirador_frente_proporcao_jogo_v1.png`, `vigia_frente_proporcao_jogo_v1.png`. Aguardam avalia??o da dire??o de arte antes de qualquer uso.


### Her?i v2 ? candidatos de refer?ncia 3D
Tr?s candidatos gerados em 02/12/2026 com GPT Image nativo, 0 cr?ditos OpenBot/Higgsfield: `heroi_v2_frente_candidata1.png`, `heroi_v2_frente_candidata2.png`, `heroi_v2_costas_candidata1.png`, em `assets/art/concept/tripo-origem/`; n?o aprovados, aguardam corre??o.

Corre??o adicional GPT Image nativo, 0 cr?ditos: `heroi_v2_frente_candidata3.png`; candidata ainda sujeita ? confer?ncia.


### Tique origem 3D ? GPT Image
02/12/2026: duas imagens de refer?ncia GPT Image nativo, 0 cr?ditos OpenBot/Higgsfield, ampliadas 2? por Lanczos conforme pedido: `tique_frente_origem_gpt.png` e `tique_costas_origem_gpt.png` em `assets/art/concept/tripo-origem/`; aguardam parecer da dire??o.


### Cartas lote 2 GPT
`ui_carta_arte_eco_ataque_392x256.png`: GPT Image nativo, 02/12/2026, 0 cr?ditos OpenBot/Higgsfield; recorte e redu??o Lanczos para prova.

`ui_carta_arte_eco_ataque_r2_392x256.png`: segunda tentativa GPT Image, 0 cr?ditos; recorte e redu??o Lanczos.

Corda-Curta costas `corda_curta_costas_proporcao_jogo_v1.png`: GPT Image nativo, 02/12/2026, 0 cr?ditos; bruto preservado para avalia??o.

Seis cartas: `pressa_especial`, `eco_esquiva`, `pausa_esquiva`, `pausa_ataque`, `ferrugem_especial`, `ferrugem_esquiva`; GPT Image nativo, 02/12/2026, 0 cr?ditos; recorte e redu??o Lanczos para prova.

Segundas tentativas `pressa_especial_r2`, `eco_esquiva_r2`: GPT Image nativo, 0 cr?ditos; recorte e redu??o Lanczos para prova.

Instante Perfeito r2: `assets/art/ui/prova-cartas/lote-2-gpt-r2/ui_carta_arte_pausa_esquiva_392x256.png`, GPT Image nativo, 0 cr?ditos; recorte e redu??o Lanczos para prova.

02/12/2026 — Tique SE: cinco gerações GPT Image nativo (idle r1, andar r1, aviso r1 e r2, ataque r1); 0 créditos OpenBot/Higgsfield. Brutos em assets/art/concept/brutos-ilustrador/. Aviso r1 tem pata solta; r2 candidata. Aguardam visto e acabamento.

02/12/2026: quatro candidatas de corrida do herói, vistas S e L, r1 e r2, em assets/art/concept/brutos-ilustrador/char_heroi_corrida_{s,l}_r{1,2}.png; GPT Image nativo, 0 créditos OpenBot/Higgsfield; brutos aguardam visto, movimento e repetição de poses com ressalvas.

- 02/12/2026 — GPT Image nativo: char_tique_andar_se_r3.png, 1 geração, 0 créditos; candidata bruta, visto pendente.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_n_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_s_r3.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_l_r3.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_especial_se_r2.png, 0 créditos.

## Áudio: sons de carta e de inimigo (02/12/2026, [2] Diretor de Áudio)

39 sons (cartas do jam, tela de oferta, 7 cartas novas, 4 combos e 4 sons de inimigo), montados por código com **amostras reais CC0 1.0** (domínio público, uso comercial livre; crédito de cortesia). **Nenhum som gerado por IA**, nenhum serviço pago, nenhuma conta nova. Camadas feitas por código (afinação por reamostragem, filtros, reverb, corte, vibrato) não são de terceiros. Roteiros: `tools/audio/montar_cartas.py`, `montar_cartas2.py`, `montar_inimigos.py`; medidas e amostras de cada arquivo: `tools/audio/relatorio_cartas.json`, `relatorio_cartas2.json`, `relatorio_inimigos.json`. Textos de licença e páginas de origem: `assets/audio/LICENCAS/`.

### Pacotes usados

| Pacote | Autor | Link | Licença | Amostras |
|---|---|---|---|---|
| Impact Sounds 1.0 | Kenney | <https://kenney.nl/assets/impact-sounds> | CC0 1.0 | `impactBell_heavy_000.ogg`, `impactBell_heavy_001.ogg`, `impactBell_heavy_002.ogg`, `impactBell_heavy_003.ogg`, `impactGlass_heavy_001.ogg`, `impactGlass_light_001.ogg`, `impactMetal_light_000.ogg`, `impactMetal_light_001.ogg`, `impactMetal_medium_000.ogg`, `impactPunch_heavy_000.ogg`, `impactPunch_heavy_001.ogg` |
| Interface Sounds | Kenney | <https://kenney.nl/assets/interface-sounds> | CC0 1.0 | `click_003.ogg`, `glass_002.ogg`, `glass_003.ogg`, `glass_004.ogg`, `glass_005.ogg` |
| RPG Audio | Kenney | <https://kenney.nl/assets/rpg-audio> | CC0 1.0 | `bookFlip2.ogg`, `creak1.ogg`, `creak2.ogg`, `creak3.ogg`, `knifeSlice.ogg`, `knifeSlice2.ogg`, `metalClick.ogg`, `metalLatch.ogg` |
| 100 CC0 metal and wood SFX | rubberduck | <https://opengameart.org/content/100-cc0-metal-and-wood-sfx> | CC0 1.0 | `metal_hit_03.ogg`, `metal_slam_01.ogg`, `metal_spring_01.ogg` |
| 100 CC0 SFX | rubberduck | <https://opengameart.org/content/100-cc0-sfx> | CC0 1.0 | `spring_01.ogg`, `spring_07.ogg`, `spring_09.ogg` |
| 100 CC0 SFX #2 | rubberduck | <https://opengameart.org/content/100-cc0-sfx-2> | CC0 1.0 | `sfx100v2_glass_02.ogg` |
| 20 Sword Sound Effects (Attacks and Clashes) | StarNinjas | <https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes> | CC0 1.0 | `sword.3.ogg` |
| 80 CC0 RPG SFX | rubberduck | <https://opengameart.org/content/80-cc0-rpg-sfx> | CC0 1.0 | `chain_01.ogg`, `chain_02.ogg`, `stones_03.ogg` |
| Basic Sound Effects | n4 | <https://opengameart.org/content/basic-sound-effects> | CC0 1.0 | `bell3_0.mp3`, `vibrophone1_0.mp3` |
| Mechanical Sounds | BMacZero | <https://opengameart.org/content/mechanical-sounds> | CC0 1.0 | `rattle1.wav` |
| RPG Sound Pack | artisticdude | <https://opengameart.org/content/rpg-sound-pack> | CC0 1.0 | `chainmail1.wav` |
| Steam boiler sound loop | bart | <https://opengameart.org/content/steam-boiler-sound-loop> | CC0 1.0 | `generator_loop.wav` |
| Steam release sounds | bart | <https://opengameart.org/content/steam-release-sounds> | CC0 1.0 | `steam hisses - Marker #2.wav`, `steam hisses - Marker #4.wav` |
| Swishes Sound Pack | artisticdude | <https://opengameart.org/content/swishes-sound-pack> | CC0 1.0 | `swish-12.wav`, `swish-13.wav`, `swish-4.wav`, `swish-5.wav`, `swish-7.wav`, `swish-9.wav` |
| Ticking clock. | bart | <https://opengameart.org/content/ticking-clock> | CC0 1.0 | `ticking clock - tick1.wav`, `ticking clock - tick2.wav`, `ticking clock - tick3.wav` |

### Som por som (arquivo do jogo ← amostras)

| Arquivo (`assets/audio/sfx/`) | Amostras reais (pacote: arquivo) |
|---|---|
| `sfx_atirador_ponteiro_crava.wav` | Impact Sounds 1.0: `impactMetal_light_000.ogg`; Impact Sounds 1.0: `impactMetal_light_001.ogg`; 100 CC0 metal and wood SFX: `metal_hit_03.ogg`; 100 CC0 metal and wood SFX: `metal_spring_01.ogg`; 80 CC0 RPG SFX: `stones_03.ogg` |
| `sfx_carta_badalada_dupla_eco.wav` | Basic Sound Effects: `bell3_0.mp3`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_carta_badalada_muda_para.wav` | Interface Sounds: `glass_005.ogg`; Impact Sounds 1.0: `impactBell_heavy_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_000.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Ticking clock.: `ticking clock - tick3.wav` |
| `sfx_carta_badalada_muda_solta.wav` | Interface Sounds: `glass_003.ogg`; 100 CC0 metal and wood SFX: `metal_spring_01.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav` |
| `sfx_carta_badalada_oxidante_anel.wav` | Basic Sound Effects: `bell3_0.mp3`; RPG Audio: `creak2.ogg`; Impact Sounds 1.0: `impactMetal_light_000.ogg`; Mechanical Sounds: `rattle1.wav` |
| `sfx_carta_badalada_rapida_faisca_01.wav` | 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_07.ogg`; 100 CC0 SFX: `spring_09.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_carta_badalada_rapida_faisca_02.wav` | 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_07.ogg`; 100 CC0 SFX: `spring_09.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_carta_badalada_rapida_faisca_03.wav` | 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_07.ogg`; 100 CC0 SFX: `spring_09.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_carta_badalada_rapida_pronta.wav` | Impact Sounds 1.0: `impactGlass_light_001.ogg`; RPG Audio: `metalLatch.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_carta_golpe_arrastado_01.wav` | RPG Audio: `knifeSlice2.ogg`; Swishes Sound Pack: `swish-4.wav`; Ticking clock.: `ticking clock - tick1.wav` |
| `sfx_carta_golpe_arrastado_02.wav` | RPG Audio: `knifeSlice.ogg`; Swishes Sound Pack: `swish-4.wav`; Ticking clock.: `ticking clock - tick2.wav` |
| `sfx_carta_golpe_arrastado_trava.wav` | Impact Sounds 1.0: `impactBell_heavy_000.ogg`; RPG Audio: `knifeSlice2.ogg`; RPG Audio: `metalLatch.ogg`; Ticking clock.: `ticking clock - tick1.wav` |
| `sfx_carta_golpe_eco_fantasma.wav` | Impact Sounds 1.0: `impactBell_heavy_001.ogg`; Swishes Sound Pack: `swish-5.wav`; 20 Sword Sound Effects (Attacks and Clashes): `sword.3.ogg` |
| `sfx_carta_instante_perfeito.wav` | Impact Sounds 1.0: `impactBell_heavy_000.ogg`; RPG Audio: `metalLatch.ogg`; Swishes Sound Pack: `swish-13.wav`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav` |
| `sfx_carta_lamina_corroida_pega.wav` | 80 CC0 RPG SFX: `chain_01.ogg`; RPG Audio: `creak3.ogg`; Steam release sounds: `steam hisses - Marker #2.wav` |
| `sfx_carta_lamina_corroida_pulso_01.wav` | RPG Audio: `creak1.ogg`; Impact Sounds 1.0: `impactMetal_light_000.ogg`; Mechanical Sounds: `rattle1.wav` |
| `sfx_carta_lamina_corroida_pulso_02.wav` | RPG Audio: `creak2.ogg`; Impact Sounds 1.0: `impactMetal_light_000.ogg`; Mechanical Sounds: `rattle1.wav` |
| `sfx_carta_lamina_corroida_pulso_03.wav` | RPG Audio: `creak3.ogg`; Impact Sounds 1.0: `impactMetal_light_000.ogg`; Mechanical Sounds: `rattle1.wav` |
| `sfx_carta_mao_ligeira_fio_01.wav` | Impact Sounds 1.0: `impactMetal_light_001.ogg`; 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_09.ogg`; Swishes Sound Pack: `swish-7.wav` |
| `sfx_carta_mao_ligeira_fio_02.wav` | Impact Sounds 1.0: `impactMetal_light_000.ogg`; Swishes Sound Pack: `swish-9.wav` |
| `sfx_carta_passo_duplo_carga.wav` | RPG Audio: `metalLatch.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_carta_passo_duplo_segundo.wav` | Swishes Sound Pack: `swish-12.wav` |
| `sfx_carta_passo_eco_armar.wav` | Steam boiler sound loop: `generator_loop.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_carta_passo_eco_explode.wav` | 100 CC0 SFX #2: `sfx100v2_glass_02.ogg`; Impact Sounds 1.0: `impactBell_heavy_002.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg` |
| `sfx_carta_rastro_ferrugem_arrasto.wav` | 80 CC0 RPG SFX: `chain_02.ogg`; RPG Audio: `creak3.ogg`; Steam release sounds: `steam hisses - Marker #4.wav` |
| `sfx_carta_rastro_ferrugem_chiado.wav` | Mechanical Sounds: `rattle1.wav`; Steam release sounds: `steam hisses - Marker #2.wav` |
| `sfx_combo_estilhaco.wav` | Impact Sounds 1.0: `impactGlass_heavy_001.ogg`; Interface Sounds: `glass_004.ogg`; Impact Sounds 1.0: `impactMetal_medium_000.ogg`; Mechanical Sounds: `rattle1.wav` |
| `sfx_combo_friccao_pulso.wav` | 80 CC0 RPG SFX: `chain_01.ogg`; Impact Sounds 1.0: `impactMetal_light_000.ogg`; Mechanical Sounds: `rattle1.wav`; Ticking clock.: `ticking clock - tick3.wav` |
| `sfx_combo_pos_imagem_armar.wav` | Steam boiler sound loop: `generator_loop.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_combo_pos_imagem_golpe.wav` | RPG Audio: `knifeSlice.ogg`; Swishes Sound Pack: `swish-13.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_combo_tempo_guardado.wav` | RPG Audio: `metalClick.ogg`; 100 CC0 metal and wood SFX: `metal_spring_01.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_cordacurta_solta.wav` | RPG Audio: `creak1.ogg`; 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_09.ogg`; Steam release sounds: `steam hisses - Marker #2.wav` |
| `sfx_heroi_esquiva_certa.wav` | Interface Sounds: `glass_003.ogg`; Swishes Sound Pack: `swish-13.wav`; Ticking clock.: `ticking clock - tick1.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_carta_na_hora.wav` | Impact Sounds 1.0: `impactGlass_heavy_001.ogg`; Impact Sounds 1.0: `impactBell_heavy_000.ogg`; RPG Audio: `metalLatch.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_carta_sobe_nivel.wav` | Interface Sounds: `glass_002.ogg`; Impact Sounds 1.0: `impactBell_heavy_001.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_carta_troca.wav` | RPG Audio: `bookFlip2.ogg`; RPG Sound Pack: `chainmail1.wav`; Interface Sounds: `click_003.ogg` |
| `sfx_ui_vaga_acende_01.wav` | Interface Sounds: `glass_003.ogg`; RPG Audio: `metalClick.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_vaga_acende_02.wav` | Interface Sounds: `glass_003.ogg`; RPG Audio: `metalClick.ogg`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_vigia_estocada_crava.wav` | Impact Sounds 1.0: `impactBell_heavy_003.ogg`; 100 CC0 metal and wood SFX: `metal_slam_01.ogg`; Impact Sounds 1.0: `impactPunch_heavy_000.ogg` |



## Assets e animações livres baixados em 02/12/2026 (chefe, pedido do usuário)

Baixados sem conta, cada pacote em pasta própria em `E:\TIMERUSH-assets-livres\` (zip/rar original + `extraido/`); páginas de origem salvas em `E:\TIMERUSH-assets-livres\_paginas\`. Nada foi executado. Licença lida no arquivo do pacote ou na página. 0 créditos, 0 dinheiro.

| Pacote | Autor | Origem | Licença (onde li) | O que tem | Situação no jogo |
|---|---|---|---|---|---|
| Universal Animation Library 1 (Standard) | Quaternius | quaternius.itch.io/universal-animation-library | CC0 1.0 (`License.txt` do zip) | 43 animações 3D num esqueleto humanoide (GLB/FBX): `Sword_Attack`, `Sword_Idle`, `Roll`, `Jog_Fwd_Loop`, `Sprint_Loop`, `Idle_Loop`, `Hit_Chest`, `Hit_Head`, `Death01`, `Spell_Simple_*` e outras | Não está no jogo. Uso: movimento para as folhas-guia de pose do herói (Animador Técnico 3D) |
| Universal Animation Library 2 (Standard) | Quaternius | quaternius.itch.io/universal-animation-library-2 | CC0 1.0 (`License.txt` do zip) | 43 animações 3D: `Sword_Regular_A/B/C` (+`_Rec`), `Sword_Regular_Combo`, `Sword_Heavy_Combo`, `Sword_Dash`, `Sword_Block`, `Slide_*`, `Hit_Knockback`, `Melee_Hook`, `Zombie_Walk_Fwd_Loop` e outras | Não está no jogo. Uso: guias dos 3 golpes, da Badalada, da esquiva e do dano; guias do Vigia |
| 8 Directional Knight Character (pacotes grátis Basic, AdvCombat, ExMovement) | Hormelz | hormelz.itch.io/8-directional-knight | CC0 1.0 (página: "Asset license: Creative Commons Zero v1.0 Universal"; "No generative AI was used") | Cavaleiro 2D em 8 direções, 33 animações, quadro 256×256 (figura de ~41×79 px), PNG + JSON + GIF: Run, Walk, Strafe, Attack, ComboAttack, SpinAttack, Slide, Impact, Die, Idle… Sem espada na versão grátis | Não está no jogo. Uso: referência 2D de pose nas 8 direções; pequeno e de outro estilo, não serve de herói |
| PVFX Foundry 1.3.0 | nerijs / Pixel VFX Studio | nerijs.itch.io/pvfx-foundry | CC0 1.0 para `effects/**/sprite-sheet.png` e `manifest.json` (`LICENSE.txt` do zip; o software deles não vem no pacote) | 353 efeitos em pixel art feitos por programa (não é IA generativa segundo o `PROVENANCE.json`: renderizador próprio): cortes, impactos, poeira de passo, estados, avisos | 20 efeitos copiados para `assets/art/vfx/livres-candidatos/pvfx-foundry/` (pasta com `.gdignore`, fora do pacote). Não usados ainda; estilo pixel a decidir pelo Diretor de Arte |
| Particle Pack (80+ sprites) | Kenney | opengameart.org/content/particle-pack-80-sprites | CC0 1.0 (`License.txt` do zip) | 97 PNG 512×512 em tons de cinza (pintam por cor no jogo): slash, spark, smoke, dirt, trace, twirl, star, magic, flare, scorch | 31 copiados para `assets/art/vfx/livres-candidatos/kenney-particle-pack/` (com `.gdignore`). Não usados ainda |

Recusados: "FREE Isometric Halberd Warrior" (Engvee, itch.io) — a página só diz "free, commercial ok", sem licença CC0/MIT/CC BY escrita; "Animated Isometric Prototyping Hero" (Engvee) — uso não comercial; "Sword and Shield Warrior" (OpenGameArt) e arte do Flare — CC BY-SA (obriga a mesma licença); "Free VFX Asset Pack" (CodeManu) — licença diferente em duas páginas.
Roteiro de download: `E:\TIMERUSH-assets-livres-tools\itch_baixar.py`.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_s_r4.png, 0 créditos; correção das botas.

- 02/12/2026 — GPT Image nativo: char_heroi_especial_se_r3.png, 0 créditos; dois quadros de correção da pegada.

- 02/12/2026 — GPT Image nativo: char_tique_idle_se_r3.png, 1 geração com guia de pose e referências do Tique/Corda-Curta, 0 créditos; bruto 1536x1024, visto pendente.

- 02/12/2026 — GPT Image nativo: char_tique_andar_se_r3.png, nova candidata com guia de pose, 1 geração, 0 créditos; bruto 1536x1024. Candidata anterior preservada em antigo/tique_r3_sem_guia_2026-12-02/.

- 02/12/2026 — GPT Image nativo: char_heroi_idle_s_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_tique_aviso_se_r3_candidata1.png, 1 geração com guia, 0 créditos; chave cinza incorreta, preservada para comparação.

- 02/12/2026 — GPT Image nativo: char_heroi_idle_l_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_tique_ataque_se_r3.png, 1 geração com guia, 0 créditos; bruto 1536x1024, visto pendente.

- 02/12/2026 — GPT Image nativo: char_heroi_idle_n_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_tique_dano_se_r3.png, 1 geração com guia, 0 créditos; bruto 1536x1024, visto pendente.

- 02/12/2026 — GPT Image nativo: char_tique_morte_se_r3.png, 1 geração com guia, 0 créditos; bruto 1536x1024, visto pendente.

- 02/12/2026 — GPT Image nativo: char_heroi_idle_s_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_tique_aviso_se_r3.png, 2ª candidata com chave de latão corrigida, 1 geração, 0 créditos; bruto 1536x1024, visto pendente.

## Cartas do lote 1 — quatro ilustrações e folha de prova (02/12/2026, [2] Ilustrador Gemini)

Gerador nativo da assinatura Gemini, opção Imagens em modo Auto, família Nano Banana. A interface não identificou a versão exata do modelo por imagem. Quatorze saídas 2400×1792, quatro selecionadas. Custo de 0 créditos do OpenBot e 0 do Higgsfield. Os brutos e as variantes estão em `E:/TIMERUSH-rascunhos-2026-12-02/cartas-gemini/`.

| Carta | Variante | Arquivo grande em `assets/art/concept/` | Arte e montagem em `assets/art/ui/prova-cartas/` |
|---|---|---|---|
| Mão Ligeira | r3, reenquadrada | `carta_arte_pressa_ataque_grande_1568x1024.png` | `ui_carta_arte_pressa_ataque_392x256.png`, `prova_carta_montada_pressa_ataque_480x720.png` |
| Lâmina Corroída | r5, reenquadrada | `carta_arte_ferrugem_ataque_grande_1568x1024.png` | `ui_carta_arte_ferrugem_ataque_392x256.png`, `prova_carta_montada_ferrugem_ataque_480x720.png` |
| Badalada Muda | r2 | `carta_arte_pausa_especial_grande_1568x1024.png` | `ui_carta_arte_pausa_especial_392x256.png`, `prova_carta_montada_pausa_especial_480x720.png` |
| Passo Duplo | r4 | `carta_arte_pressa_esquiva_grande_1568x1024.png` | `ui_carta_arte_pressa_esquiva_392x256.png`, `prova_carta_montada_pressa_esquiva_480x720.png` |

Preparo com recorte, reescala Lanczos e fundo uniformizado em `#0E152F`. Montagens com a moldura, os ícones, fontes e textos do projeto. Folha `assets/art/ui/prova-cartas/prova_cartas_lote_1_2544x768.png` inclui a Badalada Dupla já registrada. Cinco artes aprovadas pelo `tools/arte_qc.py`, com montagem e miniaturas conferidas visualmente. As quatro novas aguardam o visto do Diretor de Arte.

- 02/12/2026 — GPT Image nativo: char_heroi_idle_l_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_tique_idle_se_r3.png, 2ª candidata de parado com poses mais distintas, 1 geração, 0 créditos; 1ª preservada em char_tique_idle_se_r3_candidata1.png.

- 02/12/2026 — GPT Image nativo: char_heroi_especial_se_r4.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_l_r4.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_n_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_se_r4.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_vigia_idle_se_r1.png, candidata de parado, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_ne_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_vigia_andar_se_r1.png, candidata de andar, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_vigia_golpe_a_se_r1.png, candidata de golpe A, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_heroi_corrida_s_r5.png, 0 créditos.

## Passo Duplo r2 — Gemini da assinatura (02/12/2026)

- Uma edição da arte anterior pelo Gemini, modo Imagens/Auto da família Nano Banana (versão exata não indicada), com referência `carta_arte_pressa_esquiva_grande_1568x1024.png`. Retirada do filete azul externo das botas, com variação no traço escuro gerado. Acabamento com recorte, reescala Lanczos, fundo uniformizado e ajuste de nitidez. Zero créditos do OpenBot e do Higgsfield.
- Original `assets/art/concept/carta_arte_pressa_esquiva_grande_r2_1568x1024.png`. Provas em `assets/art/ui/prova-cartas/`: `ui_carta_arte_pressa_esquiva_r2_392x256.png`, `prova_carta_montada_pressa_esquiva_r2_480x720.png` e `prova_cartas_lote_1_r2_2544x768.png`. `arte_qc.py` passou: Pressa 3,66%, outro naipe 0%, vermelho 0%, contraste em 98×64 de 47,3 e desvio 15,7. Visto da revisão pendente.


Corrida diagonal her?i: quatro tentativas GPT Image nativo, 0 cr?ditos: `char_heroi_corrida_se_r5.png`, `char_heroi_corrida_se_r6.png`, `char_heroi_corrida_ne_r5.png`, `char_heroi_corrida_ne_r6.png`. Brutos n?o aprovados; altern?ncia das pernas n?o comprovada e NE r6 troca a m?o da espada.

- 02/12/2026 — GPT Image nativo: char_vigia_andar_se_r2.png, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_vigia_idle_se_r2.png, 1 geração, 0 créditos; aguardando visto.

Visto de arte: Passo Duplo r2 aprovado pelo Diretor de Arte em 02/12/2026. O lote 1 fecha com cinco cartas aprovadas em arte. A versão anterior e sua folha foram arquivadas em `assets/art/ui/prova-cartas/antigo/`. O original anterior está em `assets/art/concept/antigo/`. A folha r2 é a referência vigente para revisão. A aprovação final do usuário e a conferência no jogo continuam pendentes.

- 02/12/2026 — GPT Image nativo: char_heroi_especial_se_r5.png, 0 créditos; candidata de recuperação.

- 02/12/2026 — GPT Image nativo: char_vigia_dano_se_r1.png, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_vigia_morte_se_r1.png, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque1_s_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_vigia_dano_q2_se_r2.png, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_vigia_aviso_se_r1.png, 1 geração, 0 créditos; aguardando visto.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque1_s_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque1_l_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque1_norte_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque1_norte_r2.png, 0 créditos, correção q4 e q5.

- 02/12/2026 — GPT Image nativo: char_heroi_idle_se_r3.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_idle_ne_r1.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque1_se_r3.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque1_ne_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque2_se_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque2_ne_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque3_se_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque2_se_r3.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_ataque3_ne_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_esquiva_se_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_esquiva_ne_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_especial_ne_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_especial_ne_r3.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_dano_se_r2.png, 0 créditos.

- 02/12/2026 — GPT Image nativo: char_heroi_dano_ne_r2.png, 0 créditos.

## Áudio: sons de carta e de inimigo (02/12/2026, [2] Diretor de Áudio)

18 arquivos (novos, de amostras já baixadas e creditadas acima; os sons de impacto novos (nome com v2) são camadas novas sobre o mesmo banco, os arquivos antigos continuam em assets/audio/sfx/ e não são mais usados pelo manifesto), montados por código com **amostras reais CC0 1.0** (domínio público, uso comercial livre; crédito de cortesia). **Nenhum som gerado por IA**, nenhum serviço pago, nenhuma conta nova. Camadas feitas por código (afinação por reamostragem, filtros, reverb, corte, vibrato) não são de terceiros. Roteiros: `tools/audio/montar_cartas.py`, `montar_cartas2.py`, `montar_inimigos.py`; medidas e amostras de cada arquivo: `tools/audio/relatorio_cartas.json`, `relatorio_cartas2.json`, `relatorio_inimigos.json`. Textos de licença e páginas de origem: `assets/audio/LICENCAS/`.

### Pacotes usados

| Pacote | Autor | Link | Licença | Amostras |
|---|---|---|---|---|
| Impact Sounds 1.0 | Kenney | <https://kenney.nl/assets/impact-sounds> | CC0 1.0 | `impactBell_heavy_000.ogg`, `impactBell_heavy_002.ogg`, `impactGlass_heavy_001.ogg`, `impactGlass_medium_001.ogg`, `impactMetal_heavy_000.ogg`, `impactMetal_heavy_001.ogg`, `impactMetal_light_000.ogg`, `impactMetal_light_001.ogg`, `impactMetal_medium_000.ogg`, `impactMetal_medium_001.ogg`, `impactPlate_heavy_000.ogg`, `impactPlate_heavy_001.ogg`, `impactPlate_light_000.ogg`, `impactPlate_light_001.ogg`, `impactPlate_medium_000.ogg`, `impactPunch_heavy_000.ogg`, `impactPunch_heavy_001.ogg` |
| Interface Sounds | Kenney | <https://kenney.nl/assets/interface-sounds> | CC0 1.0 | `click_001.ogg`, `click_003.ogg`, `glass_002.ogg`, `glass_003.ogg`, `glass_005.ogg` |
| RPG Audio | Kenney | <https://kenney.nl/assets/rpg-audio> | CC0 1.0 | `bookFlip1.ogg`, `bookFlip2.ogg`, `bookFlip3.ogg`, `metalLatch.ogg` |
| 100 CC0 metal and wood SFX | rubberduck | <https://opengameart.org/content/100-cc0-metal-and-wood-sfx> | CC0 1.0 | `metal_falling_01.ogg`, `metal_falling_02.ogg`, `metal_slam_01.ogg` |
| 100 CC0 SFX | rubberduck | <https://opengameart.org/content/100-cc0-sfx> | CC0 1.0 | `bell_01.ogg`, `glass_03.ogg`, `spring_01.ogg`, `spring_03.ogg`, `spring_09.ogg` |
| 100 CC0 SFX #2 | rubberduck | <https://opengameart.org/content/100-cc0-sfx-2> | CC0 1.0 | `sfx100v2_air_01.ogg`, `sfx100v2_air_02.ogg` |
| 20 Sword Sound Effects (Attacks and Clashes) | StarNinjas | <https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes> | CC0 1.0 | `sword.8.ogg`, `sword_clash.3.ogg`, `sword_clash.5.ogg`, `sword_clash.8.ogg` |
| 80 CC0 RPG SFX | rubberduck | <https://opengameart.org/content/80-cc0-rpg-sfx> | CC0 1.0 | `chain_01.ogg` |
| Basic Sound Effects | n4 | <https://opengameart.org/content/basic-sound-effects> | CC0 1.0 | `tom4_0.mp3`, `vibrophone1_0.mp3` |
| RPG Sound Pack | artisticdude | <https://opengameart.org/content/rpg-sound-pack> | CC0 1.0 | `chainmail1.wav`, `swing.wav` |
| Steam release sounds | bart | <https://opengameart.org/content/steam-release-sounds> | CC0 1.0 | `steam hisses - Marker #4.wav` |
| Swishes Sound Pack | artisticdude | <https://opengameart.org/content/swishes-sound-pack> | CC0 1.0 | `swish-13.wav`, `swish-9.wav` |
| Ticking clock. | bart | <https://opengameart.org/content/ticking-clock> | CC0 1.0 | `ticking clock - tick1.wav`, `ticking clock - tick2.wav` |

### Som por som (arquivo do jogo ← amostras)

| Arquivo (`assets/audio/sfx/`) | Amostras reais (pacote: arquivo) |
|---|---|
| `sfx_atirador_morte_v2.wav` | 100 CC0 SFX: `bell_01.ogg`; 100 CC0 SFX: `glass_03.ogg`; Impact Sounds 1.0: `impactGlass_medium_001.ogg`; 100 CC0 metal and wood SFX: `metal_falling_01.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_cordacurta_morte_v2.wav` | 80 CC0 RPG SFX: `chain_01.ogg`; Impact Sounds 1.0: `impactMetal_heavy_000.ogg`; 100 CC0 metal and wood SFX: `metal_falling_02.ogg`; Impact Sounds 1.0: `impactPlate_heavy_001.ogg`; Impact Sounds 1.0: `impactPunch_heavy_000.ogg`; 100 CC0 SFX: `spring_09.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_heroi_acerto_pesado_v2.wav` | Impact Sounds 1.0: `impactBell_heavy_002.ogg`; Impact Sounds 1.0: `impactMetal_heavy_001.ogg`; 100 CC0 metal and wood SFX: `metal_slam_01.ogg`; Impact Sounds 1.0: `impactPlate_heavy_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_000.ogg`; 20 Sword Sound Effects (Attacks and Clashes): `sword.8.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_heroi_acerto_v2_01.wav` | 20 Sword Sound Effects (Attacks and Clashes): `sword_clash.5.ogg`; Impact Sounds 1.0: `impactMetal_medium_000.ogg`; Impact Sounds 1.0: `impactPlate_light_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_heroi_acerto_v2_02.wav` | 20 Sword Sound Effects (Attacks and Clashes): `sword_clash.3.ogg`; Impact Sounds 1.0: `impactMetal_light_001.ogg`; Impact Sounds 1.0: `impactPlate_medium_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_heroi_acerto_v2_03.wav` | 20 Sword Sound Effects (Attacks and Clashes): `sword_clash.8.ogg`; Impact Sounds 1.0: `impactMetal_medium_001.ogg`; Impact Sounds 1.0: `impactPlate_light_001.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_heroi_dano_v2.wav` | RPG Sound Pack: `chainmail1.wav`; Impact Sounds 1.0: `impactMetal_light_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_000.ogg`; Impact Sounds 1.0: `impactPunch_heavy_001.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_heroi_golpe_forte_v2.wav` | RPG Sound Pack: `swing.wav`; Swishes Sound Pack: `swish-13.wav`; Swishes Sound Pack: `swish-9.wav`; 20 Sword Sound Effects (Attacks and Clashes): `sword.8.ogg` |
| `sfx_tique_morte_v2_01.wav` | Interface Sounds: `glass_003.ogg`; 100 CC0 SFX: `spring_03.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_tique_morte_v2_02.wav` | Interface Sounds: `glass_005.ogg`; 100 CC0 SFX: `spring_03.ogg`; Basic Sound Effects: `tom4_0.mp3` |
| `sfx_ui_carregado.wav` | RPG Audio: `metalLatch.ogg`; 100 CC0 SFX: `spring_01.ogg`; 100 CC0 SFX: `spring_09.ogg`; Ticking clock.: `ticking clock - tick1.wav`; Ticking clock.: `ticking clock - tick2.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_carta_aura.wav` | 100 CC0 SFX #2: `sfx100v2_air_01.ogg`; Impact Sounds 1.0: `impactGlass_heavy_001.ogg`; Impact Sounds 1.0: `impactBell_heavy_000.ogg`; Basic Sound Effects: `tom4_0.mp3`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_carta_luz.wav` | 100 CC0 SFX #2: `sfx100v2_air_02.ogg`; Interface Sounds: `glass_002.ogg`; Steam release sounds: `steam hisses - Marker #4.wav`; Basic Sound Effects: `vibrophone1_0.mp3` |
| `sfx_ui_carta_vira_01.wav` | RPG Audio: `bookFlip1.ogg`; Interface Sounds: `click_003.ogg` |
| `sfx_ui_carta_vira_02.wav` | RPG Audio: `bookFlip2.ogg`; Interface Sounds: `click_003.ogg` |
| `sfx_ui_carta_vira_03.wav` | RPG Audio: `bookFlip3.ogg`; Interface Sounds: `click_003.ogg` |
| `sfx_ui_menu_move_01.wav` | Interface Sounds: `click_001.ogg`; Ticking clock.: `ticking clock - tick1.wav` |
| `sfx_ui_menu_move_02.wav` | Interface Sounds: `click_001.ogg`; Ticking clock.: `ticking clock - tick2.wav` |

Nota: o laço `assets/audio/amb/amb_carregando_loop.ogg` (carregando) usa `ticking clock - tick1.wav` e `tick2.wav` (Ticking clock., bart) e `spring_01.ogg` e `spring_09.ogg` (100 CC0 SFX, rubberduck); como laço não entra no relatório de arquivos, essas amostras aparecem na linha de `sfx_ui_carregado.wav`, que foi montado logo depois no mesmo roteiro.


### Menu, carregamento e HUD ? brutos GPT
15 brutos gerados por GPT Image nativo, 0 cr?ditos OpenBot/Higgsfield, para avalia??o e acabamento: `ui_menu_fundo_ceu_2112x1188_r1.png`, `ui_menu_fundo_torre_2112x1188_r1.png`, `ui_menu_fundo_vigas_2112x1188_r1.png`, `ui_menu_fundo_frente_2112x1188_r1.png`, `ui_carga_mostrador_512_r1.png`, `ui_carga_ponteiro_minuto_512_r1.png`, `ui_carga_ponteiro_hora_512_r1.png`, `ui_carga_engrenagem_grande_384_r1.png`, `ui_carga_engrenagem_media_256_r1.png`, `ui_carga_engrenagem_pequena_160_r1.png`, `ui_hud_vida_moldura_480x56_r1.png`, `ui_hud_especial_moldura_320x32_r1.png`, `ui_hud_carga_cheia_32_r1.png`, `ui_hud_carga_vazia_32_r1.png`, `ui_hud_vaga_moldura_96_r1.png`, em `assets/art/concept/brutos-ilustrador/`.

C?u de menu r2: `ui_menu_fundo_ceu_2112x1188_r2.png`, GPT Image nativo, 0 cr?ditos; bruto 1536?1024 para acabamento.
