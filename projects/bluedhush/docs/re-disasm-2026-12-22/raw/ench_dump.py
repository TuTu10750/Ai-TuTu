import struct,sys,re,subprocess
path=sys.argv[1]; want=sys.argv[2] if len(sys.argv)>2 else None
data=open(path,'rb').read()
assert struct.unpack('<I',data[:4])[0]==0xfeedfacf
ncmds=struct.unpack('<I',data[16:20])[0]; off=32; segs=[]; sects={}
for _ in range(ncmds):
    cmd,size=struct.unpack('<II',data[off:off+8])
    if cmd==0x19:
        segname=data[off+8:off+24].rstrip(b'\0').decode()
        vmaddr,vmsize,fileoff,filesize=struct.unpack('<QQQQ',data[off+24:off+56])
        nsects=struct.unpack('<I',data[off+64:off+68])[0]; segs.append((segname,vmaddr,vmsize,fileoff,filesize)); so=off+72
        for s in range(nsects):
            sect=data[so+s*80:so+(s+1)*80]; sname=sect[0:16].rstrip(b'\0').decode()
            addr,sz=struct.unpack('<QQ',sect[32:48]); fo=struct.unpack('<I',sect[48:52])[0]
            sects[segname+'.'+sname]=(addr,sz,fileoff+(addr-vmaddr))
    off+=size
BASE=min(vm for n,vm,vs,fo,fs in segs if n=='__TEXT')
def v2o(a):
    for cand in (a,a+BASE):
        for n,vm,vs,fo,fs in segs:
            if vm<=cand<vm+vs: return fo+(cand-vm)
    return None
def rawq(a):
    o=v2o(a); return struct.unpack('<Q',data[o:o+8])[0] if o is not None else None
def dec(v):
    """decode arm64e chained pointer (auth rebase / rebase / bind) -> vm addr or None"""
    if not v: return None
    if v>>63:  # auth
        bind=(v>>62)&1
        if bind: return None  # external bind
        t=v & 0xFFFFFFFF
        return (t+BASE) if not (t & 0xFF000000) else t  # heuristics
    else:
        bind=(v>>62)&1
        if bind: return None
        t=v & ((1<<43)-1); hi=(v>>43)&0xFF
        if hi: return (t | (hi<<56))
        return (t+BASE) if t and t<BASE else t
def qdec(a):
    return dec(rawq(a))
def u32(a):
    o=v2o(a); return struct.unpack('<I',data[o:o+4])[0] if o is not None else None
def i32(a):
    o=v2o(a); return struct.unpack('<i',data[o:o+4])[0] if o is not None else None
def cstr(p):
    if p is None: return '?'
    o=v2o(p)
    if o is None: return '?'
    e=data.find(b'\0',o)
    return data[o:e].decode('utf-8','ignore')
def methods(la):
    if not la: return []
    fl=u32(la); cnt=u32(la+4)
    if fl is None or cnt is None or cnt>5000: return []
    res=[]; rel=bool(fl & 0x80000000); p=la+8
    for i in range(cnt):
        if rel:
            nm=cstr(qdec(p+i32(p))); imp=(p+i32(p+8))
            res.append((nm,imp)); p+=12
        else:
            nm=cstr(qdec(p)); imp=qdec(p+16)
            res.append((nm,imp)); p+=24
    return res
def clsname(c):
    ro=qdec(c+32)
    if not ro: return '?'
    ro&=~7
    return cstr(qdec(ro+24))
def dump_class(c):
    ro=qdec(c+32); ro&=~7
    nm=cstr(qdec(ro+24))
    ms=methods(qdec(ro+32))
    print(f'CLASS {nm} addr=0x{c:x} ro=0x{ro:x} methods={len(ms)}')
    if want and nm==want:
        for m,imp in ms: print(f'   - {m}  imp=0x{imp:x}' if imp else f'   - {m}  imp=?')
    return nm,ms

# classlist
secs=[k for k in sects if 'objc_classlist' in k]
allc=[]
for k in secs:
    a,sz,fo=sects[k]
    for i in range(sz//8):
        c=qdec(a+i*8)
        if c: allc.append(c)
print('classes decoded:',len(allc))
uniq=[]; seen=set()
for c in allc:
    try: nm=clsname(c)
    except: continue
    if nm in seen: continue
    seen.add(nm); uniq.append((nm,c))
print('unique:',len(uniq))
if want:
    for nm,c in uniq:
        if nm==want: dump_class(c)
else:
    tot=0
    for nm,c in uniq:
        ro=qdec(c+32); ro&=~7
        ms=methods(qdec(ro+32)); tot+=len(ms)
    print('total own methods:',tot)
