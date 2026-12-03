# TIMERUSH — Corte do jam (subida, vitória e o que fica fora)

**[GD] 02/12/2026, v3 (22:58): Vigia 3000 → 5000 e meta fixada na esquiva 0,5 (quem vota), depois do robô que luta com o chefe; v2 em `design/antigo/corte-do-jam_v2_2026-12-02.md`.** v2 (22:50) depois da medida do Programador de Gameplay (`production/TIME.md` 22:35; logs em `E:\TIMERUSH-rascunhos-2026-12-02\ferramentas\robo-vigia\2026-12-02_224648_d0.7\`): venceu 10 de 10, com **0 mortes**. Luta de **36 a 55 s** (mediana ~39); **8 a 36** de vida perdida na luta (mediana ~22). Partida de 259 a 289 s. **As salas cobram:** o robô chegou à porta com **21 a 100** de vida (mediana ~61) antes da cura total; a cura de +10 fica. O Vigia caiu rápido porque o robô ataca quase sem parar e chega com 3 cartas no N2 ou N3. **Vida 3000 → 5000:** a luta fica ~1,67× mais longa (60 a 92 s para o robô; ~90 a 110 s para uma pessoa, que bate menos). O dano sobe na mesma proporção, para ~37 de mediana. O dano dos golpes e as pausas da v2 ficam.

**Conta da v2 (antes da medida):** o dano esperado por golpe cai para ~39% do de antes, e as pausas maiores cortam ~12% dos golpes numa luta de ~93 s. Com 22:35 como base (~200 perdidos em média), o robô de esquiva 0,7 deve perder **~70 (60 a 85)** e vencer quase sempre com 100 de vida. Com esquiva 0,5, perde ~120 e vence 3 a 7 de 10. Com 0,3, perde ~165 e não vence. Um golpe de 8 a 10 tira 8 a 10% da vida: ainda dói. Com as cartas das 6 ofertas, uma pessoa derruba o Vigia em ~60–90 s.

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
**`assets/data/boss_vigia.json`:** `vigia.max_health` **5000** (v3) e os 6 números da tabela de §1.2.
**`assets/data/combat_rooms.json` (v2):** `tower.ascent.heal` 20 → **10**. Campo novo na sala **`ascent_heal`**: vale no lugar de `tower.ascent.heal` na subida **para** aquela sala. Em `mostrador_iv`: **`"ascent_heal": 100`**. Código: `tower_run.gd`, `_heal` e as 2 chamadas leem `ascent_heal` da sala de destino, se existir.
**`assets/data/jam.json`:** campo novo `"final_title_boss": "fim.vitoria"`. Em `src/ui/run_screens.gd`, `show_final` usa esse título quando `boss_win` for verdadeiro (1 linha; o dono do arquivo aplica).
**`locales/narrativa.csv`:** chave nova `fim.vitoria` (pt e en), escrita pelo Diretor de Narrativa.
Nada muda em `cards.json`, `hora_parada.json` nem `ui_hora_da_sala.json`.

**Fica fora do jam:** traço do elite; os 2 combos que faltam (Pressa+Pausa, Eco+Ferrugem); 3ª fase do Vigia (Ponteiro do Chão); raridade, moeda e loja; salas com chão ou cenário novos; inimigos novos; tempo da partida ou placar na tela final; torre do salão (só teste). **Se as salas 5 e 6 não estiverem verdes em 06/12:** volta-se a 4 salas + Vigia (com os números de §1.2 e a cura total na porta). A vitória cai para ~6 min de pessoa, e os 10 minutos de quem vota passam a depender de uma morte e de uma 2ª tentativa.
**Risco:** as salas 5 e 6 repetem o chão das salas 3 e 4. O que as diferencia são as ondas, a Hora e a placa do andar. Se o Diretor de Arte quiser, o campo `tint` da sala (que já existe) muda a cor sem arte nova; a decisão é dele.

## 4. Como medir sem pessoa (v2; tudo sem janela, `--fixed-fps 60`; a suíte só pelo `tools/suite_vigia.py`)

| # | O que roda | Espera-se |
|---|---|---|
| 1 | `combat_sim_check.gd` e a suíte | 0 falhas; torre de 7 andares terminando em `mostrador_iv`; Horas só nos andares 2 a 5; a subida para `mostrador_iv` cura até 100, as outras +10 |
| 2 | sorteio, 1000 sementes | as 4 Horas em 100% das tentativas, nunca nos andares 1, 6 ou 7; trocas 2↔3 e 4↔5 entre 45% e 55% das sementes; a mesma semente dá a mesma torre |
| 3 | `--autoplay=fight --ate-o-fim --com-oferta --dodge=0.7`, sementes 1 a 10 (também com `--simular-pacote`) | **salas 1 a 6:** 10 de 10 sem morrer; porta do Vigia aos **210 a 260 s**; vida antes da cura total **60 a 100**. A luta com o chefe não conta até existir o robô que luta com ele |
| 4 | o mesmo com `--dodge=0.4` | **morre antes do andar 7 em 3 a 6 de 10**, sempre nos **andares 4 a 6**; quem passa chega à porta com **≤ 50** antes da cura |
| 5 | (só a luta, sem cartas; vale menos que a 6) `bot_jam_b.gd -- --vida=100 --vigia-vida=5000 --uptime=0.5 --runs=10`, sementes 1 e 50 | esquiva 0,7: vence **≥ 8 de 10** em cada semente; luta de **140 a 175 s**; vida perdida com mediana **60 a 85**. Esquiva 0,5: vence **3 a 7 de 10**. Esquiva 0,3: vence **≤ 2 de 10** |
| 6 | **`python tools/robo_vigia.py --dodge D --seeds 1-10`** (o robô que luta com o chefe), com o Vigia a 5000. **Quem vota no jam = esquiva 0,5:** é alguém que joga pela 1ª vez e ainda erra 1 golpe em 2. A meta principal é dele | **0,7:** vence **≥ 9 de 10**; luta de **60 a 95 s**; partida de **290 a 340 s**. **0,5 (meta do jam):** vence a tentativa **5 a 8 de 10**; morre nas salas **≤ 3 de 10** (andares 4 a 6); de quem chega ao Vigia, vence **≥ 6 em 10**. **0,4:** vence **2 a 5 de 10**. **0,3:** vence **≤ 2 de 10** |
| 7 | `tools/robo_explorador.py`, `--minutos=10`, sementes 101 a 105 | 0 alertas altos; ≥ 1 morte e recomeço por semente |
| 8 | P14 (`--build=<estilo>`, `--uptime=0.5`, `--vida=100`) | luta de **55 a 90 s** com cartas. Se ficar abaixo de 55 s, a vida sobe pela regra `vida_medida × 100 ÷ mediana_s`, arredondada para 100, entre **4000 e 6000** (v3) |

**Se o item 6 falhar (v3):** com esquiva 0,5 vencendo menos de 5 de 10 no Vigia, a Estocada D vai a 2 círculos; se ainda faltar, `pause` vai a 3,0 e 2,5. Vencendo mais de 8 de 10, A, B e C ganham +2 de dano (A 12; B 12 e 8; C 10). Com esquiva 0,7 e luta acima de 95 s, a vida vai a 4500; abaixo de 60 s, a 5500.
**Se o item 4 falhar:** menos de 3 mortes → `ascent.heal` 10 → 5. Mais de 6 → 10 → 15. As ondas não mudam.
**Só uma pessoa confirma:** a vitória na 1ª vez em 8 a 12 min; a sessão de quem vota passando de 10 min; se a tela final se entende (QA, itens 9 e 11). Os tempos de pessoa vêm de conta (luta ~1,7× a do robô), não de partida medida.
