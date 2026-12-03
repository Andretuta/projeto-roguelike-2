# Inimigos: tiro ou efeito próprio, armas 3D e polimento da jogabilidade

**Dono:** [2] Game Designer · **Data:** 01/12/2026 · **Pedido:** ordem geral do chefe de 01/12 (3D em tudo; "cada personagem tem de ter o seu tiro ou efeito próprio, visível").
**Conferido no código e nos dados de hoje:** `assets/data/combat_enemies.json`, `assets/data/boss_vigia.json`, `src/ai/ranged_enemy.gd`, `src/gameplay/projectile.gd`, `src/boss/vigia_attack.gd`, `src/gameplay/hero.gd`, `assets/data/audio_events.json`, `assets/data/vfx_jam.json`. **Nada foi jogado por pessoas.** As contas de esquiva são feitas com os números dos dados.

**Resumo:** os números de combate não mudam, com uma exceção: a trava da Estocada do Vigia (D) passa de 0,25 s para 0,35 s, porque hoje ela não é escapável andando (§2.4). O resto é **o que se vê e o que se ouve**: cada inimigo ganha uma marca própria, ligada ao golpe que ele já tem. Os de longe (Atirador e Vigia) têm tiro. Os de perto (Corda-Curta e Tique) têm um efeito próprio no golpe, no aviso e na brecha, e **não ganham tiro** (motivo no §1 e decisão do usuário no §5).

## 1. Regras de leitura (valem para todo efeito de inimigo)

1. **Só o vermelho do chão diz onde dói.** A área vermelha no chão é igual à área real e é desenhada pela engine. Nenhum modelo 3D, rastro ou partícula substitui esse aviso, e ele fica sempre por cima de qualquer efeito.
2. **Coisa que fere em voo leva vermelho; o resto nunca.** Isso vale para o ponteiro do Atirador, o anel da Badalada e os círculos da Estocada. Faísca, vapor, morte, brecha e rastro de golpe que já bateu usam a cor do metal (cobre, latão fosco, ferro ou vapor cinza), com clarão de no máximo #C9D6E8.
3. **Inimigo nunca usa cor de naipe** (âmbar da Pressa, ciano da Pausa, roxo do Eco, verde-azinhavre da Ferrugem) nem o ciano do anel do herói. Assim o jogador sabe que efeito colorido é dele.
4. **A sombra no chão é a posição real.** Todo projétil e toda lâmina que cai tem sombra no chão, onde fica o acerto. A ponta do ponteiro é o ponto que fere; o corpo do ponteiro fica atrás dela.
5. **Pouco e curto:** rastro de golpe dura no máximo 0,2 s, nenhum efeito de inimigo pinta o chão além do aviso e da sombra, e a morte de inimigo solta no máximo 8 partículas, com no máximo 40 na tela.
6. **Hora Parada:** todo efeito de inimigo congela junto (rastro no ar, ponteiro parado, anel parado) e volta com o piscar de 0,2 s que o projétil já tem.

**Por que os de perto não atiram:** a sala 1 tem até 12 Corda-Curta e as salas 2 a 4 têm bandos de 6 a 8 Tiques. Se cada um tivesse tiro, a tela teria mais de 20 avisos de longe, e o papel "perto × longe" (esquivar o arco × fechar a distância) acabaria. A identidade deles fica no golpe que já têm.

## 2. Ficha de cada inimigo

### 2.1 Corda-Curta: "Patada de Mola" (efeito no golpe; sem tiro)

| Item | Regra |
|---|---|
| Aviso (0,6 s) | Garra erguida. **A chave de corda nas costas gira cada vez mais rápido e para seca na trava** (últimos 0,15 s). No chão, o arco vermelho de 100° e 1,9 U (já existe) |
| Golpe (0,12 s) | Três riscos curvos de cobre seguem exatamente o arco do chão, a uns 40 px de altura, e somem em 0,15 s. Faísca de cobre no acerto |
| Velocidade / alcance / dano | Varre o arco em 0,12 s · 1,9 U · 7 (sem mudança) |
| Brecha (0,9 s) | A chave gira solta para trás e sai um fio de vapor cinza. Isso diz "pode bater" sem pôr nada no chão |
| Como se esquiva | Recuar 0,5 U basta (0,09 s andando, saindo de 1,5 U). Também dá para esquivar através dele: os 0,18 s de invencibilidade cobrem os 0,12 s do golpe |
| Morte | A mola salta para fora girando (0,4 s, não fere) |

### 2.2 Tique: "Mordida de Catraca" (efeito no golpe; sem tiro)

| Item | Regra |
|---|---|
| Aviso (0,5 s) | O corpo abaixa, a mandíbula abre, a chavinha para e o tique-taque acelera. No chão, o arco vermelho de 80° e 1,0 U (já existe) |
| Golpe (0,10 s) | **Pulinho só no desenho** (o corpo avança uns 0,3 U na animação e volta; a área de acerto não muda) e o estalo da catraca, com 3 a 4 faíscas de latão fosco |
| Velocidade / alcance / dano | 1,0 U · 4 (sem mudança) |
| Como se esquiva | Recuar 0,2 U (0,04 s). O perigo é o número de Tiques, não o golpe: no máximo 2 mordem ao mesmo tempo (ficha `swarm`) |
| Morte | A chave voa girando e soltam-se até 6 engrenagens pequenas (0,4 s). Um bando de 8 morrendo junto fica dentro do teto de 40 partículas |

### 2.3 Atirador de Ponteiros: "Ponteiro de Besta" (tiro)

| Item | Regra |
|---|---|
| Aviso (0,8 s) | Um ponteiro de relógio carregado na besta, e o mostrador da cabeça gira até apontar para o herói. No chão, a linha vermelha segue o herói, trava e pisca nos últimos 0,2 s (já existe) |
| Tiro | **Ponteiro de relógio de ferro escuro** (modelo 3D próprio, §3), voando reto a 84 px de altura, com a ponta para a frente e um rastro vermelho fino de 1 U atrás. A sombra no chão é a posição real (regra 4) |
| Velocidade / alcance / raio / dano | 10 U/s · 14 U · 0,25 U · 8 · 3,0 s entre tiros (sem mudança) |
| Como se esquiva | **Um passo de lado depois da trava**: sair 0,35 U da linha leva 0,06 s andando. O ponteiro leva 0,6 a 0,8 s para chegar a quem está a 6 a 8 U. Também dá para esquivar através dele |
| Fim | No pilar, crava e fica 0,5 s, depois some. No fim do alcance, cai no chão e some em 0,3 s. **Cravado ou caído não fere.** No herói, estoura (já existe) |
| Hora Parada | Para no ar com o rastro e pisca 0,2 s antes de andar (já existe) |

### 2.4 O Vigia: Badalada e Estocada são os tiros; Varredura e Pêndulo são golpes

| Golpe | O que se vê (além do vermelho no chão, que já existe) | Números (sem mudança, menos D) | Como se esquiva |
|---|---|---|---|
| **A. Varredura** | Braço esquerdo com os dois ponteiros-lâmina; rastro de latão fosco no arco, por 0,20 s | 100°, 6,5 U, 20 de dano, trava 0,25 s | Esquiva de lado: a 3 U do corpo, a borda do arco fica a cerca de 2,3 U, e a esquiva anda 3,2 U. **Só a invencibilidade não basta**: o golpe dura 0,20 s e a invencibilidade dura 0,18 s |
| **B. Pêndulo** | Peso em lente na ponta de uma haste longa; rastro na ida e na volta. **Entre a ida e a volta (0,9 s), a área continua no chão, com contorno piscando** | 180°, 5,5 U, 22 + 14 de dano | Esquiva para trás (de 3 U vai para 6,2 U, fora dos 5,5) ou passar para as costas dele. Depois da ida, sobram 0,9 s para sair andando |
| **C. Badalada** (tiro: onda de som) | A cabeça incha e o círculo de 2,5 U pulsa (já existe). Sai um anel vermelho de 1 U de largura (já existe) com finas linhas de latão subindo dele, como som visível | 7 U/s, até 18 U, 18 de dano | **Esquivar para dentro do anel.** Indo contra ele, a passagem leva cerca de 0,06 s, coberta pela invencibilidade. Correr não adianta: o anel (7 U/s) é mais rápido que o herói (5,5 U/s) |
| **D. Estocada de Ponteiros** (tiro: lâminas que caem, só na fase 2) | Ele ergue os dois ponteiros. Para cada um dos 5 círculos, um ponteiro-lâmina gigante (modelo 3D próprio) cai do alto: a sombra cresce no círculo durante o aviso, a lâmina crava em 0,15 s, fica cravada 0,6 s e some (cravada não fere) | 5 círculos de 1,4 U, um a cada 0,4 s, 18 de dano cada, aviso de 0,9 s; **trava passa de 0,25 s para 0,35 s** | Andar sem parar. Com a trava nova, quem anda em linha reta está a 1,9 U do centro quando a lâmina cai. O raio que fere é 1,5 U (1,4 + 0,1 do herói) |

**Correção de D (decisão minha, 01/12):** o documento dizia "quem anda sem parar não é atingido", mas com trava de 0,25 s o herói anda só 1,375 U (5,5 × 0,25), menos que os 1,5 U que ferem. O [2] Programador de Gameplay tinha apontado isso. Com 0,35 s, o herói anda 1,925 U e passa com folga de 0,4 U. O aviso continua de 0,9 s (o mínimo do chefe é 0,7 s). Muda só `attacks.D.aim_lock` em `boss_vigia.json`: 0.25 passa a 0.35. Já atualizei `versao-jam-dados.md` §4.

## 3. Armas que valem modelo 3D próprio

O critério é um só: **a peça sai do corpo ou é vista em todo quadro do herói.** Arma presa ao corpo de inimigo fica no modelo do corpo (o Tripo já gerou o Corda-Curta e o Atirador com elas).

| Prioridade | Arma | Modelo próprio? | Motivo | Ferramenta sugerida |
|---|---|---|---|---|
| 1 | **Espada do herói** | Sim | Aparece em todo quadro. A ponta é o ponto do rastro do golpe, e o rastro tem de cobrir 1,6 U e 120° (golpe 3: 2,0 U e 160°) | Tripo (só o chefe opera) |
| 1 | **Ponteiro do Atirador** (o tiro) | Sim | É o objeto de inimigo mais visto na tela e sai do corpo. Peça plana e simples; é renderizada em 16 direções | Blender (rápido e exato) ou Tripo |
| 2 | **Ponteiro-lâmina do Vigia** (D) | Sim | Cai do alto, sozinho, 5 vezes por golpe. É o mesmo desenho dos ponteiros do braço esquerdo | Tripo, junto com o Vigia |
| — | Besta do Atirador | Não | Já está no corpo gerado. Só separar se o [2] Animador Técnico 3D precisar do recuo da besta (decisão dele) | — |
| — | Braço-pêndulo do Vigia | Não | Faz parte do corpo e do esqueleto. Pedido ao desenho de origem: haste longa e fina com peso em lente, **silhueta diferente do inimigo Pêndulo** | — |
| — | Garra do Corda-Curta, mandíbula do Tique | Não | Corpo | — |

**Pedido aos animadores (não é arma):** a **chave de corda** do Corda-Curta, do Tique e do Vigia precisa de **osso próprio**, porque ela é o aviso (gira mais rápido e para na trava) e a brecha (gira solta).

## 4. Dados, sons e aceites

**Números de jogo:** ficam onde já estão (`combat_enemies.json`, `boss_vigia.json`). A única mudança é D `aim_lock` 0.35.

**Números de efeito:** bloco novo `enemy_fx` em `assets/data/vfx_jam.json`, do [2] Artista Técnico. A proposta abaixo é ponto de partida: ele muda tamanho e cor, mas não os tempos ligados à área.
```json
"enemy_fx": {
  "limits": { "trail_max_s": 0.2, "death_particles_max": 8, "screen_particles_max": 40 },
  "corda_curta": { "swipe_trail_s": 0.15, "swipe_height_px": 40, "recovery_steam": true, "death_spring_s": 0.4 },
  "tique": { "bite_lunge_u": 0.3, "bite_sparks": 4, "death_parts": 6, "death_s": 0.4 },
  "atirador_ponteiros": { "bolt_trail_u": 1.0, "stuck_in_pillar_s": 0.5, "floor_fade_s": 0.3, "directions": 16 },
  "vigia": { "swipe_trail_s": 0.2, "ring_rise_px": 24, "stab_fall_s": 0.15, "stab_stuck_s": 0.6 }
}
```

**Sons ([2] Diretor de Áudio):** os eventos de aviso, golpe, tiro e morte dos 4 já existem em `audio_events.json`. Faltam:
- `enemy_cordacurta_recover`: corda soltando, na brecha;
- `enemy_atirador_projectile_stick`: ponteiro cravando no pilar e caindo no chão;
- `boss_vigia_stab_land`: a lâmina cravando, um por círculo, e não uma vez por golpe;
- `hero_dodge_close`: a "esquiva no tempo certo" do §6, item E1.

Regra: o aviso de cada inimigo tem som próprio, porque o jogador ouve antes de ver quem está fora da tela.

**Critérios de aceite (testes automáticos, sem janela):**
1. **Estocada escapável:** robô andando reto a 5,5 U/s, em direção sorteada, 200 golpes D com o Vigia sem cartas: **0 acertos**. Com a trava antiga (0,25 s), o mesmo teste deve acertar, o que prova que o teste mede.
2. **Badalada:** robô parado que esquiva contra o anel quando a borda está a 1,0 U: 0 acertos em 100. Robô parado sem esquivar: 100 acertos em 100.
3. **Ponteiro:** robô que dá um passo de lado de 0,5 U no instante da trava: 0 acertos em 100 tiros, de 6 a 8 U.
4. **Corda-Curta:** robô que recua 0,6 U na trava: 0 acertos em 100.
5. **Pêndulo:** em todo quadro entre a ida e a volta, `warning_points()` do Vigia não fica vazio.
6. **Leitura:** em 600 quadros da sala 2 com efeitos ligados, o aviso vermelho é desenhado depois (por cima) de todo efeito de inimigo, e nunca há mais de 40 partículas de inimigo na tela.
7. **Cores:** nenhuma cor de `enemy_fx` está a menos de 30° de matiz das 4 cores de naipe nem do ciano do herói (script lendo `vfx_jam.json`).
8. **Hora Parada:** durante a Hora Parada, rastros, ponteiros, anel e lâminas não andam (posição igual em 2 quadros seguidos).

## 5. Decisão do usuário (uma)

- **Inimigos de perto sem tiro:** o Corda-Curta e o Tique ficam com efeito próprio no golpe e não ganham ataque de longe. Recomendo assim, pelos motivos do §1: leitura da tela e papéis perto × longe. Se o usuário quiser tiro para eles, o custo é um ataque novo em código e o rebalanceamento das salas 1 a 4.

## 6. Polimento da jogabilidade (golpe, esquiva, Hora Parada), em ordem

Ordem: primeiro o que o jogador sente a cada segundo, depois o que sente uma vez por sala. Conferi no código se cada item existe; nada foi jogado por pessoas. A coluna "Hoje" diz o que achei.

| # | Item | Hoje | Aceite | Dono sugerido | Tamanho |
|---|---|---|---|---|---|
| G1 | **Rastro da espada 3D = área real** (1,6 U e 120°; golpe 3: 2,0 U e 160°) em todas as direções | A espada 3D é nova; não conferi se bate | Foto sem janela das 8 direções com o contorno da área por cima: o rastro não passa da área nem fica 0,2 U aquém dela | Artista Técnico + Programador de Gameplay | P |
| E1 | **"Esquiva no tempo certo" sentida:** quando um golpe atravessa o herói invencível, faísca branca curta, som `hero_dodge_close` e 0,03 s de pausa | O sinal `hit_avoided` existe, mas só a carta Instante Perfeito o usa | Teste: o sinal dispara o efeito e o som 1 vez por golpe evitado | Programador de Gameplay + Artista Técnico + Áudio | P |
| G3 | **Número de dano** sobre o inimigo: branco no golpe, maior no golpe 3 e na Badalada, na cor do naipe quando vem de carta | Não existe no código | Teste: cada acerto cria 1 número com o dano final arredondado, que some em 0,6 s; no máximo 12 na tela | Programador de UI e HUD | M |
| H1 | **Marca mostra o dano guardado:** na Hora Parada, o número acumulado fica sobre cada inimigo marcado e cresce a cada golpe | A marca existe (pinos); o número, não | Teste: depois de 3 golpes (20, 20, 35), o rótulo mostra 75 | Programador de UI e HUD | P |
| H2 | **Fim da Hora Parada avisado:** no último 0,5 s, a cor volta aos poucos e o tique-taque volta a tocar | Não conferi o último 0,5 s | Teste: a dessaturação começa a cair em `duration − 0,5` | Artista Técnico + Áudio | P |
| H3 | **Estalo com peso:** soma total grande no centro da tela + pausa de 0,07 s no último pulso + tremor de 9 px | Existem pulsos, faixa e clarão; não existe soma total nem pausa final | Teste: o rótulo de soma é igual à soma dos danos do Estalo | Programador de UI e HUD + Gameplay | P |
| E2 | **Esquiva legível:** fantasmas do herói durante os 0,22 s (2 cópias, 35% e 15%), só nos 0,18 s de invencibilidade | O rastro de esquiva existe (`_trail_gap`); não conferi se ele marca o fim da invencibilidade | Foto: as cópias param quando a invencibilidade acaba | Artista Técnico | P |
| H4 | **Hora Parada negada** (Corda abaixo de 100): o medidor treme e toca o som `denied` | O som existe; não conferi o tremor | Teste: apertar Q com Corda 99 não para o tempo e dispara `denied` uma vez | Programador de UI e HUD | P |
| G4 | **Badalada pronta:** brilho de 0,2 s no ícone e som `hero_special_ready` | O sinal `special_ready` existe; não conferi o ícone | Teste: o sinal dispara o efeito 1 vez por recarga | Programador de UI e HUD | P |
| E3 | **Esquiva contra pilar desliza, não para seca** | Não conferi | Teste: esquiva a 45° contra um pilar anda mais de 2 U | Programador de Gameplay | P |
| G5 | **Herói virado para o mouse no 1º quadro do preparo**, e não girando devagar, nas 8 direções do modelo 3D | A direção é lida no início do golpe; não conferi o desenho | Foto das 8 direções no 1º quadro do golpe | Animador Técnico 3D | P |

**Já está certo (conferido):** a pausa de acerto vale a maior pedida no quadro e não soma por inimigo (`combat_world.gd`, `request_hitstop`). Golpe em 8 Tiques pausa 0,04 s.

**Se faltar tempo**, corta de baixo para cima (G5 sai primeiro). G1 e E1 não saem: são o que mais muda a sensação pelo menor trabalho.
