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
| 21 | P3 | Engrenagens | `amb/amb_salao_engrenagem_loop.ogg` | dentes de catraca real a 16 por segundo + pancada a cada volta (CC0, lote 1b) |
| 22 | P3 | Guincho | `amb/amb_salao_guincho_loop.ogg` | lingueta a cada 0,5 s, rangido, corrente |
| 23 | P3 | Lanternas | `amb/amb_salao_lanterna_loop.ogg` | chama mansa |
| 24 | P3 | Braseiros | `amb/amb_salao_braseiro_loop.ogg` | fogo e estalos |
| 25 | P3 | Vapor nos ralos | `sfx/sfx_salao_vapor_ralo_01..02.wav` | jato de vapor com gorgolejo |
| 26 | P3 | Pêndulo no vão | `sfx/sfx_salao_pendulo_balanco.wav` | sopro grave de passagem + rangido no eixo |
| 27 | P2 | Elevador liga | `sfx/sfx_elevador_ligar.wav` | dois sinos + trava + motor arrancando |
| 28 | P2 | Subida do elevador | `amb/amb_elevador_subida_loop.ogg` | motor (caldeira real), vento no poço, junta dos trilhos, corrente (estéreo, CC0, lote 1b) |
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
- Sons novos da versão do jam: `python tools/audio/montar_jam.py` (só cria arquivos novos; amostras CC0 de `tools/audio/fontes/`). Ouvir: `python tools/audio/previa_jam.py` (pasta nova em `production/qa/evidence/`). Os laços da ElevenLabs saíram do jogo em 01/12/2026 (termos de uso comercial); `montar_elevenlabs.py` fica só como registro e não deve ser rodado.
- Lote 1 sintetizado (música e laço do projétil): `python tools/audio/gerar_sons_salao.py music` (ou o arquivo todo, que também gera os efeitos sintetizados antigos; para não sobrescrever o lote 1b use `AUDIO_OUT=<outra pasta>`).

## 8. Provisório e o que falta

- **Para ouvir antes de ligar no jogo:** `production/qa/evidence/audio-lote1b/vitrine_todos_os_sons.ogg` (todos os sons em sequência; a ordem está em `vitrine_ordem.txt`) e `previa_luta_mixagem.ogg` (22 s de luta encenada com os volumes do manifesto). Os do lote 1 sintetizado seguem em `.../audio-lote1/`. Roteiro: `python tools/audio/previa_mixagem.py audio-lote1b`.
- **Ligado no jogo (30/11/2026) e ajustado pelo que se mediu:** `enemy_spawn_warning` sem `pitch_jitter` (o "tum" tem de cair em 0,8 s) e de -5 para 0 dB (na luta gravada ele chegava abaixo do resto da mistura quando o aviso abria longe); abaixamento da música com ratio 2,0 (5,5 dB -> 4,1 a 4,5 dB); lanterna com alcance de 420 para 1100 px (agora toca de longe, baixinho; o alcance antigo só deixava ouvir encostado na parede). Gravação da mistura real de uma luta de 30 s, sem janela e sem som: `python`/Godot `tools/audio/gravar_luta.gd` (modo de uso no cabeçalho do arquivo); resultado em `production/qa/evidence/audio-luta-real/`.
- **Ninguém ouviu ainda.** Escolhi as amostras pelo nome, pela duração e pelo espectrograma, sem ouvir; conferi picos, laços sem emenda, o instante das travas (0,45 s e 0,60 s) e a carga na Godot (47 de 47 carregam). O teste de ouvido é do usuário ou do chefe: me digam o que soa errado (um som por nome de arquivo) que eu troco a amostra.
- **Engrenagem e elevador:** não há gravação CC0 de engrenagem girando nem de elevador; as engrenagens usam catraca e mola reais e o elevador usa a caldeira ("Steam boiler sound loop") e trilhos de metal (lote 1b). Em 30/11/2026 foram trocados por sons gerados na ElevenLabs e, em 01/12/2026, voltaram ao CC0 por decisão do chefe (termos de uso comercial do plano grátis; jam com prêmio). Os da ElevenLabs estão em `assets/audio/antigo/amb_elevenlabs/`. Os sinos são afinados em Ré ou Lá reamostrando a amostra, o que muda um pouco o timbre.
- **Peso do repositório:** `tools/audio/fontes/` tem 20 MB (a lareira de 10 MB e a caldeira de 4 MB são as maiores). Se pesar, dá para cortar esses dois para os trechos usados.
- **Música final:** decisão do usuário (estilo) e sem dono no time. Mantive a provisória sintetizada: as faixas livres que achei não são de relógio nem de Ré menor. Candidata, ainda não ouvida nem baixada: "Boss Battle Music" (SubspaceAudio, CC0, orquestral, laço contínuo, <https://opengameart.org/content/boss-battle-music>) para o guardião do Mostrador. Opção paga, só se o usuário quiser: encomendar a um compositor. Não comprei nem pedi nada.
- **Sonniss GDC 2026** (grátis, sem crédito): não usei, porque o CC0 bastou e a licença deles proíbe repassar os arquivos em repositório público. Fica de reserva (5 zips, 7,47 GB). Detalhes em `production/CREDITOS.md`.
- **Lote 2:** passos do herói e dos inimigos, camadas das cartas no combate (seção 4), Pêndulo, Cuco-Bomba, guardião e Mostrador, menus e pausa, vida baixa, tela de resumo da tentativa.


## 9. Versão do jam (TIMERUSH, nível 1; 01/12/2026)

Só o nível 1, até o Vigia. O que ele precisa de som, além do lote 1 e 1b. Tudo CC0, montado por código (`tools/audio/montar_jam.py`), sem IA e sem gasto. Eventos no manifesto (`assets/data/audio_events.json`), sinais novos em `new_signals`. Ninguém ouviu: a prévia está em `production/qa/evidence/audio-jam/`.

| Grupo | Eventos (manifesto) | O que é |
|---|---|---|
| Hora Parada | `time_stop_start`, `time_stop_mark` (3), `time_stop_estalo_pulse`, `time_stop_estalo`, `time_stop_end`, `time_stop_ready`, `time_stop_denied` | sino ao contrário e pancada surda que trava o tempo; cristais em Ré, Fá e Lá a cada Marca; um raio curto por inimigo marcado; estilhaço de vidro e sino no Estalo; mola que solta e os tiques voltam; catraca e sino claro quando a Corda enche; baque surdo quando negada |
| Tique | `enemy_tique_telegraph` (Warnings), `_strike`, `_death` (2) | tiques miúdos acelerando, trava em 0,375 s (aviso de 0,5 s); mordida e estalo pequeno |
| O Vigia | `boss_vigia_telegraph_sweep` (1,0 s, trava 0,75), `_pendulum` (1,1 s, trava 0,80), `_bell` (1,2 s, trava 0,90), `_stab` (0,9 s, trava 0,65, um por círculo); `boss_vigia_sweep`, `_pendulum` (ida em 0 e volta em 0,9 s), `_stab`, `_bell`, `_ring`, `_phase2`, `_fall`, `_entrance` | mesma regra de perigo: tiques que aceleram e terminam num clique de trava a 75% do aviso, agora mais graves; golpes, badalada da cabeça em Ré grave, anel que sobe de grave a brilho em uns 2,6 s, vidro que trinca na virada, queda com estilhaço e engrenagens rolando, quatro batidas graves na entrada (a quarta hora) |
| História e interface | `ui_death_bell`, `ui_day_counter`, `ui_final_bell`, `ui_click`, `ui_start` | sino de morte grave e abafado com um "tac" seco aos 2,7 s; número do dia girando e parando num clique; **uma** batida de sino em Ré, de timbre das doze, no final (sem 13ª); clique de botão; corda que aperta, trava e sino claro no "Clique para começar" |

- **Cartas e tela de oferta:** já existem do lote 1 (`ui_cards_shown`, `ui_card_focus`, `ui_card_pick` e uma assinatura por naipe, `ui_card_suit_*`). As 5 cartas do jam usam os naipes Pressa, Pausa, Eco e Ferrugem que já têm som; não há som novo. O Programador só precisa ligar `cards.*`.
- **Tique:** o evento só dispara se o Programador acrescentar `"tique": "tique"` em `enemy_keys` quando o inimigo existir em `combat_enemies.json`. O manifesto não tem `sync_check` para o Tique nem para o Vigia (o teste de fumaça exige o inimigo nos dados); o tempo do aviso está no campo `sync` de cada evento.
- **Danger rule do Vigia:** a trava cai a 75% do aviso (A 0,75 de 1,0 s; B 0,80 de 1,1 s; C 0,90 de 1,2 s; D 0,65 de 0,9 s) com o clique mais forte do arquivo; medido nos arquivos, entre 0,0 e 14 ms depois do instante. Se o Diretor Técnico mudar um aviso, me avisar para refazer o som.
- **Música do nível 1:** serve a de luta que já existe (`mus_luta_salao_base_loop` com a camada de tensão por cima, 32 s, 120 BPM, Ré menor) e a da subida (`mus_subida_loop`, 8 s). Para o Vigia sugiro as duas camadas ligadas desde o começo (estado da música "chefe": base 0 dB, tensão 0 dB), sem arquivo novo. Faixa nova só se o usuário quiser e ouvir: candidata CC0 sem ouvir, "Boss Battle Music" (SubspaceAudio). A música é sintetizada por código (obra do projeto).

### Web (jam em navegador)

- **Mistura no navegador (risco alto):** o Godot exporta para a web com tocar amostras (`Sample`) por padrão, e esse modo não roda efeitos de barramento. Nossa mistura depende deles (abaixamento da música pelo SFX, limitador no Master, abafar no tempo parado). Para a mistura valer no navegador o projeto precisa de `audio/general/default_playback_type.web = Stream` (fonte: documentação do Godot 4.4 e relatos de 4.7; não testado aqui). Em compensação o modo Stream tem mais atraso (latência) numa exportação sem threads, que é a nossa (`variant/thread_support=false`). Pedir ao Programador Líder e ao Release Manager para testar no navegador antes de 04/12.
- **O som só começa depois do clique:** o AudioDirector não deve tocar nada antes do clique do título. `ui_start` toca no mesmo clique, depois de o contexto de áudio destravar. O botão de mudo fica no título.
- **Peso do áudio** (formato importado, o que vai no pacote): 4,5 MB em 77 arquivos (efeitos 2,0 MB, ambiente 0,65 MB, música 1,9 MB); os 30 sons novos pesam 1,0 MB. É uns 13% dos 35 MB. Se precisar cortar: `mus_luta_salao_completa_loop.ogg` (0,6 MB, só serve de reserva se as camadas falharem) fora do export; música em OGG qualidade 3 (estimativa: uns 0,4 MB a menos, não medi); `sfx_ui_sino_final` e `sfx_vigia_entrada` (caudas longas, 0,24 MB juntos) em OGG.

## 10. Web: o que toca como amostra e o que toca como stream (decisão de 01/12/2026, [2] Diretor de Áudio)

**Decisão.** Efeitos curtos de combate e de interface tocam como **amostra** (`PLAYBACK_TYPE_SAMPLE`): atraso baixo e estável (20 a 56 ms medido sem janela). Música, ambiente e o laço do projétil tocam como **stream** (`PLAYBACK_TYPE_STREAM`): os efeitos de barramento valem neles. Cada evento do manifesto diz qual (`"playback"`); o programador não interpreta nada, só lê o campo. O bloco `web_audio` do manifesto traz as regras e os números.

**Por que não tudo em stream (o que o Release Manager recomendou):** com stream e sem threads, o atraso do golpe medido foi 1528, 818 e 103 ms nos três primeiros golpes da mesma rodada (e de 72 a 666 ms do clique ao primeiro som). Isso é um atraso que cai com o tempo (cheiro de fila ou de arranque, não de atraso fixo), e a regra de perigo não aguenta isso (tabela abaixo). **Por que não tudo em amostra:** o motor ignora os efeitos de barramento e o limitador (a documentação do Godot diz que efeito de áudio não vale em amostra), então a música não abaixaria por compressor nem o tempo parado abafaria por filtro. **Correção de 01/12/2026:** a medida do Release Manager de "uns 14 dB mais alto e pico de −1,1 dBFS contra −15,8" veio de um defeito do jogo (os barramentos criados fora de ordem embaralhavam o espelho de barramentos de amostra da Godot Web; o Programador Líder corrigiu, ver `production/release/audio-amostra-muda-causa-2026-12-01/causa.md`), não de a amostra ignorar o volume. Pela leitura do código do Godot 4.7.2 feita pelo Programador Líder, o espelho de amostra aplica volume, mudo, solo e envio do barramento às vozes; só os efeitos e o limitador ficam de fora. Falta ouvir/medir para confirmar.

**O que o desenho faz com isso**

| Pedaço | Como |
|---|---|
| Volume dos efeitos em amostra | `sample_volume_db` por evento = `volume_db` + folga (SFX e UI −3 dB; Warnings 0), sem o termo do barramento. O analisador do Release Manager mediu a amostra 3 dB (×1,414) acima do stream com o mesmo volume_db; uma compensação foi posta e retirada no mesmo dia (01/12/2026), porque o Programador Líder identificou o fator como o rebaixamento de 6 canais do AnalyserNode: provável artefato da medida. Falta conferir com um tap de 2 canais; se for som real, a folga passa a SFX e UI −6 e Warnings −3 (corrigido em 01/12/2026: o UI tem −4 dB de barramento, que o espelho de amostra aplica sozinho; antes os 17 eventos de UI em amostra saíam 4 dB mais baixos que o desenhado). A folga existe porque sem o limitador a soma estoura: na luta gravada de 30 s a soma de tudo sem limitador chegou a +0,8 dBFS (34 amostras acima de 0), e com −2 dB nos efeitos ficou em −1,2 dBFS; escolhi −3 dB para ter margem nas lutas do Vigia, que são mais cheias (não medi a luta do Vigia). Efeito: o jogo fica uns 2 a 3 dB mais baixo. 55 eventos em amostra, 10 em stream |
| Abaixar a música na Badalada | **por código**: a música e o ambiente abaixam por rampa no volume do barramento Music e Ambience (`AudioServer.set_bus_volume_db`, que vale em stream), com ataque 0,02 s e soltura 0,3 s, durante cada evento da lista `web_audio.duck_by_code.eventos` (Badalada −4,5 dB, estilhaço do Vigia −6, etc.; vale o maior, não a soma). O compressor com sidechain do `AudioBuses` deixa de servir: ele escuta o barramento SFX, e o SFX em amostra não passa pelo motor |
| Abafar a Hora Parada | **dá por código e já está desenhado**: `time_effects.frozen` (passa-baixas 900 Hz e tom 0,85 em Music e Ambience) vale porque os dois ficam em stream e o efeito está no barramento deles; os efeitos em amostra, e com eles os avisos, nunca são filtrados (era a regra). Não precisa de versão filtrada do laço. Custo: um filtro no barramento, em build sem threads (o Release Manager mede) |
| Música em duas camadas | `AudioStreamSynchronized` fica em stream (não confirmei se ele funciona em amostra) |
| Posição na tela | efeitos de inimigo seguem em `AudioStreamPlayer2D`; a documentação avisa que som posicional em amostra "pode não funcionar sempre". O Release Manager testa (um aviso à esquerda e outro à direita, canal a canal). Se falhar: `positional: false` nesses eventos e o volume cai com a distância por código (sem pan) |

**Aviso e tempo parado.** `design/versao-jam-dados.md` diz que na Hora Parada o aviso pausa e, na volta, todo aviso com menos de 0,5 s restante vira 0,5 s. O som do aviso tem de seguir: ao parar o tempo, parar (fade 30 ms) a voz de cada aviso ativo; ao voltar, tocar de novo a partir de `from = T − R` (T é a duração do aviso, R o que restou depois do ajuste de 0,5 s), o que alinha o fim do arquivo com o fim do aviso e mantém a distância entre o clique e o golpe.

### Lista de mudanças em `src/audio/audio_director.gd` (dono: [2] Programador Líder)

1. **`_build_player`**: em build web, `player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE` se `spec.playback == "sample"` (e `volume_db = spec.sample_volume_db`), senão `PLAYBACK_TYPE_STREAM` e `volume_db = spec.volume_db`. Os dois nós (`AudioStreamPlayer` e `AudioStreamPlayer2D`) têm a propriedade. Fora da web, tudo como hoje.
2. **Música e ambiente em stream, explícito:** `_fight_player`, `_ascent_music` e os laços (`start_loop`) ganham `playback_type = PLAYBACK_TYPE_STREAM`, para não depender do padrão do projeto.
3. **`_load_streams`**: depois de carregar, em web, chamar `AudioServer.register_stream_as_sample(stream)` para cada arquivo de evento `sample`, espalhado em quadros (fila `_steps`, como já se faz), na tela de título. A documentação avisa que a chamada pode dar tranco em build sem threads; assim o tranco cai antes do jogo.
4. **Abaixamento por código** (novo, uns 40 linhas): tabela `web_audio.duck_by_code.eventos` lida do manifesto; em `play()` registrar o abaixamento do evento por `segura_s` (padrão 0,25 s); em `_process` mover um desvio de dB com ataque 0,02 s e soltura 0,3 s e aplicar `AudioServer.set_bus_volume_db` em Music e Ambience (volume base do manifesto + desvio). Tirar o compressor de `AudioBuses._duck` (um caminho só é mais simples que dois).
5. **`time_effects`:** ligar quando a Hora Parada começar e terminar (hoje não está ligado); passa-baixas no barramento Music e Ambience com fade de 0,08 s (o que o manifesto já descreve).
6. **Avisos na Hora Parada:** parar a voz do aviso ao começar a parada e retomar com `from = T − R` ao voltar (parágrafo acima). Pede ao gameplay um jeito de saber o restante do aviso de cada inimigo (propriedade ou sinal).
7. **Teto de vozes de amostra:** no máximo `web_audio.max_vozes_amostra_total` (16) ao mesmo tempo; a mais velha sai com `stop()`.
8. **`latency_comp_s`:** nos eventos `Warnings` em amostra, tocar com `play(web_audio.latency_comp_s)`. Fica em 0.0 até a medida.
9. **`_fade` e `stop` em amostra:** conferir se mudar `volume_db` de uma voz de amostra que já toca tem efeito (o fade de 30 ms da voz mais velha usa isso). Se não tiver, usar `stop()` direto nessas vozes.
10. **Chave de teste `?audio=stream|sample`** (só para a medida e para o teste com pessoa): lida por `JavaScriptBridge.eval("new URLSearchParams(location.search).get('audio')")`, força todos os eventos curtos a um dos dois modos. Sem a chave, vale o manifesto.
11. **`project.godot`:** `audio/general/default_playback_type.web` não precisa mudar: como cada player diz o seu tipo, o padrão deixa de importar.
12. **Testes:** `tests/smoke/audio_check.gd` confere que todo evento tem `playback` e que todo `sample` tem `sample_volume_db`; `tools/audio/medir_mixagem.gd` item 3 (abaixamento) passa a medir o abaixamento por código.

### Que atraso a regra de perigo aguenta

Distância entre o clique da trava e o golpe (o aviso da gente diz "agora"): Tique 0,125 s, Corda-Curta 0,15 s, Atirador 0,20 s, Vigia A 0,25, B 0,30, C 0,30, D 0,25 s. A esquiva protege 0,18 s.

| Atraso do som (fixo) | O que acontece |
|---|---|
| até 50 ms | o clique chega com 75 ms ou mais de folga em todos: serve |
| 50 a 80 ms | aceitável; o Tique fica com 45 a 75 ms de folga (a imagem e a ficha de ataque seguram) |
| 80 a 150 ms | o clique do Tique e do Corda-Curta chega quase junto do golpe: vira enfeite nesses dois; o Atirador e o Vigia ainda servem |
| mais de 150 ms | a regra de perigo não vale para nenhum inimigo comum |

Os limites são conta de papel (a distância do clique ao golpe menos o atraso), não teste com gente.

**Oscilação** (o atraso muda de um golpe para outro) é pior que atraso fixo: o jogador aprende o ritmo dos tiques e a pontaria do clique. Aguenta no máximo ±15 ms. Stream sem threads (72 a 666 ms, e 1,5 s nos primeiros golpes) falha nas duas coisas; amostra (20 a 56 ms, oscilação de 36 ms no teste sem janela) cabe no limite de 80 ms, mas a oscilação medida está acima de ±15 ms: medir de novo com o método abaixo antes de dar por bom.

### Como medir o atraso de forma confiável

A medida sem janela serve para **comparar** stream com amostra (a diferença é enorme), mas o **valor absoluto** não é confiável: o navegador sem janela pode não ter saída de som de verdade (o atraso do aparelho, que não sei quanto é, não entra), os cronômetros da página podem ser freados, e os primeiros golpes podem estar medindo o arranque do áudio e não o atraso fixo.

1. **Método que dá número:** na página de teste (chave `?audio=`), o Godot marca o instante antes de `play()` com `JavaScriptBridge.eval("window.__t0=performance.now()")` e um analisador de áudio (`AnalyserNode` na saída do `AudioContext`) acha a primeira amostra acima de −50 dBFS; atraso = esse instante menos `__t0` + `ctx.outputLatency` + `ctx.baseLatency`. 30 golpes espaçados em 0,5 s durante uma luta do robô (para pesar CPU de verdade), contando separado os primeiros 10 s depois do clique. Registrar p50, p95 e o maior, para stream e para amostra. Rodar na área de trabalho oculta do `tools/run_hidden.py` (GPU de verdade, nenhuma janela e nenhum som para o usuário). Não testei esse método: é o desenho.
2. **O que só uma pessoa confirma:** se o golpe soa colado na imagem num aparelho de verdade. Peço um teste de 3 minutos, com fone, em dois links (`?audio=sample` e `?audio=stream`): "qual deles soa colado?" e "você ouve o clique antes do golpe do Corda-Curta?". Só vale pedir depois de a medida do item 1 dar amostra abaixo de 80 ms com oscilação abaixo de ±15 ms.
3. **Calibração de volume** (o Release Manager): tocar o mesmo evento `hero_hit_enemy` em stream e em amostra sem música; o pico em amostra tem de ficar 3 dB abaixo do stream nos efeitos e em UI (é a folga, de propósito), dentro de ±1 dB (confirma `sample_volume_db`). Depois uma luta de 30 s com a soma no `AnalyserNode`: o pico não pode passar de −1 dBFS.

## 11. Cartas: sons das 5 cartas do jam e da oferta (feitos), lista das 7 cartas novas e dos 4 combos (a fazer)

**Linguagem por naipe** (cor e forma, como no resto do jogo): Pressa = catraca/mola e fio de ar agudo; Pausa = tiques que param, vidro e sino abafado; Eco = o sino da Badalada de novo, mais fino, com vibrato e cauda; Ferrugem = rangido, grão e metal fosco. Tudo é camada **por cima** do som base do golpe/esquiva/Badalada (que continua tocando): o som da carta nunca substitui o aviso de perigo e fica abaixo dele (volumes em `audio_events.json`).

### 11.1 Feitos (12 eventos, 16 arquivos, `tools/audio/montar_cartas.py`; ligação: Programador de Gameplay, 03/12 e 04/12)

| Evento | Quando toca | Notas |
|---|---|---|
| `card_mao_ligeira_fio` | cada golpe do combo com Mão Ligeira | fio de ar e metal agudo, 0,3 s, 2 variações |
| `card_passo_duplo_segundo` | esquiva da 2ª carga em diante | sopro duplo e dois cliques |
| `card_passo_duplo_carga` | uma carga de esquiva volta | trava de metal e tom curto em Ré, 0,5 s |
| `card_badalada_dupla_eco` | o eco, 0,8 s depois da Badalada | 2,0 s (era 4,2: cobria a leitura do golpe) |
| `card_lamina_corroida_pulso` | cada pulso de ferrugem | 3 variações, `max_voices` 3, `cooldown_s` 0,08, posicional, baixo |
| `card_lamina_corroida_pega` | primeira pilha de ferrugem no inimigo | raspão de 0,6 s |
| `card_badalada_muda_para` | `freeze_one` (inimigo Parado) | batida seca, abafada, 0,9 s, sem cauda (como a encomenda) |
| `card_badalada_muda_solta` | o Parado acaba | mola solta e dois tiques |
| `ui_card_sobe_nivel` | carta escolhida sobe de nível | três sinos subindo (Ré, Fá, Lá) |
| `ui_card_na_hora` | oferta com `on_time` | dois tiques, trava e acorde de sinos; toca JUNTO com `ui_card_sobe_nivel` (a carta entra um nível acima) |
| `ui_card_troca` | carta trocada numa vaga | folha que desliza e dois cliques |
| `ui_vaga_acende` | a vaga acende no HUD | trava e um ting curto, 2 alturas |

Já existiam e valem: `ui_cards_shown` (oferta aparece), `ui_card_focus` (passar o foco), `ui_card_pick` + `ui_card_suit_<naipe>` (escolher).

### 11.2 Lista das 7 cartas novas e dos 4 combos (sons FEITOS em 02/12, ver 11.3; base: `design/cartas-pacote-2.md` §4)

Sons ainda NÃO existem; cada linha diz o evento, o sinal que o dispara e a receita (amostras CC0 já baixadas; sem IA, sem gasto). Todos `sample`, bus SFX, volume abaixo do som base da ação.

| Evento | Sinal | Receita |
|---|---|---|
| `card_golpe_arrastado` (Pausa, ataque) | cada golpe do combo com a carta; no 3º golpe, o tranco | corte grave e arrastado + tique seco; no 3º, tranco de relógio (variação própria: `card_golpe_arrastado_trava`) |
| `card_golpe_eco_fantasma` (Eco, ataque) | o corte fantasma, 0,6 s depois | corte oco com eco metálico, volume −3 dB do corte normal |
| `card_badalada_rapida_faisca` (Pressa, especial) | cada acerto de ataque que enche a barra | toque curto de bronze/catraca, mais agudo perto de encher; mais `card_badalada_rapida_pronta` quando a recarga zera |
| `card_badalada_oxidante_anel` (Ferrugem, especial) | a Badalada com a carta | sino abafado e rouco + estalos úmidos de metal; substitui o brilho do sino, não soma ao `hero_special` |
| `card_instante_perfeito` (Pausa, esquiva) | esquiva que atravessa um golpe | pêndulo travando + mergulho de filtro grave de 0,2 s (só neste evento; o filtro não pode pegar o Warnings) |
| `card_passo_eco_armar` / `card_passo_eco_explode` (Eco, esquiva) | início da esquiva / explosão em 0,4 s | zumbido curto subindo e estalo oco |
| `card_rastro_ferrugem_arrasto` (Ferrugem, esquiva) | a esquiva deixa o rastro; chiado baixo enquanto alguém pisa | arrasto metálico áspero de 0,3 s; chiado por `card_rastro_ferrugem_chiado` com `cooldown_s` 0,5 |
| `combo_estilhaco` | o combo consome as pilhas | vidro e metal quebrando juntos, seco, 0,5 s |
| `combo_tempo_guardado` | o Parado acaba e o dano guardado volta | mola segurada que dispara num estalo duplo reverberado |
| `combo_pos_imagem_armar` / `combo_pos_imagem_golpe` | esquiva arma / o corte fantasma de 0,35 s | zumbido agudo ao armar + duplo golpe cortante |
| `combo_friccao_pulso` | pulso acelerado (0,33 s) | engrenagem raspando em rotação alta (`zzzz-tique`), mais curto que o pulso comum |

Cuidados: (1) com Golpe em Eco + Pós-imagem + Rastro de Ferrugem juntos, o chão fica cheio de som além de imagem: todos têm `cooldown_s` e `max_voices` baixos, e `duck_by_code` não abaixa a música por eles (só os da lista atual); (2) o aviso de perigo (`Warnings`) continua sem folga e sem filtro; (3) cada evento ganha teste de 1 disparo no `audio_check`.

### 11.3 Feito em 02/12/2026: sons das 7 cartas novas e dos 4 combos, e níveis dos 12 anteriores

`tools/audio/montar_cartas2.py` fez 19 arquivos (`sfx_carta_*` e `sfx_combo_*`, 0,3 a 1,6 s) e `tools/audio/manifesto_cartas2.py` pôs 16 eventos no manifesto (todos `sample`, bus SFX, "signal" = "pendente", ligação do Programador de Gameplay). Receitas como em 11.2, com um ajuste: o "mergulho de filtro" do Instante Perfeito está **dentro do próprio arquivo** (nenhum filtro no barramento, o Warnings nunca é tocado). Eventos novos: `card_golpe_arrastado` (2 variações) e `card_golpe_arrastado_trava` (3º golpe), `card_golpe_eco_fantasma`, `card_badalada_rapida_faisca` (3 arquivos em ordem de altura: 1 com a barra até 1/3, 2 até 2/3, 3 depois; campo `pick` = "por_progresso", que o diretor ainda não lê, então hoje sorteia) e `card_badalada_rapida_pronta`, `card_badalada_oxidante_anel`, `card_instante_perfeito`, `card_passo_eco_armar` e `_explode`, `card_rastro_ferrugem_arrasto` e `_chiado` (`cooldown_s` 0,5), `combo_estilhaco`, `combo_tempo_guardado`, `combo_pos_imagem_armar` e `_golpe`, `combo_friccao_pulso` (`max_voices` 3, `cooldown_s` 0,08, posicional, no lugar de `card_lamina_corroida_pulso`).

**Regra de volume** (medida em `production/qa/evidence/sons-cartas/rodada-1/`): o som de carta fica **pelo menos 3 dB abaixo** da ação que acompanha, medido como o volume mais alto em janela de 100 ms (RMS, no nível do jogo; não é LUFS). Golpe do herói (corte + acerto) -20,3 dBFS, esquiva -22,3, Badalada -20,7. Os 16 eventos novos ficam entre -2,8 e -9,9 dB abaixo da base (medidas em `tools/audio/medidas_cartas2_manifesto.json`). Cinco dos 12 eventos anteriores passavam do critério e foram abaixados nesta rodada: `card_badalada_muda_para` (-2 para -9 dB de volume), `card_lamina_corroida_pega` (-3 para -8), `card_badalada_dupla_eco` (-2 para -7), `card_lamina_corroida_pulso` (-6 para -8), `card_passo_duplo_segundo` (-3 para -5). `while_paused` nos 3 eventos de oferta (ligação do Programador de Gameplay): de acordo com a mixagem, pois os sons de tela tocam no barramento UI sem abaixar música e sem golpe junto.

## 12. Sons de inimigo que faltavam (design/inimigos-tiros.md §4, feitos em 01/12/2026)

Montados por `tools/audio/montar_inimigos.py` com amostras CC0 já baixadas (sem IA, sem gasto); todos em amostra, bus SFX, ligação pelo Programador de Gameplay.

| Evento | Quando toca | Notas |
|---|---|---|
| `enemy_cordacurta_recover` | o Corda-Curta entra na brecha (Parado 0,9 s depois do golpe) | corda soltando devagar, 0,9 s = a brecha; posicional |
| `enemy_atirador_projectile_stick` | o ponteiro bate num pilar (cravado 0,5 s) e para o laço do projétil | pancada seca, vibração, queda no chão em 0,55 s; posicional |
| `boss_vigia_stab_land` | a lâmina da Estocada crava, um por círculo | 0,5 s grave com anel; complementa `boss_vigia_stab`, não o substitui; `cooldown_s` 0,1 |
| `hero_dodge_close` | `hit_avoided`: um golpe atravessa o herói invencível | sopro rente, tique de vidro e sino curto; 1 por golpe evitado |

Pendente (item H2 do §6): o tique-taque que volta no último 0,5 s da Hora Parada. Falta decidir com o Artista Técnico o sinal (`duration − 0,5`); o som sai dos tiques da Hora Parada já existentes.

## 13. Polimento de 02/12/2026: carta que vira luz e aura, menu, carregamento e impacto

Pedido do usuário (via chefe). Roteiro `tools/audio/montar_polimento.py`, só amostras do banco CC0 que já tínhamos; escuta e medidas em `production/qa/evidence/polimento-som/rodada-1/` (LEIA_ME.md). Eventos novos (todos UI, `while_paused`): `ui_card_flip` (3 arquivos de tons diferentes; o diretor nunca repete o anterior), `ui_card_luz`, `ui_card_aura` (junto de `ui_card_suit_<naipe>` para a cor do naipe), `ui_menu_move`, `ui_loading_loop` (laço de 4 s em `assets/audio/amb/amb_carregando_loop.ogg`, stream) e `ui_loading_done`. Impacto: arquivos novos `*_v2` no manifesto para `hero_hit_enemy` (3), `hero_hit_enemy_heavy`, `hero_attack_heavy`, `hero_hurt` e as mortes do Corda-Curta, do Atirador e do Tique; corpo no miolo grave (100 a 400 Hz, não no sub: caixa de notebook não reproduz 70 Hz), ataque seco por cima e o golpe 3 de 3 a 5 dB acima dos golpes 1 e 2. Volumes: `hero_hit_enemy` 0 dB, `hero_hit_enemy_heavy` 0 dB, `hero_attack_heavy` -3 dB. Os arquivos antigos continuam em `assets/audio/sfx/`; manifesto anterior em `assets/data/antigo/`. Aberto: o Release Manager repetir a luta de 60 s (o combo chega a -3,0 dBFS; se passar de -1,0, `Master` -4 dB). Medido em 02/12: pico -1,04 dBFS em amostra, no limite; `Master` posto em -4,0 dB.

