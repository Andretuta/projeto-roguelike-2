import sys
p=sys.argv[1]; t=open(p,encoding="utf8").read()
def rep(a,b):
    global t
    assert t.count(a)==1,("contagem",t.count(a),a[:70])
    t=t.replace(a,b)
rep('''        P.gira(arm, "Chave", ax, chave)
''','''        P.gira(arm, "Chave", ax, chave)
    if TUNE["key_tilt"]:
        pin = (P.ponta(arm, "Chave") - P.cabeca(arm, "Chave")).normalized()
        eixo_t = pin.cross(VZ)
        if eixo_t.length > 1e-5:
            P.gira(arm, "Chave", eixo_t.normalized(), math.degrees(math.acos(max(-1.0, min(1.0, pin.z)))) * TUNE["key_tilt"])
''')
rep('idle_fwd=10.0,','key_tilt=0.65, idle_fwd=10.0,')
rep('ne_out=20.0, ne_twist=-14.0','ne_out=-30.0, ne_twist=0.0')
# aviso: braco vertical sobre a cabeca
rep('dict(lean=-10, bob=0.0, twist=-6, bg_fwd=158, bg_out=-6, bg_cot=8,','dict(lean=-10, bob=0.0, twist=-6, bg_fwd=158, bg_out=18, bg_cot=8,')
rep('dict(lean=-12, bob=0.005, twist=-8, bg_fwd=172, bg_out=-8, bg_cot=4,','dict(lean=-12, bob=0.005, twist=-8, bg_fwd=172, bg_out=26, bg_cot=4,')
open(p,"w",encoding="utf8").write(t); print("ok2")
