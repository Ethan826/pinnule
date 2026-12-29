import json,glob,collections,subprocess,sys
for f in ("docs/corpus/held-out/H09.json","docs/corpus/phase-2/C15.json","docs/corpus/phase-2/C09.json"):
    n=f.split("/")[-1][:-5]; subprocess.run(["node","--cpu-prof","--cpu-prof-dir=prof-"+n,"bin/pinnule.mjs","render",f,"--font","eb-garamond"],stdout=subprocess.DEVNULL,check=True)
    p=json.load(open(glob.glob("prof-"+n+"/*.cpuprofile")[0])); N={x["id"]:x for x in p["nodes"]}; par={c:x["id"] for x in p["nodes"] for c in x.get("children",[])}
    dt=collections.Counter()
    for i,t in zip(p["samples"],p["timeDeltas"]): dt[i]+=t
    inc=collections.Counter()
    for i,t in dt.items():
        seen=set(); j=i
        while j is not None:
            c=N[j]["callFrame"]; k=c["url"].split("output/")[-1].replace("/index.js","")+" "+c["functionName"]
            if k.startswith(("Features.Layout","Domain.Opt")) and c["functionName"] and k not in seen: seen.add(k); inc[k]+=t
            j=par.get(j)
    print("PROFILE",n,"total ms",sum(dt.values())//1000)
    for k,t in inc.most_common(48): print("PROFILE",n,t//1000,k)
