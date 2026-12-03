# TIMERUSH — Corte do jam (subida, vitória e o que fica fora)

**[GD] 02/12/2026.** Pedido do chefe `82c37aff` (bloqueio do `production/qa/plano-jam.md`, itens 9 e 11). Sem arte nem sistema novo: as salas 5 e 6 são **só dados**, feitas com o `mold` de salas que já existem. Base: `combat_rooms.json`, `boss_vigia.json`, `jam.json`, `cards.json`, `src/ui/run_screens.gd`.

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

CC Corda-Curta (custo 4, vida 75) · At Atirador (4, 50) · Tq Tique (1, 20) · elite `corda_dupla` (12, 188). Seis ofertas de carta (depois das salas 1 a 6), mais a Oferta da Porta a partir da 2ª tentativa. Cura de +20 em cada uma das 6 subidas. A misericórdia não muda.

**Por que 6 salas: a conta do tempo (pessoa).** Por sala: a luta perto do `par_seconds` (45 a 55 s), mais uns 10 s na oferta (0,8 s até abrir e a leitura das 3 cartas), mais 6,5 s de subida (1,2 + 2,6 + 1,2 de elevador e 1,5 de chegada). Seis salas dão 290 s de luta + 60 de ofertas + 39 de subidas; o Vigia leva uns 90 s. **Total: ~8 min no ritmo do `par_seconds`; ~9 a 10 min para quem vence pela primeira vez** (20% acima do par); uns 6,5 min para quem já domina. **Morte média:** as paredes são a sala 4 (elite) e a 5 (atiradores), que terminam aos **~4,5 min e ~5,5 min**. Quem morre antes cai na 3, aos ~3,3 min. A sessão de quem vota (uma morte e depois uma vitória) passa dos 10 minutos.

**Por que o Vigia vai a 3000:** o robô de G derrubou 2400 em 42 a 46 s, sem cartas e batendo o tempo todo (`--uptime=1`). Uma pessoa bate ~metade do tempo, então leva ~70 a 90 s **sem** cartas; com as 6 ofertas fica bem abaixo dos 80 s. Com 3000, a conta dá ~90 a 110 s sem cartas e ~60 s com uma build boa. O valor final sai da medida P14 (§4), entre **2400 e 3600**. O teto do Estalo acompanha a vida (12%: 360).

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
**`assets/data/boss_vigia.json`:** `vigia.max_health` 2400 → **3000** (provisório até a P14).
**`assets/data/jam.json`:** campo novo `"final_title_boss": "fim.vitoria"`. Em `src/ui/run_screens.gd`, `show_final` usa esse título quando `boss_win` for verdadeiro (1 linha; o dono do arquivo aplica).
**`locales/narrativa.csv`:** chave nova `fim.vitoria` (pt e en), escrita pelo Diretor de Narrativa.
Nada muda em `cards.json`, `hora_parada.json` nem `ui_hora_da_sala.json`.

**Fica fora do jam:** traço do elite; os 2 combos que faltam (Pressa+Pausa, Eco+Ferrugem); 3ª fase do Vigia (Ponteiro do Chão); raridade, moeda e loja; salas com chão ou cenário novos; inimigos novos; tempo da partida ou placar na tela final; torre do salão (só teste). **Se as salas 5 e 6 não estiverem verdes em 06/12:** volta-se a 4 salas + Vigia com 2700 de vida. A vitória cai para ~6 min, e os 10 minutos de quem vota passam a depender de uma morte e de uma 2ª tentativa.
**Risco:** as salas 5 e 6 repetem o chão das salas 3 e 4. O que as diferencia são as ondas, a Hora e a placa do andar. Se o Diretor de Arte quiser, o campo `tint` da sala (que já existe) muda a cor sem arte nova; a decisão é dele.

## 4. Como medir sem pessoa (tudo sem janela; a suíte só pelo `tools/suite_vigia.py`)

| # | O que roda | Espera-se |
|---|---|---|
| 1 | `godot --headless --path . -s res://tests/smoke/combat_sim_check.gd` | 0 falhas. As salas 5 e 6 entram nos laços por sala: 24 pontos herdados do molde, pilares, elevador. A torre padrão tem 7 andares e termina em `mostrador_iv`; as Horas caem só nas posições 2 a 5 |
| 2 | `tests/unit/test_hora_da_sala.gd` e o teste do sorteio, com 1000 sementes | cada uma das 4 Horas em 100% das tentativas, nunca nos andares 1, 6 ou 7. Cada troca de lugar (2↔3 e 4↔5) entre 45% e 55% das sementes. A mesma semente dá a mesma torre |
| 3 | `godot --headless --path . -- --autoplay=fight --ate-o-fim --com-oferta --dodge=0.7 --no-shots --seed=1..10` (também com `--simular-pacote`, que imita o pacote web) | tela final com vitória em **10 de 10**, do clique no título até o final em **240 a 330 s** (o robô é ~1,8× mais rápido que uma pessoa, que levaria 7 a 10 min) |
| 4 | o mesmo com `--dodge=0.4` | morre em **≥ 7 de 10**; a morte mediana no **andar 4 ou 5**, entre **100 e 170 s** (≈ 3 a 5 min de pessoa) |
| 5 | `tests/playtest/bot_jam_b.gd -- --dodge=0.7 --uptime=0.5 --runs=10` (Vigia a 3000, vida de chegada pelos dados) | vence 10 de 10; luta de **80 a 120 s**; **40 a 60** de vida perdida. Com `--dodge=0.3`, perde em ≥ 7 de 10 |
| 6 | `python tools/robo_explorador.py` com `--minutos=10`, sementes 101 a 105 | 0 alertas de gravidade alta (sala travada, partida sem fim, erro no log); ≥ 1 morte e recomeço por semente; 35 a 50 s por sala, contando as subidas |
| 7 | P14 (`--build=<estilo>`, 4 estilos, `--uptime=0.5`) | vida final do Vigia = `vida_medida × 100 ÷ mediana_s` (alvo: 100 s), arredondada para 100, entre **2400 e 3600** (substitui a regra de `cartas-pacote-2.md` §5.4) |

**Só uma pessoa confirma:** a vitória na 1ª vez em 8 a 12 min, e se a tela final se entende (QA, itens 9 e 11). Os tempos de pessoa acima vêm da conta com o `par_seconds` e com a razão robô/pessoa (1,8×). Não vêm de partida medida.
