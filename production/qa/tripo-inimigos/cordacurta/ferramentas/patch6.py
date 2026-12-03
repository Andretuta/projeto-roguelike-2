import sys
p=sys.argv[1]; t=open(p,encoding="utf8").read()
def rep(a,b):
    global t
    assert t.count(a)==1,("contagem",t.count(a),a[:70])
    t=t.replace(a,b)
rep('ne_out=-30.0, ne_out_alto=22.0,','ne_out=-22.0, ne_fwd=-35.0, ne_out_alto=22.0, ne_fwd_alto=0.0,')
rep('        p["bg_out"] = p.get("bg_out", 0.0) + (TUNE["ne_out_alto"] if (anim == "aviso" and k >= 1) else TUNE["ne_out"])\n',
    '        alto = anim == "aviso" and k >= 1\n        p["bg_out"] = p.get("bg_out", 0.0) + (TUNE["ne_out_alto"] if alto else TUNE["ne_out"])\n        p["bg_fwd"] = p.get("bg_fwd", 0.0) + (TUNE["ne_fwd_alto"] if alto else TUNE["ne_fwd"])\n')
open(p,"w",encoding="utf8").write(t); print("ok")
