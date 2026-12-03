import sys, numpy as np
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\ferramentas")
import bpy, rig_tique as R
arm, ob, info = R.monta(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb")
vg = {g.index: g.name for g in ob.vertex_groups}
co = np.array([tuple(v.co) for v in ob.data.vertices])
own = [vg[max(v.groups, key=lambda x: x.weight).group].replace("Coxa_","").replace("Tibia_","") for v in ob.data.vertices]
import json
json.dump({"co":co.tolist(),"own":own}, open(r"E:/TIMERUSH-rascunhos-inimigos/tique/pernas.json","w"))
