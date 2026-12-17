#!/usr/bin/env python3
"""Generate tests/headless/_bundle.luau from src/ so stock Luau can run the pure modules."""
import os,sys
root=os.path.join(os.path.dirname(__file__),'..','..','src')
shim=open(os.path.join(os.path.dirname(__file__),'shim.luau')).read().replace('\nreturn true','')
out=[shim,'return {\n__shim={Vector3=Vector3,CFrame=CFrame},']
for dp,_,fs in os.walk(root):
    for f in sorted(fs):
        if not f.endswith('.luau') or '.server.' in f or '.client.' in f: continue
        p=os.path.join(dp,f)
        rel=os.path.relpath(p,root)[:-5].replace(os.sep,'/')
        src=open(p).read()
        out.append('["%s"]=function(script,require)\n%s\nend,'%(rel,src))
out.append('}')
open(os.path.join(os.path.dirname(__file__),'_bundle.luau'),'w').write('\n'.join(out))
