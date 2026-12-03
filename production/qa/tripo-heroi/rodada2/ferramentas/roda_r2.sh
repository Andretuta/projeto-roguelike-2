cd /c/Users/andre/OpenBot/Agents/agent-3bb2029b-38de-4515-9b5c-96e7ce70553e/scratch/tripo-heroi
G=$PWD/glb; F=C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/tools/blender
P="cabeca=1.22 perna=0.88 tronco=0.9 braco=0.9 lamina=0.40 lamina_larg=1.5"
BL="E:/ferramentas/blender-5.2.5-windows-x64/blender.exe"
for est in $ESTILOS; do
  timeout 900 "$BL" -b --factory-startup --python scripts/toon_blender3.py -- ferr=$F esq=$G/heroi_capa_esqueleto_tripo_v1_meshopt.glb clipe=$G/heroi_capa_corrida_tripo_v1_clip.glb saida=$PWD/r2/$SAIDA anim=guarda dirs=se@-35 $P espada_dir=0.30,-0.70,-0.65 estilo=$est casco=$CASCO 2>&1 | grep -E "TOON3_OK|Error|Traceback"
  timeout 900 "$BL" -b --factory-startup --python scripts/toon_blender3.py -- ferr=$F esq=$G/heroi_capa_esqueleto_tripo_v1_meshopt.glb clipe=$G/heroi_capa_corrida_tripo_v1_clip.glb saida=$PWD/r2/$SAIDA anim=run dirs=se $P ereto=0.6 espada_alvo=-0.55,-0.35,-0.30 espada_forca=0.85 estilo=$est casco=$CASCO 2>&1 | grep -E "TOON3_OK|Error|Traceback"
done
echo FIM
