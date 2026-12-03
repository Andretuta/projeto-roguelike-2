# Herói 3D (rodada 4): veredito do Diretor de Arte, 02/12/2026

**FICA o 3D** (não volta o 2D), com 3 consertos antes de valer como final. Visto: folha `folha_r4.png`, fotos `fotos-autoplay-hero/` (close 1, 5, 8), `arte_qc.py` nos 14 arquivos se/ne: 14/14 passam (a régua não pega cor de luz nem animação).

Bom: proporção de jogo (cabeça grande, ~4,6 cabeças), rosto legível, espada grande, pés no pivô, contorno de tinta limpo, mecha ciano visível.

## Consertos
1. **Casaco lilás-azulado na sala: é a luz, não a arte.** Os pixels do casaco no PNG são marfim quente (medi RGB 238,214,190). Em jogo ele vira lilás por `assets/data/actor_sprites.json` → `heroi.lighting`: `ambient 566cb2` com `ambient_mix 0.82` (mais o `rim 6fa8ff`). Baixar `ambient_mix` (0.82 → uns 0.55) e esfriar menos o ambiente do herói; meta: o casaco ficar marfim levemente frio, mais claro que a pedra, igual ao marfim da capa. A lâmina da espada sofre o mesmo (sai roxa).
2. **Costas (ne): cabelo cinza é defeito da arte.** No PNG o cabelo de `ne` mede luz 146 contra 201 no `se` (RGB 154,143,140 contra 221,203,180): sombra do 3D assada em cima do branco. Refazer o `ne` com o cabelo (e a luz de cima) no mesmo albedo do `se`; mecha ciano mantida. Dono: quem fez a rodada 4 (RESERVA/Artista Técnico).
3. **Animação:** ataque1, ataque2 e esquiva têm só 4 quadros; ataque3 tem 6. Para parecer fluido (pedido do usuário) subir ataque1 e ataque2 para 6 quadros e a esquiva para 6, com quadros extras de antecipação e de arrasto/recuperação (o 3D permite sem crédito, só renderizar mais poses). Os tempos das fases ficam em `actor_sprites.json` (`phases`); a duração total não precisa mudar.

## Pergunta 3 (nuvens brancas com estrela, `heroi-close-5-ataque3.png`)
A estrela branca é a faísca de acerto (`combat_fx.spark`, código de 29/11, não é nova). As duas nuvens brancas não consegui ligar a um efeito de código pelo que li (procurei em `combat_fx`, `hero.gd`, `strike.gd`); podem ser a poeira do golpe forte ou o corte do arco. De qualquer jeito estão chapadas, sem tinta e brancas demais (clarão acima do marfim do herói): defeito de acabamento. Dono: Artista Técnico, que diz o que é e passa para contorno de tinta `#0B0C16` e valor máximo `#C9D6E8`.

## Não conferi
Não rodei o jogo; olhei as fotos do relatório. Não vi o herói em movimento, só quadros parados.
