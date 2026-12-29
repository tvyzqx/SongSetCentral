"""Kleiner SF2-Leser: Presets, Instrumente, Zonen, Samples."""
import struct
def load(path):
    d=open(path,'rb').read(); ch={}
    def walk(a,b):
        while a<b:
            i=d[a:a+4].decode('latin1'); n=struct.unpack('<I',d[a+4:a+8])[0]
            if i in('RIFF','LIST'): walk(a+12,a+8+n)
            else: ch[i]=(a+8,n)
            a+=8+n+(n&1)
    walk(0,len(d))
    def rec(i,f):
        a,n=ch[i]; s=struct.calcsize(f); return [struct.unpack(f,d[a+k*s:a+k*s+s]) for k in range(n//s)]
    r=dict(phdr=rec('phdr','<20sHHHIII'),pbag=rec('pbag','<HH'),pmod=rec('pmod','<HHhHH'),pgen=rec('pgen','<HH'),inst=rec('inst','<20sH'),ibag=rec('ibag','<HH'),imod=rec('imod','<HHhHH'),igen=rec('igen','<HH'),shdr=rec('shdr','<20sIIIIIBbHH'))
    r['smpl']=(d,ch['smpl'][0]); return r
def nm(b): return b.split(b'\0')[0].decode('latin1')
def zones(sf,hdr,bag,gen,mod,i,ndx):
    a,b=sf[hdr][i][ndx],sf[hdr][i+1][ndx]
    return [dict(g=sf[gen][sf[bag][z][0]:sf[bag][z+1][0]],m=sf[mod][sf[bag][z][1]:sf[bag][z+1][1]]) for z in range(a,b)]
def pz(sf,i): return zones(sf,'phdr','pbag','pgen','pmod',i,3)
def iz(sf,i): return zones(sf,'inst','ibag','igen','imod',i,1)
def G(z,k):
    for a,v in z['g']:
        if a==k: return v
def rng(z,k):
    v=G(z,k); return (0,127) if v is None else (v&255,v>>8)
