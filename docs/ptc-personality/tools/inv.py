import os,re,sys,csv
root=sys.argv[1]; out=sys.argv[2]
rows=[]
for d,_,fs in os.walk(root):
    for f in sorted(fs):
        p=os.path.join(d,f); rel=os.path.relpath(p,root)
        if f.endswith('.pkg'): continue
        b=open(p,'rb').read()
        try: t=b.decode('utf-8-sig'); enc='utf-8'
        except: t=b.decode('latin-1'); enc='latin-1'
        binary = b.count(b'\0')>0
        lines=t.count('\n')+1 if not binary else 0
        cmds=len(re.findall(r'^\("',t,re.M)) if f.endswith('.cmd') else 0
        defuns=len(re.findall(r'^\s*\(def(?:un|macro)\s',t,re.M|re.I)) if not binary else 0
        reg=sorted(set(re.findall(r'\((docu-[a-z0-9_-]+|oli:sd-[a-z0-9_-]+|sd-[a-z0-9_-]+)',t,re.I)))[:8] if not binary else []
        head=''
        if not binary:
            hl=[l.strip(' ;\t') for l in t.split('\n')[:40] if l.strip().startswith((';','#','//')) and len(l.strip(' ;#/\t'))>3]
            head=' | '.join(hl[:2])[:160]
        rows.append([rel.replace('\\','/'),os.path.getsize(p),enc if not binary else 'binary',lines,cmds,defuns,';'.join(reg),head])
rows.sort()
w=csv.writer(open(out,'w',newline='',encoding='utf-8'))
w.writerow(['path','bytes','encoding','lines','command_entries','defuns','api_calls_sample','header_hint'])
w.writerows(rows)
print(len(rows))
