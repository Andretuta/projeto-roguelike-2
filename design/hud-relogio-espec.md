# HUD em relógio: Poder (Badalada), Vida e cargas da Esquiva (Diretor de Arte, 02/12/2026)

Pedido do usuário (prioridade 1): "o poder tem que ter a barra dele num formato de relógio algo relacionado ao tema, a barra de vida também".
Substitui as barras retas do HUD de hoje quando `relogio.ligado = true` em `assets/data/ui_hud_animado.json`. Desligado = HUD de hoje, sem mudança.
Tamanhos em px a 1920x1080 (a 1280x720 tudo escala por 0,667).

## 1. O desenho: um relógio de bolso

Uma peça só no canto de cima à esquerda, centro C = (136, 124), diâmetro total 192 (x 40..232, y 28..220). De fora para dentro:

| Camada | Raio (px) | O que é | Como |
|---|---|---|---|
| Aro de latão da caixa | 84..96 | aro com os 12 rebites (= as 12 horas) | textura `ui_hud_relogio_caixa_384.png` (ver 5), desenhada em 192x192 |
| Canal da VIDA | 64..84 | trilho vazio + arco vermelho | código: disco `NIGHT_DEEP` #0E1430 até r=84; arco com `draw_arc` |
| Mostrador do PODER | 0..64 | o mostrador da carga | `ui_carga_mostrador_512.png` desenhado em 128x128 |
| Ponteiro do minuto (Badalada) | até 50 | | `ui_carga_ponteiro_minuto_512.png` em escala 0,20, gira em torno do centro do arquivo |
| Ponteiro da hora (Hora Parada) | até 29 | | `ui_carga_ponteiro_hora_512.png` em escala 0,20, mesmo centro |

Ordem de desenho (de baixo para cima): disco do canal, divisórias, arco da vida, rastro marfim, textura da caixa, mostrador, cunha de ouro, ponteiro da hora, ponteiro do minuto, clarões. Nenhuma peça é esticada (só escala uniforme).

## 2. VIDA = opção A (arco em volta do mostrador)

Por que A e não a régua B: é um objeto só (o relógio é o HUD inteiro), o tremor de apanhar sacode a peça toda e a leitura em 720p fica: arco de 16 px (10,7 px a 720p) contra o canal escuro. A régua B cria um segundo objeto comprido e come largura da tela.

- Arco vermelho `#E5383B`, largura 16 px, raio central 74, começa no XII e vai no sentido horário: cheio = volta completa. Ao perder vida, a ponta recua no sentido anti-horário. Ponta do arco com cap redondo de 1 px.
- Canal: fundo `#0E1430`. 12 divisórias finas (2 px, tinta `#0B0C16` a 80%) a cada 30°, de r=64 a r=84, só dentro do canal, para ler "tantos doze avos". Os rebites do aro cobrem as horas por fora.
- Abaixo de 25% a ponta fica no III: leitura imediata de "sobrou um quarto".
- Rastro marfim `#F4EAD5`: espera 0,2 s, depois encolhe em 0,4 s do ponto antigo ao novo (as chaves `espera_s` e `escorre_s` de hoje).
- Apanhar: tremor de 7 px por 0,28 s na peça toda (caixa, mostrador, arco, número juntos) e clarão marfim/branco de 0,14 s a 55% sobre o arco.
- Abaixo de 25%: o arco pulsa devagar (1,2 s), alfa entre 1,0 e 0,45, mais um anel vermelho fino (3 px, r=97, alfa 0,35) de brilho. Vermelho só na vida.
- O número "100 / 100" continua: Cinzel Bold 30, marfim com contorno 2 px, em (252, 88). O título "VIDA" que já existe fica em (252, 48).

## 3. PODER (Badalada) = mostrador + ponteiro do minuto + cunha

- Valor = carga da Badalada de 0 a 1. O ponteiro do minuto gira de 0° (XII) até 360° (de volta ao XII) no sentido horário, com ease-out suave entre leituras (nunca salta).
- Cunha: um setor de ouro `#F2C94C` a 30% de alfa do XII até o ponteiro, por cima do mostrador (`draw_colored_polygon`). É o que deixa ler "quanto falta" sem olhar o ponteiro fino. Não cobre o aro.
- PRONTA: ponteiro no XII (volta completa), cunha cheia, tique dourado (o mesmo do carregamento): anel de ouro `#F2C94C` → `#FFE2A8`, 4 px, r=65, que acende e some em 0,45 s (`brilho_s`), depois respira devagar (1,6 s, alfa 0,25 a 0,5) enquanto pronta. Ponteiro faz um tranco de -3° e volta em 0,12 s no instante de ficar pronta.
- Usar: o ponteiro volta ao começo em 0,25 s (ease-in), a cunha encolhe junto. Hoje é `especial.esvazia_s`.
- Rótulo: o texto que já existe fica em (252, 140), tamanho de hoje (≥ 22). Pronta: ouro pulsando. Sem texto novo.

## 4. Hora Parada (se tiver medidor) e cargas da Esquiva

- Hora Parada = ponteiro curto (da hora) no mesmo mostrador. Ângulo = corda / corda_max × 360°. Enchendo: latão (cor do arquivo). Cheia: pinta de ciano `#3FE0E8` com clarão 0,4 s (o "pronta" de hoje). Parada: o ponteiro volta devagar (tempo que falta / duração), em `#FFE2A8`. A barrinha CORDA (`CordaMeter`, y 184) some quando `relogio.ligado`.
- Cargas da Esquiva: as peças já aprovadas `ui_hud_carga_cheia_32.png` / `ui_hud_carga_vazia_32.png` (vidro de latão, ciano = poder de tempo), presas ao aro como rebites grandes, tangentes à caixa: centros a raio 112 do C, a partir de 120° (4 horas) em passos de 20° no sentido horário (centro da 1ª = (233, 180), 2ª = (208, 210), 3ª = (174, 229), 4ª = (136, 236)). Se houver mais de 4, passo de 16°. Pop ×1,3 em 0,28 s ao ganhar carga, anel de recarga da carta e o resto como hoje, só reposicionados.
- Rótulo da Esquiva (o que existe hoje): em (270, 178), tamanho de hoje.

## 5. Peça nova: não precisa do Ilustrador

Tudo sai do que existe. Só um derivado, que o chefe faz com a ferramenta de acabamento (sem GPT Image, 0 crédito):
- `assets/art/ui/ui_hud_relogio_caixa_384.png`, 384x384 RGBA: o aro de latão do `ui_carga_mostrador_512.png` (anel entre os raios 222 e 253 do arquivo, com os 12 rebites e a tinta dos dois lados), reduzido para raio externo 192 e raio interno ≈ 168, centro do furo em (192,192), furo transparente (nenhum pixel dentro do raio 166). Desenhado no jogo em 192x192 (2x de folga para 1280x720 e 1920x1080).
- Enquanto a peça não chega, o programador pode usar `ui_carga_mostrador_512` com um disco `NIGHT_DEEP` por cima só para testar posições.
- Depois do jam, opcional: coroa (pino) do relógio em cima, no XII.

## 6. Chaves novas em `assets/data/ui_hud_animado.json` (bloco `relogio`)

`ligado`, `centro` [136,124], `raio_caixa` 96, `raio_canal_interno` 64, `raio_canal_externo` 84, `largura_arco` 16, `escala_ponteiro` 0.20, `cunha_alfa` 0.30, `pronta_brilho_s` 0.45, `pronta_pulso_s` 1.6, `volta_s` 0.25, `cargas_no_aro` true, `raio_cargas` 112, `passo_cargas_graus` 20. O resto (espera, rastro, tranco, clarão, pulso de pouca vida) reaproveita as chaves de `vida` e `especial`. Desligado: HUD de hoje.

## 7. Custo e regras

- Chamadas de desenho: disco 1, divisórias 1, arco 1, rastro 1, caixa 1, mostrador 1, cunha 1, ponteiro da hora 1, ponteiro do minuto 1, clarões 1-2, cargas 2-4. As barras retas que saem liberam cerca de 12. Meta: até +10 sobre o HUD de hoje.
- Cores só da paleta: vermelho #E5383B só na vida; ciano só no tempo (Hora Parada, cargas); ouro #F2C94C para o Poder; marfim #F4EAD5 para o rastro e o texto; tinta #0B0C16.
- Sem texto novo. Fontes: Cinzel Bold (número), Alegreya Sans (rótulos).

## 8. O que o visto confere (fotos a 1920x1080 e 1280x720)

Vida 100/50/20 (ponta no XII/VI/III-), apanhando (tremor + rastro marfim), Poder carregando (25/50/75%), pronto (tique + pulso), usado (volta em 0,25 s), Esquiva com 3 cargas gastando e enchendo, Hora Parada enchendo e parada. Aprovo se: o arco de vida lê a 1280x720, o ponteiro não esconde o número romano nem some contra a cunha, vermelho só na vida, nada passa de y 250 nem encosta no painel de mensagens (x 640).
