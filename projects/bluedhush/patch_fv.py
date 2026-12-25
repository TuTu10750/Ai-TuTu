#!/usr/bin/env python3
# 幂等 patch：接入 BHForceVerify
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

s=read("BHSettingsKeys.h"); s=after(s,"BHKeyRevealPrivacy",'#define BHKeyForceVerify      @"BHSwitch_force_verify"     // EXP286 头像本人认证强行通过(默认关)',"BHKeyForceVerify"); write("BHSettingsKeys.h",s)
s=read("BHSettings.m");     s=after(s,"BHKeyRevealPrivacy: @NO,","        BHKeyForceVerify: @NO,","BHKeyForceVerify: @NO"); write("BHSettings.m",s)

s=read("BHOverlay.m")
old='@{ @"key": BHKeyRevealPrivacy, @"short": @"破保密" }'
if "BHKeyForceVerify" in s: print("skip ball")
elif old in s: s=s.replace(old, old+',\n               @{ @"key": BHKeyForceVerify, @"short": @"强认证" }',1)
else: print("!! overlay anchor miss")
write("BHOverlay.m",s)

s=read("Makefile")
if "BHForceVerify.m" not in s:
    if "BHPrivacyReveal.m " in s: s=s.replace("BHPrivacyReveal.m ","BHPrivacyReveal.m BHForceVerify.m ",1)
    elif "BHFlashFree.m " in s: s=s.replace("BHFlashFree.m ","BHFlashFree.m BHForceVerify.m ",1)
    else: print("!! mk anchor")
write("Makefile",s)

s=read("Tweak.xm")
if '#import "BHForceVerify.h"' not in s: s=s.replace('#import "BHPrivacyReveal.h"','#import "BHPrivacyReveal.h"\n#import "BHForceVerify.h"',1)
if "BHForceVerifyInstall();" not in s: s=s.replace("BHPrivacyRevealInstall();","BHPrivacyRevealInstall(); BHForceVerifyInstall();",1)
write("Tweak.xm",s)

print("PATCH-FV DONE keys=%s def=%s ball=%s mk=%s xm=%s"%(
 "BHKeyForceVerify" in read("BHSettingsKeys.h"),
 "BHKeyForceVerify: @NO" in read("BHSettings.m"),
 "强认证" in read("BHOverlay.m"),
 "BHForceVerify.m" in read("Makefile"),
 '#import "BHForceVerify.h"' in read("Tweak.xm") and "BHForceVerifyInstall();" in read("Tweak.xm")))
