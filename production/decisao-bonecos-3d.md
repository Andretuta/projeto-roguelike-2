# Bonecos 3D: tiras pré-renderizadas (A) ou 3D ao vivo (B)?

**[2] Diretor Técnico, 01/12/2026. Pedido do chefe f95c939f, após a decisão do usuário: o herói e os inimigos vão para 3D, com animação fluida.**

## Escolha: **A, 3D renderizado em tiras, com mais quadros.**

É o caminho do projeto e o único que entra no jam. O B fica como estudo depois de 15/12, e só na forma de "atlas ao vivo" descrita abaixo. Ele volta a ser considerado se a conta do A estourar o download.

O A cumpre o que o usuário pediu: o boneco é modelado e animado em 3D. A diferença está em quando ele é desenhado: no Blender, uma vez, e não a cada quadro no navegador.

## Por quê, item a item

| Critério | A: tiras de um 3D | B: 3D ao vivo dentro do 2D |
|---|---|---|
| **Web (gl_compatibility)** | Nada muda: já roda a 153–163 qps no navegador | Malhas com esqueleto, de 8 a 12 mil triângulos × 20+ bonecos, a cada quadro, numa placa fraca. Na 1ª vez que cada material aparece, o shader é compilado na hora e o jogo dá um soluço (a Compatibility não tem compilação prévia de pipelines). **Não medido** |
| **Download** | **O ponto fraco.** Cresce com quadros × animações × direções × bonecos, e o mapa de relevo dobra. Precisa da conta do Artista Técnico | **O ponto forte:** um modelo e uma textura por boneco (1 a 2 MB cada) |
| **20+ inimigos na tela** | Custo de hoje: 1 sprite por boneco | 20 esqueletos animados por quadro, mais o passe extra de cada boneco (ver oclusão). **Não medido** |
| **Oclusão com o cenário 2D** (atrás e na frente dos pilares, buraco do pilar, parede da frente) | Sem mudança: o boneco é um sprite no `y_sort` de `_actors`, junto dos pilares, e o `HoleSet` continua valendo | **Quebra se o 3D for uma camada só:** todos os bonecos ficariam atrás ou na frente de todos os pilares. O único jeito sério é o **atlas ao vivo**: uma `SubViewport` só, em que cada boneco ocupa uma célula. Cada boneco 2D desenha a sua célula, e o `y_sort` continua 2D. Uma `SubViewport` por boneco são 20+ passes, caro demais para a Web |
| **Luz e relevo** (`actor_sprite.gdshader`: 4 luzes de ponto, contraluz, ambiente, faixa de luz, sombra da cabeça) | Sem mudança: a ferramenta `tools/blender/boneco_3d_para_tiras.py` já grava a cor e o mapa de relevo `_n` que o shader lê | A luz 2D (mapa de luz da sala, lanternas, lustres) não acende malha 3D. Para manter o visual, o 3D precisa entregar cor **e** relevo ao shader 2D: um 2º passe de normais, o dobro do custo. Ou a luz é refeita em 3D, e aí fica diferente do cenário |
| **Contorno e leitura a 256 px** | Renderizado a 4× e reduzido, com o contorno de tinta de 2 px desenhado depois: estável | Contorno em tempo real (casca invertida ou passe de borda) a 256 px. Traços finos tremem quando o boneco anda (serrilhado) |
| **Piscar de acerto, friso do elite, Marca ciano** | Já existem no shader do sprite (`flash`, `trim_*`, `mark_*`) | Continuam, se for o atlas ao vivo (o shader 2D vai sobre a célula). No 3D puro, tudo teria de ser refeito |
| **Parada de impacto e Hora Parada** (tempo parado por boneco) | Já é por boneco: `play_clock` com o relógio de cada ator | Funciona: o `AnimationPlayer` de cada boneco com `speed_scale = 0`. Empate |
| **Fluidez** | Limitada pelos quadros gravados: as trocas entre animações pulam (não há mistura). Compensa com 24 qps nos golpes e na esquiva e com pequenos tweens de código | **Melhor:** mistura de animações e quadros ilimitados |
| **Dias de trabalho** | Ferramenta pronta, código pronto. O trabalho é de arte (modelo em 4 a 4,5 cabeças, clipes) e de renderizar | Gerente do atlas, rig e retarget de 5 bonecos, passe de normais e o caminho de testes: **semanas**, que o jam não tem |

## O que quebra em cada caminho

**A**
1. **Tamanho.** Cada animação a 24 qps, 256 px, cor e relevo, em 2 direções, enche o download e a memória de vídeo. O pacote Web já tem 55 MB, contra a meta de 35 MB.
2. **Limite de textura.** Uma tira de 24 quadros de 256 px tem 6.144 px de largura. Muito WebGL de celular e notebook aceita até 4.096 px, então as tiras longas precisam virar grades (linhas × colunas).
3. **Espelho de 2 direções.** O lado da arma troca no espelho. Já é assim hoje.
4. **Troca de animação sem mistura.** Pode pular; cuida-se com o primeiro quadro de cada animação perto do último da outra.
5. **Modelo novo, renderização nova:** mas a ferramenta faz isso sem janela.

**B**
1. **Oclusão:** obriga o atlas ao vivo.
2. **Luz:** obriga um passe de normais, ou um visual diferente do cenário.
3. **Desempenho na Web:** não medido.
4. **Soluço de compilação** na 1ª aparição de cada boneco.
5. **Serrilhado do contorno.**
6. **Prazo:** não cabe no jam.

## O que o Artista Técnico precisa provar para eu fechar (até 03/12)

1. **Tabela de tamanho do A** (já pedida): o download com brotli e a memória de vídeo para 1 herói + 3 inimigos + o Vigia. Teto proposto: **bonecos ≤ 12 MB no download** e **≤ 256 MB de memória de vídeo**, para caber nos 35 MB com o motor (6,9 MB) e o cenário. A tabela diz quantos qps cabem por animação. Minha aposta, a confirmar: 24 qps em golpes, esquiva e morte; 12 a 16 em parado e andando; relevo em meia resolução, se o shader aceitar.
2. **Uma tira do 3D no jogo** com o shader de hoje: o herói 3D (o atual de 7 cabeças serve para testar a luz) passado por `boneco_3d_para_tiras.py`, numa captura dentro do salão, ao lado do herói atual. Ela tem de mostrar que o relevo do Blender acende certo com as lanternas.
3. **O protótipo B que o chefe pediu**, só para registro. Para o B voltar à mesa depois do jam, ele teria de mostrar **as três coisas juntas**:
   - 20 bonecos ao vivo custando ≤ 2 ms a mais por quadro, em gl_compatibility;
   - um boneco atrás de um pilar e outro na frente do mesmo pilar, no mesmo quadro;
   - o boneco aceso pelas lanternas do cenário.
   Se faltar uma das três, o B fica arquivado.

## Riscos do A, e o corte

- **Se a tabela estourar os 12 MB:**
  - cortar qps em parado e andando antes dos golpes;
  - depois, reduzir o quadro para 192 px;
  - depois, texturas WebP com perda (a medir).
- **Regra do jam (do chefe):** só entra boneco 3D que já esteja no jogo e aprovado. O resto fica com a arte 2D atual. O shader e o código são os mesmos nos dois casos, então trocar um boneco é trocar arquivos de tira. Não há código novo.
- **Supera o ADR-0003** na parte do esqueleto 2D (Skeleton2D para herói, guardião e elites): com tiras de 3D, o esqueleto 2D deixa de ser o caminho. Registro isso num ADR quando a tabela chegar. Até lá, nada muda no código.
