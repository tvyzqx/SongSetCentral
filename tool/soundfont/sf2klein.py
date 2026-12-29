"""sf2klein.py <FluidR3_GM.sf2> <ziel.sf2> – kleine Auswahl: ein Kanal, 22 kHz, weniger Tonhoehen je Instrument."""
import sys,struct,ctypes; sys.path.insert(0,sys.path[0])
from sf2lib import *
lib=ctypes.CDLL('/tmp/sf2klein.so')
RATE=22050
# GM-Programm: jede wievielte Tonhoehe bleibt
WANT={0:1,11:2,16:1,19:4,24:2,25:2,27:2,33:3,40:2,42:2,48:4,52:2,56:1,57:1,65:2,68:1,71:2,73:1}
DRUMS=set(range(35,60))|{69,70,75,76,77}
# Chor und Streicher sind im Original je Ton bis zu 40 Cent verstimmt; zum Ueben muss es stimmen. Gemessen am Grundton.
TUNE={'Ahh Choir %s(L)'%n:c for n,c in {'D#3':32,'G#3':9,'D#4':34,'A4':23,'D#5':18,'A5':-4,'D#6':28,'A6':13}.items()}|{'Strings A#4R':9,'Strings C#3R':-3,'Strings G3R':5,'Strings E6R':-5,'Strings B6R':6,'Strings G2R':-4}
sf=load(sys.argv[1]); SH=sf['shdr']; d,base=sf['smpl']
out_sm=bytearray(); shdr=[]; smap={}
def sample(x,tail):
    if x in smap: return smap[x]
    n,a,b,ls,le,rate,key,corr,link,typ=SH[x]
    looped=le-ls>8
    if looped and not tail: b=min(b,le+8)
    elif not looped: b=min(b,a+int(rate*1.1))
    r=min(1,RATE/rate)
    if looped: r=max(1,round((le-ls)*r))/(le-ls)
    L=b-a; M=int(L*r)
    src=(ctypes.c_short*L).from_buffer_copy(d[base+2*a:base+2*b]); y=(ctypes.c_double*M)()
    if r<1: lib.rs(src,L,ctypes.c_double(r),y,M)
    else: y=[float(v) for v in src]; M=L
    pcm=[max(-32768,min(32767,round(v))) for v in y]
    if not looped:  # abgeschnitten: ausblenden
        k=min(M,int(rate*r*0.25))
        for i in range(k): pcm[M-k+i]=round(pcm[M-k+i]*(1-i/k))
    st=len(out_sm)//2; out_sm.extend(struct.pack('<%dh'%M,*pcm)); out_sm.extend(bytes(92))
    s2=st+round((ls-a)*r) if looped else st+8; e2=s2+round((le-ls)*r) if looped else st+M-8
    smap[x]=len(shdr); shdr.append((n,st,st+M,s2,e2,round(rate*r),key,corr+TUNE.get(nm(n),0),0,1)); return smap[x]
phdr=[];pbag=[];pgen=[];pmod=[];inst=[];ibag=[];igen=[];imod=[];imap={}
def setg(g,k,v):
    g=[(a,b) for a,b in g if a!=k]
    if k==43: return [(43,v)]+g
    return g+[(k,v)]
def root(z): v=G(z,58); return v if v not in(None,65535) else SH[G(z,53)][6]
def instrument(i,step,drum):
    if (i,step) in imap: return imap[i,step]
    zs=iz(sf,i); glob=[z for z in zs if G(z,53) is None]; zs=[z for z in zs if G(z,53) is not None]
    if any(SH[G(z,53)][9]==4 for z in zs):
        zs=[z for z in zs if SH[G(z,53)][9]!=2]           # rechts weg
    for z in zs: z['g']=[(a,b) for a,b in z['g'] if a!=17]  # Mitte
    if drum: zs=[z for z in zs if any(rng(z,43)[0]<=k<=rng(z,43)[1] for k in DRUMS)]
    elif step>1:
        by={}
        for z in zs: by.setdefault(rng(z,44),[]).append(z)
        keep=[]
        for vel,l in by.items():
            l.sort(key=lambda z:rng(z,43)); k=l[(step-1)//2::step] or l[:1]
            for j,z in enumerate(k):
                lo=0 if j==0 else hi+1
                hi=127 if j==len(k)-1 else (root(z)+root(k[j+1]))//2
                hi=max(hi,lo); z['g']=setg(z['g'],43,lo|hi<<8); keep.append(z)
        zs=keep
    if not zs: return None
    imap[i,step]=len(inst); inst.append((sf['inst'][i][0],len(ibag)))
    for z in glob[:1]+zs:
        ibag.append((len(igen),len(imod)))
        g=[(a,b) for a,b in z['g'] if a!=53]
        igen.extend(g); x=G(z,53)
        if x is not None: igen.append((53,sample(x,(G(z,54) or 0)&3==3)))
        imod.extend(z['m'])
    return imap[i,step]
for i in sorted(range(len(sf['phdr'])-1),key=lambda i:(sf['phdr'][i][2],sf['phdr'][i][1])):
    h=sf['phdr'][i]; drum=h[2]==128 and h[1]==0
    if not(drum or h[2]==0 and h[1] in WANT): continue
    before=len(out_sm); phdr.append((h[0],h[1],h[2],len(pbag),0,0,0))
    for z in pz(sf,i):
        ins=G(z,41); j=None
        if ins is not None:
            j=instrument(ins,WANT.get(h[1],1) if not drum else 1,drum)
            if j is None: continue
        pbag.append((len(pgen),len(pmod))); pgen.extend((a,b) for a,b in z['g'] if a!=41)
        if j is not None: pgen.append((41,j))
        pmod.extend(z['m'])
    print(h[2],h[1],nm(h[0]),round((len(out_sm)-before)/1e6,2),'MB')
phdr.append((b'EOP',0,0,len(pbag),0,0,0)); pbag.append((len(pgen),len(pmod))); pgen.append((0,0)); pmod.append((0,)*5)
inst.append((b'EOI',len(ibag))); ibag.append((len(igen),len(imod))); igen.append((0,0)); imod.append((0,)*5); shdr.append((b'EOS',)+(0,)*9)
def ck(i,b): return i.encode()+struct.pack('<I',len(b))+b+(b'\0' if len(b)&1 else b'')
def ls(t,*c): b=t.encode()+b''.join(c); return b'LIST'+struct.pack('<I',len(b))+b
def st(s): b=s.encode()+b'\0'; return b+(b'\0' if len(b)&1 else b'')
P=lambda f,l:b''.join(struct.pack(f,*x) for x in l)
info=ls('INFO',ck('ifil',struct.pack('<HH',2,1)),ck('isng',st('EMU8000')),ck('INAM',st('SongSetCentral, from Fluid R3 GM')),ck('ICOP',st('(c) 2000-2002, 2008 Frank Wen, MIT License')))
body=b'sfbk'+info+ls('sdta',ck('smpl',bytes(out_sm)))+ls('pdta',ck('phdr',P('<20sHHHIII',phdr)),ck('pbag',P('<HH',pbag)),ck('pmod',P('<HHhHH',pmod)),ck('pgen',P('<HH',pgen)),ck('inst',P('<20sH',inst)),ck('ibag',P('<HH',ibag)),ck('imod',P('<HHhHH',imod)),ck('igen',P('<HH',igen)),ck('shdr',P('<20sIIIIIBbHH',shdr)))
open(sys.argv[2],'wb').write(b'RIFF'+struct.pack('<I',len(body))+body); print(len(body)/1e6,'MB gesamt')
