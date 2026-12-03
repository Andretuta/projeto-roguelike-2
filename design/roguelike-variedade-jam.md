# TIMERUSH — O que faz a 2ª e a 5ª tentativa parecerem diferentes (jam)

**[GD] 02/12/2026.** Pedido do chefe `6837685a`. **Aprovado pelo chefe em 02/12: item 1 (Hora da Sala) no plano, regra com o Programador Líder em 06/12, tela com o Programador de UI e HUD em 07/12; item 2 (traço do elite) em espera**, só volta se a Hora da Sala estiver no jogo e verde em 06/12. Base: `versao-jam-dados.md` §2.1 e §6, `cartas-pacote-2.md`, `combat_rooms.json`, `combat_enemies.json`.

## 1. O que já está no plano (e o que falta)

| Já varia entre tentativas | Quanto |
|---|---|
| Ordem das salas 2 ↔ 3 + ondas A/B nas salas 2–4 | 2 × 8 = **16 torres** diferentes |
| Oferta 1 de 3 (12 cartas, 4 combos), "Na hora" +1 nível | a build muda toda tentativa |
| Oferta da Porta (a partir da 2ª tentativa) | a 2ª já começa com carta |

**O que falta:** com 16 torres, quem joga 5 vezes tem **50%** de chance de repetir uma torre idêntica, e nada avisa *antes* da sala que ela vai ser diferente. As salas variam no número de inimigos, mas a **regra** da sala é sempre a mesma.

## 2. Item 1 (fazer primeiro): **Hora da Sala**

Ao chegar às salas 2, 3 e 4 (posição na torre, depois da troca), o relógio da sala "bate" uma **Hora**: uma regra pequena que vale só naquela sala, com um naipe. A oferta ao fim da sala garante **1 carta comum desse naipe**, e **toda carta comum desse naipe na oferta** entra com **+1 nível** (soma com "Na hora", teto N3; decisão do Programador Líder em 02/12, aceita). No código desde 02/12 (`tower.hours`, `tests/unit/test_hora_da_sala.gd`); a Surda é escala na recarga do herói; a sala 4 sem Vigia aplica a regra, mas não tem oferta depois. Assim o jogador vê o naipe da próxima oferta antes de lutar, e a sala dura e a recompensa andam juntas.

| Hora (nome provisório) | Naipe · cor | Regra na sala | Ajuste do relógio "Na hora" |
|---|---|---|---|
| **Hora Pesada** | Ferrugem `#5FBF7A` | vida dos inimigos **× 1,30** (elite 188 → 244) | `par_seconds` **+10 s** |
| **Hora Ligeira** | Pressa `#FF9F1C` | `move_speed` dos inimigos **× 1,20** (aviso, golpe, recuperação e tiro **iguais**; o herói, a 5,5 U/s, continua mais rápido que todos: Tique 4,8) | 0 |
| **Hora Cheia** | Eco `#9B6BFF` | cada grupo com `count` ganha **× 1,25**, arredondando meio para cima (Tique 6 → 8, 8 → 10; Corda-Curta 3 → 4; Atirador 2 → 3, 1 → 1; elite 1 → 1; grupos com `positions` não mudam). Sala 2 A: 26 → 33 inimigos | `par_seconds` **+8 s** |
| **Hora Surda** | Pausa `#3FE0E8` | recarga da Badalada **× 1,5** (4,0 → 6,0 s; a Badalada Rápida continua tirando o mesmo) | 0 |

- **Sorteio:** 1 Hora por sala nas posições 2, 3 e 4, **sem repetir** na tentativa (3 das 4 aparecem; cada uma em 75% das tentativas). Fluxo próprio `horas` da semente da tentativa, como as ofertas. Sala 1 nunca (aquecimento e Oferta da Porta); o Vigia nunca.
- **Texto da regra (decisão de 02/12):** a linha mostra só o efeito no inimigo ou no herói (texto da Narrativa). O `par_add_seconds` (+10 s e +8 s) **não** vai para o texto: o relógio do HUD já mostra o alvo da sala (`hud.relogio`, mm:ss / alvo) com o tempo somado. Nenhuma chave nova.
- **Tela, sem arte nova:** faixa de texto na chegada da sala (`hora.<id>.nome` + `hora.<id>.regra`, 1,5 s, durante o `arrival_hold`) com o ícone e a cor do naipe que já existem; a mesma linha pequena fica abaixo do relógio no HUD; na oferta, o selo "+1 nível" que já existe aparece só na carta do naipe da Hora. Som: uma badalada que já existe (Diretor de Áudio escolhe).
- **Torres diferentes:** 16 × 24 (ordem das Horas) = **384**; repetir uma torre em 5 tentativas cai de 50% para **2,6%**.
- **Dados (proposta, bloco `tower.hours` em `combat_rooms.json`):**
```json
"hours": {
  "positions": [2, 3, 4], "no_repeat": true,
  "offer_guaranteed_suit": true, "offer_suit_card_bonus_levels": 1,
  "list": {
    "pesada":  { "suit": "ferrugem", "enemy_health_scale": 1.30, "par_add_seconds": 10 },
    "ligeira": { "suit": "pressa",   "enemy_move_speed_scale": 1.20 },
    "cheia":   { "suit": "eco",      "group_count_scale": 1.25, "par_add_seconds": 8 },
    "surda":   { "suit": "pausa",    "hero_special_cooldown_scale": 1.5 }
  }
}
```
- **Custo estimado:** multiplicadores no surgimento (`combat_room.gd` já passa `health_scale` e `mark` por grupo), um `CombatModifier` escondido para a Surda (mesmo molde das cartas), `need_suit` e bônus por carta em `CardOffer`, faixa e linha de HUD (U). Uns 1,5 dia de código + 0,5 de tela. Não toca na Hora Parada nem no Vigia.
- **Aceite (headless, 60 e 144 qps):**
  1. 1000 sementes: posições 2–4 têm sempre 1 Hora, nunca repetida; posição 1 e `mostrador_iv` nunca; cada Hora entre 72% e 78% das tentativas; mesma semente, mesmas Horas; ligar as Horas não muda ordem, variantes nem ofertas da mesma semente.
  2. Pesada: vida = `round(max_health × health_scale × 1,30)` (Corda-Curta 98, Tique 26, Atirador 65, elite 244).
  3. Ligeira: `move_speed` × 1,20; `telegraph`, `strike_time`, `recovery` e `projectile_speed` iguais aos de base.
  4. Cheia: contagens da sala 2 A = 3 / 13 / 17 por onda.
  5. Surda: intervalo entre 2 Badaladas = 6,0 s; com Badalada Rápida N1 e 1 golpe que acerta, 5,6 s.
  6. Oferta: em 10 000 ofertas com Hora, 100% têm ≥ 1 carta comum do naipe quando existe candidata, e ela tem `level_after` +1 (teto 3); as regras de §6 seguem com 0 violações.
  7. `par_seconds` efetivo = base + `par_add_seconds`.

## 3. Item 2 (só se o 1 entrar até 06/12): **Traço do elite**

O Corda-Curta elite da sala 4 (`corda_dupla`) sorteia 1 de 3 traços (fluxo `elite` da semente), escrito em texto abaixo da barra de vida dele (`elite.traco.<id>`), sem arte nova.

| Traço | Regra |
|---|---|
| **Blindado** | vida × 1,40 (188 → 263) |
| **Apressado** | `move_speed` × 1,35 (3,0 → 4,05) e `recovery` × 0,75 (0,9 → 0,68 s); aviso igual |
| **Teimoso** | imune a Parado e a Lento de carta (a Hora Parada ainda o para) |

- **Aceite:** 1000 sementes, cada traço entre 30% e 37%; vida 263; `move_speed` 4,05 e `recovery` 0,675; Badalada Muda N3 e Instante Perfeito deixam o Teimoso com `time_factor` 1,0, e a Hora Parada o congela; mesma semente, mesmo traço.
- **Por que fica em 2º:** mexe em 1 inimigo de 1 sala; a Hora mexe em 3 salas e na oferta. Leva a torre a 1152 versões (repetir em 5 tentativas: 0,9%).

## 4. O que eu NÃO faria no jam

- **Duas portas com o naipe à vista:** a torre tem um elevador só por andar; duas saídas pedem cena e arte novas, e a escolha de naipe repetiria a da oferta. A Hora já mostra o naipe antes da sala.
- **Salas ou inimigos novos, variante C das ondas:** arte, 3D e balanceamento que não cabem até 10/12.
- **Progresso permanente entre tentativas (melhorias compradas):** pede moeda, tela e salvamento; a Oferta da Porta já faz esse papel no jam.
- **Raridade, moeda e loja:** já fora (`cartas-pacote-2.md` §6).
- **Hora que mexe no aviso dos inimigos ou na Hora Parada:** aviso mais curto quebra a leitura justa; a Hora Parada é do Programador de Gameplay, que já está no limite (Estalo 09/12).

## 5. O que não conferi

Números das Horas e dos traços vêm de conta (vida e contagem das salas em `combat_rooms.json`, tempos do robô de 01/12: ~27 s por sala contra `par_seconds` 45), não do robô nem de pessoas. Os nomes passam pelo Diretor de Narrativa e pela Localização se o chefe aprovar.
