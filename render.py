import glob,subprocess,os,base64,gzip,json
R=os.getcwd(); out={}
os.chdir("g4d"); fs=sorted(f for d in ("docs/corpus/phase-2","docs/corpus/phase-3","docs/corpus/held-out","docs/gallery") for f in glob.glob(d+"/*.json")); os.chdir(R)
for t in ("base","g4d"):
    for f in fs: out[t+" "+f]=subprocess.run(["node","bin/pinnule.mjs","render",f,"--font","eb-garamond"],cwd=f"{R}/{t}",capture_output=True,text=True).stdout
d={f:[out["base "+f],out["g4d "+f]] for f in fs if out["base "+f]!=out["g4d "+f]}
print("CHANGED",len(d),"of",len(fs))
s=base64.b64encode(gzip.compress(json.dumps(d).encode())).decode()
for i in range(0,len(s),4000): print("DATA",s[i:i+4000])
