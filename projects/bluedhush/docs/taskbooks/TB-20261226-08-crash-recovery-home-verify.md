# TB-20261226-08 — EXP293 重启闪退 P0 修复 + 主页单例验证（构建 EXP294）

> 前置任务书 TB-20261226-07 已执行为 EXP293；本份是其闪退前置修复，编号顺延 TB-08，
> 后续顺延：TB-09 列表相册逐用户 → TB-10 列表签名替换兴趣词栏 → TB-11 液态标签终验。
> 铁律：**不回退只修复出新版本**。任务书与执行均不许写/做回滚、恢复旧版；
> 在当前 EXP293 代码上定位根因、直接修好、出 EXP294 新版本。
> 爸爸说明：App 不着急用，小号测试、大号原版插件正常——不用赶工抢恢复，
> 按证据顺序查清再修，不许为了快跳过定位。

## 0. 证据锚点（主线程先查 GitHub 后商讨，2026-12-26）

### 0.1 EXP293 查阅结论（result/MANIFEST/diff 已深读，核 Minis 报告属实）
- 分支 `exp293-home-single-liquid-tag` 头 `0a0a3bac`；代码 `cc5ad794`，结果 `f99a04a8`/`0a0a3bac`。
- result：`docs/results/EXP293-result.md`；MANIFEST：`projects/bluedhush/MANIFEST-exp293.md`。
- diff 只改两文件：`BHSpyWatch.m` +29/-7、`BHRemote.m` +5/-5（tag 292→293）。
  - 新增 `SW292RemoveHomeCapsules` 递归删 tag=13003；`SWHomeRoleDraw` 每次先删旧再建一条；
    x<0 夹 0、y 回退 (h-18)/2、日志加 hostFrame/removed。
  - `gHomeHeader293` weak 指针在 update/layout 赋值；`BHRemoteTreeJSON` 新增
    home_capsules/home_header（遍历子视图、convertRect、谓词取 UILabel 文本）。
- 根因证据属实：10:51:32–40 共 14 条 home-capsule、同文本各 4 条、x=-24 等。
- 遥控器自测数字均为 tag292 live，未冒充 293；主页四场景未覆盖、未填 PASS，如实。
- 三件套 SHA 与 MANIFEST/result 一致；部署新目录、旧版备份在设备侧（仅身份对照，
  **不许拿备份回滚**，见铁律）。

### 0.2 爸爸真机结论（2026-12-26 11:25，截图转录不推仓）
重启 App 后白屏居中「App 已被终止。」——EXP293 tag293 新进程冷启动即终止，
主页四场景无法验证。终止性质未定：崩溃 / dyld 加载失败 / LiveContainer 终止 /
身份链不符（部署文件与运行进程不一致）均有可能，先定性质不许猜。

### 0.3 GPT 商讨结论（带 §0.1 证据商讨）
暂停复试、先恢复可启动；P0 定终止性质（崩溃日志/dyld/身份链）；
顺序 A 只读调查 → B 最小修复 → C 主页单例 → D 回归；停止/恢复六门（§4）。
爸爸补充铁律已同步 GPT 口径：不回退只修复出新版本、小号测试不着急。

## 1. A 只读调查（先定位，不改代码）
1. 身份链核对：部署 dylib SHA/tag（076ALBUMCITY293）与 MANIFEST 是否一致；
   注入路径、plist Filter、deb 内容是否本轮产物；旧进程 tag292 与新文件关系写清。
2. 终止证据：崩溃日志（.ips/系统日志/LiveContainer 日志）、BHLog/BHOverlay.log 最后一条、
   dyld 错误原文、遥控器 /ping 是否有响应（无响应也记录）。证据原文进 result，脱敏。
3. 定性质裁决：崩溃（异常类型/栈顶帧）/ dyld 加载失败 / 容器终止 / 其他，指出第一个
   错误状态与触发点；重点核 diff 三处嫌疑但不预设结论：
   - layoutSubviews→SWHomeRoleDraw 删/加子视图是否递归触发 layout 循环；
   - tree 新字段遍历/convertRect/文本 nil 进字典（仅 /tree 时触发与冷启动关系要分清）；
   - 构造器/遥控器启动路径在冷启动的执行顺序。
4. 证据不足以区分时停在 A 阶段回写，不许盲改、不许回滚试错。

## 2. B 最小修复（EXP294）
- 只改 §1 定位的根因路径，最小 diff；零删除融合，不删功能、不动液态实数、
  不动列表绘制/相册/签名接线，私聊封存、闪视频内核禁改。
- **不回退**：不恢复旧版 dylib/旧代码行为，在 EXP293 上直接修出 EXP294；
  备份文件只作身份对照，不作恢复手段。
- 编译三件套、delivery_check、tag 升 076ALBUMCITY294、身份链（源码 commit→产物 SHA→注入）。

## 3. C 主页单例 + D 回归（遥控器自闭环，爸爸挂画中画小号测试）
1. 三次冷启动：每次 /ping tag=076ALBUMCITY294、/info、/screenshot 正常，无终止。
2. 主页四场景（首次/刷新/切换/返回）：/tree home_capsules 条数=1、frame 贴宿主原位
   不压关注/粉丝、日志 home-capsule-clean removed 数字合理；每场景 tree+log 证据。
3. 回归只记录：列表液态标签、相册计数、签名栏现状（TB-09/TB-10 处理，本轮不改）。
4. Minis 只执行供证据，不自颁 PASS；主线程先查 GitHub result/MANIFEST/diff，
   再带证据找 GPT 商讨验收（新规矩，见入口 §9.2）。

## 4. 停止六门（任一命中停下回写，不硬闯）
① 身份链对不上停注入；② 编译失败留日志停；③ 冷启动再终止留现场停循环；
④ 两轮同类修复无进展停原思路重分析；⑤ 触碰闪视频内核/私聊封存判不合格；
⑥ 只有截图无日志/tree 不得报通过。停 ≠ 回滚：停下定位、修好、出新版本。

## 5. 回写协议
EXP294-result + MANIFEST-exp294 必须推仓写明分支；result 含：终止性质裁决与证据原文、
根因、diff 清单、三次冷启动数字、四场景 tree/log、四层计数、未覆盖项如实列。
同步更新入口 §1/§9.5/§9.8。沙盒可挂载查证据，SHA 变化正常；口令不写死进仓。
