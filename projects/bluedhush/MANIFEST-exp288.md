# MANIFEST-exp288（076ALBUMCITY288）2026-12-26

## 基线
- 从 `exp287-capsule-glass-album` @ `e21dc410` 拉出（代码 `7b8310a6`）
- 本轮分支：`exp288-capsule-unify-album`
- 任务书：`docs/taskbooks/TB-20261226-01-capsule-unify-album-fix.md`

## 本轮改动（`projects/bluedhush/BHSpyWatch.m`）
1. **胶囊统一规格**：
   - `SW285BuildInlineCapsule` 取数只扫 `BDNearbyListPublicUserInfoView` 内 y20–45 的标签，不再扫整个 content；新增 `SW288ExactNumber`（支持 CM/KG/岁后缀）并按量级校验：年龄 18–99、身高 120–220、体重 30–200；徽标/动态数/年份（如「1」）不通过量级即排除，识别不到年龄就不建胶囊。
   - 固定字体 `systemFontOfSize:11 regular`、固定字色 `white:0.28`、固定高 15/圆角4/左右 padding 7、底色 R243/G246/B255 alpha1；不再使用 `ref.font`/`ref.textColor`，全行一致。
   - 属性作为最后点分隔项，保留年龄岁/身高cm/体重kg/身材/属性顺序，缺失项不补空点。
2. **复用清理、昵称不丢**：
   - `SW285ResetInlineCapsule` 每次移除 `tag=88030` 自绘胶囊与残留玻璃层，恢复 `sw285InlineHidden` 所有隐藏视图并清空 `sw285Segs`；`prepareForReuse` 先调用清理再隐藏。
   - 隐藏只针对本次识别出的宿主信息数字/身材 label 及其段容器，不再按 y 带无差别隐藏；昵称 label 不进入隐藏集。
   - `inline-capsule` 日志带 uid hash，滚动复用可对账文本。
3. **行距统一**：
   - `SW284ContentBottom` 跳过自绘胶囊/玻璃 tag（88030/88031/88010/88014/88013/88011/88012），只量宿主文字底部；行高仍只由相册有无决定。
   - 新增 `g288NeedTotal`：no-room 时记录 `y+64+2` 的精确需求，行高下一次直接用该值，解决 `cellH=144/167、y=103/114` 永远差 10–15pt 的 no-room 循环。
4. **相册计数定层**：
   - `SW283AttachStrip` 有 URL 必建条；`SWLoadImageQ(u,224)` 兜底；`summary` 回写 `fetchReq/fetchOk/fetchFail/empty/stripShow/stripSkip/thumbs/glassHit/glassMiss/sweep`。
   - EXP287 实际四层日志已写入 result，作为本轮定位依据。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`/root/Ai-TuTu/projects/bluedhush`，`THEOS=/root/theos`
- 命令 `make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,598,632 B，SHA256 `a0c50f6b0252732b7feaba6d383b3639dbe39c8e7022ad82534437398900f889`
  - `BluedHush.deb` 1,237,394 B，SHA256 `63c5115f9dae977bffe4443e50b84c71b5fe0793dbc571339c884f9c991032a7`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## 基线计数（EXP287 真机 00:09–00:10，tag 仍写 284）
- `[Album283] summary` 00:10:00：`visible=15 cacheHit=1 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=7 thumbs=0 glassHit=7 glassMiss=0 sweep=7`
- 00:10:03：`visible=17 cacheHit=2 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=12 thumbs=0 glassHit=12 glassMiss=0 sweep=12`
- 全日志：`fetch-req=6`、`fetch-resp=1`、`cache-hit=20`、`strip-show=0`、`strip-skip` 原因 `no-room=22`、`no-urls=62`；`height row` 多为 `base=80 add=64`，no-room 见 `cellH=144 y=103`、`cellH=167 y=114`，证明行高预留与建条 y 仍有 10–15pt 差。

## 真机待验（TB-01 §3）
1. 每行一颗同字号/同高/同底色/同圆角浅蓝灰胶囊，点分隔「年龄岁 · 身高cm · 体重kg · 身材 · 属性」。
2. 无「1岁·1」幽灵胶囊，无胶囊与宿主分段上下并存。
3. 昵称每行都在，滚动复用不丢、不串文本。
4. 行距统一紧凑，签名/兴趣无底色，无额外空白。
5. 有相册用户进身边页出图，条在签名下方、下一用户自然顶开、不压字、无灰块。
6. 玻璃高光只在胶囊上；关玻璃开关回普通胶囊无残留。
7. 四层计数+skip 原因+glass 日志对账；无痕不破；主页/私聊/闪视频无回归。
