# Lista única de polimento (o que hoje parece inacabado)

Dono: [2] Diretor Criativo · rascunho de 01/12/2026 (entrega pedida para 03/12) · a seção 4 (regressão 2D para 3D) é do [2] QA Lead.
Base: as fotos mais recentes em `production/qa/evidence/` (título, sala 3, oferta de cartas, morte, pausa, fim "Continua.", Vigia), `design/versao-jam.md`, `production/TIME.md` e a ordem geral de 01/12. Nada foi jogado com a mão; é leitura de foto e de documento.

**Régua de impacto.** Três metas que a brief e o usuário já deram (não há arquivo de pilares; sugiro escrevê-lo depois do jam):
- **M1 "Parece uma coisa só"**: herói, inimigos e cenário com o mesmo acabamento, tinta e luz.
- **M2 "Eu sinto o golpe"**: bater, esquivar, parar o tempo e ver o resultado na hora, com som.
- **M3 "Eu leio a luta"**: sei de onde vem o perigo, o que cada inimigo vai fazer e o que a carta mudou.

Ordem = quanto o item pesa nessas três metas para quem joga os primeiros 10 minutos. Prazos de outras listas não foram mudados.

## 1. A lista, em ordem de impacto

| # | O que parece inacabado hoje | Meta | Dono sugerido | Pronto quando |
|---|---|---|---|---|
| 1 | **Uniformidade.** O herói é 3D renderizado em quadros, os inimigos ainda são os 2D (Corda-Curta pequeno, com contorno diferente), o chão está passando para 3D. Lado a lado, os três não têm o mesmo traço, tinta e luz. | M1 | [2] Diretor de Arte (folha de uniformidade e visto em cada inimigo); [2] Animador 3D de Inimigos e [2] Animador Técnico 3D | Folha com herói, inimigo 3D e cenário na mesma sala, mesma luz e escala; o Diretor de Arte aprova |
| 2 | **O Vigia (o chefe) é um Corda-Curta ampliado.** Na foto da arena ele lê como um inimigo comum grande: sem silhueta própria, sem presença de chefe. É o clímax do jam. | M1, M3 | Chefe (Tripo) com desenho do [2] Diretor de Arte; [2] Animador Técnico 3D; [2] Programador de Inimigos e Projéteis | Silhueta que se reconhece a 3 m da tela, em tamanho de chefe, com os 4 golpes legíveis |
| 3 | **Tiro e efeito próprio de cada inimigo.** Hoje o aviso é uma linha vermelha ou um anel igual para todos. Um jogador não aprende "o Atirador faz isto, o Vigia faz aquilo". | M2, M3 | [2] Game Designer (o quê), [2] Artista Técnico (como aparece), [2] Programador de Inimigos e Projéteis (liga) | Cada inimigo com aviso, tiro e impacto distintos; esquivável só olhando |
| 4 | **Resposta ao golpe.** Existem pausa no acerto, tremor e faísca simples. Faltam: número de dano, clarão e recuo no inimigo atingido, ícones de Lento, Parado e Ferrugem, e o corte do herói com forma de arma (hoje "placeholder", segundo o comentário do código). O acerto precisa ser lido sem olhar a barra do inimigo. | M2 | [2] Artista Técnico (efeitos); [2] Programador de Gameplay (recuo e pausa); [2] Programador de UI e HUD (números) | Acertar, matar e esquivar têm resposta visível e audível no mesmo quadro; vídeo sem janela confere o tempo |
| 5 | **Som sem ligação.** 22 sons já existem e só tocam depois do gancho do código (12 de cartas estão "pendentes"); 7 cartas novas, 4 combos, tiros e impactos dos inimigos ainda não têm som; na pasta de música há 4 laços (3 de luta e 1 de subida); não achei música de título nem de morte (confirmar com o Diretor de Áudio). Ninguém ouviu nada dentro do jogo. | M2 | [2] Diretor de Áudio (lista e mistura); [2] Programador de Gameplay (ganchos) | Uma luta completa ouvida e mixada; nenhum evento importante mudo; título e morte com som |
| 6 | **Tela de escolha de carta sem arte.** Moldura boa e texto legível, mas cada carta é um losango da cor do naipe. Só 1 de 16 ilustrações existe. Os 3 naipes de hoje diferem só pela cor (laranja, verde, roxo): quem não distingue cores não os separa. | M3 | [2] Ilustrador Gemini (ilustrações); [2] Programador de UI e HUD (moldura, forma por naipe); [2] Diretor de Arte (forma de cada naipe) | 5 cartas ilustradas na moldura; cada naipe com forma própria além da cor |
| 7 | **Telas de fora da luta.** Título: fundo azul liso, sem imagem, sem a torre. Morte: texto numa tela preta, sem queda visível do herói na própria cena. Fim "Continua.": cena escurecida com o herói parado, sem o Vigia caído nem o sino. | M1 | [2] Diretor de Arte (imagem do título e do fim); [2] Programador de UI e HUD; [2] Diretor de Narrativa (textos) | Título com a torre, morte e final com a mesma luz do jogo e um gesto de transição |
| 8 | **Pausa com texto sobreposto.** Na foto `jam-fatia1-01-12/morte/13-pausa.png` o "Dia 4.381. De novo você." da abertura continua na tela por cima de "PAUSADO". A pausa também não escurece a cena. **Confirmar se ainda acontece.** | M3 | [2] Programador de UI e HUD; [2] QA Lead confere | Pausa limpa: cena escurecida, um texto só, volta ao mesmo ponto |
| 9 | **HUD ainda de protótipo.** Ataque, Especial e Esquiva aparecem como lista de texto ("Vazia"), sem ícone nem naipe; a barra de Badalada, a de Esquiva e a de Corda são três barras finas parecidas; o número "83 / 100" é pequeno em tela de 1280 px. | M3 | [2] Programador de UI e HUD; [2] Diretor de Arte (visto) | Cada vaga com o ícone do naipe e o nível; barras que se distinguem em 1 segundo |
| 10 | **Arena e chão ainda 2D com relevo falso.** Segue a prova 3 do ambiente (até 03/12); sem isso o Vigia luta num chão de outro acabamento. | M1 | [2] Artista de Ambiente 3D | Chão da Casa dos Pesos e arena do Vigia em 3D, material CC0, mesma luz da folha do item 1 |
| 11 | **Leitura de longe.** Inimigos pequenos ficam a poucos px de altura e se misturam ao chão escuro (foto da sala 3); o Tique em bando de 6 a 8 vai pedir contorno e cor próprios. | M3 | [2] Diretor de Arte; [2] Animador 3D de Inimigos | Cada tipo de inimigo se reconhece em 0,5 s, na pior luz da sala |
| 12 | **Transições.** A subida de elevador é a melhor cena pronta. O resto (título para sala, sala para oferta de carta, oferta para sala, morte para recomeço, entrada na arena do Vigia) é corte seco ou fade simples. Falta o gesto que diz "o tempo passou". | M1 | [2] Programador de UI e HUD; [2] Artista Técnico; [2] Diretor de Áudio (badalada) | Cada troca de tela com 0,3 a 0,8 s de transição e um som; nenhuma passa de 1 s |
| 13 | **Hora Parada precisa ficar "redonda".** É o diferencial do jogo. Entrada, saída, Marca, Estalo e tela fria existem em provas; falta jogar e ajustar o ritmo. A lista de ajustes de jogabilidade é do Game Designer. | M2 | [2] Game Designer (lista); [2] Artista Técnico; [2] Programador de Gameplay | Uma pessoa de fora usa a Hora Parada sem explicação e entende o que ela fez |
| 14 | **A carta precisa se mostrar funcionando.** A brief promete que a sala seguinte "já mostra a carta funcionando". Hoje não vi nada na tela que ligue o efeito (ferrugem, eco, passo duplo) à carta escolhida; confirmar jogando. | M3 | [2] Artista Técnico; [2] Programador de UI e HUD | Carta aplicada ganha um aviso no primeiro uso na sala |
| 15 | **Texto e idioma.** O nome já está decidido pelo usuário: **TIMERUSH** (jam e itch.io); "Torre das Horas" fica só como nome do cofre de controle e da pasta de dados (corrigido em 01/12, a brief também). Resta conferir português e inglês: nenhum texto na tela sem tradução. | M1 | [2] Líder de Localização | Nenhum texto sem tradução; nome TIMERUSH igual em título, página e créditos |
| 16 | **Peso e carregamento no navegador.** O pacote web ainda tem uns 68 MB com brotli e as texturas de sala passam de 109 MB; com os inimigos 3D isso sobe. | M1 | [2] Diretor Técnico; [2] Release Manager | Meta do novo `orcamento-cenario-3d.md` cumprida e tela de carregamento |
| 17 | **Controle.** A Hora Parada em Q e LB ainda não tem teste de reação no `controle_xbox_check.gd`. (Dono trocado em 01/12, a pedido do QA Lead e com o aval do chefe: escreve o teste o QA Lead.) | M2 | [2] QA Lead | Teste verde; uma pessoa confere num controle real |
| 18 | **Recomeço limpo** (do QA Lead): morrer e recomeçar 5 vezes seguidas sem acumular nada nem travar. Bloqueia o envio. | M3 | [2] QA Lead (robô); [2] Programador Líder (correção) | 5 recomeços sem memória crescendo, no navegador também |
| 19 | **Foco da aba e som** (do QA Lead): perder o foco e voltar sem salto de tempo nem som preso; som só depois do primeiro clique. Regra do navegador. | M2 | [2] QA Lead (robô); [2] Release Manager | Aba trocada no meio da luta sem teleporte de inimigo; som liga depois do clique |
| 20 | **Tela cheia e janela dentro do itch.io** (do QA Lead): canvas cabe em 960x540, 1280x720 e 1920x1080, mira alinhada, tela cheia entra e sai. | M3 | [2] QA Lead; [2] Release Manager | Sem barra de rolagem nem corte; mira certa em cada tamanho |

Corte, se faltar tempo (ordem do que cai primeiro, pelo teste de proximidade com as metas): 16 e 17 viram "conferir só no fim"; 15 só o nome; 14; 12 (fica só a subida de elevador e a morte); 9 (fica só a vaga com ícone). **Nunca cortar** os itens 1, 3, 4 e 5 (sem eles as metas M1 e M2 não existem) e, para o envio, os itens 18, 19 e 20 (aceitos em 01/12 a pedido do QA Lead).

## 2. Ordem de ataque (sem mudar prazos de ninguém)

1. **Até 03/12**: itens 8 (barato, bug; sobe para antes do 10, nota do QA Lead aceita), 10 (já em curso), 3 (o Game Designer fecha o documento de tiros em 02/12). O item 16 (peso) passa a "medir já", a cada pacote: quanto mais 3D entra, mais caro mexer depois.
2. **Até 06/12**: 1, 2, 4 e 5 (as quatro maiores). A folha de uniformidade do Diretor de Arte vale como portão antes de cada inimigo 3D entrar.
3. **Até 10/12**: 6, 7, 9, 11, 12.
4. **13 a 15/12**: 13, 14, 15, 16, 17 e a rodada com pessoas de fora.

## 3. O que eu não consegui conferir

- Não joguei nem vi o jogo rodando: só fotos de hoje (algumas de partes que podem já ter mudado) e os documentos.
- Recuo do inimigo, tela de carregamento, música do título e a transição entre telas: sem foto ou vídeo na pasta; marquei como "falta" sob esse limite.
- Se o texto sobreposto da pausa (item 8) ainda existe na versão de hoje.

## 4. Regressão que cada troca 2D para 3D precisa ([2] QA Lead completa)

Detalhe completo do portão (16 conferências, o que mais quebra por tipo, quando roda): `production/qa/regressao-2d-para-3d.md`. Legenda: **R** = robô sem janela (`--headless` ou `tools/run_hidden.py`, com tempo limite, fotos em pasta nova) · **P** = só uma pessoa vê.

**Conferências do robô iguais para toda troca** (cada uma com antes/depois):
- **Tamanho e pivô:** altura em px e ponto dos pés no mesmo lugar do boneco antigo, em 3 posições (centro, canto, rente à parede).
- **Caixa de acerto e de dano:** pontos de acerto idênticos aos de antes; arte maior não acerta mais longe. Números de combate vêm dos JSON: diff vazio.
- **Ordenação por Y:** foto atrás/na frente de pilar, parede da frente e outro ator; o recorte da parede abre para o 3D.
- **Memória de vídeo e nós:** 5 recomeços seguidos sem crescer; texturas dentro do `orcamento-cenario-3d.md`.
- **Quadros por segundo a 60 e 144:** a mesma sala cheia nos dois ritmos; sem queda abaixo de 60 qps e sem piora acima de 15% sem aviso; golpes e esquiva com a mesma duração em tempo (a medida existente `medida_golpes_por_qps.gd` serve de base).
- **`arte_qc`:** `tools/arte_qc.py` em toda arte nova; navegador (Edge/Chrome `--headless`, e `--rendering-driver opengl3_angle`) sem erro novo.
- **Smoke:** `combat_sim_check.gd` (151) e `controle_xbox_check.gd` (26) verdes.

| Troca | O robô confere (R) | Só uma pessoa vê (P) |
|---|---|---|
| **Herói** | Estados (parado, andar, golpes 1 a 3, Badalada, esquiva, dano, morte) tocam e terminam; 2 lados; mira e corpo na direção do cursor e do analógico; rastro da esquiva; luz do herói; Hora Parada (Q/LB) não muda o herói | Se o corpo "pesa" no golpe; leitura do giro; mesma tinta do cenário |
| **Inimigos** (Corda-Curta, Atirador, Tique, Vigia) | Aviso e trava (`aim_lock`) nos mesmos tempos do JSON; origem do tiro na arma, não nos pés; fichas de ataque iguais; esquiva ainda salva; morte some sem lixo; Vigia: barra, fases e saída da arena | Silhueta reconhecível em 0,5 s e a 3 m; cada um com tiro/efeito próprio visível; sensação de chefe |
| **Armas** | Ponta no ponto do golpe; não atravessa o herói nem o inimigo; tempo de vida e limite de quantidade em tiros | Forma e tamanho "certos"; clareza do corte |
| **Terreno e arena** | Colisão e paredes iguais a `size_u`; pilares com buraco; elevador no ponto certo; câmera sem ver fora da sala; custo de quadro e de memória por sala | Acabamento e luz iguais ao herói; chão não "engole" o herói; foto da folha de uniformidade |
| **Navegador** | Console limpo; tamanho do pacote vs alvo; quadros por segundo a 60 | Firefox, placa fraca, controle real |

Portão: nenhuma troca entra no jogo sem o visto do Diretor de Arte na folha de uniformidade (item 1) e o meu na regressão acima.

## Notas do QA Lead

- **Item 8 (pausa):** conferível sem pessoa. Vou fazer a foto da pausa em pasta nova assim que a rodada do Programador de UI sair; marco aqui o resultado.
- **Item 17:** o teste de reação da Hora Parada espera a ação `hora_parada` (Q/LB); o controle de Xbox já está testado em `tests/smoke/controle_xbox_check.gd` (sem Q/LB ainda) e a extensão para Q/LB está anotada em `production/qa/plano-jam.md`. Quem escreve é o QA, não o Programador de Ferramentas: sugiro trocar o dono.
- **Falta na lista (acrescentar):** (a) **recomeço limpo**: morrer e recomeçar 5 vezes sem acumular nada nem travar (bloqueia o envio); (b) **perder o foco da aba e voltar** e som só depois do clique, que são regras do navegador; (c) **tela cheia e janela dentro do itch.io**. Todos estão em `production/qa/plano-jam.md` (itens 10, 12, 14, 15, 16); sugiro entrarem no corte "nunca cortar" para o envio.
- **Ordem:** concordo. Só subiria o 8 para antes do 10 (é bug barato) e passaria o 16 (peso) a "medir já": quanto mais 3D entra, mais caro mexer depois.
