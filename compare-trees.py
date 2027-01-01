import json,sys,gzip,base64
a,b=(json.load(open(f)) for f in sys.argv[1:3])
ch={k:[a[k][0],b[k][0]] for k in a if a[k][0]!=b[k][0]}
print('TOTAL',len(a),'CHANGED',len(ch),sorted(ch))
for k in sorted(a,key=lambda k:-b[k][1]/max(a[k][1],1)): print(f'TIME {b[k][1]/max(a[k][1],1):.2f} {a[k][1]:.0f} {b[k][1]:.0f} {k}')
s=base64.b64encode(gzip.compress(json.dumps(ch).encode())).decode()
for i in range(0,len(s),4000): print('DATA',s[i:i+4000])
