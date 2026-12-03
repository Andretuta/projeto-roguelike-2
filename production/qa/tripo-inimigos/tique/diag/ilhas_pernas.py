import sys, numpy as np
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\ferramentas")
import bpy, rig_tique as R
arm, ob, info = R.monta(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb")
ilhas = R._ilhas(ob.data)
vg = {g.index: g.name for g in ob.vertex_groups}
co = np.array([tuple(v.co) for v in ob.data.vertices])
for i, c in enumerate(ilhas):
    v = ob.data.vertices[int(c[0])]
    g = vg[max(v.groups, key=lambda x: x.weight).group]
    if g.startswith(("Coxa", "Tibia")) and len(c) < 4000:
        print("ILHA", g, len(c), np.round(co[c].mean(0), 2), np.round(co[c].min(0), 2), np.round(co[c].max(0), 2))
