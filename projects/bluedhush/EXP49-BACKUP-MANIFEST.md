# EXP49 备份清单（2026-12-17，Arue 定：沙盒随时可能被删，资料工程备 GitHub）

## 代码
- Ai-TuTu 分支 albumcity49（基线 albumcity48 8b4e3f3e6f561477e4bf7ba01ce1fe83351738e9）
- 沙盒本地提交 a2a1ad13 "EXP49 first-screen bar/city/entry event hooks"，改动 7 文件：
  BHCityRemove.m / BHProbeP1.m / BHRemoveSweep.m / BHSecret.m / BHTarget.m / BHVLocBar.m / BHVLocPanel.m
- 工程源文件全量在 albumcity48 分支（projects/bluedhush 跟踪文件 403，含 reference/assets；核心源 70），本分支在其上叠加 7 文件改动，无遗漏源文件。
- 沙盒未跟踪项：symbols/（见下）、rootless 新 deb（构建产物）、.theos 构建缓存（不备份）。

## 三件套（tag 076ALBUMCITY49，本地 ~/workspace/your_files/album-city-49/）
- BluedHush.deb 673844 B sha256 a096b170fc224d8981dc3bc1128754a3c280b6cd6c290cca3871bbbb42722b78
- BluedHush.dylib 722952 B sha256 e54b0889c053668a4ebfda209c3e70970fa83027307b2d1928200ffada53ebbe
- BluedHush.plist 76 B sha256 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5
- TanTa bluedhush-exchange/builds/ 二进制补推状态见结果文件与父侧汇报（连接器 snapshot 仅 UTF-8、create_or_update_file content 为字符串不收 base64）。

## 符号文件
- 沙盒 projects/bluedhush/symbols/BluedHush.unstripped.dylib 722952 B
  sha256 e54b0889c053668a4ebfda209c3e70970fa83027307b2d1928200ffada53ebbe
  与交付 dylib 同内容（strip 后副本，如实：offset 映射受限）。

## 结果
- TanTa bluedhush-exchange/results/album-city-49.md 已推，commit 28dc084eaf85e04c42e421b8ba4e3a6161623eb9，blob 0ae222fa1eca061136d90c9c206ed36221abac32。
