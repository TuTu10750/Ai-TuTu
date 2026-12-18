# MANIFEST EXP82（076ALBUMCITY82）追踪两面板

- 基线：EXP81（Ai-TuTu albumcity81 ec1dae94；沙盒 albumcity51 34d47f17）
- 沙盒提交：4c16ad5f EXP82 track two panels home single button jelly pin
- 编译：export THEOS=/root/theos 后 make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2，一次过（编前 memory.current 约 837MB、磁盘 29%）
- 三件套：your_files/album-city-82/BluedHush.deb 814,302 B sha256 7c434e34…；BluedHush.dylib 1,023,904 B sha256 26b33138…（UTF-16 字符串含 076ALBUMCITY82）；BluedHush.plist 76 B sha256 8c97ffce…
- 图纸：TanTa bluedhush-exchange/reference/exp82-track-result-panel/（annot-home/annot-loading/annot-result 三张标注图 + 三态原图 + widget.html + README 逐部分说明），commit 4c698e2d

## 本轮改动（3 文件，+741 行）
- BHVLocPanel.m：新增 BHTrackFlowController 两面板 + 主页单按钮 hook。
  - 主页按钮：hook BDHomePageHeaderView layoutSubviews（objc_dump 证据：followBtn/chatBtn 属性、followBtnClick:/chatBtnClick:、layoutSubviews 类型编码 v16@0:8；同一 selector 仅此一套钩，入口日志首行）。只出现开启模式那一项的按钮（三模式互斥，读 EXP81 偏好 BHTrackModeLocation/Physical/Instant；无开启则无按钮），在关注按钮左侧同行；追踪面板开关变化后 bh_track_home_refresh_all 刷新。
  - 小悬浮窗：300×246 玻璃卡，标题=模式名、副文「隐藏距离处理 · UID ——」、菊花、「正在验证候选位置…」、大「取消」；约 1.6s 切结果面板，取消/点空白中断收起（generation 令牌防迟到切换）。
  - 结果悬浮面板：四边留边玻璃卡宽 min(348,屏宽−20) 高 440，标题「◎ 对方位置 · 模式名」+关闭胶囊、地图占位区（示意路网色块+白路+河、圆角 26）、状态胶囊/坐标胶囊占位、底部三按钮 定位到此/空降地图/重新解算（toast 未接入，重新解算重演落钉）。
  - 果冻落钉 playPinDrop：展开后延迟 .30s、总时长 1.15s、原点钉尖；下落加速拉伸 scale(.94,1.10)、46% 触地、54% 压扁 scale(1.18,.72)、回弹两三下衰减；阴影同步缩放。
  - 落地推水 landPush（触地帧 529ms）：地图内 4 圈涟漪逐环 d0=26+i·6→d1=148+i·34、dur=.72+i·.12、delay=i·.06；面板水面涟漪 4 环 + 高光环扩散 620px .95s + BHVLocSweepOnce；地图轻晃 .85s 衰减，面板不动、平静不持续流动。
- BHVLocPanel.h：声明 BHTrackResultInstall。
- Tweak.xm：ctor essential installs 段调用 BHTrackResultInstall。

## 面板材质制作（参照锚点：虚拟定位面板 BHVLocPanel.m）
- 玻璃 bhv_makeGlass + 边缘色散 bhv_applyEdgeFringe + 水面 BHVWaterView + 高光 BHVLocSweepOnce，同源复用；圆角 38、阴影 y22 模糊 44。
- 展开 .42s spring damping .88/vel .25 scale .94→1；收起 .35s ease-in；高光 .5s alpha .16；触摸水波纹点按 3 环/落钉 4 环；按钮按压 .08s scale .94/alpha .86、松开 .20s spring .6/.5；toast .22s 停 1.3s。动效不门控减弱动态。

## 数据状态
两面板为 UI 壳占位：状态/坐标/UID 占位文案，底部三按钮 toast 未接入，不发请求、不算坐标。

## 未动
锦鲤/痒了么/寻找目标/自动点赞/同城/悄悄看/访客查看页/EXP81 追踪面板均未动。待 Arue 真机确认：主页只出现开启模式按钮、小悬浮窗→结果悬浮面板流程、果冻落钉与落地推水、材质动效与虚拟定位面板一致、旧功能无回归。
