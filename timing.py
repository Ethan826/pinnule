"""Ruling 7: processor time of every analysis on main and on G4e. One pass not
measured, then five measured for each tree by turns; the medians, each less the
median of starting the program, compared."""
import glob,os,subprocess,sys,json,statistics
shard,of=int(sys.argv[1]),int(sys.argv[2]); R=os.getcwd(); trees=("base","g4e")
ends={}
def cpu(tree,args):
    p=subprocess.Popen(["node",*args],cwd=f"{R}/{tree}",stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    _,st,ru=os.wait4(p.pid,0); p.returncode=0
    ends.setdefault((args[2] if len(args)>3 else args[0]),set()).add(st)
    return ru.ru_utime+ru.ru_stime
def medians(args):
    got={t:[] for t in trees}
    for turn in range(6):
        for t in (trees if turn%2 else trees[::-1]):
            s=cpu(t,args)
            if turn: got[t].append(s)
    return {t:statistics.median(got[t]) for t in trees}
start=medians(["-e","import(process.cwd()+'/output/Facade.Main/index.js')"])
os.chdir("g4e"); fs=sorted(f for d in ("docs/corpus/phase-2","docs/corpus/phase-3","docs/corpus/held-out","docs/gallery","docs/previews") for f in glob.glob(d+"/*.json")); os.chdir(R)
print("START",json.dumps(start),"files",len(fs),flush=True)
for f in [x for x in fs if "alternatives" in x or "C15" in x]:
    m=medians(["bin/pinnule.mjs","render",f,"--font","eb-garamond"]+(["--out-dir","/tmp/alternatives"] if "alternatives" in f else [])); b,g=(m[t]-start[t] for t in trees)
    print("ROW",json.dumps([f,round(b,3),round(g,3),round(g/max(b,.001),2)]),flush=True)
bad={k:sorted(v) for k,v in ends.items() if v!={0}}
print("ENDS",json.dumps(bad),flush=True)
if any(len(v)>1 for v in bad.values()): sys.exit("the two trees end differently")
print("DRAWN",sorted(os.listdir("/tmp/alternatives")))
