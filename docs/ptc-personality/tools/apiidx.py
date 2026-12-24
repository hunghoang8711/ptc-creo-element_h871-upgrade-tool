import os,re,sys,csv
from collections import defaultdict
root=sys.argv[1]; out=sys.argv[2]
EXT=('','.lsp','.pum','.tlb','.mub','.acc','.dat','.pal','.cmd','.scfg','.template')
idx=defaultdict(lambda:[set(),0,0])
for d,_,fs in os.walk(root):
    for f in fs:
        if f.endswith(('.pkg','.bmp','.mi','.m','.mac','.data','.txt')): continue
        p=os.path.join(d,f); rel=os.path.relpath(p,root).replace('\\','/')
        b=open(p,'rb').read()
        if b'\0' in b: continue
        t=b.decode('utf-8-sig',errors='replace')
        inblock=False
        for line in t.split('\n'):
            s=line.strip()
            if '#|' in s: inblock=True
            commented = inblock or s.startswith(';')
            if '|#' in s: inblock=False
            code=s if commented else s.split(';')[0]
            if commented: code=s.lstrip(';')
            for m in re.finditer(r'\(\s*((?:[a-z0-9_-]+::?)?[a-z][a-z0-9_*+<>=/-]*)',code,re.I):
                n=m.group(1).lower()
                if re.match(r'^(oli::?|docu::?|doc3d::?|uwgm::?|simplify::?|anim::?|moldbase-ui::?|sheet-advisor::?|db-aip-ui::?|hr-dump::?|modelmanager::?|mei::?|frame2-ui::?|startup::?)',n) or re.match(r'^(sd-|docu-|am_|register-|start-|win-|cascading|popup|menubar|toolbar|keyboard)',n):
                    e=idx[n]; e[0].add(rel); e[1 if not commented else 2]+=1
rows=sorted(idx.items(),key=lambda kv:(-(kv[1][1]+kv[1][2]),kv[0]))
w=csv.writer(open(out,'w',newline='',encoding='utf-8')); w.writerow(['symbol','active_uses','commented_example_uses','files'])
for n,(fs,a,c) in rows: w.writerow([n,a,c,';'.join(sorted(fs))[:200]])
print(len(rows))
