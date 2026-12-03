# TIMERUSH: versão do jam (plano de corte)

**[GD] 01/12/2026. Conta de papel; nada foi medido, nenhuma pessoa jogou.** Pedido do chefe para o Vibe Jam Dezembro 2026. Janela: 02/12 a 15/12 (14 dias), envio-alvo 15/12. Base: `design/bonecos-e-niveis.md` §8, `design/combate-e-cartas.md` §3 e §7, `design/narrativa.md` ("História do jam" e "v2 do jam"), `production/release/vibejam-viabilidade.md`. Tamanhos: **pequeno** = até 1 dia de um programador ou ilustrador; **médio** = 2 a 3 dias; **grande** = 4 a 5 dias (chute, ver parte 6).

## 1. O jogo menor que segura 10 a 15 minutos

**Uma partida dura uns 6 minutos; a pessoa precisa de 2 a 4 para chegar ao fim; isso dá 10 a 20 minutos de jogo sem a gente pedir.** O voto só conta com 10 minutos jogados: é por isso que o laço é curto e se repete, não um jogo único de 10 minutos.

**O laço:** só o **nível 1, Casa dos Pesos**, até o **Vigia**.

| Parte | Jam |
|---|---|
| Estrutura | Título → andar A (sala 1, sala 2) → subida → andar B (sala 3, sala 4, a última com elite) → subida → arena do Vigia |
| Salas | **4** salas + guardião. As salas 2 a 4 usam a geometria da sala 1 (que já existe), espelhada e com outros pilares: só dados, sem arte |
| Inimigos | Corda-Curta e Atirador (já existem) + **Tique** (1 corpo novo, pequeno). O elite é um Corda-Curta com friso dourado feito por shader (a marca "Corda Dupla": não treme) |
| Guardião | **O Vigia**, 2 fases (seção 5 diz os números) |
| Cartas | **5 cartas**, uma escolha de 1 entre 3 depois de cada uma das 4 salas (4 escolhas por partida) |
| Hora Parada | **Entra, em versão pequena** (parte 2, item 6): é o que faz o jogo ser nosso |
| Morrer | Tela escura, "Dia {n}." e uma fala do Relojoeiro; em até 3 s o herói está de pé no pé da torre; cartas zeradas; o contador do dia sobe 1 e fica salvo no navegador |
| Vencer | O Vigia cai (o vidro da cabeça estilhaça), uma batida de sino, tela "Continua." e "Dia {n}.", botão de jogar de novo. Não há Relojoeiro, XIII nem porta (parte 4) |

**Por que o Vigia e não o Relojoeiro:** o Vigia já tem tudo escrito (golpes, números, fases, peças) e o Relojoeiro pediria um corpo novo, A Hora Dele e o final da 13ª batida. O jam vira "o meio do jogo": a quarta hora, com a promessa de mais.

**Por que 4 salas:** 4 × uns 60 s + 1 subida de 5 s + o Vigia de uns 90 s + 4 telas de carta (uns 25 s) = **uns 6 minutos para quem nunca jogou** (um jogador que conhece o jogo faz em 4 a 5). Duas salas por andar mantêm a subida de elevador, que é a cena mais bonita já pronta.

## 2. Três colunas

### ENTRA (obrigatório)

| # | Item | Quem faz | Tamanho |
|---|---|---|---|
| 1 | Título com "Clique para começar" (destrava o som no navegador), controles em 3 linhas, botão de mudo/volume | Programador (UI) · Diretor de Arte (fundo do título, 1 imagem do Higgsfield) | pequeno · pequeno |
| 2 | Laço: título → 4 salas em 2 andares → subida → Vigia → tela final; morrer reinicia em até 3 s; jogar de novo | Programador | médio |
| 3 | Salas 2 a 4: moldes espelhados com outros pilares e as composições da parte 5 (dados, mais o ajuste de "misericórdia") | **Game Designer** (as composições, escritas aqui) · Programador (dados) | pequeno |
| 4 | **Tique**: enxame, bando de 6 a 8, ficha de ataque própria (2 mordendo por vez) | Ilustrador (6 poses pequenas) · Programador (comportamento) | médio · pequeno |
| 5 | Friso dourado do elite (shader) | Artista Técnico | pequeno |
| 6 | **Hora Parada pequena**: medidor de Corda, 3,0 s de tempo parado, golpes viram Marca sem dano, o Estalo solta o dano guardado num clarão; tela esfria; som de parar e de estalar | Programador · Artista Técnico (tela fria, Marca ciano, clarão) · Diretor de Áudio (2 sons) | **grande** · médio · pequeno |
| 7 | **O Vigia**: corpo em poses, 2 fases, golpes A, B, C, D, barra de vida, letreiro, arena do Mostrador IV | Programador · Ilustrador (8 a 10 poses grandes) · Diretor de Arte (a arena sai do medalhão do Salão trocado de cor, sem imagem) · Diretor de Áudio (badalada, anel, queda) | **grande** · **grande** · pequeno · pequeno |
| 8 | **5 cartas** + tela de oferta (3 cartas) + vagas no HUD | Programador (efeitos e tela) · Diretor de Arte (5 ícones, Higgsfield, uns 10 créditos) | médio · pequeno |
| 9 | **Contador do dia** (Dia 4.381 e sobe a cada morte, salvo no navegador), fala do Relojoeiro, riscos na parede do pé da torre, pesos que descem a cada morte | Narrativa (textos finais) · Programador (salvar um número) · Diretor de Arte (um painel de riscos) | pequeno · pequeno · pequeno |
| 10 | Inglês e português (tudo o que aparece na tela, uns 30 textos) | Líder de Localização | pequeno |
| 11 | Exportar para a web, página com o trecho do jam, peso total até **35 MB** (o corte medido pelo Release Manager já dá 35 MB com brotli), teste num navegador | Release Manager · Programador | médio |
| 12 | Som: 1 trilha em laço, golpes e dano (já ligados), os sons do item 6 e do 7, sino de morte, som de carta | Diretor de Áudio | médio |
| 13 | Teste: o robô joga as 4 salas e o Vigia; **3 pessoas de fora jogam 15 minutos**, uma até 11/12 | QA Lead · chefe (consegue as pessoas) | médio |

### ENTRA SE SOBRAR TEMPO (nesta ordem)

1. 3ª fase do Vigia (Ponteiro do Chão, o golpe E).
2. Contrapeso que desce na Casa dos Pesos (perigo de sala já escrito em `niveis-esboco.md` 6.2; o peso grande já tem desenho). Programador médio.
3. Pêndulo bruto (investida, 1 pesado; corpo novo grande) e Cuco-Bomba (o Estalo o explode; pequeno).
4. A 6ª carta, Golpe Arrastado (precisa do estado "Lento").
5. Sineiro 1 vivo na sala 3 (ensina o anel antes da Badalada do Vigia).
6. Pausa (Esc) e sorteio de molde entre 2 geometrias.

### FICA DE FORA

Níveis 2 e 3, Ferreiro das Molas, Relojoeiro, A Hora Dele, **os 15 inimigos que não estão acima**, perigos de sala (menos o contrapeso, se sobrar), sorteio de salas, cura variável, combos, a quinta vaga, saves de cartas, o XIII, a 13ª batida e a porta, qualquer Tripo.

## 3. A ordem em fatias (cada uma pode ser enviada)

Três trilhas em paralelo, porque a soma dos tamanhos passa de 14 dias de uma pessoa só (parte 6): **A**, o laço, os inimigos e as cartas; **B**, o Vigia; **C**, a interface, a Hora Parada e a página.

| Fatia | Prazo | O que o jogo tem | Enviável porque |
|---|---|---|---|
| **1. O laço** | 04/12 | Título, 4 salas, subida, Tique, elite, morrer/recomeçar, contador do dia, tela "Continua." ao fim da sala 4, inglês e português, exportado na página com o trecho do jam, medido em navegador | já é um jogo curto de combate, sem cartas, sem poder, sem chefe |
| **2. O poder** | 07/12 | + Hora Parada pequena com medidor de Corda, Marca e Estalo, tela fria, sons | o diferencial já está no jogo |
| **3. O clímax** | 10/12 | + Vigia 2 fases e arena; a sala 4 termina na subida para ele; fim com o sino | o jogo tem começo, meio e fim |
| **4. As cartas** | 12/12 | + 5 cartas, tela de oferta, vagas no HUD | o jogo é um roguelike |
| **5. Polimento** | 13 a 15/12 | Equilíbrio com a pessoa de fora (parte 5), mix de áudio, bugs, o jogo no navegador de 3 máquinas, o envio de 15/12 | envio |

**Queda segura:** se o Vigia não ficar pronto até 12/12, a sala 4 vira o final (o elite com 2,5 vezes de vida e a tela "Continua."). Como a fatia 1 já é enviável, o envio de 15/12 nunca fica sem jogo.

## 4. O que da história do jam cabe sem arte nova cara

**Cabe (texto, número e um painel):**
- **Dia 4.381** na abertura (F1) e depois de cada morte, e o contador que sobe e fica salvo. Texto só. Custo: pequeno.
- **As falas do Relojoeiro como voz sem corpo** (texto na parte de cima da tela, sem retrato), sempre na entrada da arena do Vigia, porque os olhos dele são o Vigia (R1 a R7 pela contagem de mortes) e **R8 ("Quase. Você sempre chega quase.") quando o herói morre para o Vigia**. Custo: pequeno, texto.
- **Letreiros** F2 (Casa dos Pesos · IV) e F3 (O Vigia da Quarta Hora).
- **Riscos na parede e pesos que descem:** um painel de riscos (1 imagem, 2 créditos) e uma linha de código que desce os pesos já desenhados a cada morte, parando a um dedo do chão na 10ª. Custo: pequeno.
- **Tela final:** "Continua." (F9) e "Dia {n}." + a linha F10 trocada (abaixo).

**Fica para depois:**
- **A 13ª batida, o XIII e a porta:** só fazem sentido depois do Relojoeiro, e o "Proibido mostrar" (`narrativa.md`) os proíbe antes. No jam, o sino do final é um só, de timbre das doze.
- **O Relojoeiro de corpo, A Hora Dele, o final "Eu segurava a porta. Agora é você."**
- A parede lisa, a lupa rachada, as casas das Molas e do Salão.

**Pedido ao [2] Diretor de Narrativa (o texto é dele; eu só aponto onde a versão cortada contradiz o roteiro):**
- O anúncio do roteiro ("Suba a torre do Relojoeiro e faça a meia-noite passar. Ela nunca passou.") promete um final que o jam não tem. Troca sugerida: dizer só **a quarta hora**.
- **F10** ("Dia {n}. A porta está aberta.") fala de uma porta que não existe nesta versão. Sugestão minha: "**Dia {n}. A quarta hora passou.**" (o Vigia guarda a quarta hora).
- R1 a R7 foram escritas para a chegada ao Relojoeiro; servem na arena do Vigia porque ele é os olhos dele, mas a decisão é da Narrativa.

## 5. Os números: chegar ao fim em 2 a 4 tentativas

**Herói (como em `combate-e-cartas.md`):** 100 de vida, +40 em cada subida (2), sem cura no guardião. Esquiva, combo e Badalada de hoje.

**Inimigos (valores de `assets/data/combat_enemies.json`; dano × 1,0):** Corda-Curta 75 de vida e 7 de dano; Atirador 50 e 8; **Tique 20 de vida, 4 de dano, aviso de 0,45 s, 4,0 U/s de velocidade**; elite: Corda-Curta com 187 de vida (× 2,5), sem tremer. Fichas de ataque 1 + 1 (e 2 miúdos mordendo).

**As salas (orçamento = custo: Tique 1, Corda-Curta 4, Atirador 4; elite × 3):**

| Sala | Ondas | Orçamento | Vida total (aprox.) |
|---|---|---|---|
| 1 (existe) | 3 sentinelas · 4 CC + 2 At · 5 CC + 2 At | 64 | 1100 |
| 2 (estreia o Tique) | 3 CC · 6 T + 3 CC + 1 At · 8 T + 3 CC + 2 At | 62 | 1050 |
| 3 | 2 CC + 1 At · 4 CC + 1 At + 4 T · 4 CC + 2 At + 6 T | 66 | 1150 |
| 4 (elite) | 3 CC · 3 CC + 2 At + 6 T · elite + 2 CC + 1 At + 6 T | 68 | 1250 |

**O Vigia (versão do jam):** **2400 de vida** (era 3000; o herói chega com 4 cartas, não com 12); **fase 1** de 100% a 50% (golpes A, B, C, pausa de 2,0 s); **fase 2** de 50% a 0% (entra o D, o vidro trinca, pausa de 1,5 s). Danos e avisos como em `combate-e-cartas.md` §7. A Hora Parada o para (3,0 s) e o Estalo nele **não passa de 12% da vida (288)**, para uma só Hora Parada não decidir a luta. Duração-alvo: **80 a 100 s** para quem aprendeu; uns 120 s na primeira vez.

**Hora Parada pequena:** o Corda enche com **1,3 por ponto de custo** de cada inimigo derrotado (uma sala de 62 de orçamento dá uns 80: **um uso por sala**). Fica de fora: o dano que diminui no mesmo alvo, o bônus de corrente, a recarga por esquiva perfeita, o empurrão guardado, o Ancorado.

**5 cartas (valores N1/N2/N3 de `combate-e-cartas.md`, todos os níveis são dado, sem custo de código):** Mão Ligeira (ataque), Lâmina Corroída (ataque, precisa de Ferrugem), Badalada Dupla (especial), Badalada Muda (especial, precisa de Parado em 1 alvo, que a Hora Parada já traz) e Passo Duplo (esquiva). Primeira oferta: 3 naipes diferentes e pelo menos 1 de ataque. Com 4 escolhas, quase ninguém passa do nível 2: é de propósito.

**Misericórdia (escondida, sem aviso):** a cada morte o dano dos inimigos cai 7% (**−7%, −14%, −21%**; depois da 3ª morte não cai mais). Existe só para o jogador de 3 a 4 tentativas não parar. Regra de arte e narrativa: nunca aparece na tela.

**Quanto de vida se perde (palpite do robô, não de gente):** o robô de esquiva 70% perde uns 18 por sala e uns 45 no Vigia: **4 × 18 + 45 = 117** contra **180** disponíveis (100 + 2 × 40). O robô de 30% perde uns 37 por sala: **148 + 80 = 228**, morre no Vigia. Alguém que nunca jogou deve ficar entre os dois (esquiva de 40% a 50%: uns 28 a 32 por sala): **112 a 128 nas salas e uns 70 no Vigia, 182 a 198 contra 180**. Então:
- **1ª tentativa:** morre na sala 4 ou no Vigia (o que a gente quer: viu o final).
- **2ª e 3ª:** a esquiva melhora, a Hora Parada entra no ritmo, a misericórdia dá −7% e −14%: dá para vencer.
- Meta: **vitória na 2ª a 4ª tentativa para 7 de 10 pessoas.** Os botões, nesta ordem: dano dos inimigos (± 10%), vida do Vigia (2000 a 2800), orçamento da sala 4 (58 a 68), cura da subida (+40 a +45).

## 6. Riscos, e o que cortar primeiro

| # | Risco | Tamanho | O que fazer |
|---|---|---|---|
| 1 | **A conta de dias não fecha.** Os itens grandes (Hora Parada, Vigia, cartas, exportação) somam uns 21 dias de um programador: cabe em 14 só com **3 trilhas em paralelo**. Se o Programador Líder trabalha sozinho, falta uma semana | alto | O chefe confirma já se há 3 programadores (o Líder e dois especialistas). Se não, corta-se na ordem abaixo |
| 2 | **Hora Parada nunca foi construída nem jogada.** Ela é o que faz o jogo ser original; se for ruim de sentir, o jogo perde o motivo de existir | alto | Fatia 2 já em 07/12; uma pessoa de fora a joga em 08/12. Plano B: parar o tempo só por 2 s e o dano guardado cair normal na hora, sem Marca |
| 3 | **Nenhuma pessoa jogou.** Todos os números da parte 5 vêm do robô | alto | 3 pessoas de fora até 11/12, 15 minutos cada, com as 3 mortes e a opinião deles sobre o Vigia |
| 4 | **A web.** Nada foi testado em navegador: 8 shaders, o som que só toca depois do clique, o salvar (arquivo virtual), o carregamento que vira síncrono sem threads. O pacote cheio tem uns 52 MB com brotli e a regra pede "sem downloads pesados" (sem número) | alto | Fatia 1 já exporta e abre em 3 navegadores em 04/12. Meta: até 35 MB (preset de corte, sem `concept`, sem o Salão azul) |
| 5 | **Regras mudaram.** O Release Manager leu `vibejam.com` em 30/11 e achou: o trecho `widget.js` obrigatório (sem ele desqualifica), um único domínio, "pelo menos 90% do código escrito por IA". O chefe leu `vibejam.dev/regras` hoje e não citou nada disso | médio | Conferir as duas fontes antes de 04/12. Não sei qual vale |
| 6 | **O Vigia pede muito desenho.** O Ilustrador é lento: 6 poses do Tique + 8 a 10 do Vigia | médio | Pedir o Tique já em 02/12 e o Vigia em 03/12. Plano B do Vigia: as poses do Corda-Curta ampliadas 1,8 vezes e um mostrador desenhado em código na cabeça |
| 7 | **O texto promete o que o jogo não tem** (meia-noite, porta, XIII) | médio | A Narrativa ajusta o anúncio e o F10 (parte 4) |
| 8 | **Frustração.** Quem morre na sala 3 repetidas vezes vai embora antes de 10 minutos | médio | Misericórdia (parte 5) e a sala 1 com 3 sentinelas, já medida |
| 9 | **Som no navegador** (só depois do clique) e o jogador sem fone | baixo | O clique do título destrava; o mudo fica no título |

**O que cortar primeiro, se atrasar (nesta ordem):** (1) tudo da coluna "se sobrar"; (2) as cartas Lâmina Corroída e Badalada Muda (ficam 3 cartas); (3) o golpe D e a fase 2 do Vigia (luta de 1 fase, 2000 de vida); (4) o Tique (a sala 2 vira só Corda-Curta e Atirador); (5) os riscos e os pesos que descem; (6) **o Vigia inteiro**: a sala 4 é o final, como a queda segura da parte 3. **Nunca cortar:** a Hora Parada (se não fechar, plano B do risco 2), o título, o contador do dia, o exportar para a web e as 3 pessoas de teste.

## 7. O que não consegui conferir

- Quantos programadores existem e quantos dias de trabalho de cada trilha cabem em 14 dias: os tamanhos são chute meu, não medida.
- Se a Hora Parada pequena é divertida (não existe) e se o robô joga a versão nova (`--autoplay=fight` não conhece Marca nem cartas).
- O comportamento no navegador (som, shaders, salvar, peso) e as regras novas de `vibejam.dev`: não abri o site.
- Quanto tempo o Ilustrador leva por pose; se as 5 cartas cabem em 10 créditos do Higgsfield (2 por imagem) com tentativas de sobra (restam 24).
- Que 4 escolhas de carta bastem para as pessoas sentirem uma "build".
