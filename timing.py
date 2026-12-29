import json,subprocess,os,time
from concurrent.futures import ThreadPoolExecutor
S=os.path.dirname(os.path.abspath(__file__))
G=lambda mods:{"head":{"noun":"garden"},"modifiers":[{"article":"the"}]+mods}
def obj(d,k):
    if d<=1: return G([])
    if k=="chain": return G([phrase("near",d-1,k)])
    if k=="pair": return G([phrase("near",d-1,k),phrase("by",d-1,k)])
    return {"conjuncts":[G([phrase("near",1,k),phrase("by",d-1,k)]),G([])],"joiners":[{"conjunction":"and"}]}
def phrase(p,d,k): return {"phrase":{"preposition":p,"object":obj(d,k)}}
def words(o):
    if isinstance(o,str): return [o]
    if isinstance(o,list): return [w for v in o for w in words(v)]
    return [w for v in o.values() for w in words(v)]
def analysis(d,k):
    a={"subject":{"head":{"noun":"dogs"}},"predicate":{"verb":{"words":["ran"],"modifiers":[phrase("in",d,k),phrase("under",d,k)]}}}
    return {"format":2,"sentence":" ".join(words(a)),"alternatives":[a]}
def one(tree,f):
    out=open(os.devnull,"w"); err=open(f"{S}/{tree}.err","w+")
    p=subprocess.Popen(["node",f"{S}/{tree}/bin/pinnule.mjs","render",f,"--out-dir",f"{S}/{tree}-out"],cwd=f"{S}/{tree}",stdout=out,stderr=err)
    _,st,ru=os.wait4(p.pid,0); p.returncode=0
    if st: err.seek(0); return "FAIL "+err.read()[-300:]
    return round(ru.ru_utime,2)
t0=time.time()
for k,D in (("chain",5),("pair",4),("compound",5)):
  for d in range(1,D+1):
    if time.time()-t0>900: print("time up",k,d); break
    f=f"{S}/in-{k}-{d}.json"; json.dump(analysis(d,k),open(f,"w"))
    with ThreadPoolExecutor(1) as e: b,g=e.map(lambda t:one(t,f),("base","g4d"))
    print(k,"depth",d,"before",b,"with G4d",g,"" if str in (type(b),type(g)) else f"x{g/b:.1f}",flush=True)
    if str in (type(b),type(g)): break
