import os,re,sys,csv,glob
root=sys.argv[1]; out=sys.argv[2]
rows=[]; 
files=[os.path.join(d,f) for d,_,fs in os.walk(root) for f in fs if f.endswith('avail_cmds.cmd')]
for p in sorted(files):
    rel=os.path.relpath(p,root)
    t=open(p,'rb').read().decode('utf-8-sig',errors='replace').split('\n')
    app=grp=''; i=0
    while i<len(t):
        l=t[i]
        m=re.match(r'\(:Application\s+"([^"]*)"',l,re.I)
        if m: app=m.group(1); i+=1; continue
        m=re.match(r'\(:Group\s+"([^"]*)"',l,re.I)
        if m: grp=m.group(1); i+=1; continue
        m=re.match(r'\("([^"]+)"',l)
        if m:
            name=m.group(1); ln=i+1; blk=[l]; i+=1
            while i<len(t) and t[i].strip() and not re.match(r'\(("|:)',t[i]): blk.append(t[i]); i+=1
            b=' '.join(x.strip() for x in blk)
            title=re.search(r':title\s+"([^"]*)"',b); act=re.search(r':action\s+("(?:[^"\\]|\\.)*"|\([^:]*?\)(?=\s+:|\s*\)?$)|[^\s:][^\s]*)',b)
            en=re.search(r':enable\s+(\S+)',b)
            rows.append([rel.replace('\\','/'),ln,app,grp,name,title.group(1) if title else '',(act.group(1) if act else '')[:110],en.group(1)[:50] if en else ''])
            continue
        i+=1
w=csv.writer(open(out,'w',newline='',encoding='utf-8')); w.writerow(['source_file','line','application','group','command_name','title','action','enable']); w.writerows(rows)
print(len(rows))
from collections import Counter
c=Counter((r[0],r[2],r[3]) for r in rows)
for k,v in sorted(c.items()): print(v,*k)
