# ADR-0001: Renderer Compatibility e só GDScript, para não fechar a porta da versão web

## Status

Accepted

> Decidida pelo [2] Diretor Técnico em 2026-11-29, dentro da carta branca que o
> usuário deu ao chefe (CHEFAO COPIAS) para as decisões técnicas de rotina
> (`production/TIME.md`, "Decisões do usuário"). O usuário pode reabrir quando quiser.

## Date

2026-11-29

## Last Verified

2026-11-29 (Godot 4.7.2). Revisada no mesmo dia para incluir os shaders de canvas (item 5), conferidos em OpenGL 3.3 e em OpenGL ES 3.0 (ANGLE).

## Decision Makers

[2] Diretor Técnico; engine (Godot 4.7.2, GDScript, 2D) escolhida pelo chefe.

## Summary

O jogo sai primeiro para Windows, mas o usuário quer poder portar para navegador
depois, para a galera testar. Por isso o projeto usa o renderer **Compatibility**
em todas as plataformas e **só GDScript**, que são as duas condições para a Godot 4
exportar para web sem retrabalho.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 |
| **Domain** | Rendering / Core |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH (4.7 é posterior ao corte de conhecimento do modelo) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `modules/rendering.md`, `modules/input.md`, `current-best-practices.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Exportar para web e rodar no navegador antes de prometer a versão web: isso ainda não foi testado |

## Context

- Brief: "de início não vai ser navegadores", mas "posso portar para navegadores para a galera testar".
- Jogo 2D ilustrado à mão, câmera fixa, uma sala por tela: não pede recursos de renderização 3D.
- Na Godot 4, a exportação web usa só o renderer Compatibility (OpenGL 3.3 / WebGL 2), e projetos em C# não exportam para web.

## Decision

1. `rendering/renderer/rendering_method = gl_compatibility` em todas as plataformas (`engine.rendering: Compatibility` no `project.yaml`).
2. Código de jogo só em GDScript. C# e GDExtension (código nativo) ficam proibidos sem uma nova ADR. Shader não entra nesta regra: vale o item 5.
3. Nenhuma textura passa de 4096 px de lado (limite seguro em WebGL 2).
4. O que só existe em Forward+ (por exemplo efeitos de pós-processamento 3D) não entra sem uma nova ADR.
5. **Shaders de canvas são permitidos** (acrescentado em 2026-11-29, na revisão do Salão). A regra do GDScript existe para não impedir a exportação web; a linguagem de shader da Godot é traduzida pela engine para o driver de cada plataforma e exporta para web sem mudança. Limites:
   - só `shader_type canvas_item`, em arquivo `.gdshader` na pasta `src/shaders/`; outro tipo de shader, compute shader ou `RenderingDevice` pede nova ADR;
   - só o que existe em OpenGL ES 3.0 / WebGL 2 (laço com limite constante; `textureLod` pode);
   - no máximo um passe por quadro que lê a tela (`hint_screen_texture`), que possa ser desligado por dado;
   - luz e volume do cenário são calculados no shader, com mapa de normais opcional lido por ele; as luzes 2D da engine (`PointLight2D`, `DirectionalLight2D`, `LightOccluder2D`) continuam fora;
   - shader novo ou alterado é conferido nos dois drivers, sem erro no console: o normal (OpenGL 3.3) e `--rendering-driver opengl3_angle` (OpenGL ES 3.0).

## Consequences

- **Bom:** o que o time vê no Windows é o que a versão web vai mostrar; maior compatibilidade com placas antigas e integradas; trocar depois para Forward+ é mudar uma opção, e o caminho contrário (de Forward+ para Compatibility) é o caro.
- **Ruim:** menos efeitos prontos de pós-processamento (brilho e HDR em 2D são mais limitados). O "efeito 3D" da arte vem da pintura e de shader de canvas com mapa de normais (item 5), que funciona neste renderer.
- **Em aberto:** a versão web continua fora do escopo. Esta ADR só evita decisões que a impediriam.

## Performance Implications

Orçamento: 60 FPS (16,67 ms por quadro). Compatibility é o renderer mais leve para 2D. Chamadas de desenho e memória ficam sem teto até medirmos a primeira sala de combate.

## Alternatives Considered

- **Forward+ no Windows e Compatibility só na web** (override por plataforma): dois visuais para manter e testar. Rejeitada.
- **Forward+ em tudo:** fecha a porta da web até uma migração. Rejeitada.

## Validation

Sabemos que foi a decisão certa se a primeira sala roda a 60 FPS no Windows e, quando a versão web for pedida, a exportação abrir no navegador sem trocar renderer nem reescrever código.

Conferido em 2026-11-29: os shaders do Salão (`wall_relief`, `screen_grade`) compilam sem erro e desenham certo em OpenGL 3.3 e em OpenGL ES 3.0 pelo ANGLE (Direct3D 11), o tradutor que o Chrome usa no Windows; fotos em `docs/architecture/img/adr-0001-shaders-es3-*.png`. É uma aproximação: o navegador de verdade e o custo em placa integrada ainda não foram testados.
