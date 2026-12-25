#!/usr/bin/env python3
# 幂等 patch：把 BHFlashFree 接入工程（key/默认/面板/编译/安装）
import io, sys, os
P = "/root/Ai-TuTu/projects/bluedhush"

def read(f):
    return open(os.path.join(P, f), encoding="utf-8").read()
def write(f, s):
    open(os.path.join(P, f), "w", encoding="utf-8").write(s)
def after_line(s, contains, insert, once_check=None):
    if once_check and once_check in s:
        print("skip(already):", contains[:40]); return s
    out=[]; done=False
    for ln in s.split("\n"):
        out.append(ln)
        if (not done) and contains in ln:
            out.append(insert); done=True
    if not done: print("!! ANCHOR NOT FOUND:", contains)
    return "\n".join(out)

# 1) BHSettingsKeys.h —— 新 key
s = read("BHSettingsKeys.h")
s = after_line(s, "BHKeyNearbyAlbum",
    '#define BHKeyFlashFree        @"BHSwitch_flash_free"    // EXP284 闪照次数解锁(默认关)',
    once_check="BHKeyFlashFree")
write("BHSettingsKeys.h", s)

# 2) BHSettings.m —— 默认关（不进 BHAllKeys）
s = read("BHSettings.m")
s = after_line(s, "BHKeyNearbyAlbum: @NO,",
    "        BHKeyFlashFree: @NO,",
    once_check="BHKeyFlashFree: @NO")
write("BHSettings.m", s)

# 3) BHOverlay.m —— 特权 组加「闪照」球
s = read("BHOverlay.m")
old = '@{ @"key": BHKeySecretViewAll, @"short": @"悄悄看全部" }'
if "BHKeyFlashFree, @\"short\": @\"闪照\"" in s:
    print("skip(already): BHOverlay flash ball")
else:
    if old in s:
        s = s.replace(old, old + ',\n               @{ @"key": BHKeyFlashFree, @"short": @"闪照" }', 1)
    else:
        print("!! BHOverlay anchor not found")
write("BHOverlay.m", s)

# 4) Makefile —— 加入源文件
s = read("Makefile")
if "BHFlashFree.m" not in s:
    s = s.replace("BHSecret.m ", "BHSecret.m BHFlashFree.m ", 1)
    if "BHFlashFree.m" not in s:
        print("!! Makefile anchor not found (BHSecret.m )")
write("Makefile", s)

# 5) Tweak.xm —— import + 调用
s = read("Tweak.xm")
if '#import "BHFlashFree.h"' not in s:
    s = s.replace('#import "BHSecret.h"', '#import "BHSecret.h"\n#import "BHFlashFree.h"', 1)
if "BHFlashFreeInstall();" not in s:
    s = s.replace("BHSecretInstall();", "BHSecretInstall(); BHFlashFreeInstall();", 1)
write("Tweak.xm", s)

print("PATCH DONE")
# 校验
import subprocess
for f in ["BHSettingsKeys.h","BHSettings.m","BHOverlay.m","Makefile","Tweak.xm"]:
    n = sum(1 for _ in open(os.path.join(P,f),encoding="utf-8"))
print("== 校验命中 ==")
print("keys:", "BHKeyFlashFree" in read("BHSettingsKeys.h"))
print("default:", "BHKeyFlashFree: @NO" in read("BHSettings.m"))
print("ball:", "@\"闪照\"" in read("BHOverlay.m"))
print("makefile:", "BHFlashFree.m" in read("Makefile"))
print("tweak import:", '#import "BHFlashFree.h"' in read("Tweak.xm"), "call:", "BHFlashFreeInstall();" in read("Tweak.xm"))
