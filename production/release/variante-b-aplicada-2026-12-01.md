# Variante B aplicada no projeto (01/12/2026)

Autor: [2] Release Manager. Pedido do CHEFAO COPIAS. Decisão: a variante B (cenário com compressão com perda) vira o pacote principal. Aprovação do Diretor de Arte (SIM nas quatro cenas) e do chefe.

## O que mudou
- Texturas de ssets/art/environment/** que estavam em compress/mode=2 (VRAM, BPTC) passaram para compress/mode=1 (com perda, WebP, qualidade 0,7).
- São 54 texturas. A 55ª, env_elevador_grade_tile_288x96.png, fica como está (VRAM), por ressalva do Diretor de Arte (grade dourada fica mole a 4x).
- Nada mais foi alterado: código, cenas e outras texturas ficam iguais.

## Lista das 54 texturas
- env_engrenagem_grande_512.png
- env_fundo_torre_longe_1920x1080.png
- env_n1_parede_vigas_tile_1152x1152.png
- env_pilar_torre01_192x448.png
- env_poco_pendulo_512x1536.png
- env_poco_placa_andar_260x88.png
- env_sala_torre01_piso_1920x1080.png
- env_torre01_decal_elevador_512.png
- env_torre01_decal_medalhao_640.png
- env_torre01_decal_passadeira_256x1280.png
- env_torre01_lustre_283x320.png
- env_torre01_massa_tile_512.png
- env_torre01_mec_engrenagem_g_coroa_256.png
- env_torre01_mec_engrenagem_g_coroa_n_256.png
- env_torre01_mec_guincho_base_265x94.png
- env_torre01_mec_painel_chapa_169x305.png
- env_torre01_parede_alta_a_tile_1152x1152.png
- env_torre01_parede_alta_b_tile_1152x1152.png
- env_torre01_parede_cano_512x48.png
- env_torre01_parede_corrente_tile_30x393.png
- env_torre01_parede_estandarte_150x272.png
- env_torre01_parede_friso_512x40.png
- env_torre01_parede_janela_256x512.png
- env_torre01_parede_janela_alta_moldura_320x588.png
- env_torre01_parede_janela_vao_256x512.png
- env_torre01_parede_lisa_tile_1152x256.png
- env_torre01_parede_mecanismo_a_256.png
- env_torre01_parede_mecanismo_b_256.png
- env_torre01_parede_pilastra_alta_260x1152.png
- env_torre01_parede_portao_elevador_416x398.png
- env_torre01_parede_porta_264x338.png
- env_torre01_parede_porta_320x256.png
- env_torre01_parede_rodape_512x46.png
- env_torre01_piso_b_tile_1024.png
- env_torre01_piso_chapa_tile_1024.png
- env_torre01_piso_c_tile_1024.png
- env_torre01_piso_laje_tile_1024.png
- env_torre01_piso_madeira_tile_1024.png
- env_torre01_piso_tile_1024.png
- env_torre01_quina_128x488.png
- env_torre01_tampo_tile_1024x96.png
- env_torre01_teto_viga_tile_1024x256.png
- env_torre01_vista_tile_512.png
- env_pilar_torre01_192x448.png
- env_torre01_decal_medalhao_640.png
- env_torre01_massa_tile_512.png
- env_torre01_parede_janela_alta_moldura_320x588.png
- env_torre01_piso_b_tile_1024.png
- env_torre01_piso_c_tile_1024.png
- env_torre01_piso_laje_tile_1024.png
- env_torre01_piso_madeira_tile_1024.png
- env_torre01_piso_tile_1024.png
- env_torre01_quina_128x488.png
- env_torre01_vista_tile_512.png


## Cópia dos originais
Os 54 arquivos .import antes da mudança estão em production/release/antigo/imports-antes-variante-b-2026-12-01/ (mesmo caminho relativo). Nada foi apagado.

## Como voltar atrás
1. Copiar os 54 .import de production/release/antigo/imports-antes-variante-b-2026-12-01/ de volta para ssets/art/environment/ (mesmo caminho relativo).
2. Rodar Godot_v4.7.2-stable_win64_console.exe --headless --path . --import.
3. Exportar de novo o pacote Web.

## Pacote resultante
- uild/itch-vibejam/timerush-navegador.zip: 34.204.396 bytes.
- index.pck: 24.595.672 bytes (antes 55.710.980).
- Zip anterior (56.456.572 bytes) em uild/itch-vibejam/antigo/timerush-navegador-heroi3d-2026-12-01.zip.
