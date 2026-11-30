# ADR-0002: Mundo com câmera que segue o herói e cenário modular projetado pela engine

## Status

Accepted (revisão 1, de 30/11/2026: a sala passa a ser o interior de um prédio)

> Decidida pelo [2] Diretor Técnico em 2026-11-29, a pedido do chefe (CHEFAO COPIAS),
> depois de o usuário reprovar a sala pequena ("o campo de area tem que ser maior
> que nem em hades... a cena de subir a camera acompanhando"). Dentro da carta
> branca técnica registrada em `production/TIME.md`. O usuário pode reabrir.
>
> Revisão 1, em 2026-11-30, também a pedido do chefe, depois de o usuário dizer que a
> arena parecia "flutuando" e pedir "um predio [...] com chao real, onde a camera
> atinge é pra ter parede mesmo porem parede alta" (`production/TIME.md`, "Decisões
> do usuário"). Mudam os itens 4 e 6 a 11 da decisão; o resto continua valendo.

## Date

2026-11-29 (revisão 1: 2026-11-30)

## Last Verified

2026-11-30 (Godot 4.7.2, renderer Compatibility, drivers `opengl3` e `opengl3_angle`, prova rodada em `tools/run_hidden.py`)

## Decision Makers

[2] Diretor Técnico. Números de sala e câmera: [2] Game Designer (`design/combate-e-cartas.md`, seção 6). Medidas das peças combinadas com o [2] Diretor de Arte; forma do código, com o [2] Programador Líder.

## Summary

A sala deixa de ser uma pintura única de 1920×1080 com câmera fixa. O chão continua em U com a mesma projeção 2:1, mas vira **coordenada de mundo** (origem no canto do topo da sala) e uma **câmera 2D segue o herói**. O cenário passa a ser um **kit de peças**: superfícies planas (piso, parede, tampo de parede) são texturas sem perspectiva, a 64 px por U, que se repetem e que a engine projeta; só objetos em pé são desenhados já em isométrico.

Revisão 1: a sala é o **interior de um prédio**. Fora do piso não existe mais vão: tudo o que não é piso nem parede é **massa do prédio**. As duas paredes do fundo são altas; as duas da frente são **cortadas** numa altura baixa (como num corte de arquitetura) e ficam **recortadas, meio transparentes,** onde cobrem personagens e avisos. O lado de fora aparece só **dentro das janelas**. O fundo com paralaxe fica só para a cena de subida.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 |
| **Domain** | Rendering / Core |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH (4.7 é posterior ao corte de conhecimento do modelo) |
| **References Consulted** | `docs/engine-reference/godot/modules/rendering.md`, referência de classes gerada pela 4.7.2 (`Camera2D`, `Polygon2D`, `Parallax2D`, `ShaderMaterial`) |
| **Post-Cutoff APIs Used** | None (`Camera2D`, `Polygon2D` com `uv`, `texture_repeat`, `CanvasLayer`, `uniform` em vetor de shader `canvas_item`: todos anteriores à 4.3) |
| **Verification Required** | Medir a sala com arte de verdade (60 FPS); testar na exportação web quando ela for pedida |

## Context

- Salas novas do Game Designer: Salão 44×30 U, Galeria 56×22 U, Mostrador (círculo de raio 18 U). O piso do maior mede 3530×1765 px na tela: não cabe mais numa tela nem numa pintura só.
- A torre terá cerca de 10 salas por bloco. Uma pintura única por sala custaria uma imagem de até 4096 px por sala, feita à mão, e a arte final vem de geração de imagem, que não acerta com exatidão o ângulo isométrico de peças que precisam emendar.
- O código já calcula tudo no chão (U) e converte num lugar só (`src/core/iso.gd`), com os atores relativos à origem da sala.
- Revisão 1: na versão de 29/11 a sala era uma plataforma com duas paredes ao fundo e duas bordas abertas sobre o vão da torre, com o fundo em paralaxe por baixo. O usuário reprovou: quer chão até as paredes, paredes altas, o lado de fora só pelas janelas, mais textura e mais luz feita pelo código.
- Na projeção 2:1, **cada 45,25 px de altura de uma parede da frente escondem 1 U de chão** atrás dela. Uma parede da frente tão alta quanto as do fundo (1280 px) esconderia 28 U, quase a sala toda. Por isso a parede da frente não pode ter a altura das outras.

## Decision

1. **Mundo:** `mundo = Iso.to_screen(chão)`, com a origem do mundo no canto do topo da caixa da sala (gx = 0, gy = 0). A sala fica em (0, 0). A posição na tela é dada só pela câmera. `origin_px` sai dos dados da sala.
2. **Câmera:** um `Camera2D` movido pelo mundo de combate, no relógio da simulação, com a ordem de prioridade: herói dentro da caixa central da tela, depois limites da sala, depois avanço na direção da mira. Zoom por sala entre 0,85 e 1,0. Tremor é da câmera; o HUD fica em `CanvasLayer` e não treme.
3. **Cenário em kit:** piso, parede e tampo de parede são texturas que emendam, desenhadas sem perspectiva a 64 px por U, aplicadas em polígonos com repetição de textura e projetadas pela engine. Decalques de chão e enfeites de parede seguem a mesma regra. Objetos em pé (pilar, estátua, personagem) são sprites já em isométrico, ordenados por Y.
4. **Fundo (revisto):** em combate não há fundo de vão. As camadas de paralaxe (`TowerBackdrop`, poço, correntes da frente) existem só na cena de subida; numa sala de combate ficam desligadas (`visible = false`: não desenham e não custam tela). O lado de fora entra só nas janelas (item 10).
5. **Subida:** a sala não se move de verdade para cima. O elevador e o herói ficam no lugar; o cenário da sala antiga desce, o poço passa em camadas que se repetem e o cenário da sala nova desce até encaixar. A troca de origem (sala antiga, elevador, sala nova) desloca herói, câmera e tudo que anda junto pelo mesmo vetor no mesmo quadro. Revisão 1: a massa do prédio e as paredes descem junto com a sala; as **paredes da frente da sala que chega ficam invisíveis até o piso encaixar** e aparecem em 0,25 s, para não passarem por cima do elevador e do herói na descida.
6. **Sala fechada (novo):** o mundo inteiro fora do piso e das paredes é **massa do prédio**: um polígono atrás de tudo, com a textura da parede lisa do kit escurecida (ou tinta lisa, se o kit não tiver), que cobre a caixa da sala com folga de 1400 px para os lados, a altura das paredes do fundo mais 800 px em cima e 1000 px embaixo. Nenhum pixel da tela mostra vazio ou céu fora de uma janela, em nenhuma posição da câmera, nem com tremor. As bordas abertas, a faixa da borda da plataforma, o filete e a luz de recorte nas bordas saem.
7. **Paredes do fundo (as duas de cima, ao longo de gy = 0 e gx = 0):** altas. Na pior posição que a câmera alcança (herói num canto, regra "herói primeiro"), a borda de cima da tela tem de cair em parede com no máximo 60% de escurecimento. Medidas: a borda de cima da tela pede até 850 px de parede com zoom 1,0 e até 1050 px com zoom 0,85. Por isso, em sala com zoom 1,0, a textura sobe até pelo menos 1280 px (5 fileiras de 256, como hoje) e o escurecimento até a tinta começa em 560 px ou mais e termina em 1150 px ou mais; em sala com zoom 0,85 (Mostrador), a textura sobe até 1536 px (6 fileiras) e o escurecimento vai de 700 a 1450 px. Acima disso a tinta emenda na massa; não há mais o degradê para transparente (`fade_px`).
8. **Paredes da frente (as duas de baixo, ao longo de gy = fundo e gx = largura):** **cortadas**. Só se desenha o **tampo** (o corte da parede, visto de cima, com 1,5 U de espessura, na altura de corte) e, abaixo dele, a massa do prédio até o fim da tela. A face de dentro nunca aparece, então parede da frente não tem enfeite, janela, porta nem mecanismo. Altura de corte padrão: **160 px** (aceito de 128 a 192 px, por kit, nos dados): esconde no máximo 3,5 U de chão junto da parede (2,8 U com 128 px; 4,2 U com 192 px). As duas pontas onde parede do fundo e da frente se encontram (os cantos da esquerda e da direita) fecham com uma quina em pé, que conta como peça. Colisão: o limite do piso continua sendo a borda do chão; a parede da frente só troca a barreira invisível por uma barreira que se vê.
9. **Recorte das paredes da frente:** as paredes da frente (tampo e massa da frente) usam um shader de canvas próprio, `src/shaders/front_wall_fade.gdshader`, que abre **buracos elípticos de borda suave** onde ela cobre algo. Regras:
   - Um só material para todas as peças da frente da sala; os buracos são um vetor `uniform vec4 holes[8]` (centro no mundo e os dois raios, em px) e `hole_count`, enviados uma vez por quadro.
   - Até 8 buracos. Prioridade: o herói (sempre, se a figura dele cruza a faixa da parede), depois cada aviso de área que pode acertá-lo, depois os inimigos e projéteis inimigos mais perto do herói. Só entra quem cruza a faixa da parede na tela.
   - Raio = metade do retângulo da figura (ou do aviso) mais 24 px. Opacidade mínima dentro do buraco 0,22; borda suave em 35% do raio. Cada buraco abre e fecha em 0,12 s (o raio cresce e encolhe), para não piscar.
   - Custo: 1 leitura de textura e até 8 contas de distância por pixel, só nos pixels da parede da frente; laço com limite constante (OpenGL ES 3.0). Está dentro do item 5 do ADR-0001. Provado nos drivers `opengl3` e `opengl3_angle`, sem erro.
   - Pilares: continuam opacos e abrem um buraco macio só em volta do herói ou do inimigo que cobrem (`HoleSet`, mesmo shader `front_wall_fade` das paredes da frente; antes ficavam meio transparentes por `modulate` e liam como tubo de vidro; revisto em 30/11/2026). Lustres seguem com `cover_alpha` 0,15 por `modulate`.
10. **Exterior só nas janelas:** o vão da janela mostra uma **vista de fora** (céu da hora e a silhueta distante da torre) num `Sprite2D` do tamanho da abertura, com `region_rect` numa textura que se repete. A região anda de 5% a 10% do deslocamento da câmera, para dar profundidade, sem recorte por shader e sem `clip_children`. A moldura da janela é desenhada por cima e esconde os cantos (janela em arco). No máximo 1 sprite de vista por janela e 6 janelas por sala. O facho de luz da janela no chão continua sendo forma da engine em mistura aditiva.
11. **Luz feita pelo código (o que é permitido):**
    - Continua proibida a luz 2D da engine (`PointLight2D`, `DirectionalLight2D`, `LightOccluder2D`) e continua valendo um só passe que lê a tela.
    - Sprites e polígonos em mistura aditiva (lanterna, facho de janela, brasa): até 48 por sala (`budget().lights`).
    - **Mapa de luz da sala** (permitido): uma imagem pequena, 4 pixels por U (176×120 no Salão, cerca de 84 KB), calculada uma vez ao montar a sala, em GDScript, a partir das lanternas, janelas, braseiros e da sombra de contato junto das paredes, pilares e do pé das paredes da frente. Um shader de canvas do piso (`floor_lit.gdshader`) a lê uma vez por pixel e multiplica a cor do piso; a tremulação das lanternas entra por um `uniform`. O mesmo mapa, lido na CPU pela posição do pé, dá a cor e a força da sombra dos personagens. Calcular o mapa entra na conta dos 8 ms de montar a sala (ou é dividido em quadros, como os mecanismos).
    - Sombra de contato e oclusão: polígonos com degradê (pé das paredes, sob objetos, sob o tampo das paredes da frente). Sombra de personagem continua mancha curta.

Os números e as medidas estão em `production/TIME.md`, seção "Técnico".

**Ajustes de 30/11/2026, depois da medição do Salão fechado pelo [2] Programador Líder** (entrada com cerca de 150 chamadas de desenho, pior canto 185, pico na subida 247, montar a sala em 6,4 ms, mapa de luz dividido em 10 quadros, 90,4 MB de texturas; todos dentro dos tetos):
- Câmera: a margem das bordas do fundo cai de 7 para 3 U, e a da frente fica em 7. Com 7 U a parede alta mal aparecia (220 a 540 px).
- Janela: a vista pode ser um `Polygon2D` com `uv` em px do mundo, atualizado por quadro. É equivalente ao sprite com região.
- Vigas e o que fica acima do piso: presos ao mundo, sem paralaxe (a projeção é ortográfica), só na faixa das paredes do fundo. Nada de camada presa à tela em combate, além do HUD e do `screen_grade`.
- Texturas: o teto do kit conta o que a sala carrega. Superfícies grandes, opacas e que se repetem entram como "VRAM Compressed" (BPTC); peças com transparência, normais, personagens e HUD ficam sem perda.

**Ajustes de 30/11/2026, depois da revisão das fotos pelo chefe** (de 40% a 50% da tela era massa de tijolo abaixo da frente, e o tampo era uma linha fina). Estes ajustes substituem o que contradizem nos itens 2, 6 e 8:
- **Câmera, frente:** na coluna do centro da tela, a borda de baixo fica no máximo 20 px abaixo do fim da faixa da parede da frente. Isso dá cerca de 11,6 U com zoom 1,0; o código calcula em px a partir dos dados.
- **Câmera, lados:** a tela não passa das quinas.
- **Herói primeiro:** na direção de um limite que segura a câmera, a caixa do herói cresce até 85% da tela (378 px para baixo e 672 px para o lado). É exceção à regra 6.5.1 do Game Designer, decidida pelo chefe.
- **Parede da frente:** tampo com espessura em U (`cap_u`, padrão 1,5 U = 68 px na vertical; aceito de 48 px até 1,5 U = 68 px na vertical, decisão do chefe de 30/11 pela imagem-alvo), com a peça de tampo da arte por cima da face; a face (`parede_frente_arcos_tile`) traz o próprio degradê até a tinta, e a câmera mostra até 100 px dela (`face_view_px`); abaixo disso, só tinta. Paredes e tampo se prolongam 800 px além das quinas, só no desenho. Revisto em 30/11 com a arte nova (antes: `cap_px` = 56 px).
- **Massa:** cor da tinta, com no máximo 8% de textura; nunca um painel de tijolo.
- **Nos lados da tela**, onde a borda da frente sobe em diagonal, sempre sobra um triângulo escuro abaixo da parede. É a geometria da projeção 2:1: só some escondendo o herói ou com zoom maior.
- **Texturas:** BPTC (`VRAM Compressed`, alta qualidade) em todo o cenário de 256 px para cima, provado nos dois drivers; personagens, efeitos e HUD ficam sem perda. O que nenhuma sala usa vai para `assets/art/concept/antigo/` (correção do chefe, 30/11). Lustres: presos ao mundo, até 2 por sala, com o ponto do chão a até 3 U de uma parede do fundo e a 6 U ou mais do elevador; ficam com opacidade 0,15 quando cobrem o herói, um inimigo ou um aviso (revisto em 30/11).

## Consequences

- **Bom:** qualquer tamanho e forma de sala custa o mesmo (o piso é um polígono, uma chamada de desenho); as peças valem para todas as salas do andar; a geometria é sempre exata, sem emenda; o cenário da prova usou 8 chamadas de desenho e cerca de 27 MB de vídeo; a sala já pintada, o fundo e a engrenagem continuam em uso.
- **Bom (revisão 1):** a sala fechada custa menos que a plataforma: a massa é 1 polígono e as paredes da frente 2 a 4, contra as camadas de tela cheia do fundo e das engrenagens, que saem do combate. A prova da sala fechada, com recorte, mediu 12 chamadas de desenho no total. O jogador nunca perde o herói nem um aviso atrás de uma parede.
- **Ruim:** piso e parede ficam mais uniformes que uma pintura única. Compensa-se com decalques, enfeites, objetos em pé e o mapa de luz por sala. Texturas que emendam dão mais trabalho na geração de imagem.
- **Ruim (revisão 1):** as paredes da frente não são altas na tela: são altas no prédio, mas aparecem cortadas. É o único jeito de ver a sala com a câmera de cima a 2:1. O corte precisa de arte que leia como parede grossa (tampo com camadas de pedra e um friso de latão), senão parece mureta. Nos cantos da sala, quando o herói vai até lá, a tela mostra um bom pedaço de massa (até 600 px de lado com zoom 1,0): ela precisa de textura, não pode ser preto chapado. A vista do vão da torre por baixo, que dava identidade de torre, sai do combate e fica só na subida e nas janelas.
- **Custo:** o piso placeholder e a pintura única da sala de combate deixam de valer; a pintura de 20×12 U vira a Antecâmara. Revisão 1: saem a borda da plataforma (`borda_tile`), o filete e a luz de recorte das bordas, e o fundo em combate.

## Performance Implications

60 FPS (16,67 ms). Teto de 400 chamadas de desenho por quadro no jogo inteiro e de 240 para a sala parada no pior ponto da câmera: não mudam com as quatro paredes. A revisão põe de 3 a 5 itens (massa, tampos e massa da frente) e mais 1 por janela, e tira do combate o fundo inteiro (pintura em 9 pedaços, engrenagens, pêndulo, andares de baixo, névoa, correntes da frente) e as bordas: a conta esperada é de queda, mas é estimativa até o [2] Programador Líder medir. Textura: 256 MB por sala, agora com o kit do andar em até 64 MB (era 48) e o fundo e o poço em até 40 MB, carregados para a subida. Texturas do kit usam mipmaps, porque a projeção as reduz. Limites de quantidade por sala: 72 peças (era 60), 48 partes de mecanismo, 48 decalques (era 40), 48 luzes aditivas, 8 buracos de recorte, 6 janelas. Quem protege o quadro é o teto de chamadas de desenho, medido no teste; as contagens são trava de segurança.

## Alternatives Considered

- **Pintura única por sala (até 4096 px):** mais bonita por sala, mas uma imagem enorme e exata por sala; não escala para a torre. Fica só para salas especiais pequenas.
- **Tiles em losango de 128×64 (TileMap isométrico):** repetição muito visível em arte pintada e emenda entre losangos com filtro linear.
- **Blocos grandes de piso já projetados:** emenda difícil e ângulo exato exigido da arte.
- **Paredes da frente na altura das do fundo, transparentes por inteiro quando há alguém atrás (revisão 1):** esconderiam até 28 U de chão; quase toda luta perto da frente ficaria atrás de uma parede meio apagada. Recusada.
- **Sem paredes da frente, só massa (revisão 1):** simples, mas a sala volta a parecer um palco aberto, o contrário do pedido. Recusada.
- **Recorte por segmento, com `modulate` em pedaços de 4 U (revisão 1):** dispensa shader, mas apaga trechos retos inteiros e dá 20 ou mais itens de desenho. Fica como plano B se o vetor de `uniform` falhar na exportação web.
- **Exterior por shader de recorte ou `clip_children` (revisão 1):** desnecessário; a moldura por cima resolve com um sprite.

## Validation

Prova em `docs/architecture/img/` (imagens e scripts `adr-0002-kit-*` e, da revisão 1, `adr-0002-interior-*`: a mesma sala fechada com e sem recorte, nos dois drivers). Sabemos que foi a decisão certa se o Salão com arte de verdade roda a 60 FPS, sem emenda visível, nenhuma posição da câmera mostra vazio fora das janelas, o herói e os avisos nunca somem atrás de uma parede, e uma sala nova do mesmo andar não pede textura nova de piso nem de parede.
