# MANIFEST EXP81（076ALBUMCITY81）追踪面板

- 基线：EXP80（Ai-TuTu albumcity80 ab4a8a02；沙盒 albumcity51 c9e97dc3）
- 沙盒提交：34d47f17 EXP81 track panel shell v6 layout vloc material
- 编译：export THEOS=/root/theos 后 make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2，一次过（编前 memory.current 约 838MB、磁盘 29%）
- 三件套：your_files/album-city-81/BluedHush.deb 802,424 B sha256 e2161215…；BluedHush.dylib 973,704 B sha256 9f81d092…（strings 含 076ALBUMCITY81）；BluedHush.plist 76 B sha256 8c97ffce…

## 本轮改动（5 文件）
- BHOverlay.m：定位组第二项入口「追踪›」（BHKeyTrackPanel），funcTapped 拦截只开面板不拨功能开关，入口日志 [BHTrack]。
- BHVLocPanel.m/.h：新增 BHTrackPanelShow 与 BHTrackPanelController。布局为追踪自己的：标题「追踪」+橙色「未接入」徽标+✕、状态副文「空壳面板 · 只记本地偏好 · 不发请求 · 不算坐标」、底部四行开关 位置追踪/物理追踪/快速定位（三模式互斥）+ fold 精确坐标（试验）（独立、默认关）。开关只存本地偏好（BHTrackModeLocation/Physical/Instant、BHTrackFoldCoord）并 toast 提示未接入。点空白/✕收起。
- BHSettingsKeys.h / BHSettings.m：BHKeyTrackPanel 登记、默认关。

## 面板材质制作（参照锚点：虚拟定位面板 BHVLocPanel.m）
- 只仿材质/面板动效/触摸动效，布局不照抄虚拟定位面板。
- 玻璃：bhv_makeGlass（渐变 rgba(255,255,255,.34→.16→.26) 语义、ultraThin blur alpha 0.62、斜向反射带）+ bhv_applyEdgeFringe 红 1.6px/蓝 3.2px 色散+白内高光 1.2px；卡宽 300、圆角 38。
- 面板动效：展开 .42s spring damping .88/vel .25、scale .94→1、origin 中心；收起 .35s easeIn scale→.94；高光 BHVLocSweepOnce 入场后 .5s 扫过 alpha .16。
- 触摸动效：水面 BHVWaterView，点按 3 环/开关 4 环，逐环 d0=26+i·6→d1=148+i·34、dur=.72+i·.12s、delay=i·.06s；玻璃开关 BHVGlassSwitch knob .30s spring .66/.6、按压拉伸 1.36× .12s、track 白 .26→.42；按钮按压 .08s scale .94/alpha .86；toast .22s 淡入停 1.3s。
- 参考图：TanTa bluedhush-exchange/reference/exp81-track-panel/（展开态/开关态/收起态 SVG 包裹图 + widget.html 互动源码 + README 材质参数表）。

## 未动
锦鲤/痒了么/寻找目标/自动点赞/同城/悄悄看/访客查看页均未动。待 Arue 真机确认：定位组点「追踪›」开面板、材质动效与虚拟定位面板一致、四开关互斥/独立与偏好保存、点空白收起。
