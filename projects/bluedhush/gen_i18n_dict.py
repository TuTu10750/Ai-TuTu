#!/usr/bin/env python3
# 从 i18n-zh.tsv 生成 FLEXI18NDict.h（C 字符串对数组，编译进 dylib；词典本体仍随仓库提交可审）
import io, sys

src = sys.argv[1] if len(sys.argv) > 1 else "i18n-zh.tsv"
dst = sys.argv[2] if len(sys.argv) > 2 else "FLEXI18NDict.h"

pairs = []
for line in io.open(src, encoding="utf-8").read().split("\n"):
    if not line.strip() or line.startswith("#"):
        continue
    k, v = line.split("\t", 1)
    pairs.append((k, v))

def c(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

out = ["// 由 gen_i18n_dict.py 从 i18n-zh.tsv 生成，勿手改",
       "// 条目数: %d" % len(pairs),
       "static const struct { const char *en; const char *zh; } kFLEXI18NPairs[] = {"]
for k, v in pairs:
    out.append("    { %s, %s }," % (c(k), c(v)))
out.append("};")
out.append("static const int kFLEXI18NPairCount = %d;" % len(pairs))
io.open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
print("generated %s entries=%d" % (dst, len(pairs)))