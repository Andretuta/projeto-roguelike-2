# Direção de áudio: Torre das Horas (primeira versão jogável)

Dono: [2] Diretor de Áudio · 30/11/2026 · rota leve.
Base: `design/game-brief.md`, `design/direcao-de-arte.md`, `design/combate-e-cartas.md`, `production/TIME.md`.
Estado: **proposta, ainda não aprovada pelo usuário.** Desde o lote 1b (30/11/2026) os efeitos e o ambiente são **amostras reais CC0** montadas por código; a música continua provisória e sintetizada. O estilo de áudio é decisão do usuário (`production/TIME.md`). Tudo o que está em `assets/audio/` é provisório, feito para o jogo deixar de ser mudo e para testar a mistura. Se o usuário escolher outro rumo, troca-se a receita e os arquivos são gerados de novo; os nomes e os eventos continuam.

## 1. Identidade sonora

**Frase-guia:** a torre é um relógio por dentro. Tudo soa a latão, mola, engrenagem e sino, num salão de pedra com eco.

- **O pulso é o tique-taque.** Um relógio da torre bate 1 vez por segundo (tique, taque). A música de luta é a 120 BPM, o dobro, então o relógio e a música nunca se atropelam. Quando a música de luta toca, o relógio do ambiente se cala, porque a música já carrega o tique-taque.
- **Materiais:** latão e bronze (sinos, golpes de metal), aço de mola (inimigos de corda), engrenagem (catraca, dentes), vapor e fogo (ralos, lanternas, braseiros), pedra (reverberação do salão). Nada de sintetizador moderno à vista, nada de voz.
- **Tonalidade:** Ré menor. A Badalada do herói é um sino em Ré; vencer a sala termina em Ré maior. A torre fala sempre na mesma tonalidade, então sinos de lugares diferentes soam como o mesmo relógio.
- **Herói = sino e brilho; inimigo = catraca e mola.** O herói soa limpo e afinado (sino, lâmina, brilho agudo do tempo). Os autômatos soam mecânicos e ásperos (catraca, mola que dispara, peça que cai).
- **Fora do lote 1:** voz, passos, sons de menu, Pêndulo, Cuco-Bomba, guardião, cartas agindo no combate.

Como isso serve à experiência (brief: "sentir o personagem ficar absurdo"; pergunta do teste: o combate com esquiva diverte?):
- **Combate legível:** cada perigo tem um som próprio que começa junto com a área vermelha e marca a trava (seção 3). Ouvir ajuda a esquivar.
- **Golpes com peso:** acerto em autômato é metal e baque grave; o golpe 3 e a Badalada têm camada pesada própria.
- **Tempo como tema:** relógio no ambiente, sinos na interface, brilho agudo (o "ciano" do som) na esquiva e nas cartas.

## 2. Mistura

Barramentos (nomes e números em `assets/data/audio_events.json`, bloco `buses`; o [2] Programador Líder monta o `default_bus_layout.tres`):

| Barramento | Volume | O que vai nele | Regra |
|---|---|---|---|
| Music | −10 dB | música | Abaixa uns 4 dB quando SFX toca (compressor com sidechain) |
| Ambience | −12 dB | ambiente, cenário, elevador | Também abaixa com SFX |
| SFX | 0 dB | herói, inimigos, impactos | Referência da mistura |
| Warnings | 0 dB | anúncios de golpe e aviso de surgimento | **Nunca** abaixa, nunca é filtrado. Vai para o SFX (não direto ao Master), para o compressor também abaixar a música durante um anúncio |
| UI | −4 dB | cartas, onda, vitória | Não é posicional |
| Master | 0 dB | tudo | Limitador no fim, teto de −1 dB |

Ordem de prioridade (o que tem de ser ouvido primeiro): 1) anúncio de golpe e dano no herói; 2) golpes e acertos do herói; 3) golpes e mortes de inimigos; 4) interface; 5) música; 6) ambiente.

- **Volume no arquivo:** efeitos curtos com pico em −1 dBFS; o nível certo vem de `volume_db` no manifesto, nunca do arquivo. Laços de ambiente entre −28 e −14 dBFS RMS; música em −16 dBFS RMS (soma das camadas).
- **Sem soma de volume:** `max_voices` e `cooldown_s` por evento; acertos no mesmo quadro tocam uma vez só, sorteando a variação. Golpes e acertos têm `pitch_jitter` de 3 a 6%; anúncios não têm, para não mudar o tempo.
- **Posição:** inimigos e cenário tocam no mundo (AudioStreamPlayer2D), com `max_distance_px` por evento. Inimigo fora da tela não ataca, então todo anúncio que importa está na tela. Herói, interface e música são fixos.
- **Cenário barato:** cada fonte de ambiente toca só nas N mais próximas da câmera (3 engrenagens, 2 guinchos, 4 lanternas, 3 braseiros).

## 3. O que avisa perigo

Regra única: **tique acelerando que termina num clique de trava = vai te machucar.**
- Todo anúncio começa junto com a área vermelha e dura exatamente o anúncio dos dados. O clique seco da trava cai no instante em que a direção trava; depois dele, a única saída é esquivar.
  - Corda-Curta: 0,6 s; catraca dando corda, a trava em 0,45 s; o golpe (mola soltando) em 0,6 s.
  - Atirador de Ponteiros: 0,8 s; ponteiro mirando, a trava em 0,6 s, depois um pisca-pisca agudo até o tiro em 0,8 s.
  - Cuco-Bomba (lote 2) já está no design como "tique-taque acelerando": mesma regra.
- Se `telegraph` ou `aim_lock` mudarem em `combat_enemies.json`, o som precisa ser refeito (o gerador tem os tempos no código): o Programador Líder avisa.
- Aviso de surgimento: sino ao contrário crescendo, com um baque em 0,8 s, quando o inimigo aparece.
- Onda nova: duas badaladas graves.
- Anúncio cancelado pelo golpe 3 ou pela Badalada: baque com mola frouxa, recompensa por ter cancelado.
- Som de perigo nunca usa o brilho agudo do tempo; som do herói nunca usa catraca acelerando. Assim os dois não se confundem.

## 4. Regra para o som do tempo nas cartas

1. **A carta muda o som da vaga, não troca o som.** O golpe continua soando como golpe; a carta acrescenta uma camada do naipe por cima, como a cor do naipe no efeito visual.
2. **Cada naipe tem uma assinatura**, já usada na escolha da carta (`sfx_ui_carta_naipe_*`):
   - **Pressa:** tiques acelerando e subindo de altura.
   - **Pausa:** o tique para; fica um brilho agudo suspenso. No jogo, inimigo Parado ou Lento faz a música e o ambiente ficarem abafados e um pouco mais graves (passa-baixa e pitch, em `time_effects`); os avisos (Warnings) **nunca** sofrem isso.
   - **Eco:** o mesmo som volta, mais baixo e mais escuro. O eco de golpe (cartas Golpe em Eco, Badalada Dupla, Passo em Eco) toca **o mesmo arquivo do golpe original** a −8 dB, com passa-baixa e 3% mais grave, no lugar e na hora do eco.
   - **Ferrugem:** chiado áspero e sino desafinado. Pulso de dano de Ferrugem: estalo curto e baixo, no máximo 1 por inimigo a cada 0,5 s.
3. **O tempo mora no agudo** (brilho de 2 a 7 kHz, sinos); os avisos moram no médio (catraca e clique de 1 a 3 kHz). As camadas das cartas ficam no barramento SFX, nunca no Warnings.
4. As camadas de carta no combate são do lote 2; hoje só existem as quatro assinaturas na escolha da carta.

## 5. Música

- **Luta (provisória):** `mus_luta_salao_*_loop.ogg`, 32 s, 120 BPM, Ré menor (Rém, Sib, Solm, Lá). Duas camadas do mesmo tamanho, que tocam juntas (`AudioStreamSynchronized`):
  - **base:** tique-taque, baixo pulsando, cordas, sino no começo de cada frase. Toca desde a entrada na sala.
  - **tensão:** bumbo de bigorna, caixa de metal, arpejo de cravo e a melodia na segunda metade. Entra quando a sentinela vê o herói ou a onda 2 começa.
  - Sala limpa: as duas somem em 1,5 s e entra o arpejo de sinos da vitória. Morte: corte em 0,3 s e entra o relógio perdendo corda.
- **Subida (provisória):** `mus_subida_loop.ogg`, 8 s, 120 BPM: um glissando que sobe sem fim (escala de Shepard), arpejo subindo e o tique-taque. A subida dura 5 s, ou 7 s na final; o laço cobre as duas sem emenda.
- **Por que fazer agora e não depois:** sem música não dá para acertar a mistura (o abaixamento, o volume dos avisos) nem sentir o ritmo da luta. As faixas são feitas por código e servem de guia de andamento e tonalidade. A música final não tem dono no time (`production/TIME.md`) e o estilo é decisão do usuário: veja a seção 8.

## 6. Lote 1 e 1b: lista, prioridade e fonte

Prioridade: **P1** liga primeiro (combate), **P2** logo depois (ambiente principal, elevador, cartas), **P3** acabamento do cenário.
**Fonte (lote 1b, em vigor):** amostras reais de licença **CC0**, de Kenney (Impact Sounds, RPG Audio, Interface Sounds) e do OpenGameArt (artisticdude, StarNinjas, rubberduck, BMacZero, bart, AntumDeluge, PagDev, n4). Cada som é uma montagem: a amostra real entra cortada, no volume e na altura certos (os sinos são afinados em Ré ou Lá), em camadas e com reverb de salão. O que a regra de perigo exige continua por código: **a catraca e os tiques acelerando são amostras reais postas no ritmo da regra, e o clique da trava (trinco real) cai em 0,45 s no Corda-Curta e em 0,60 s no Atirador**. Autor, link e licença de cada amostra, e quais amostras entram em cada arquivo: `production/CREDITOS.md`. Textos de licença e páginas de origem: `assets/audio/LICENCAS/`. Receita: `tools/audio/montar_lote1b.py`; amostras originais em `tools/audio/fontes/`. Nenhum serviço pago, nenhuma conta, nada de Higgsfield.
**Antes (lote 1):** o mesmo conjunto sintetizado por código (`tools/audio/gerar_sons_salao.py`), guardado em `assets/audio/antigo/` (a Godot ignora a pasta). Continuam sintetizados: a música e `amb_atirador_projetil_loop.ogg`.
Evento, barramento e volume de cada som: `assets/data/audio_events.json`. Os arquivos mantêm os nomes do lote 1.

| # | P | Som | Arquivo(s) | Receita (o que o código faz) |
|---|---|---|---|---|
| 1 | P1 | Golpes 1 e 2 do herói | `sfx/sfx_heroi_golpe_leve_01..03.wav` | sopro de ruído filtrado subindo + brilho de lâmina |
| 2 | P1 | Golpe 3 | `sfx/sfx_heroi_golpe_forte.wav` | sopro mais grave e longo, três camadas |
| 3 | P1 | Acerto em inimigo | `sfx/sfx_heroi_acerto_01..03.wav` | peça de metal batida + baque grave + estalo |
| 4 | P1 | Acerto pesado (golpe 3, Badalada) | `sfx/sfx_heroi_acerto_pesado.wav` | metal mais grave, baque longo, peças soltas |
| 5 | P1 | Esquiva | `sfx/sfx_heroi_esquiva.wav` | sopro curto + faíscas agudas subindo (o "ciano") |
| 6 | P1 | Dano no herói | `sfx/sfx_heroi_dano.wav` | baque surdo + relógio que pula |
| 7 | P1 | Morte do herói | `sfx/sfx_heroi_morte.wav` | tique-taque perdendo corda, mola solta, sino grave em Ré |
| 8 | P1 | Badalada | `sfx/sfx_heroi_badalada.wav` | sino grande em Ré + estrondo + onda descendo |
| 9 | P2 | Badalada pronta | `sfx/sfx_heroi_badalada_pronta.wav` | sininho agudo em Ré |
| 10 | P1 | Anúncio do Corda-Curta | `sfx/sfx_cordacurta_anuncio.wav` | catraca acelerando, trava em 0,45 s |
| 11 | P1 | Golpe do Corda-Curta | `sfx/sfx_cordacurta_golpe.wav` | mola que dispara + sopro |
| 12 | P1 | Morte do Corda-Curta | `sfx/sfx_cordacurta_morte.wav` | mola que arrebenta + peças quicando |
| 13 | P1 | Anúncio do Atirador | `sfx/sfx_atirador_anuncio.wav` | ponteiro mirando, trava em 0,6 s, pisca até 0,8 s |
| 14 | P1 | Tiro do Atirador | `sfx/sfx_atirador_tiro.wav` | estalo + zunido metálico descendo |
| 15 | P3 | Ponteiro voando | `amb/amb_atirador_projetil_loop.ogg` | zumbido girando, laço de 0,5 s |
| 16 | P1 | Morte do Atirador | `sfx/sfx_atirador_morte.wav` | vidro do mostrador trincando + carrilhão + ponteiros caindo |
| 17 | P2 | Aviso de surgimento | `sfx/sfx_inimigo_surgimento.wav` | sino ao contrário crescendo, baque em 0,8 s |
| 18 | P2 | Anúncio cancelado | `sfx/sfx_inimigo_anuncio_cancelado.wav` | baque + mola frouxa + engrenagem patinando |
| 19 | P2 | Ambiente do Salão | `amb/amb_salao_base_loop.ogg` | tom de pedra, máquinas grandes ao longe, rangidos distantes (estéreo, 20 s) |
| 20 | P2 | Relógio da torre | `amb/amb_relogio_tiquetaque_loop.ogg` | tique e taque, 1 por segundo |
| 21 | P3 | Engrenagens | `amb/amb_salao_engrenagem_loop.ogg` | ElevenLabs (IA): engrenagem de latão girando, 7 dentes por segundo, laço de 3 s (mono) |
| 22 | P3 | Guincho | `amb/amb_salao_guincho_loop.ogg` | lingueta a cada 0,5 s, rangido, corrente |
| 23 | P3 | Lanternas | `amb/amb_salao_lanterna_loop.ogg` | chama mansa |
| 24 | P3 | Braseiros | `amb/amb_salao_braseiro_loop.ogg` | fogo e estalos |
| 25 | P3 | Vapor nos ralos | `sfx/sfx_salao_vapor_ralo_01..02.wav` | jato de vapor com gorgolejo |
| 26 | P3 | Pêndulo no vão | `sfx/sfx_salao_pendulo_balanco.wav` | sopro grave de passagem + rangido no eixo |
| 27 | P2 | Elevador liga | `sfx/sfx_elevador_ligar.wav` | dois sinos + trava + motor arrancando |
| 28 | P2 | Subida do elevador | `amb/amb_elevador_subida_loop.ogg` | ElevenLabs (IA): elevador de grade subindo no poço, crescendo contínuo de estalos e ronco, laço de 3 s (estéreo) |
| 29 | P2 | Chegada | `sfx/sfx_elevador_chegada.wav` | freio, motor parando, baque, trava, sino |
| 30 | P2 | Cartas aparecem | `sfx/sfx_ui_cartas_aparecem.wav` | três cartas deslizando + brilho |
| 31 | P2 | Carta em foco | `sfx/sfx_ui_carta_foco.wav` | tique agudo |
| 32 | P1 | Carta escolhida | `sfx/sfx_ui_carta_escolher.wav` | clique + sino em Ré |
| 33 | P2 | Assinatura do naipe | `sfx/sfx_ui_carta_naipe_{pressa,pausa,eco,ferrugem}.wav` | seção 4 |
| 34 | P1 | Nova onda | `sfx/sfx_ui_onda.wav` | duas badaladas em Lá |
| 35 | P1 | Sala vencida | `sfx/sfx_ui_vitoria.wav` | arpejo de sinos em Ré menor que fecha em Ré maior |
| 36 | P1 | Música de luta | `music/mus_luta_salao_{base,tensao,completa}_loop.ogg` | seção 5 |
| 37 | P2 | Música de subida | `music/mus_subida_loop.ogg` | seção 5 |

São 37 sons em 47 arquivos (cerca de 7 MB). A coluna "Receita" abaixo descreve a ideia de cada som; no lote 1b a ideia é a mesma, feita com amostras reais. Os de ambiente e de música já estão com o laço marcado no import da Godot.

## 7. Formato (combinado com o [2] Programador Líder, 30/11/2026)

- Pastas: `assets/audio/sfx/` (curtos), `assets/audio/amb/` (laços de ambiente), `assets/audio/music/`.
- Efeito curto: WAV 44,1 kHz, 16 bits, mono, compressão QOA no import (padrão da Godot 4.7). Laço: OGG Vorbis 44,1 kHz (qualidade 5), mono quando é posicional, estéreo no ambiente geral e na música, `loop=true` no import.
- Nomes: `<categoria>_<contexto>_<nome>_<variante>`, minúsculas, sem acento.
- Eventos, barramentos, abaixamento e efeitos de tempo: `assets/data/audio_events.json`. Os sinais que ainda não existem estão na lista `new_signals`; o Programador Líder os cria ao ligar.
- Montar de novo (lote 1b, em vigor): `python tools/audio/montar_lote1b.py` (ou só uma parte: `hero`, `enemies`, `ambience`, `elevator`, `ui`). Usa as amostras de `tools/audio/fontes/`; mesmo resultado a cada vez. `tools/audio/relatorio_lote1b.json` guarda duração, pico, RMS e as amostras de cada arquivo.
- Laços da engrenagem e do elevador (ElevenLabs, em vigor): `python tools/audio/montar_elevenlabs.py` reaplica a escolha a partir de `tools/audio/fontes/elevenlabs/`. **Não rode** as partes `ambience` ou `elevator` do `montar_lote1b.py` depois disso: elas voltam para a catraca e a caldeira nestes dois arquivos (a versão antiga está em `assets/audio/antigo/amb_lote1b/`). Prévia: `python tools/audio/previa_elevenlabs.py`.
- Lote 1 sintetizado (música e laço do projétil): `python tools/audio/gerar_sons_salao.py music` (ou o arquivo todo, que também gera os efeitos sintetizados antigos; para não sobrescrever o lote 1b use `AUDIO_OUT=<outra pasta>`).

## 8. Provisório e o que falta

- **Para ouvir antes de ligar no jogo:** `production/qa/evidence/audio-lote1b/vitrine_todos_os_sons.ogg` (todos os sons em sequência; a ordem está em `vitrine_ordem.txt`) e `previa_luta_mixagem.ogg` (22 s de luta encenada com os volumes do manifesto). Os do lote 1 sintetizado seguem em `.../audio-lote1/`. Roteiro: `python tools/audio/previa_mixagem.py audio-lote1b`.
- **Ninguém ouviu ainda.** Escolhi as amostras pelo nome, pela duração e pelo espectrograma, sem ouvir; conferi picos, laços sem emenda, o instante das travas (0,45 s e 0,60 s) e a carga na Godot (47 de 47 carregam). O teste de ouvido é do usuário ou do chefe: me digam o que soa errado (um som por nome de arquivo) que eu troco a amostra.
- **Engrenagem e elevador (ElevenLabs):** não há gravação CC0 de engrenagem girando nem de elevador, então estes dois laços são áudio gerado por IA (ElevenLabs Sound Effects v3, aprovado pelo usuário; escolha e processamento em `production/CREDITOS.md`; prévia em `production/qa/evidence/audio-elevenlabs/`). Laços de só 3 s: se a repetição cansar nas salas longas, peço outra tentativa de 6 a 10 s ao chefe. Antes de ficarem de vez no jogo o chefe mostra ao usuário (regra do time para áudio de IA). A catraca e a caldeira do lote 1b seguem em `assets/audio/antigo/amb_lote1b/`. Os sinos são afinados em Ré ou Lá reamostrando a amostra, o que muda um pouco o timbre. Nem todo pacote diz se a amostra é gravação de campo ou síntese do autor (Kenney e n4 misturam as duas).
- **Peso do repositório:** `tools/audio/fontes/` tem 20 MB (a lareira de 10 MB e a caldeira de 4 MB são as maiores). Se pesar, dá para cortar esses dois para os trechos usados.
- **Música final:** decisão do usuário (estilo) e sem dono no time. Mantive a provisória sintetizada: as faixas livres que achei não são de relógio nem de Ré menor. Candidata, ainda não ouvida nem baixada: "Boss Battle Music" (SubspaceAudio, CC0, orquestral, laço contínuo, <https://opengameart.org/content/boss-battle-music>) para o guardião do Mostrador. Opção paga, só se o usuário quiser: encomendar a um compositor. Não comprei nem pedi nada.
- **Sonniss GDC 2026** (grátis, sem crédito): não usei, porque o CC0 bastou e a licença deles proíbe repassar os arquivos em repositório público. Fica de reserva (5 zips, 7,47 GB). Detalhes em `production/CREDITOS.md`.
- **Lote 2:** passos do herói e dos inimigos, camadas das cartas no combate (seção 4), Pêndulo, Cuco-Bomba, guardião e Mostrador, menus e pausa, vida baixa, tela de resumo da tentativa.
