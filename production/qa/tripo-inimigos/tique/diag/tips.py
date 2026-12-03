import sys, numpy as np
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\ferramentas")
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\tools\blender")
import bpy, boneco_3d_para_tiras as B
import rig_tique as R, anim_tique as A
arm, ob, info = R.monta(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb")
vg = {g.index: g.name for g in ob.vertex_groups}
own = np.array([vg[max(v.groups, key=lambda x: x.weight).group] for v in ob.data.vertices])
def tips():
    pts = np.array([tuple(p) for p in B._vertices_mundo([ob])])
    r = {}
    for p in A.LEGS:
        ix = np.where(own == "Tibia_" + p)[0]
        z = pts[ix, 2]; r[p] = (round(float(z.min()), 3), round(float(pts[ix][np.argmin(z)][0]), 2), round(float(pts[ix][np.argmin(z)][1]), 2))
    return r
for an, n in (("andar", 4), ("idle", 1)):
    for k in range(n):
        A.aplica(arm, an, k, n, "se"); print(an, k, tips())
