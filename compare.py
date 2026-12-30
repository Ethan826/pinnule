import glob,subprocess,os
R=os.getcwd(); same=0
def svg(tree,f):
    r=subprocess.run(["node","bin/pinnule.mjs","render",f,"--font","eb-garamond"],cwd=f"{R}/{tree}",capture_output=True,text=True); return r.returncode,r.stdout
os.chdir("g4d"); fs=sorted(f for d in ("docs/corpus/phase-2","docs/corpus/phase-3","docs/corpus/held-out","docs/gallery") for f in glob.glob(d+"/*.json")); os.chdir(R)
for f in fs:
    a,b=svg("before",f),svg("g4d",f)
    if a==b: same+=1
    else:
        import base64,gzip
        print("DIFFERS",f); s=base64.b64encode(gzip.compress(b[1].encode())).decode()
        for i in range(0,len(s),4000): print("DATA",f,s[i:i+4000])
print("SAME",same,"of",len(fs))
