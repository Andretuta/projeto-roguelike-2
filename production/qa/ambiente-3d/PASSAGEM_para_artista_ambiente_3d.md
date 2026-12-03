# Passagem do ambiente 3D: do [2] Artista Técnico para o [2] Artista de Ambiente 3D (01/12/2026)

Ordem geral do chefe, 01/12: o Artista Técnico passa a cuidar só de efeitos visuais, e o ambiente fica com você.
Nada aqui está no oficial. Tudo está nesta pasta e em `E:\TIMERUSH-rascunhos-at\ambiente3d`.

## Estado
- **Prova 1:** peças 3D da Casa dos Pesos renderizadas no Blender (`-b`), com fotos na sala. Relatório: `prova1/relatorio_prova1.md`.
- **Prova 2:** relevo de luz por cima da pintura de hoje. Relatório: `prova2/relatorio_prova2.md`.
  - **(a) Pronto:** os mapas de normal das 8 peças 2D estão em `prova2/pecas_n/`, com os números em `prova2/qc/normais.json`.
  - **(c) Pronto:** pilar e peso 3D aprovados pelo DA, em `prova2/pilar_peso_3d/`.
  - **(b) Não começada:** sala com relevo dentro do jogo. Espera o passo de motor do [2] Programador Líder:
    - chão e objetos em pé até 03/12;
    - parede até 04/12;
    - tudo atrás de `relief.enabled=false` no kit `n1`.
  - A lista do que falta está no fim de `prova2/relatorio_prova2.md`.
- **Atenção:** a ordem nova manda o terreno e a arena para 3D. A prova 2 (relevo na pintura 2D) pode ter perdido o sentido. Quem decide é você com o DA e o chefe.

## Ferramentas (todas sem janela)
- **`prova1/ferramentas/ambiente3d.py`:** modela e renderiza as peças no Blender `-b`.
  - Peças: chão, chão_b, chão_c, parede, pilar, portão, peso, corda.
  - Gera os passes luz, tipo, normal e linhas, na mesma projeção do herói.
  - O cabeçalho do arquivo traz o modo de rodar, a câmera e a luz.
  - Versão com `esc_z` e `esc_xy`: `prova2/ferramentas/ambiente3d.py`.
- **`prova1/ferramentas/pos_ambiente3d.py`:** passa os passes para a cor final (rampa de 3 tons da paleta) e para o normal em 1x. A foto CC0 só dá relevo, nunca cor.
- **`prova2/ferramentas/normais_da_pintura.py`:** tira o mapa de normal da pintura 2D, com tiles sem emenda (FFT).
- **`prova1/ferramentas/sala3d_jogo.gd` + `.tscn`:** fotos e medidas dentro do jogo.
  - Mede quadro, chamadas de desenho e memória de vídeo.
  - Roda com `tools/run_hidden.py`; o modo de rodar está no cabeçalho.
- **Também em `prova1/ferramentas/`:** `cor_media.py` e `porta4.py`, conferências de cor e luz.
- **Também usados:** `tools/arte_qc.py --tela --nivel 1 --andar 1` e `tools/porta3_ruido.py`.

## Em E:\TIMERUSH-rascunhos-at\ambiente3d
- `projeto-copia/`: cópia do projeto usada nas provas.
  - **Tem o atlas antigo do herói.** O oficial trocou às 15:50 de 01/12; atualize a cópia antes de medir de novo.
- `render/`, `render2/`: passes do Blender.
- `pos/`, `pos2/`: cor e normal finais.
- `pecas3d_na_copia/`: peças da prova 1 dentro da cópia.
- `copia_normais_fora/`: normais da prova 2, que ainda não estão em uso.
- `ref/`: cores da pintura 2D.
- `api/`: listas das fontes CC0, só metadados.
- `medidas/`: tamanhos de `.ctex` e logs do import.
- **Fontes CC0 baixadas:** `assets/art/concept/ambiente-3d/fontes`, com `.gdignore`. Licenças e origem estão em `LEIA-fontes.md`, na mesma pasta. Confira se estão em `production/CREDITOS.md`.

## Regras que valem para você também
- Nada de janela na tela do usuário: Blender só com `-b`, e o jogo só headless ou por `tools/run_hidden.py`.
- Sem commit, sem créditos, sem ComfyUI, sem o disco G:.
- Nada é apagado: o que sai vai para `antigo/`.
- Arte nova passa no `tools/arte_qc.py`.
