#!/usr/bin/env python3
# 幂等 patch：接入 BHListAlbum + 在 BHCityAlbum 里把 UserAlbum.url 存进缓存
import os
P="/root/Ai-TuTu/projects/bluedhush"
def read(f): return open(os.path.join(P,f),encoding="utf-8").read()
def write(f,s): open(os.path.join(P,f),"w",encoding="utf-8").write(s)
def after(s,anchor,ins,guard):
    if guard in s: print("skip",anchor[:25]); return s
    out=[];done=False
    for ln in s.split("\n"):
        out.append(ln)
        if (not done) and anchor in ln: out.append(ins);done=True
    if not done: print("!! ANCHOR MISS:",anchor)
    return "\n".join(out)

# key
s=read("BHSettingsKeys.h"); s=after(s,"BHKeyForceVerify",'#define BHKeyListAlbum        @"BHSwitch_list_album"       // EXP287 列表相册(上锁相册缓存填列表,默认关)',"BHKeyListAlbum"); write("BHSettingsKeys.h",s)
# default off
s=read("BHSettings.m"); s=after(s,"BHKeyForceVerify: @NO,","        BHKeyListAlbum: @NO,","BHKeyListAlbum: @NO"); write("BHSettings.m",s)
# panel 相册组
s=read("BHOverlay.m")
old='@{ @"key": @"BHSwitch_167_album_dual", @"short": @"双源" }'
if "BHKeyListAlbum" in s: print("skip ball")
elif old in s: s=s.replace(old, old+',\n               @{ @"key": BHKeyListAlbum, @"short": @"相册动态" }',1)
else: print("!! overlay anchor miss")
write("BHOverlay.m",s)
# makefile
s=read("Makefile")
if "BHListAlbum.m" not in s:
    if "BHForceVerify.m " in s: s=s.replace("BHForceVerify.m ","BHForceVerify.m BHListAlbum.m ",1)
    else: print("!! mk anchor")
write("Makefile",s)
# tweak import+call
s=read("Tweak.xm")
if '#import "BHListAlbum.h"' not in s: s=s.replace('#import "BHForceVerify.h"','#import "BHForceVerify.h"\n#import "BHListAlbum.h"',1)
if "BHListAlbumInstall();" not in s: s=s.replace("BHForceVerifyInstall();","BHForceVerifyInstall(); BHListAlbumInstall();",1)
write("Tweak.xm",s)

# BHCityAlbum: replace probe block(_p0..) with store block
s=read("BHCityAlbum.m")
if "BHListAlbumStore" not in s:
    lines=s.split("\n")
    i=j=-1
    for idx,ln in enumerate(lines):
        if i<0 and "id _p0 = (" in ln: i=idx
        if "PHOTOSFMT" in ln: j=idx; break
    if i>=0 and j>=i:
        store='''    {
        extern void BHListAlbumStore(NSString*, NSArray*);
        NSMutableArray *_lu = [NSMutableArray array];
        if ([photos isKindOfClass:[NSArray class]]) {
            for (id _a in (NSArray*)photos) {
                if ([_a respondsToSelector:@selector(url)]) {
                    id _u = [_a performSelector:@selector(url)];
                    if ([_u isKindOfClass:[NSString class]] && [(NSString*)_u length]) [_lu addObject:_u];
                }
            }
        }
        if (_lu.count) BHListAlbumStore(us, _lu);
    }'''
        lines[i:j+1]=store.split("\n")
        s="\n".join(lines); print("BHCityAlbum store inserted (lines %d-%d)"%(i,j))
    else:
        print("!! BHCityAlbum probe block not found i=%d j=%d"%(i,j))
else:
    print("BHCityAlbum already has store")
write("BHCityAlbum.m",s)

print("PATCH-LA DONE keys=%s def=%s ball=%s mk=%s xm=%s cityStore=%s"%(
 "BHKeyListAlbum" in read("BHSettingsKeys.h"),
 "BHKeyListAlbum: @NO" in read("BHSettings.m"),
 "相册动态" in read("BHOverlay.m"),
 "BHListAlbum.m" in read("Makefile"),
 '#import "BHListAlbum.h"' in read("Tweak.xm") and "BHListAlbumInstall();" in read("Tweak.xm"),
 "BHListAlbumStore(us, _lu)" in read("BHCityAlbum.m")))
