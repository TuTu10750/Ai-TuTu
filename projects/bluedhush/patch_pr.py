#!/usr/bin/env python3
# 幂等 patch：把 BHPrivacyReveal 接入工程
import os
P="/root/Ai-TuTu/projects/bluedhush"
def read(f): return open(os.path.join(P,f),encoding="utf-8").read()
def write(f,s): open(os.path.join(P,f),"w",encoding="utf-8").write(s)
def after(s, anchor, ins, guard):
    if guard in s: print("skip:",anchor[:30]); return s
    out=[];done=False
    for ln in s.split("\n"):
        out.append(ln)
        if (not done) and anchor in ln:
            out.append(ins);done=True
    if not done: print("!! ANCHOR NOT FOUND:",anchor)
    return "\n".join(out)

s=read("BHSettingsKeys.h")
s=after(s,"BHKeyNearbyAlbum",'#define BHKeyRevealPrivacy    @"BHSwitch_reveal_privacy"   // EXP285 破在线/位置保密(默认关)',"BHKeyRevealPrivacy")
write("BHSettingsKeys.h",s)

s=read("BHSettings.m")
s=after(s,"BHKeyFlashFree: @NO,","        BHKeyRevealPrivacy: @NO,","BHKeyRevealPrivacy: @NO")
write("BHSettings.m",s)

s=read("BHOverlay.m")
old='@{ @"key": BHKeyFlexDebug, @"short": @"调试" }'
if "BHKeyRevealPrivacy" in s: print("skip ball")
elif old in s:
    s=s.replace(old, old+',\n               @{ @"key": BHKeyRevealPrivacy, @"short": @"破保密" }',1)
else: print("!! BHOverlay anchor not found")
write("BHOverlay.m",s)

s=read("Makefile")
if "BHPrivacyReveal.m" not in s:
    if "BHFlashFree.m " in s: s=s.replace("BHFlashFree.m ","BHFlashFree.m BHPrivacyReveal.m ",1)
    elif "BHSecret.m " in s: s=s.replace("BHSecret.m ","BHSecret.m BHPrivacyReveal.m ",1)
    else: print("!! Makefile anchor not found")
write("Makefile",s)

s=read("Tweak.xm")
if '#import "BHPrivacyReveal.h"' not in s:
    s=s.replace('#import "BHFlashFree.h"','#import "BHFlashFree.h"\n#import "BHPrivacyReveal.h"',1)
if "BHPrivacyRevealInstall();" not in s:
    s=s.replace("BHFlashFreeInstall();","BHFlashFreeInstall(); BHPrivacyRevealInstall();",1)
write("Tweak.xm",s)

print("PATCH-PR DONE")
print("keys:", "BHKeyRevealPrivacy" in read("BHSettingsKeys.h"),
      "default:", "BHKeyRevealPrivacy: @NO" in read("BHSettings.m"),
      "ball:", "破保密" in read("BHOverlay.m"),
      "mk:", "BHPrivacyReveal.m" in read("Makefile"),
      "xm:", '#import "BHPrivacyReveal.h"' in read("Tweak.xm") and "BHPrivacyRevealInstall();" in read("Tweak.xm"))
