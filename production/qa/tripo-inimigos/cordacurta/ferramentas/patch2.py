import sys
p=sys.argv[1]; t=open(p,encoding="utf8").read()
def rep(a,b,cnt=1):
    global t
    assert t.count(a)>=1,("faltou",a[:60])
    t=t.replace(a,b,cnt)
rep('''def prepara_pose(anim, k, n):
    pivo.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    A.aplica(arm, anim, k, n, LEAN0)''','''def prepara_pose(anim, k, n, d="se"):
    pivo.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    A.aplica(arm, anim, k, n, LEAN0, d)''')
rep('''def prepara_quadro(anim, k, n):
    prepara_pose(anim, k, n)''','''def prepara_quadro(anim, k, n, d="se"):
    prepara_pose(anim, k, n, d)''')
rep('''            zlow, dx = prepara_quadro(anim, k, n)
            pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0)
            bpy.context.view_layer.update()
            ps = pontos()
            y_all''','''            zlow, dx = prepara_quadro(anim, k, n, d)
            pivo.matrix_world = matriz_quadro(d, dx, zlow, 0.0)
            bpy.context.view_layer.update()
            ps = pontos()
            y_all''')
rep('''    for k in quadros:
        zlow, dx = prepara_quadro(anim, k, n)
        for nv in VERM_NODES:
            nv.outputs[0].default_value = vermelho_do_quadro(anim, k)
        for d in DIRS:
            dz = base_z[d]''','''    for k in quadros:
        for nv in VERM_NODES:
            nv.outputs[0].default_value = vermelho_do_quadro(anim, k)
        for d in DIRS:
            zlow, dx = prepara_quadro(anim, k, n, d)
            dz = base_z[d]''')
rep('''    return 1.0 if (anim, k) in (("aviso", 3), ("ataque", 0)) else 0.0''','''    if "verm_todos" in kv:
        return 1.0
    return {("aviso", 3): 1.0, ("ataque", 0): 1.0, ("ataque", 1): float(kv.get("verm_q1", "0.45"))}.get((anim, k), 0.0)''')
# TUNE e KEY_FACE
rep('''info = {"altura_px_pedida"''','''for _k, _v in kv.items():
    if _k.startswith("t_"):
        A.TUNE[_k[2:]] = float(_v)
IDX_CHAVE = np.where(pesochave > 0.5)[0]


def _area_hull(pts):
    pts = sorted(set(pts))
    if len(pts) < 3:
        return 0.0

    def cr(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo = []
    for q_ in pts:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], q_) <= 0:
            lo.pop()
        lo.append(q_)
    up = []
    for q_ in reversed(pts):
        while len(up) >= 2 and cr(up[-2], up[-1], q_) <= 0:
            up.pop()
        up.append(q_)
    h = lo[:-1] + up[:-1]
    return abs(sum(h[i][0] * h[(i + 1) % len(h)][1] - h[(i + 1) % len(h)][0] * h[i][1] for i in range(len(h)))) / 2


def acha_frente_chave(d):
    pivo.matrix_world = matriz_base(FATOR, 0.0, d)
    melhor = None
    for ang in range(-180, 180, 10):
        pivo.matrix_world = Matrix.Identity(4)
        bpy.context.view_layer.update()
        A.pose(arm, chave=float(ang))
        pivo.matrix_world = matriz_base(FATOR, 0.0, d)
        bpy.context.view_layer.update()
        ps = pontos()
        pts2 = [(round((inv @ ps[i]).x / B.PX, 1), round((inv @ ps[i]).y / B.PX, 1)) for i in IDX_CHAVE[::3]]
        ar = _area_hull(pts2)
        if melhor is None or ar > melhor[0]:
            melhor = (ar, ang)
    return float(melhor[1]), melhor[0]


KF = {}
for _d in DIRS:
    KF[_d] = acha_frente_chave(_d)
    A.KEY_FACE[_d] = KF[_d][0]
    print(f"CHAVE_FRENTE {_d} ang={KF[_d][0]} area_px2={KF[_d][1]:.0f}", flush=True)

info = {"altura_px_pedida"''')
rep('"lean0": LEAN0}','"lean0": LEAN0, "key_face": {k_: v_[0] for k_, v_ in KF.items()}, "tune": A.TUNE}')
open(p,"w",encoding="utf8").write(t)
print("ok")
