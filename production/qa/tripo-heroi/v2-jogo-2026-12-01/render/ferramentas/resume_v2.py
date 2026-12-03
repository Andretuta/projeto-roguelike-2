import json,sys
m=json.load(open(sys.argv[1],encoding='utf-8'))
for an in m['caixas_oficial']:
    for d in ('se','ne'):
        a=m['caixas_oficial'][an][d]; b=m['caixas_novo'][an][d]
        print(an,d,'hoje W',a['w_min'],a['w_max'],'H',a['h_min'],a['h_max'],'| v2 W',b['w_min'],b['w_max'],'H',b['h_min'],b['h_max'],'x',b['x_min'],b['x_max'],'y',b['y_min'],b['y_max'])
print('estouros hoje',[(x['anim'],x['dir'],x['k']) for x in m['estouros_borda_256_oficial']])
print('estouros v2',[(x['anim'],x['dir'],x['k'],x['bbox']) for x in m['estouros_borda_256_novo']])
print('pe2d hoje',{a:{d:v['pe_tras_x_faixa'] for d,v in dd.items()} for a,dd in m['pe_2d_oficial'].items()})
print('pe2d v2',{a:{d:v['pe_tras_x_faixa'] for d,v in dd.items()} for a,dd in m['pe_2d_novo'].items()})
print('emenda2d',json.dumps(m['emenda_2d_vs_idle']))
print('mecha v2 min',m['mecha_novo_min']); print('mecha hoje min',m['mecha_oficial_min'])
