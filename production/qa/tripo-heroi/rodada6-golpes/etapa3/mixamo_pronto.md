# Mixamo → herói Tripo: pronto para receber FBX ([2] Artista Técnico, 01/12/2026)

Estado: pronto para receber o arquivo; não foi testado com FBX real (nenhum chegou ainda). A cadeia foi provada com um FBX **sintético** no padrão Mixamo (`ferramentas/cria_fbx_teste_mixamo.py`; saída em `mixamo_leitura_teste_sintetico.json`).

## Arquivos
- `ferramentas/mixamo_tripo.py`: o mapa de ossos.
  - 52 pares:
    - tronco: Hips, Spine, Spine1, Spine2, Neck, Head;
    - braços: LeftShoulder→L_Clavicle, LeftArm→L_Upperarm, LeftForeArm→L_Forearm, LeftHand→L_Hand e os da direita;
    - pernas: LeftUpLeg→L_Thigh, LeftLeg→L_Calf, LeftFoot→L_Foot, LeftToeBase→L_ToeBase e os da direita;
    - 30 dedos (Middle→Mid).
  - Tira o prefixo `mixamorig:` / `mixamorig1:`.
  - Tem a lista dos ossos do Tripo sem par (twists, share bones, Pelvis, NeckTwist02, olhos).
- `ferramentas/le_fbx_mixamo.py`: lê o FBX no Blender sem janela:
  `blender -b --factory-startup -P le_fbx_mixamo.py -- fbx=<arq> saida=<json> [heroi=<glb>] [passo=0.5]`.
  O JSON traz:
  - ossos achados e faltando;
  - conferência do lado (Left = esquerda do personagem; senão usa o mapa espelhado);
  - escala e altura do quadril;
  - direção de repouso de cada osso comparada com a do herói;
  - por ação e por quadro, a rotação de mundo de cada osso já com o nome do Tripo e a posição do quadril. É o mesmo que o `fonte_em()` do render lê do KayKit hoje.

## Repouso (pose A × pose T): já tratado
- O herói Tripo está em pose A: os braços ficam ~58° abaixo da pose T do Mixamo.
- O render já corrige isso. Antes de qualquer golpe, ele aponta cada osso do herói na direção do osso da fonte em repouso (bloco "pose de referência do herói alinhada à pose T da fonte"). Era assim com o KayKit, que também está em pose T.
- Por isso o retarget não deixa os braços altos. O aviso que dei antes sobre isso estava errado.
- Prova com o FBX sintético: `mixamo_teste_sintetico_render.png`, quadros f1, f6 e f12. O braço direito desce os 80° da ação e a espada fica no punho.

## Fonte Mixamo no render (`ferramentas/render_e3.py`)
`fonte=mixamo mixamo_fbx=<a.fbx>;<b.fbx> a1_acao=<nome do arquivo sem .fbx> a2_acao=... a3_acao=...`
- **Arquivos:** um FBX por golpe. A ação de cada um ganha o nome do arquivo.
- **Nomes dos ossos:** os ossos do Mixamo ganham os nomes do KayKit que o render usa (Hips→hips, Spine2→chest, LeftArm→upperarm.l...). O MAPA, os IK e o resto não mudam.
- **Encaixe da espada:** a mão ganha um encaixe criado na hora (o Mixamo não tem). O eixo do cabo vai na linha dos nós dos dedos (mínimo → indicador) e o fio para o lado dos dedos.
- **Quadros por segundo:** os FBX de 60 qps têm o dobro de quadros que os do KayKit. Os parâmetros `a*_fonte` são em quadros do próprio arquivo.
- **A conferir no FBX real:**
  - frente em -Y (`frente_repouso` do le_fbx_mixamo.py);
  - lado do fio da espada;
  - dedos presentes (se o download vier sem dedos, o encaixe precisa de outra referência).

## Para quando o FBX chegar
1. Cada FBX vai numa pasta própria e vazia em E:\TIMERUSH-rascunhos-at\. É dado não confiável; só o Blender com `--factory-startup` lê.
2. Rodar `le_fbx_mixamo.py` com `heroi=` e conferir `faltando = []`, `lado_left_e_esquerda = true` e os ângulos de repouso.
3. No render: fonte = JSON do Mixamo, mais a correção de repouso, mais os mesmos IK dos pés e da mão esquerda.
