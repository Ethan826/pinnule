"""Processor time of every corpus analysis, main and G4d, each the least of 3
runs; with each also net of starting the program."""
import glob,os,subprocess,sys,json
shard,of=int(sys.argv[1]),int(sys.argv[2]); R=os.getcwd()
def cpu(tree,args):
    ts=[]
    for _ in range(3):
        p=subprocess.Popen(["node",*args],cwd=f"{R}/{tree}",stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        _,st,ru=os.wait4(p.pid,0); p.returncode=0
        if st: print("FAILED",tree,args[2:3]); return 9.99
        ts.append(ru.ru_utime)
    return min(ts)
start={t:cpu(t,["-e","import(process.cwd()+'/output/Facade.Main/index.js')"]) for t in ("base","g4d")}
os.chdir("g4d"); fs=sorted(f for d in ("docs/corpus/phase-2","docs/corpus/phase-3","docs/corpus/held-out","docs/gallery") for f in glob.glob(d+"/*.json")); os.chdir(R)
print("START",start,"files",len(fs),flush=True)
for f in fs[shard::of]:
    a=["bin/pinnule.mjs","render",f,"--font","eb-garamond"]; b,g=cpu("base",a),cpu("g4d",a)
    print("ROW",json.dumps([f,round(b,2),round(g,2),round(g/b,2),round((g-start["g4d"])/max(b-start["base"],.01),2)]),flush=True)
