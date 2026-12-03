# Como a sala é montada hoje (para a prova do ambiente em 3D)

**[2] Programador Líder, 01/12/2026.** Para o [2] Artista Técnico, pedido do chefe b4cb0b45. Tudo abaixo foi conferido no código de hoje; nada foi inventado. O que eu **não** conferi está marcado.

## 1. As quatro peças que montam uma sala

| Peça | Onde | O que faz |
|---|---|---|
| A cena | `scenes/rooms/combat_room.tscn`, script `src/gameplay/combat_room.gd` | `@export room_id` (padrão `salao_andar_1`) escolhe a sala nos dados. Para testes e sondas existe `room_override` (um dicionário montado à mão, com os `defaults` por baixo): é o jeito de abrir uma sala que não está no JSON |
| A sala | `assets/data/combat_rooms.json`, `rooms.<id>` (`casa_pesos_1` a `4`, `salao_andar_1` e `2`), mais `defaults` | Tamanho em U (`size_u`), onde o herói nasce, pilares, ondas, e a chave `scenery` (onde cada peça fica) |
| O kit | `assets/data/scenery_kits.json`, `kits.<nome>` | Quais peças, tamanhos, alturas, luz e o bloco `interior` (sala fechada). `torre01` é o Salão; `n1` é a Casa dos Pesos e **herda** do `torre01` (`"base"`), dizendo só o que muda; `"art_dir": "n1/"` é a pasta das peças trocadas. `GameData.scenery_kit(nome)` junta os dicionários chave a chave; listas e números do kit filho valem no lugar |
| As peças | `assets/art/environment/` (e `n1/`) | PNGs. `RoomKit` as acha **pelo nome do arquivo** |

## 2. Nome do arquivo = a peça (sem mudar código)

- Forma: `env_<kit>_<peça>[_<variação>]_<LxA>[_ph].png`. Exemplos reais: `env_torre01_parede_alta_a_tile_1152x1152.png`, `env_pilar_torre01_192x448.png`, `env_n1_peso_grande_224x239.png`.
- `RoomKit.texture(kit, peça)`: procura no kit e depois no kit `base`; em cada um, primeiro na pasta `art_dir` do kit e depois na pasta geral. **Peça definitiva (sem `_ph`) vale sobre a provisória (`_ph`) sozinha.** Se a peça não existe, quem pediu desenha o desenho da engine.
- **Como o nível 1 usa as peças do salão trocadas de cor:** as 30 peças de `assets/art/environment/n1/` têm o mesmo nome das originais; o kit `n1` aponta `art_dir: "n1/"` e nada mais.

## 3. O que é chão e o que é objeto em pé

- **Superfície plana** (piso, parede alta, tampo da parede da frente, massa do prédio, decalques): textura **sem perspectiva, a 64 px por U**, que emenda (tile) e que a engine **projeta** em 2:1 (`Iso.to_screen`). A peça não precisa vir isométrica.
- **Objeto em pé** (pilar, braseiro, caixote, peso grande, autômato): sprite **já em isométrico**, ordenado por Y junto com os personagens. Ficam em `props` do kit: `file` (sem `.png` nem tamanho), `pivot_up_px` (quantos px o pivô fica acima do fim da imagem; hoje 14), `solid_radius_u` (corpo no chão; ninguém atravessa). O pilar tem `pillar.file` e `pivot_px` ([96, 416]). A sala diz onde cada um fica: `scenery.props: [[nome, gx, gy], ...]` em U; os pilares em `pillars: [[gx, gy], ...]`.
- **Paredes do fundo:** `scenery.wall_gx` e `wall_gy` com `ornaments` (`["janela", 8.2]` = peça e posição ao longo da parede, em U), `lanterns`, `chains`, `pilasters`.
- A sala é um prédio fechado (ADR-0002, revisão 1): massa atrás de tudo, duas paredes do fundo altas, duas da frente **cortadas** em 160 px com recorte onde cobrem o herói. Parede da frente não tem enfeite.

## 4. Luz e relevo: o que a sua prova de cor + normal encontra

- **Atores** (herói e inimigos) já leem normal: o atlas tem `_n.png` ao lado (`char_heroi_atlas_unico_n.png`), e o `actor_sprite.gdshader` recebe as luzes da sala por `ActorLighting`.
- **Peças de parede com relevo** (engrenagens, guincho, painel): `WallRelief` lê a normal pelo nome da chave `normal` da receita (`mec_engrenagem_g_coroa_n` → `env_torre01_mec_engrenagem_g_coroa_n_256.png`).
- **Objetos em pé do cenário (`SceneryProp`) NÃO leem normal hoje.** É um `Sprite2D` simples com cor, sombra de contato e sombra projetada no chão (`GroundDraw`); a luz da sala só entra pelo piso (`floor_lit`, `RoomLightMap`) e pelos brilhos aditivos. **Se a prova quiser cor + normal numa peça em pé (caixote, pilar, peso), falta um passo de engine que eu faço** (um material que leia a normal e as luzes da sala, como o dos atores). Diga que peças e eu medimos o custo antes. *Não medi esse custo ainda.*
- **Pilar:** já tem material próprio, o do buraco macio em volta dele (`HoleSet`); a luz com normal precisaria somar a esse material.

## 5. Como pôr a prova numa cópia sem quebrar nada

Duas maneiras, da mais leve à mais completa:

1. **Trocar peças existentes só na execução** (sem tocar em `assets/`): é o que a sonda `tests/playtest/pisos_teste_probe.gd` já faz. Ela lê PNGs de uma pasta qualquer com `Image.load_from_file`, cria uma `ImageTexture` e chama `take_over_path("res://assets/art/environment/<mesmo nome>.png")` **antes** de a sala carregar; depois abre o jogo normal. Serve quando a peça 3D tem o mesmo nome e o mesmo papel da peça de hoje (por exemplo o caixote, o pilar, o piso). Rode com `tools/run_hidden.py` (sem janela).
2. **Kit novo, com peças de nomes novos:** copie `assets/data/scenery_kits.json` para a sua pasta de prova, acrescente `kits.prova3d` com `"base": "n1"` (ou `"torre01"`) e `"art_dir": "prova3d/"`, e injete a cópia **na sonda, antes de a sala carregar**, em `GameData._parsed[GameData.KITS_PATH]` (o cache estático por caminho; é privado por convenção, mas é o gancho que as sondas usam). Abra a sala com `room_override` = `GameData.room("casa_pesos_1")` com `"kit": "prova3d"` e a sua receita `scenery`. **O arquivo `scenery_kits.json` de verdade não muda.**
   - As peças novas precisam estar em `res://assets/art/environment/prova3d/` (o `RoomKit` só procura lá e na pasta geral; não lê de `production/`). É uma pasta nova, só da prova.
   - PNG novo precisa ser importado uma vez: `"C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import` (sai com 0 mesmo com erro: leia a saída).
   - **No fim da prova**, a pasta `prova3d/` entraria no pacote web (o filtro de exportação só exclui `*/antigo/*`, `addons/gut/*`, `tests/*` e `build/*`). Me avise e eu a retiro do pacote ou a movimento para `antigo/`.
3. **Fotos:** sempre pasta nova (`--shots=res://production/qa/evidence/<nome-novo>`), a trava recusa pasta com fotos. `python -I tools/arte_qc.py` antes de mostrar a qualquer pessoa (regra do `TIME.md`).

## 6. Tetos que a prova tem de respeitar

- **Por sala:** até **72 peças** de cenário, 48 decalques, 48 partes soltas de mecanismo, 48 luzes aditivas, 6 janelas, 8 buracos de recorte (`room_scenery.gd`, `TIME.md` "Limites por sala"). Peça = o que a receita põe num lugar (um mecanismo de parede conta como 1).
- **Chamadas de desenho:** teto de **400 por quadro no jogo inteiro e 240 para a sala parada no pior ponto da câmera** (ADR-0002, item de limites). O que protege o quadro é esse teto, medido no teste; as contagens de peças são trava de segurança. A entrada do Salão media cerca de 150 e o pior canto 185 (medida de 30/11).
- **Tempo de montar a sala:** pendência aberta: **10,5 a 12,4 ms contra o teto de 8 ms** (tarefa anterior, ainda não fechada). Peça nova não pode piorar isso.
- **Texturas na memória de vídeo** e **tamanho do pacote:** o Diretor Técnico está escrevendo o orçamento hoje (pedido do chefe). Os números de partida: pacote web de 36 MB (meta do jam: até 35 MB), herói com 17,7 MB de vídeo, GPU inteira medida em 121,8 MB. **Espere a página dele antes de gerar peça grande.** Regra já valendo (ADR-0002): superfície grande, opaca e que repete entra como "VRAM Compressed"; peças com transparência, normais, personagens e HUD ficam sem perda.
- **Pacote do jam:** sem peça que nenhuma sala use (arquivo parado conta no pacote, mas não na GPU).

## 7. O que eu posso fazer por você, e o que não

- Posso: o passo de engine para normal em objeto em pé; abrir a sala da prova com `room_override` numa sonda; medir chamadas de desenho e tempo de montagem antes e depois; tirar a pasta `prova3d/` do pacote.
- Não vou: editar `scenery_kits.json` nem as peças (são suas e do Diretor de Arte); trocar a sala 1 de hoje por uma sala de prova.
- **Não conferi:** como o `HoleSet` (buraco macio do pilar) se comporta com um material de luz por cima; o custo de um shader com normal em 10 a 20 objetos em pé; e se `take_over_path` funciona em peça que o `RoomKit` já tem no cache da mesma execução (as sondas trocam antes de a sala carregar).
