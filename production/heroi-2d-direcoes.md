# Herói 2D: direções e passada — 02/12/2026

**Implementação.** O Chefe instalou a roda de corrida e a fase por deslocamento. A mesma roda atende `idle` e `corrida` em `actor_sprites.json` (`roda.animacoes`). Cada setor tem uma lista em ordem de preferência. Se ela não resolve, a busca percorre os setores vizinhos, com desempate em sentido horário. A vista N usa o sufixo `norte` para preservar `_n_` como marca de relevo. O parado tem SE/NE e espelho até chegarem as novas tiras. A prova do lote 12 está em `production/qa/evidence/heroi-2d-lote12/rodada-1/`.

**Hoje.** `hero.gd:514–535,654–679` passa `facing` (mira, com movimento de reserva) ao desenho; `enemy.gd:433,527–592` passa `facing` ou a mira travada do golpe. `actor_sprite.gd:362–393` normaliza a direção **projetada na tela**. Com 0° = L e ângulo positivo para baixo, escolhe NE entre −173,1° e −6,9°, se a animação tiver NE; fora disso usa SE. Espelha para x < −0,12 (|ângulo| > 96,9°), desespelha para x > 0,12 (|ângulo| < 83,1°) e conserva o espelho entre esses limites. Herói tem SE/NE; Atirador 2D só SE; a volta do Tique passa pelo Corda-Curta de reserva em `combat_enemies.json`. No preparo 3D, `actor_sprite.gd:39–48,185–190,473–486` já arredonda em setores de 45° (bordas a 22,5° dos centros) e usa S, SE, E, NE, norte e três espelhos. Dá para reaproveitar o setor e manter os nomes do atlas.

**Lote 1 · após liberação de Inimigos.** Em `actor_sprites.json:5–13`, declarar só no herói a roda L, SE, S, SO, O, NO, N, NE para `idle` e `corrida`, com 6° de margem na troca. Em `actor_sprite.gd:97–109,144–151,359–393,453–465`, arredondar a cada 45° **no chão**, com 0° em L (`Iso.ground_to_input(toward)`). As bordas ficam a ±22,5°; conserva-se o setor atual até ultrapassar a borda em 6°. Cada setor aponta para a tira `char_heroi_<animação>_<s|se|l|ne|norte>_256.png` e indica espelho (SO→SE, O→L, NO→NE). Se faltar, busca vizinhos a ±1, ±2 etc. por animação. No empate, L/O preferem SE/SO, S/N retêm o lado anterior. Zero mantém a direção anterior. Com a roda vazia, vale a reserva da animação. Golpes e demais animações seguem SE/NE e espelho. GUT cobre centros, bordas no chão, margem nos dois sentidos, espelho, zero, adição de uma tira, reserva e legado SE/NE/atlas.

**Memória.** O Diretor Técnico contou 33,6 MB reais de vídeo nas 12 tiras atuais com cor e relevo. Cinco vistas em todas as animações dariam cerca de 84 MB, acima dos 80 MB para todos os bonecos da sala comum. O primeiro lote tem oito setores só para parado e corrida. Cada tira nova entra com `mipmaps/generate=false`; conferir o total na sala conforme `production/orcamento-cenario-3d.md` §3.

**Passo de hoje.** `combat_hero.json:6` = 5,5 U/s com comando cheio. `Iso.input_to_ground/to_screen` dá (352 × x, 176 × y) px/s no plano da tela a zoom 1, com vetor de comando unitário. 8 quadros a 12 qps dão 0,333 s por passo. Estimativa manual nas tiras 2D restauradas, centro visível da sola nos quadros 0→2: Δ ≈ (−36,+1) px em SE e (−56,+33) em NE. Projeção no rumo do movimento, extrapolada para 4 quadros; sinal positivo indica pé puxado para frente. Qps iguala o deslocamento longitudinal médio; sobra lateral em vistas de reserva. Números aproximados, a validar com o Artista Técnico.

| Comando e vista atual | px/s | px por passo | Deslize estimado (px/passo) | Qps estimados |
|---|---:|---:|---:|---:|
| L/O → SE/espelho | 352,00 | 117,33 | +45 | 19,6 |
| SE/SO → SE/espelho | 278,28 | 92,76 | +29 | 17,5 |
| S → SE | 176,00 | 58,67 | +61 | exige tira S |
| N → NE | 176,00 | 58,67 | −7 | 10,7 |
| NE/NO → NE/espelho | 278,28 | 92,76 | −37 | 8,6 |

**Lote 2 · proposta 03/12.** Líder aplica o gancho em `hero.gd:320–347,533,654–660`: lê a posição após a colisão para escolher a direção visual e avançar a fase pela distância projetada, usando passada e contato por vista no JSON. Movimento, colisão e velocidade ficam a cargo do código atual. Ataques seguem a mira. GUT a 60/144 qps cobre mira oposta, analógico, bloqueio, troca de vista sem reiniciar fase e poeira no contato. Artista Técnico valida apoio no GIF e movimento extra; Diretor Técnico revisa cada lote.
