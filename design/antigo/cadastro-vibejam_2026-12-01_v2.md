# Cadastro do Vibe Jam Dezembro 2026 (vibejam.dev): textos para colar

Dono do texto: [2] Diretor de Narrativa, a pedido do chefe. Versão 2, de 01/12/2026, ajustada ao corte de `design/versao-jam.md` (só a Casa dos Pesos e o Vigia). Versão anterior: `design/antigo/cadastro-vibejam_2026-12-01_v1.md`. **Papel só: nada foi enviado nem publicado.** Autoria: "a equipe" até o usuário dizer como quer assinar.

Base: `design/narrativa.md` (seção "Versão do jam: TIMERUSH"), `design/versao-jam.md`, `production/release/vibejam-dev-regras.md`, `production/CREDITOS.md`, `production/FERRAMENTAS.md` e as pastas `addons/` e `assets/fonts/`.

Marca: **[A CONFERIR]** = não consegui confirmar; ver a seção 7. Tudo o que é do plano de corte entrou sem marca, porque o chefe aceitou o plano. Se um item for cortado na produção (ordem de corte em `versao-jam.md`, parte 6), a linha dele sai antes de colar: ver a seção 8.

## 1. Título

**TIMERUSH** (não mexi). Subtítulo: recomendo **nenhum**. Se o usuário quiser um: "TIMERUSH: Torre das Horas" (25 caracteres).

## 2. Frase curta (até 120 caracteres)

| Opção | Texto | Caracteres |
|---|---|---|
| **A (preferida agora)** | Dia 4.381. Suba a torre do Relojoeiro e faça a quarta hora passar. Ela nunca passou. | 84 |
| B | Hack and slash numa torre-relógio: pare o tempo e faça a quarta hora passar. Ela nunca passou. | 94 |
| C | Roguelike de espada numa torre-relógio. Cada morte é um dia a mais. Hoje a quarta hora passa. | 93 |

**Troco a preferência para a A.** Com o contador de dias no jogo, ela é verdade, e o gênero já vai no campo "gênero". A B fica como segunda opção, porque diz "pare o tempo", que é o que o jogo tem de diferente. Troquei "meia-noite" por "quarta hora" nas três: o jogo do jam termina no Vigia.

Inglês:

| Opção | Texto | Caracteres |
|---|---|---|
| **A** | Day 4,381. Climb the Clockmaker's tower and make the fourth hour pass. It never has. | 84 |
| B | Hack and slash up a clock tower: stop time and make the fourth hour pass. It never has. | 87 |
| C | A sword roguelike in a clock tower. Every death is one more day. Today, the fourth hour passes. | 95 |

## 3. Descrição em português (colar a partir daqui)

> É o dia 4.381. Você acorda no pé da torre do Relojoeiro, diante de uma parede coberta de riscos. Quem fez os riscos foi você.
> Suba. Faça a quarta hora passar. Ela nunca passou.
>
> **O que você faz**
> - Hack and slash em visão isométrica, desenhado à mão, dentro de uma torre que é um relógio gigante.
> - Combo de espada, esquiva e a Badalada, o golpe especial do herói.
> - Hora Parada: encha a Corda derrotando inimigos, pare o tempo por 3 segundos, marque quem estiver perto e solte tudo de uma vez no Estalo.
> - Autômatos de corda no caminho: o Corda-Curta, que avança e golpeia de perto, o Atirador de Ponteiros, que atira de longe, e o Tique, que ataca em bando.
> - Quatro salas em dois andares, a subida de elevador pelo poço da torre e, no fim, o guardião: o Vigia da Quarta Hora.
> - Depois de cada sala, escolha 1 de 3 cartas de tempo e monte a sua combinação.
> - Morreu? O dia recomeça, e o contador ganha mais um.
>
> **Duração:** uma subida leva uns 6 minutos. A maioria das pessoas precisa de 2 a 4 tentativas para vencer o Vigia.
>
> **Controles**
> - WASD: mover
> - Mouse: mirar
> - Clique esquerdo: atacar
> - Clique direito: Badalada
> - Espaço: esquiva
> - Q: Hora Parada (de novo: Estalo)
> - E: usar o elevador
> - Esc: pausa [A CONFERIR: a pausa está na coluna "se sobrar tempo" do plano]
>
> **Créditos**
> Feito pela equipe de TIMERUSH.
> - Engine: Godot Engine 4.7.2 (licença MIT).
> - Código: GDScript, escrito com IA (Claude, da Anthropic). O tremor de tela foi adaptado do Whumpkit Lite, de PN Scripts (MIT).
> - Addon no jogo: Input Helper, de Nathan Hoad (MIT). Ferramentas de teste, fora da versão final: GUT (MIT), LimboConsole, de Serhii Snitsaruk (MIT), e Debug Menu, de Hugo Locurcio e colaboradores, na versão da Antz (MIT).
> - [A CONFERIR] IA do Vigia com Beehave, de bitbrain (MIT).
> - Letras: Cinzel, de Natanael Gama, e Alegreya Sans, de Juan Pablo del Peral (Huerta Tipográfica), sob a SIL Open Font License 1.1.
> - Arte: imagens geradas com IA (GPT Image 2.6, pelo Higgsfield, e GPT Image, no ChatGPT), depois recortadas, limpas e montadas pela equipe. Mapas de relevo feitos com Laigter e Blender.
> - Sons: gravações em domínio público (CC0) de Kenney (Impact Sounds, RPG Audio, Interface Sounds) e, no OpenGameArt, de artisticdude, StarNinjas, rubberduck, BMacZero, bart, AntumDeluge, PagDev e n4. [A CONFERIR] Dois laços (engrenagem e elevador) gerados com IA no ElevenLabs Sound Effects v3. [A CONFERIR] Música sintetizada pela equipe.
> - Outras ferramentas: Python (numpy, SciPy, Pillow) e ffmpeg.

## 4. Descrição em inglês (paste from here)

> It is day 4,381. You wake at the foot of the Clockmaker's tower, facing a wall covered in tally marks. You made every one of them.
> Climb. Make the fourth hour pass. It never has.
>
> **What you do**
> - Isometric, hand-drawn hack and slash inside a tower that is one giant clock.
> - Sword combo, dodge, and the Toll, the hero's special strike.
> - Still Hour: fill your Wind by defeating enemies, stop time for 3 seconds, mark everyone nearby and release it all at once with the Snap.
> - Wind-up automatons in your way: the Short-Spring, which rushes in and strikes up close, the Hand-Gunner, which shoots from afar, and the Tick, which attacks in swarms.
> - Four rooms on two floors, a lift ride up the tower's shaft and, at the end, the guardian: the Watcher of the Fourth Hour.
> - After each room, pick 1 of 3 time cards and build your combo.
> - Died? The day starts over, and the counter goes up by one.
>
> **Length:** one climb takes about 6 minutes. Most players need 2 to 4 tries to beat the Watcher.
>
> **Controls**
> - WASD: move
> - Mouse: aim
> - Left click: attack
> - Right click: Toll
> - Space: dodge
> - Q: Still Hour (again: Snap)
> - E: use the lift
> - Esc: pause [A CONFERIR]
>
> **Credits**
> Made by the TIMERUSH team.
> - Engine: Godot Engine 4.7.2 (MIT license).
> - Code: GDScript, written with AI (Claude, by Anthropic). Screen shake adapted from Whumpkit Lite by PN Scripts (MIT).
> - In-game addon: Input Helper by Nathan Hoad (MIT). Test tools, left out of the final build: GUT (MIT), LimboConsole by Serhii Snitsaruk (MIT), and Debug Menu by Hugo Locurcio and contributors, Antz fork (MIT).
> - [A CONFERIR] Watcher AI with Beehave by bitbrain (MIT).
> - Fonts: Cinzel by Natanael Gama and Alegreya Sans by Juan Pablo del Peral (Huerta Tipográfica), under the SIL Open Font License 1.1.
> - Art: images generated with AI (GPT Image 2.6 via Higgsfield, and GPT Image in ChatGPT), then cut out, cleaned up and assembled by the team. Relief maps made with Laigter and Blender.
> - Sound: public domain (CC0) recordings by Kenney (Impact Sounds, RPG Audio, Interface Sounds) and, on OpenGameArt, by artisticdude, StarNinjas, rubberduck, BMacZero, bart, AntumDeluge, PagDev and n4. [A CONFERIR] Two loops (gear and lift) generated with AI in ElevenLabs Sound Effects v3. [A CONFERIR] Music synthesized by the team.
> - Other tools: Python (numpy, SciPy, Pillow) and ffmpeg.

Os nomes em inglês (Toll, Still Hour, Wind, Snap, Short-Spring, Hand-Gunner, Tick, Watcher of the Fourth Hour) são propostas minhas; a [2] Líder de Localização revisa.

## 5. Gêneros

**Ação** e **Roguelike**. Terceiro, só se o site pedir: Aventura.

## 6. Proibido mostrar no cadastro (capa, capturas, vídeo e textos)

- **Só a Casa dos Pesos.** Nada do Salão da Meia-Noite (o salão azul com lua e o relógio no piso): ele não está no jogo do jam.
- O Relojoeiro de corpo, nem em silhueta: no jam ele é só uma voz.
- Nada de porta, treze, XIII, "décima terceira hora", nem som grave de sino, nos textos e no vídeo (nem em inglês).
- "Meia-noite" como promessa: o jogo do jam termina na quarta hora.
- A queda do Vigia e a tela final ("Continua.", "A quarta hora passou."): o fim, o jogador vê jogando. Capturas do Vigia, só no meio da luta.
- As falas do Relojoeiro (abertura, morte e fim): o jogador descobre jogando.
- O nome, o rosto descoberto e a origem do herói.
- A conta dos dias (4.380 = 12 anos) e qualquer data do calendário.
- Os níveis e guardiões guardados (Casa das Molas, Ferreiro, Sinos, Oficina, Pêndulo) e qualquer "parte 2", "em breve" ou "versão completa". O "Continua." fica só dentro do jogo.
- Qualquer número da ajuda escondida a cada morte (o dano dos inimigos que cai).
- Capturas só do que está no build do jam; nada de arte de conceito.

## 7. O que não consegui conferir

- **Esc: pausa** está na coluna "se sobrar tempo" do plano. Se a pausa não entrar, a linha sai.
- **Beehave:** não sei se a trilha do Vigia (Diretor Técnico) vai usá-lo. Se não usar, a linha sai.
- **Sons e música:** se os laços do ElevenLabs e a música sintetizada entram no build do jam depende do Diretor de Áudio, que responde a sua parte agora.
- **Controle de videogame:** tirei da lista. O plano não fala de controle, e a tecla Q da Hora Parada não tem botão definido no controle. Volta se alguém testar.
- **Os termos de uso comercial do ElevenLabs e do Higgsfield:** estão "informados pelo chefe" em `production/CREDITOS.md`; ninguém leu os termos.
- **"Código escrito com Claude":** conforme o chefe informou.
- **"A maioria precisa de 2 a 4 tentativas"** é a meta do Game Designer, ainda sem nenhuma pessoa de fora ter jogado (risco 3 do plano). Se o teste de 11/12 mostrar outra coisa, a frase muda.
- **O `LICENSE` da raiz** (MIT, em nome de "Donchitos") parece ser do modelo de estúdio, não do jogo: o chefe decide se ele vai aos créditos.

## 8. Se o corte tirar algo na produção

| Se sair | O que muda aqui |
|---|---|
| Os riscos na parede | Na abertura: "Você acorda no pé da torre do Relojoeiro. Já esteve aqui antes." / "You wake at the foot of the Clockmaker's tower. You have been here before." |
| As cartas | Sai a linha das cartas |
| O Tique | Sai "e o Tique, que ataca em bando" |
| O Vigia (queda segura: a sala 4 vira o fim) | Frase A: "Dia 4.381. Suba a torre do Relojoeiro. Ela nunca deixou ninguém passar." Na descrição, "no fim, o guardião..." vira "no fim, um autômato de friso dourado". Duração: uns 5 minutos |
| A Hora Parada (plano B do risco 2) | A linha passa a ser: "Hora Parada: encha a Corda e pare o tempo por 2 segundos." |
