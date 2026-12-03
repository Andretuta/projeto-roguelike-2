import json,sys
d=json.load(open(sys.argv[1],encoding='utf-8'))['e2']['diag']
out={}
for an,l in d.items():
    for x in l:
        out[f"{an}_{x['_dir']}_{x['k']:02d}"]=x['cabeca_px']
json.dump(out,open(sys.argv[2],'w'))
print(len(out))
