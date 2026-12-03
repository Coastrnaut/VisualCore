#!/usr/bin/env python3
"""Compares the lit stills of two runtimes pixel by pixel (R03-G01-05 T-017): every channel within 2/255."""
import zlib,struct,sys,hashlib
def dec(p):
    b=open(p,'rb').read(); i=8; idat=b''
    while i<len(b):
        n=struct.unpack('>I',b[i:i+4])[0]; t=b[i+4:i+8]; d=b[i+8:i+8+n]; i+=12+n
        if t==b'IHDR': w,h,bd,ct=struct.unpack('>IIBB',d[:10])
        elif t==b'IDAT': idat+=d
    assert bd==8; bpp={6:4,2:3}[ct]; raw=zlib.decompress(idat); s=w*bpp; out=[]; prev=bytearray(s); o=0
    for y in range(h):
        f=raw[o]; o+=1; row=bytearray(raw[o:o+s]); o+=s
        for x in range(s):
            a=row[x-bpp] if x>=bpp else 0; c=prev[x-bpp] if x>=bpp else 0; up=prev[x]
            if f==1: row[x]=(row[x]+a)&255
            elif f==2: row[x]=(row[x]+up)&255
            elif f==3: row[x]=(row[x]+(a+up)//2)&255
            elif f==4:
                pa,pb,pc=abs(up-c),abs(a-c),abs(a+up-2*c); pr=a if pa<=pb and pa<=pc else (up if pb<=pc else c); row[x]=(row[x]+pr)&255
        out+=row; prev=row
    return w,h,out
worst=0
for i in ['hh-001','hh-021','hh-041','hh-061','hh-081']:
    a,b=[f'docs/apps/harmonic-helix/stills-lit/{r}/{i}.png' for r in ('ios27','ios26')]
    wa,ha,pa=dec(a); wb,hb,pb=dec(b); assert (wa,ha)==(wb,hb)==(256,256)
    m=max(abs(x-y) for x,y in zip(pa,pb)); worst=max(worst,m)
    print(f"{i} 27={hashlib.sha256(open(a,'rb').read()).hexdigest()} 26={hashlib.sha256(open(b,'rb').read()).hexdigest()} maxdiff={m}/255")
print(f"worst {worst}/255 limit 2/255"); sys.exit(0 if worst<=2 else 1)
