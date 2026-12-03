import sys, os, math
os.environ["VIGIA_GUIA_CFG"]=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\vigia-2d-guias\prova-1\guia_cfg.json"
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\vigia\ferramentas")
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\vigia-2d-guias\ferramentas")
import bpy, pose_lib as P, anim_guia as G
arm,ob=P.carrega(sys.argv[sys.argv.index("--")+1])
def d(n):
    pb=arm.pose.bones[n]; v=(arm.matrix_world@pb.tail-arm.matrix_world@pb.head).normalized(); return "(%.2f %.2f %.2f) pitch_fwd=%.1f"%(v.x,v.y,v.z, math.degrees(math.atan2(v.x, v.z)))
P.zera(arm); print("REPOUSO", {n:d(n) for n in ("Bacia","Tronco","Cabeca")})
G.aplica(arm,"g_parado",0,4,"se"); print("PARADO0", {n:d(n) for n in ("Bacia","Tronco","Cabeca","Coxa_D","Canela_D","Pe_D")})
