# TIMERUSH — Corte do jam (subida, vitória e o que fica fora)

**[GD] 02/12/2026, v4 (23:20), confirmado pelo robô às 23:45 e fechado:** o Vigia volta a doer (dano × 1,5), vida 5000 fica, e as metas passam a ser por tentativa. Cópias em `design/antigo/` (`corte-do-jam_v1`, `_v2` e `_v3`). **v3 (22:58):** Vigia 3000 → 5000 e meta fixada na esquiva 0,5 (quem vota). **v2 (22:50)** depois da medida do Programador de Gameplay (`production/TIME.md` 22:35; logs em `E:\TIMERUSH-rascunhos-2026-12-02\corte-do-jam\`). v1 em `design/antigo/corte-do-jam_v1_2026-12-02.md`. **O que mudou na v2:** Vigia com dano menor e pausas maiores; cura total na subida para o Vigia; cura das outras subidas de 20 para 10; metas de §4 reescritas para o que os robôs medem. Pedido original do chefe `82c37aff` (bloqueio do `production/qa/plano-jam.md`, itens 9 e 11). Sem arte nem sistema novo: as salas 5 e 6 são **só dados**, feitas com o `mold` de salas que já existem. Base: `combat_rooms.json`, `boss_vigia.json`, `jam.json`, `cards.json`, `src/ui/run_screens.gd`.

## 1. A subida: 6 salas + Vigia (7 andares)

| Andar | Sala (molde) | Inimigos (onda 1 sentinela · 2 · 3) | Orçamento · vida | `par_seconds` | Hora |
|---|---|---|---|---|---|
| 1 | `casa_pesos_1` (como está) | 3 CC · 4 CC + 2 At · 5 CC + 2 At | 64 · 1100 | 45 | — |
| 2 ↔ 3 | `casa_pesos_2` (como está) | 3 CC · 6 Tq + 3 CC + 1 At · 8 Tq + 3 CC + 2 At | 62 · 1100 | 45 | sorteada |
| 3 ↔ 2 | `casa_pesos_3` (como está) | 2 CC + 1 At · 4 CC + 1 At + 4 Tq · 4 CC + 2 At + 6 Tq | 66 · 1150 | 45 | sorteada |
| 4 ↔ 5 | `casa_pesos_4` (como está, 1 elite) | 3 CC · 3 CC + 2 At + 6 Tq · **elite** + 2 CC + 1 At + 6 Tq | 68 · 1180 | 50 | sorteada |
| 5 ↔ 4 | **`casa_pesos_5` NOVA** (molde `casa_pesos_3`: a sala dos atiradores) | 2 CC + 1 At · 4 CC + 2 At + 6 Tq · 3 CC + 3 At + 6 Tq | 72 · 1215 | 50 | sorteada |
| 6 | **`casa_pesos_6` NOVA** (molde `casa_pesos_4`: **2 elites**, a prova final) | 3 CC · 3 CC + 2 At + 8 Tq · **2 elites** + 1 At + 6 Tq | 74 · 1256 | 55 | nenhuma |
| 7 | `mostrador_iv`: **o Vigia** | chefe, 2 fases | **3000** (era 2400) | — | nunca |

CC Corda-Curta (custo 4, vida 75) · At Atirador (4, 50) · Tq Tique (1, 20) · elite `corda_dupla` (12, 188). Seis ofertas de carta (depois das salas 1 a 6), mais a Oferta da Porta a partir da 2ª tentativa. A misericórdia não muda.

### 1.1 Vida do herói na subida (v2)
- **Teto de vida: fica 100.** Não sobe com os andares.
- **Subidas 1 a 5 (entre as salas): +10** (era +20). Com +20, o robô de esquiva 0,4 chegava ao Vigia em 10 de 10: as salas não cobravam nada.
- **Subida 6 (para o Vigia): cura TOTAL, até 100.** É o momento antes do chefe: a torre dá corda no herói. A luta com o Vigia vale por si e se mede com `--vida=100`.
- **Conta com as perdas medidas pelo robô em cada sala** (10 sementes; os logs de 22:35 refeitos com a cura nova, sem rodar o jogo de novo):

| Cura entre salas | Esquiva 0,7: morre nas salas · vida antes da cura total | Esquiva 0,4: morre nas salas (andar) · vida antes da cura total |
|---|---|---|
| +20 (antes) | 0/10 · 99–100 | 0/10 · 37–92 |
| **+10 (v2)** | **0/10 · 64–100** | **4/10 (andares 4, 5, 5, 6) · 14–45** |
| +5 | 0/10 · 34–93 | 9/10 (andares 4 a 6) |

### 1.2 O Vigia (v4): vida 5000, dano da v2 × 1,5, pausas da v2
**Medido às 22:35 (`bot_jam_b`, vida do Vigia 3000, uptime 0,5, esquiva 0,7):** a luta durou 91–95 s e o herói perdeu **166 a 220** de vida, contra 40–60 de meta. Nem com 2400 o robô batia a meta. O dano vem do número de golpes e, sobretudo, da Estocada D (5 círculos de 18).
**Números novos (`boss_vigia.json`, bloco `vigia`):**

| Campo | Era | Fica |
|---|---|---|
| `attacks.A.damage` | 20 | ~~10 (v2)~~ **15** (v4) |
| `attacks.B.hits` | 22 e 14 | ~~10 e 6 (v2)~~ **15 e 9** (v4; o `at` fica igual) |
| `attacks.C.damage` | 18 | ~~8 (v2)~~ **12** (v4) |
| `attacks.D.count` · `attacks.D.damage` | 5 · 18 | **3** · ~~8 (v2)~~ **12** (v4) |
| `phases[0].pause` · `phases[1].pause` | 2,0 · 1,5 | **2,5 · 2,0** |
| `max_health` | 3000 | **5000** (v3; o teto do Estalo acompanha, 12% = 600) |

Avisos, travas, áreas e brechas não mudam: a leitura fica igual, só dói menos e há mais respiro entre um golpe e outro.
**v3 (22:58), medido com o robô que luta com o chefe** (`tools/robo_vigia.py`, esquiva 0,7, Vigia 3000; `E:\TIMERUSH-rascunhos-2026-12-02\ferramentas\robo-vigia\2026-12-02_224648_d0.7\`): 10 vitórias em 10, 0 mortes, luta de 36 a 55 s, 8 a 36 de vida perdida na luta. As salas cobram (porta com 21 a 100 de vida, mediana ~61). Decisão: vida 3000 → 5000.

**v4 (23:20), medido com o Vigia a 5000** (`tools/robo_vigia.py --dodge D --seeds 1-10`; `E:\TIMERUSH-rascunhos-2026-12-02\ferramentas\robo-vigia\` pastas `..._d0.7`, `..._d0.5`, `..._d0.4` e `..._d0.3` das 22:55 às 23:11). O robô joga até vencer, então o número que vale é **vitórias ÷ tentativas**:

| Esquiva | Tentativas para 10 vitórias | Vitória por tentativa | Mortes (andar) | Luta com o Vigia (mediana) | Vida perdida no Vigia (mediana) | Porta antes da cura (mediana) |
|---|---|---|---|---|---|---|
| 0,7 | 10 | 100% | 0 | 64,8 s | 43 | 65 |
| 0,5 | 13 | 77% | 3 (4, 5, 6) | 69,8 s | 59 | 52 |
| 0,4 | 14 | 71% | 4 (3, 4, 5, 5) | 64,0 s | 64,5 | 38,5 |
| 0,3 | 23 | 43% | 13 (3 ×2, 4 ×2, 5 ×7, 6 ×2) | 70,6 s | 63 | 47 |

**Leitura:** a duração está certa (58 a 94 s) e as salas fazem o seu papel (as mortes caem nos andares 3 a 6, a maioria no 5). Mas **o Vigia não matou ninguém em 50 lutas**: com 100 de vida na porta, a perda máxima ficou abaixo de 100, e quase não muda com a esquiva (43 a 64). Um chefe que nunca mata não é o fim da subida. **Decisão v4:** o dano dos golpes volta a subir, **× 1,5** sobre a v2 (A 15; B 15 e 9; C 12; D com 3 círculos de 12). Vida 5000, pausas e cura total ficam. **Conta:** a perda no Vigia vai a ~65 (esquiva 0,7), ~88 (0,5) e ~95 (0,3). Ele mata ~5% com 0,7, ~35% com 0,5 e ~55% com 0,3. Por tentativa, a vitória fica em ~95% (0,7), ~50% (0,5) e ~20% (0,3). Os avisos não mudam: dói mais, mas lê-se igual.

**Conta da v2 (antes das medidas):** o dano esperado por golpe cai para ~39% do de antes, e as pausas maiores cortam ~12% dos golpes numa luta de ~93 s. Com 22:35 como base (~200 perdidos em média), o robô de esquiva 0,7 deve perder **~70 (60 a 85)** e vencer quase sempre com 100 de vida. Com esquiva 0,5, perde ~120 e vence 3 a 7 de 10. Com 0,3, perde ~165 e não vence. Um golpe de 8 a 10 tira 8 a 10% da vida: ainda dói. Com as cartas das 6 ofertas, uma pessoa derruba o Vigia em ~60–90 s.

**v4 confirmado (23:45), Vigia 5000 com o dano × 1,5** (`tools/robo_vigia.py`, 10 sementes por esquiva; pastas `2026-12-02_232155_d0.7`, `_232831_d0.5` e `_233723_d0.3` na mesma pasta `robo-vigia`):

| Esquiva | Vitória por tentativa | Mortes (andar) | O Vigia mata (de quem chega) | Luta (mediana) | Vida perdida no Vigia (mediana) |
|---|---|---|---|---|---|
| 0,7 | 10/11 = **91%** | 1 (7) | 9% | 59,6–93,5 s (62,2) | 63 |
| 0,5 (quem vota) | 10/15 = **67%** | 5 (6 ×2, 7 ×3) | 23% | 57,7–93,2 s (64,9) | 78 |
| 0,3 | 10/24 = **42%** | 14 (4 ×3, 5 ×4, 6 ×3, 7 ×4) | 29% | 58,2–92,8 s (69,8) | 82 |

**Decisão: o v4 fica e fecha o corte.** Com esquiva 0,5, a meta do jam: 67% contra 45–65% e o Vigia matando 23% contra 25–45%. As duas diferenças são de **1 morte em 15 tentativas**, dentro do ruído de 10 sementes. O botão "+2 de dano" levaria o 0,7 para baixo de 90%. A esquiva 0,3 fica em 42% (meta ≤ 30%) por dois motivos que não existem numa pessoa. O robô, quando reage, esquiva no instante perfeito. E, como ele joga até vencer, a misericórdia (−7% de dano por morte, até 3) deixa mais fáceis as tentativas depois das mortes. **Meta do 0,3 revista para ≤ 45%.** O chefe agora mata (9%, 23% e 29%), a luta dura 58–94 s, e as mortes se espalham entre os andares 4 a 7. **Sessão de quem vota (0,5, tempo de jogo do robô):** 288 a 606 s até a 1ª vitória; uma pessoa, ~1,5–1,7× mais lenta nas salas, fica com ~8 a 15 min. Isso passa dos 10 min sempre que há pelo menos uma morte.

### 1.3 Duração (v2)
**Robô (tempo de jogo, `--fixed-fps 60`):** salas 1–6 em 25–31 s cada; ~225–250 s até a porta do Vigia; Vigia ~90 s. **Vitória de robô: ~5,5 a 6 min.**
**Pessoa (conta, não medida):** a luta perto do `par_seconds` (45–55 s, ~1,7× o robô), mais ~10 s lendo cada oferta, mais 6,5 s por subida: **~6,7 min** até a porta. Vigia com cartas: 60–90 s. **Vitória: ~8 a 9 min.** Quem ainda não domina morre nos andares 4–6 (~4,5 a 6,5 min) ou no Vigia (~8 min).
**Os 10 minutos de quem vota vêm da sessão, não de uma tentativa.** O SDK conta o tempo com a aba visível, e a morte e o recomeço contam. Sessão típica: 1ª tentativa morre (~5–8 min) + 2ª com a Oferta da Porta e a misericórdia (~8 min) = **13 a 16 min**. Quem vence de primeira fecha ~8–9 min; o "Jogar de novo" (semente nova, Horas novas) leva aos 10. **Não acrescento ondas:** mais do mesmo cansa antes de dar tempo, e elas mudariam a conta de 1.1, que já está medida.

## 2. Vitória e tela final

- **Condição de vitória:** a vida do Vigia chega a 0. É o que já existe: ele para, o vidro quebra e a chave gira por 3 s; depois vem `show_final(dia, boss_win = true)`. Não há outra condição: morrer antes do Vigia é derrota, e a tentativa recomeça.
- **O que a tela diz hoje:** "Continua." + "Dia {n}. A quarta hora passou." (`fim.dia`) + "Jogar de novo". **"Continua." não diz que o jogador venceu.** Na vitória sobre o Vigia, o título passa a ser uma chave nova: **`fim.vitoria`**. O texto em pt e en é do **Diretor de Narrativa**. Ele tem de dizer, numa linha curta, que o Vigia caiu e a torre parou para o herói. "Continua." fica só para a torre sem chefe (testes).
- "Dia {n}. A quarta hora passou." fica (o mostrador do Vigia é o IV). "Jogar de novo" fica. A fala `hist.morte.depois` já cobre quem morre depois de ter vencido uma vez.

## 3. O que muda nos dados (o Programador de Gameplay aplica)

**`assets/data/combat_rooms.json`, bloco `tower`:**
- `floors`: `["casa_pesos_1","casa_pesos_2","casa_pesos_3","casa_pesos_4","casa_pesos_5","casa_pesos_6","mostrador_iv"]`
- `shuffle`: `[[1, 2], [3, 4]]` (2↔3 como hoje; e o elite ↔ os atiradores, 50%)
- `hours.positions`: `[2, 3, 4, 5]` (as 4 Horas em toda tentativa, em ordem sorteada; a sala 6 fica sem Hora, porque a Hora Cheia faria 2 elites virarem 3)
- `variants.vigia.floors`: a mesma lista de 7 (fica para os testes)

**`assets/data/combat_rooms.json`, bloco `rooms` (2 salas novas; só o que muda do molde, o cenário fica igual ao do molde):**
```json
"casa_pesos_5": {
  "_comment": "Sala 5 do jam, a dos atiradores (design/corte-do-jam.md). Molde casa_pesos_3: mesmo chao, pilares, pontos e cenario.",
  "mold": "casa_pesos_3", "floor": 5, "par_seconds": 50,
  "waves": [
    { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,17],[32,17]] }, { "enemy": "atirador_ponteiros", "positions": [[22,19]] } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 4 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 6 } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 3 }, { "enemy": "atirador_ponteiros", "count": 3 }, { "enemy": "tique", "count": 6 } ] }
  ],
  "wave_variants": [[
    { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,17],[32,17]] }, { "enemy": "atirador_ponteiros", "positions": [[22,19]] } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 3 }, { "enemy": "atirador_ponteiros", "count": 3 }, { "enemy": "tique", "count": 6 } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 4 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 6 } ] }
  ]]
},
"casa_pesos_6": {
  "_comment": "Sala 6 do jam, a prova final antes do Vigia: 2 elites corda_dupla (design/corte-do-jam.md). Molde casa_pesos_4.",
  "mold": "casa_pesos_4", "floor": 6, "par_seconds": 55,
  "waves": [
    { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,12],[30,16],[22,20]] } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 3 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 8 } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 2, "mark": "corda_dupla", "health_scale": 2.5 },
                  { "enemy": "atirador_ponteiros", "count": 1 }, { "enemy": "tique", "count": 6 } ] }
  ],
  "wave_variants": [[
    { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,12],[30,16],[22,20]] } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 2 }, { "enemy": "atirador_ponteiros", "count": 3 }, { "enemy": "tique", "count": 8 } ] },
    { "groups": [ { "enemy": "corda_curta", "count": 2, "mark": "corda_dupla", "health_scale": 2.5 },
                  { "enemy": "corda_curta", "count": 1 }, { "enemy": "tique", "count": 6 } ] }
  ]]
}
```
**`assets/data/boss_vigia.json`:** `vigia.max_health` **5000** (v3) e os números de dano da coluna v4 da tabela de §1.2 (A 15; B 15 e 9; C 12; D 3 círculos de 12); pausas 2,5 e 2,0.
**`assets/data/combat_rooms.json` (v2):** `tower.ascent.heal` 20 → **10**. Campo novo na sala **`ascent_heal`**: vale no lugar de `tower.ascent.heal` na subida **para** aquela sala. Em `mostrador_iv`: **`"ascent_heal": 100`**. Código: `tower_run.gd`, `_heal` e as 2 chamadas leem `ascent_heal` da sala de destino, se existir.
**`assets/data/jam.json`:** campo novo `"final_title_boss": "fim.vitoria"`. Em `src/ui/run_screens.gd`, `show_final` usa esse título quando `boss_win` for verdadeiro (1 linha; o dono do arquivo aplica).
**`locales/narrativa.csv`:** chave nova `fim.vitoria` (pt e en), escrita pelo Diretor de Narrativa.
Nada muda em `cards.json`, `hora_parada.json` nem `ui_hora_da_sala.json`.

**Fica fora do jam:** traço do elite; os 2 combos que faltam (Pressa+Pausa, Eco+Ferrugem); 3ª fase do Vigia (Ponteiro do Chão); raridade, moeda e loja; salas com chão ou cenário novos; inimigos novos; tempo da partida ou placar na tela final; torre do salão (só teste). **Se as salas 5 e 6 não estiverem verdes em 06/12:** volta-se a 4 salas + Vigia (com os números de §1.2 e a cura total na porta). A vitória cai para ~6 min de pessoa, e os 10 minutos de quem vota passam a depender de uma morte e de uma 2ª tentativa.
**Risco:** as salas 5 e 6 repetem o chão das salas 3 e 4. O que as diferencia são as ondas, a Hora e a placa do andar. Se o Diretor de Arte quiser, o campo `tint` da sala (que já existe) muda a cor sem arte nova; a decisão é dele.

## 4. Como medir sem pessoa (v4; tudo sem janela, `--fixed-fps 60`; a suíte só pelo `tools/suite_vigia.py`)

| # | O que roda | Espera-se |
|---|---|---|
| 1 | `combat_sim_check.gd` e a suíte | 0 falhas; torre de 7 andares terminando em `mostrador_iv`; Horas só nos andares 2 a 5; a subida para `mostrador_iv` cura até 100, as outras +10 |
| 2 | sorteio, 1000 sementes | as 4 Horas em 100% das tentativas, nunca nos andares 1, 6 ou 7; trocas 2↔3 e 4↔5 entre 45% e 55% das sementes; a mesma semente dá a mesma torre |
| 3 | `--autoplay=fight --ate-o-fim --com-oferta --dodge=0.7`, sementes 1 a 10 (também com `--simular-pacote`) | **salas 1 a 6:** 10 de 10 sem morrer; porta do Vigia aos **210 a 260 s**; vida antes da cura total **60 a 100**. A luta com o chefe não conta até existir o robô que luta com ele |
| 4 | o mesmo com `--dodge=0.4` | **morre antes do andar 7 em 3 a 6 de 10**, sempre nos **andares 4 a 6**; quem passa chega à porta com **≤ 50** antes da cura |
| 5 | (só a luta, sem cartas; vale menos que a 6) `bot_jam_b.gd -- --vida=100 --vigia-vida=5000 --uptime=0.5 --runs=10`, sementes 1 e 50 | esquiva 0,7: vence **≥ 8 de 10** em cada semente; luta de **140 a 175 s**; vida perdida com mediana **60 a 85**. Esquiva 0,5: vence **3 a 7 de 10**. Esquiva 0,3: vence **≤ 2 de 10** |
| 6 | **`python tools/robo_vigia.py --dodge D --seeds 1-10`** (o robô que luta com o chefe; ele joga até vencer, então conta-se **vitória por tentativa = 10 ÷ tentativas**). **Quem vota no jam = esquiva 0,5:** alguém que joga pela 1ª vez e erra 1 golpe em 2. A meta principal é dele | **0,7:** vitória por tentativa **≥ 90%**; luta de **60 a 95 s**; partida de **290 a 340 s**. **0,5 (meta do jam):** vitória por tentativa **45% a 65%**; mortes nas salas **2 a 4** (andares 3 a 6); o Vigia mata **25% a 45%** de quem chega a ele. **0,4:** **30% a 55%**. **0,3:** **≤ 45%** (revisto no v4; ver §1.2). Em todas, luta de 55 a 95 s |
| 7 | `tools/robo_explorador.py`, `--minutos=10`, sementes 101 a 105 | 0 alertas altos; ≥ 1 morte e recomeço por semente |
| 8 | P14 (`--build=<estilo>`, `--uptime=0.5`, `--vida=100`) | luta de **55 a 90 s** com cartas. Se ficar abaixo de 55 s, a vida sobe pela regra `vida_medida × 100 ÷ mediana_s`, arredondada para 100, entre **4000 e 6000** (v3) |

**Se o item 6 falhar (v4):** com esquiva 0,5, se o Vigia matar menos de 25%, o dano sobe mais 2 em cada golpe (A 17; B 17 e 11; C 14; D 14); se matar mais de 45%, a Estocada D volta a 8 de dano por círculo. Com esquiva 0,7 e luta acima de 95 s, a vida vai a 4500; abaixo de 55 s, a 5500. Vitória por tentativa com 0,5 acima de 65% e o Vigia dentro da faixa: `tower.ascent.heal` 10 → 5.
**Se o item 4 falhar:** menos de 3 mortes → `ascent.heal` 10 → 5. Mais de 6 → 10 → 15. As ondas não mudam.
**Só uma pessoa confirma:** a vitória na 1ª vez em 8 a 12 min; a sessão de quem vota passando de 10 min; se a tela final se entende (QA, itens 9 e 11). Os tempos de pessoa vêm de conta (luta ~1,7× a do robô), não de partida medida.
