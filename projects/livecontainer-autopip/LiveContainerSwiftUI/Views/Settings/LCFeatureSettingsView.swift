//
//  LCFeatureSettingsView.swift
//  LiveContainer
//
//  mac15 设置拆分类：每类独立页（画中画/美颜/音频/虚拟视频/
//  保活/调试），终端页链接 LCTerminalView，多任务在
//  LCMultitaskSettingView。所有开关 key/绑定/门控（virtualWindow）
//  原样保留。
//  mac16 定版：分类入口改正方形液态卡片一行 3 张（嵌在设置页顶部），
//  「源」也收进这里做一张卡；每类详情是副页（无 Dock、双边滑返回）。
//

import SwiftUI
import UniformTypeIdentifiers
import PhotosUI

// 正方形液态卡片（对照预览 .scard）：圆角 26、液态渐变+描边，
// 图标砖 44 圆角 14、标题在下。设置页其他卡片共用同一件。
struct LCSettingsSquareCard: View {
    var title: String
    var systemImage: String
    var color: Color

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.35), lineWidth: 0.8)
                )
                .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
            Text(title)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.35), radius: 2, x: 0, y: 1)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 26, style: .continuous)
        )
        // 去灰底裤：不再压灰紫实底，只留液态玻璃白渐变+材质，
        // 颜色只在图标砖上，卡面透出设置页深色渐变。
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.26),
                                              Color.white.opacity(0.08),
                                              Color.white.opacity(0.17)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(LinearGradient(colors: [Color.white.opacity(0.65),
                                                Color.white.opacity(0.15),
                                                Color.white.opacity(0.40)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

struct LCFeatureSettingsView: View {
    @EnvironmentObject private var sharedModel: SharedModel
    // mac17: 卡片用 Button+selection 跳转。旧版三张 NavigationLink 挤在
    // Form 同一行，SwiftUI 只认行级跳转，除源(按钮)外全点不动。
    // REV3 A9: 卡片组移出 Form（LCSettingsView 用 ScrollView 承载），
    // LazyVGrid 固定列宽 104，跳转单 selection，不再被 Form 行压小左移。
    @State private var selection: String? = nil

    private let columns = Array(
        repeating: GridItem(.fixed(104), spacing: 12), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            cardLink(title: "多任务", systemImage: "rectangle.split.2x1",
                     color: Color(red: 0.36, green: 0.55, blue: 1.0)) {
                LCMultitaskSettingView()
            }
            cardLink(title: "画中画", systemImage: "pip.enter",
                     color: Color(red: 0.66, green: 0.33, blue: 0.97)) {
                LCPiPSettingsView()
            }
            cardLink(title: "美颜", systemImage: "wand.and.stars",
                     color: Color(red: 0.93, green: 0.28, blue: 0.60)) {
                LCBeautySettingsView()
            }
            cardLink(title: "音频", systemImage: "mic.fill",
                     color: Color(red: 0.96, green: 0.62, blue: 0.04)) {
                LCAudioSettingsView()
            }
            cardLink(title: "虚拟视频", systemImage: "video.fill",
                     color: Color(red: 0.02, green: 0.71, blue: 0.83)) {
                LCVCamSettingsView()
            }
            cardLink(title: "保活", systemImage: "bolt.fill",
                     color: Color(red: 0.94, green: 0.27, blue: 0.27)) {
                LCKeepAliveSettingsView()
            }
            cardLink(title: "调试", systemImage: "ladybug.fill",
                     color: Color(red: 0.39, green: 0.45, blue: 0.55)) {
                LCDebugSettingsView()
            }
            cardLink(title: "终端", systemImage: "terminal.fill",
                     color: Color(red: 0.06, green: 0.09, blue: 0.16)) {
                LCTerminalView()
            }
            // 源收进设置：不再占 Dock，点卡切到源副页（无 Dock、边缘滑回设置）。
            if sharedModel.multiLCStatus != 2 {
                Button {
                    sharedModel.selectedTab = .sources
                } label: {
                    LCSettingsSquareCard(title: "源", systemImage: "books.vertical",
                                         color: Color(red: 0.05, green: 0.64, blue: 0.91))
                        .frame(width: 104, height: 104)
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 104, height: 104)
            }
        }
        .frame(maxWidth: .infinity)
        // REV3 C: 远程 /settings?page= 经通知进二级页（单 selection）。
        .onReceive(NotificationCenter.default.publisher(
            for: Notification.Name("LCSettingsNavigate"))) { note in
            if let page = note.userInfo?["page"] as? String,
               ["多任务", "画中画", "美颜", "音频", "虚拟视频",
                "保活", "调试", "终端"].contains(page) {
                selection = page
            }
        }
    }

    private func cardLink<Destination: View>(title: String, systemImage: String,
                                             color: Color,
                                             @ViewBuilder destination: () -> Destination) -> some View {
        Button {
            selection = title
        } label: {
            LCSettingsSquareCard(title: title, systemImage: systemImage, color: color)
                .frame(width: 104, height: 104)
        }
        .buttonStyle(.plain)
        .background(
            NavigationLink(tag: title, selection: $selection) {
                destination().lcSubpage()
            } label: { EmptyView() }
            .hidden()
        )
    }
}

struct LCPiPSettingsView: View {
    @AppStorage("LCMultitaskMode", store: LCUtils.appGroupUserDefault) var multitaskMode: MultitaskMode = .virtualWindow
    @AppStorage("LCAutoEndPiP", store: LCUtils.appGroupUserDefault) var autoEndPiP = false
    @AppStorage("LCPiPSquareExperiment", store: LCUtils.appGroupUserDefault) var pipLargeWindow = true
    @AppStorage("LCPiPAspectTier", store: LCUtils.appGroupUserDefault) var pipAspectTier = 7
    @AppStorage("LCPiPZoom", store: LCUtils.appGroupUserDefault) var pipZoom: Double = 1.0
    @AppStorage("LCPiPZoomX", store: LCUtils.appGroupUserDefault) var pipZoomX: Double = 1.0
    @AppStorage("LCPiPZoomY", store: LCUtils.appGroupUserDefault) var pipZoomY: Double = 1.0
    @AppStorage("LCPiPZoomAuto", store: LCUtils.appGroupUserDefault) var pipZoomAuto = true
    @AppStorage("LCPiPWindowW", store: LCUtils.appGroupUserDefault) var pipWindowW: Double = 0.86
    @AppStorage("LCPiPWindowH", store: LCUtils.appGroupUserDefault) var pipWindowH: Double = 1.0
    @AppStorage("LCPiPLockPinch", store: LCUtils.appGroupUserDefault) var pipLockPinch = true
    // mac19 宽画布比例/分辨率/详细日志
    @AppStorage("LCWideLayout", store: LCUtils.appGroupUserDefault) var wideLayout = true
    @AppStorage("LCCanvasAspect", store: LCUtils.appGroupUserDefault) var canvasAspect: Double = 1099.0 / 652.0
    @AppStorage("LCCanvasScale", store: LCUtils.appGroupUserDefault) var canvasScale: Double = 1.0
    @AppStorage("LCVerboseLog", store: LCUtils.appGroupUserDefault) var verboseLog = false
    // mac79 三app槽宽比例,默认1:1:1三等分
    @AppStorage("LCPiPSlotRatioPreset", store: LCUtils.appGroupUserDefault) var pipSlotRatioPreset = 0
    @State private var pipDiagnostics = ""
    @State private var showPiPDiagnostics = false

    // 档位 -> 窗口宽/高滑杆同步值（宽=比例、高=1.00，宽版宽>1）。
    private func pipTierAspect(_ tier: Int) -> Double {
        switch tier {
        case 0: return 0.46
        case 2: return 0.65
        case 3: return 3.0 / 4.0
        case 4: return 5.0 / 6.0
        case 5: return 1.0
        case 6: return 4.0 / 5.0
        case 7: return 6.0 / 7.0
        case 8: return 2.0 / 3.0
        case 9: return 7.0 / 6.0
        case 10: return 6.0 / 5.0
        case 11: return 5.0 / 4.0
        case 12: return 4.0 / 3.0
        case 13: return 3.0 / 2.0
        case 14: return 16.0 / 9.0
        default: return 0.55
        }
    }
    // 当前宽/高比约分显示（如 6:7），分母上限 20 取最接近的整数比。
    private var pipWindowRatioText: String {
        let ratio = pipWindowW / max(pipWindowH, 0.01)
        var best = (1, 1)
        var bestErr = Double.greatestFiniteMagnitude
        for den in 1...20 {
            let num = max(1, Int((ratio * Double(den)).rounded()))
            let err = abs(Double(num) / Double(den) - ratio)
            if err < bestErr { bestErr = err; best = (num, den) }
        }
        return "\(best.0):\(best.1)"
    }

    var body: some View {
        List {
            if multitaskMode != .virtualWindow {
                Section {
                    Text("当前是原生窗口模式，本页设置切到「多任务与窗口 → 虚拟窗口」后生效。")
                        .font(.footnote).foregroundColor(.gray)
                }
            }

            Section {
                if multitaskMode == .virtualWindow {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("容器画中画完整显示")
                        Text("只能点 dock 图标手动开，切后台不会自动起。内容完整不裁、等比跟着窗口适应；回前台不结束。")
                            .font(.footnote)
                            .foregroundColor(.gray)
                    }
                    Picker(selection: $pipSlotRatioPreset) {
                        Text("自适应 1:1:1（按客体数，三等分）").tag(10)
                        Text("自适应 1:2:1（按客体数，中间宽）").tag(11)
                        Text("1:1:1（三等分）").tag(0)
                        Text("1:2:1（中间吃条宽）").tag(8)
                        Text("单屏（竖屏画中画，长按哪个上哪个）").tag(9)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("画中画窗口比例")
                            Text("自适应按上滑那刻客体数定版式：1 个单屏竖屏、2 个左右双槽、3 个以上三槽（默认 1:1:1 三等分，1:2:1 中间宽可切换）。手动档保留兜底，改完下次开画中画生效。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    // mac155 手动选0/8即记子比例,选自适应不冲掉
                    // (mac150先选自适应把1:2:1冲成三等分实锤)
                    .onChange(of: pipSlotRatioPreset) { newPreset151 in
                        if newPreset151 == 0 || newPreset151 == 8 {
                            LCUtils.appGroupUserDefault.set(newPreset151, forKey: "LCPiPLastManualSlotPreset")
                        }
                    }
                    Toggle(isOn: $pipLargeWindow) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("容器画中画跟随方向大窗口")
                            Text("默认开启。画中画跟着 App 当前方向走：竖屏竖窗、横屏播视频自动横宽大窗，内容完整不变形、不裁切，并尽量保持系统支持的最大尺寸；关掉恢复小窗。不强迫 App 转向。")
                                .font(.footnote)
                                .foregroundColor(.gray)
                        }
                    }
                    Picker(selection: $pipAspectTier) {
                        Text("高版 原比例").tag(0)
                        Text("高版 2:3").tag(8)
                        Text("高版 3:4").tag(3)
                        Text("高版 4:5").tag(6)
                        Text("高版 5:6").tag(4)
                        Text("高版 6:7").tag(7)
                        Text("1:1 方窗").tag(5)
                        Text("宽版 7:6").tag(9)
                        Text("宽版 6:5").tag(10)
                        Text("宽版 5:4").tag(11)
                        Text("宽版 4:3").tag(12)
                        Text("宽版 3:2").tag(13)
                        Text("宽版 16:9").tag(14)
                        Text("稍宽（旧）").tag(1)
                        Text("宽（旧）").tag(2)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("容器画中画比例档位")
                            Text("竖屏时放宽申请比例让窗口更大，默认 6:7；高版原比例到 1:1、宽版 7:6 到 16:9 全档可选。横屏仍跟随方向。黑框由下面摇杆自动铺满。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    .onChange(of: pipAspectTier) { newTier in
                        // 选档位同步窗口宽/高滑杆；之后手动拖滑杆以滑杆为准。
                        pipWindowW = min(max(pipTierAspect(newTier), 0.40), 2.50)
                        pipWindowH = 1.0
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("画中画窗口宽（锁定值，只读）")
                            Spacer()
                            Text(String(format: "%.2f", min(max(pipWindowW, 0.40), 2.50)))
                                .foregroundColor(.secondary).font(.caption)
                        }
                        Slider(value: Binding(
                            get: { min(max(pipWindowW, 0.40), 2.50) },
                            set: { pipWindowW = min(max($0, 0.40), 2.50) }
                        ), in: 0.40...2.50, step: 0.01)
                        .disabled(true)
                        HStack {
                            Text("画中画窗口高（锁定值，只读）")
                            Spacer()
                            Text(String(format: "%.2f", min(max(pipWindowH, 0.40), 2.50)))
                                .foregroundColor(.secondary).font(.caption)
                        }
                        Slider(value: Binding(
                            get: { min(max(pipWindowH, 0.40), 2.50) },
                            set: { pipWindowH = min(max($0, 0.40), 2.50) }
                        ), in: 0.40...2.50, step: 0.01)
                        .disabled(true)
                        Text("当前锁定比例约 \(pipWindowRatioText)。大小以你在画中画里捏出的修改为准：放到最大自动锁定、不自动变小，杠杆只显示锁定值不能手动拉。想改大小就在画中画里重新捏，或点下面解锁重置。")
                            .font(.footnote).foregroundColor(.gray)
                    }
                    Toggle(isOn: $pipLockPinch) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("锁定捏大尺寸（实验）")
                            Text("默认开启。画中画里放到最大自动锁定这个尺寸不让变小，杠杆实时获取数值锁死，设置里只读显示。解锁重置后重新开启再捏。窗口大小最终系统定，天花板不跟日志 lever sync/got 会实锤。")
                                .font(.footnote)
                                .foregroundColor(.gray)
                        }
                    }
                    Button("解锁 / 重置锁定尺寸") {
                        pipLockPinch = false
                        pipWindowW = min(max(pipTierAspect(pipAspectTier), 0.40), 2.50)
                        pipWindowH = 1.0
                    }
                    Toggle(isOn: $pipZoomAuto) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("画中画摇杆自动铺满")
                            Text("默认开启，只在画中画时启用，平时容器内 App 不受影响。横向自动拉到铺满窗口宽、纵向不拉，消两侧黑框不裁切；关掉后下面宽高两滑杆独立调。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("画中画摇杆横向拉伸")
                            Spacer()
                            Text(pipZoomAuto ? "自动铺满" : String(format: "×%.2f", min(max(pipZoomX, 1.0), 2.5)))
                                .foregroundColor(.secondary).font(.caption)
                        }
                        Slider(value: Binding(
                            get: { min(max(pipZoomX, 1.0), 2.5) },
                            set: { pipZoomX = min(max($0, 1.0), 2.5) }
                        ), in: 1.0...2.5, step: 0.05)
                        .disabled(pipZoomAuto)
                        HStack {
                            Text("画中画摇杆纵向拉伸")
                            Spacer()
                            Text(pipZoomAuto ? "×1.00" : String(format: "×%.2f", min(max(pipZoomY, 1.0), 2.0)))
                                .foregroundColor(.secondary).font(.caption)
                        }
                        Slider(value: Binding(
                            get: { min(max(pipZoomY, 1.0), 2.0) },
                            set: { pipZoomY = min(max($0, 1.0), 2.0) }
                        ), in: 1.0...2.0, step: 0.05)
                        .disabled(pipZoomAuto)
                        Text("关掉自动后内容宽高分开拉伸：横向 ×1.00–×2.50、纵向 ×1.00–×2.00，×1.00 完整不裁；只在画中画时生效，不会把内容缩到比完整显示更小。这是拉内容，不是改窗口比例。")
                            .font(.footnote).foregroundColor(.gray)
                    }
                    Toggle(isOn: $autoEndPiP) {
                        Text("lc.settings.autoEndPiP".loc)
                    }
                    // mac19 宽画布+分辨率可调一起上
                    Toggle(isOn: $wideLayout) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("宽画布（整容器横窗铺满）")
                            Text("容器扩成宽画布，竖屏等比居中适配，画中画吃宽画布铺满横窗，两侧是时钟/运行中真内容；宽了桌面放更多图标。GO Play 横屏排除不强制。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    Picker(selection: $canvasAspect) {
                        Text("4:3").tag(4.0 / 3.0)
                        Text("16:10").tag(16.0 / 10.0)
                        Text("16:9.5（默认）").tag(1099.0 / 652.0)
                        Text("16:9").tag(16.0 / 9.0)
                        Text("21:9").tag(21.0 / 9.0)
                    } label: { Text("宽画布比例") }
                    .disabled(!wideLayout)
                    Picker(selection: $canvasScale) {
                        Text("省电 0.5×").tag(0.5)
                        Text("均衡 0.75×").tag(0.75)
                        Text("清晰 1.0×").tag(1.0)
                        Text("超清 1.25×").tag(1.25)
                    } label: { Text("画中画渲染分辨率") }
                    Toggle(isOn: $verboseLog) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("详细日志（诊断）")
                            Text("默认关：麦克风/美颜刷屏行只合并计数，日志尾能看到画中画帧/手势。排障时才开。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    Button {
                        if #available(iOS 16.0, *) {
                            PiPManager.shared.startAutoPiP()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                                // mac19 只真失败才弹诊断，不挡画面：过渡期
                                // accepted/started/visible 不弹。
                                let info = PiPManager.shared.autoPiPStatusInfo() as? [String: Any]
                                let state = info?["state"] as? String ?? ""
                                if state == "failed" {
                                    pipDiagnostics = "文档/LC-AutoPiP.log 有完整日志。\n\n" + (PiPManager.shared.autoPiPDiagnostics() ?? "")
                                    showPiPDiagnostics = true
                                }
                            }
                        }
                    } label: {
                        Text("lc.settings.testAutoPiP".loc)
                    }
                }
            } header: {
                Text("画中画 PiP")
            }
        }
        .onAppear {
            // 旧存值迁移（2026-12-20 摇杆语义修复）：旧 zoom<1（0/0.05/0.30）会被当字面
            // 倍数把内容缩没，迁为自动铺满；滑杆位置钳回 x1.00-x1.40。
            // 比例档位扩全高版/宽版，默认改 6:7，旧存值一次性迁移，之后用户改档不再覆盖。
            let defaults = LCUtils.appGroupUserDefault
            if defaults.object(forKey: "LCPiPZoomAuto") == nil {
                pipZoomAuto = pipZoom < 1.0
            }
            if pipZoom < 1.0 { pipZoom = 1.0 }
            if pipZoom > 1.4 { pipZoom = 1.4 }
            // 宽高分开调整：旧单滑杆存值迁移到横纵同值（只迁一次）。
            if defaults.object(forKey: "LCPiPZoomX") == nil { pipZoomX = pipZoom }
            if defaults.object(forKey: "LCPiPZoomY") == nil { pipZoomY = pipZoom }
            if pipZoomX < 1.0 { pipZoomX = 1.0 }
            if pipZoomX > 2.5 { pipZoomX = 2.5 }
            if pipZoomY < 1.0 { pipZoomY = 1.0 }
            if pipZoomY > 2.0 { pipZoomY = 2.0 }
            if defaults.object(forKey: "LCPiPTier67Migrated") == nil {
                pipAspectTier = 7
                defaults.set(true, forKey: "LCPiPTier67Migrated")
                defaults.set(true, forKey: "LCPiPTier56Migrated")
            }
            // 窗口宽/高滑杆：无存值时按当前档位初始化，之后以滑杆存值为准。
            if defaults.object(forKey: "LCPiPWindowW") == nil {
                pipWindowW = min(max(pipTierAspect(pipAspectTier), 0.40), 2.50)
            }
            if defaults.object(forKey: "LCPiPWindowH") == nil { pipWindowH = 1.0 }
            pipWindowW = min(max(pipWindowW, 0.40), 2.50)
            pipWindowH = min(max(pipWindowH, 0.40), 2.50)
        }
        .alert("PiP 诊断", isPresented: $showPiPDiagnostics) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(pipDiagnostics)
        }
        .lcGlassDetailList()
        .navigationTitle("画中画 PiP")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LCBeautySettingsView: View {
    @AppStorage("LCMultitaskMode", store: LCUtils.appGroupUserDefault) var multitaskMode: MultitaskMode = .virtualWindow
    @AppStorage("LCBeautyEnabled", store: LCUtils.appGroupUserDefault) var beautyEnabled = false
    @AppStorage("LCBeautyMirror", store: LCUtils.appGroupUserDefault) var beautyMirror = false
    @AppStorage("LCBeautyBall", store: LCUtils.appGroupUserDefault) var beautyBall = false
    @AppStorage("LCBeautySmooth", store: LCUtils.appGroupUserDefault) var beautySmooth: Double = 0.45
    @AppStorage("LCBeautyWhiten", store: LCUtils.appGroupUserDefault) var beautyWhiten: Double = 0.30
    @AppStorage("LCBeautyRosy", store: LCUtils.appGroupUserDefault) var beautyRosy: Double = 0.3
    @AppStorage("LCBeautySharpen", store: LCUtils.appGroupUserDefault) var beautySharpen: Double = 0.3
    @AppStorage("LCBeautyEye", store: LCUtils.appGroupUserDefault) var beautyEye: Double = 0.28
    @AppStorage("LCBeautyNose", store: LCUtils.appGroupUserDefault) var beautyNose: Double = 0.15
    @AppStorage("LCBeautySlim", store: LCUtils.appGroupUserDefault) var beautySlim: Double = 0.25
    @AppStorage("LCBeautyHead", store: LCUtils.appGroupUserDefault) var beautyHead: Double = 0.15
    @AppStorage("LCBeautyChin", store: LCUtils.appGroupUserDefault) var beautyChin: Double = 0.12
    @AppStorage("LCBeautyFilter", store: LCUtils.appGroupUserDefault) var beautyFilter: Double = 0.3
    @AppStorage("LCBeautyBgBlur", store: LCUtils.appGroupUserDefault) var beautyBgBlur: Double = 0.0

    @ViewBuilder private func beautySlider(_ name: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(name).frame(width: 72, alignment: .leading)
            Slider(value: value, in: 0...1, step: 0.05)
            Text(String(format: "%.0f", value.wrappedValue * 100))
                .foregroundColor(.secondary).font(.caption).frame(width: 32)
        }
    }

    var body: some View {
        List {
            if multitaskMode != .virtualWindow {
                Section {
                    Text("当前是原生窗口模式，本页设置切到「多任务与窗口 → 虚拟窗口」后生效。")
                        .font(.footnote).foregroundColor(.gray)
                }
            }

            Section {
                if multitaskMode == .virtualWindow {
                    Toggle(isOn: $beautyEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("全局美颜（实验）")
                            Text("默认关闭。单应用模式打开客体后视频通话/直播生效；多任务模式系统不给扩展摄像头，要等代采。参数照美颜相机分组，拖动即存，下次开摄像头生效。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    Toggle(isOn: $beautyMirror) { Text("镜头镜像") }
                        .disabled(!beautyEnabled)
                    Toggle(isOn: $beautyBall) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("美颜悬浮球")
                            Text("默认关闭。打开后客体 App 内浮一个小球，贴边半隐藏，点开调美颜参数；不需要的应用在球的面板里关「本应用悬浮球」，只对那个应用生效。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    Group {
                        Text("美肤").font(.footnote).foregroundColor(.gray)
                        beautySlider("磨皮", $beautySmooth)
                        beautySlider("美白", $beautyWhiten)
                        beautySlider("红润", $beautyRosy)
                        beautySlider("锐化", $beautySharpen)
                        Text("五官").font(.footnote).foregroundColor(.gray)
                        beautySlider("大眼", $beautyEye)
                        beautySlider("瘦鼻", $beautyNose)
                        Text("脸型").font(.footnote).foregroundColor(.gray)
                        beautySlider("瘦脸", $beautySlim)
                        beautySlider("小头", $beautyHead)
                        beautySlider("下巴", $beautyChin)
                        Text("高级").font(.footnote).foregroundColor(.gray)
                        beautySlider("自然滤镜", $beautyFilter)
                        beautySlider("背景虚化", $beautyBgBlur)
                    }.disabled(!beautyEnabled)
                }
            } header: {
                Text("美颜")
            }
        }
        .lcGlassDetailList()
        .navigationTitle("美颜")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LCAudioSettingsView: View {


    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("麦克风 / 音频")
                        .font(.footnote).foregroundColor(.gray)
                }
            } header: {
                Text("音频")
            }
        }
        .lcGlassDetailList()
        .navigationTitle("音频")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LCVCamSettingsView: View {
    @AppStorage("LCMultitaskMode", store: LCUtils.appGroupUserDefault) var multitaskMode: MultitaskMode = .virtualWindow
    @AppStorage("LCVCamEnabled", store: LCUtils.appGroupUserDefault) var vcamEnabled = false
    @AppStorage("LCVCamMode", store: LCUtils.appGroupUserDefault) var vcamMode = 0
    @AppStorage("LCVCamFileName", store: LCUtils.appGroupUserDefault) var vcamFileName = ""
    @State private var showVCamImporter = false
    @State private var vcamImportMsg = ""

    // 相册视频数据导入（PhotosPicker 仅 iOS 16+，由下方可用性子视图回调；低版本走文件选择）。
    private func vcamImportPhotoData(_ data: Data?) {
        guard let data, !data.isEmpty, let group = vcamGroupURL() else {
            vcamImportMsg = "相册视频读取失败"
            return
        }
        let dest = group.appendingPathComponent("vcam-video.mp4")
        if let olds = try? FileManager.default.contentsOfDirectory(atPath: group.path) {
            for old in olds where old.hasPrefix("vcam-video.") && old != "vcam-video.mp4" {
                try? FileManager.default.removeItem(at: group.appendingPathComponent(old))
            }
        }
        do {
            try data.write(to: dest, options: .atomic)
            // 与客体读取对齐：LCVCamFileName 存真实文件名 vcam-video.mp4，
            // 客体按扩展名拼 vcam-video.<ext>；导入即开开关，避免选了没生效。
            vcamFileName = "vcam-video.mp4"
            vcamEnabled = true
            vcamImportMsg = "已从相册导入虚拟视频（开关已开）"
        } catch {
            vcamImportMsg = "相册导入失败：\(error.localizedDescription)"
        }
    }

    // 虚拟视频文件拷进 AppGroup 共享容器（客体 TweakLoader 读 vcam-video.<ext>）。
    private func vcamGroupURL() -> URL? {
        guard let cls = NSClassFromString("LCSharedUtils") as? NSObject.Type else { return nil }
        let sel = Selector(("appGroupID"))
        guard cls.responds(to: sel),
              let gid = cls.perform(sel)?.takeUnretainedValue() as? String else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gid)
    }
    private func vcamImport(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let group = vcamGroupURL() else { vcamImportMsg = "共享容器不可用"; return }
        let ext = url.pathExtension.isEmpty ? "mp4" : url.pathExtension
        let dest = group.appendingPathComponent("vcam-video.\(ext)")
        do {
            for old in (try? FileManager.default.contentsOfDirectory(atPath: group.path)) ?? []
            where old.hasPrefix("vcam-video.") {
                try? FileManager.default.removeItem(at: group.appendingPathComponent(old))
            }
            try FileManager.default.copyItem(at: url, to: dest)
            vcamFileName = "vcam-video.\(ext)"
            vcamEnabled = true
            vcamImportMsg = "已导入 \(url.lastPathComponent)（开关已开）"
        } catch {
            vcamImportMsg = "导入失败：\(error.localizedDescription)"
        }
    }
    // 清除已选虚拟视频：删共享容器文件 + 清 key + 关开关，恢复真摄像头。
    private func vcamClear() {
        if let group = vcamGroupURL(),
           let olds = try? FileManager.default.contentsOfDirectory(atPath: group.path) {
            for old in olds where old.hasPrefix("vcam-video.") {
                try? FileManager.default.removeItem(at: group.appendingPathComponent(old))
            }
        }
        vcamFileName = ""
        vcamEnabled = false
        vcamImportMsg = "已清除虚拟视频，恢复原样"
    }

    var body: some View {
        List {
            if multitaskMode != .virtualWindow {
                Section {
                    Text("当前是原生窗口模式，本页设置切到「多任务与窗口 → 虚拟窗口」后生效。")
                        .font(.footnote).foregroundColor(.gray)
                }
            }

            Section {
                if multitaskMode == .virtualWindow {
                    Toggle(isOn: $vcamEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("虚拟视频（实验）")
                            Text("默认关闭。单应用模式用本地视频顶替摄像头画面（微信/Blued 通话），循环播放；美颜开时作用在虚拟画面上。多任务泵模式未做。先选视频再开开关。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    Picker(selection: $vcamMode) {
                        Text("填满裁边").tag(0)
                        Text("完整黑边").tag(1)
                        Text("拉伸铺满").tag(2)
                    } label: { Text("虚拟视频缩放") }
                    .disabled(!vcamEnabled)
                    if #available(iOS 16.0, *) {
                        VCamPhotosPickerButton(fileName: vcamFileName) { data in
                            vcamImportPhotoData(data)
                        }
                    }
                    Button("从文件选择虚拟视频") { showVCamImporter = true }
                    if !vcamFileName.isEmpty {
                        Button("清除已选视频（恢复原样）", role: .destructive) { vcamClear() }
                    }
                    if !vcamImportMsg.isEmpty {
                        Text(vcamImportMsg).font(.footnote).foregroundColor(.gray)
                    }
                }
            } header: {
                Text("虚拟视频")
            }
        }
        .fileImporter(isPresented: $showVCamImporter,
                      allowedContentTypes: [.movie, .video, .mpeg4Movie, .quickTimeMovie]) { result in
            if case .success(let url) = result { vcamImport(url) }
        }
        .lcGlassDetailList()
        .navigationTitle("虚拟视频")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LCKeepAliveSettingsView: View {
    @AppStorage("LCMultitaskMode", store: LCUtils.appGroupUserDefault) var multitaskMode: MultitaskMode = .virtualWindow
    @AppStorage("LCKeepAlive", store: LCUtils.appGroupUserDefault) var keepAlive = true

    var body: some View {
        List {
            if multitaskMode != .virtualWindow {
                Section {
                    Text("当前是原生窗口模式，本页设置切到「多任务与窗口 → 虚拟窗口」后生效。")
                        .font(.footnote).foregroundColor(.gray)
                }
            }

            Section {
                if multitaskMode == .virtualWindow {
                    Toggle(isOn: $keepAlive) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("后台保活（实验）")
                            Text("默认开启。不挂画中画也低频续命，挂机画面继续跑、Blued 后台能收信息；息屏自动降载省内存。不压低手机音量、不会自动起画中画。代价是更耗电，且系统内存紧时仍可能被杀，这是概率改善不是保证常驻。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                }
            } header: {
                Text("保活")
            }
        }
        .lcGlassDetailList()
        .navigationTitle("保活")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LCDebugSettingsView: View {
    @AppStorage("LCDebugServiceEnabled", store: LCUtils.appGroupUserDefault) var debugServiceEnabled = false
    // REV3 D: 沙盒改删独立开关，默认关；关时 /write /delete 一律 403。
    @AppStorage("LCDebugWriteEnabled", store: LCUtils.appGroupUserDefault) var debugWriteEnabled = false
    @ObservedObject private var debugService = LCDebugService.shared
    @State private var debugAddress = ""

    var body: some View {
        List {
            Section {
                Toggle(isOn: $debugServiceEnabled) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("调试服务（实验）")
                        Text("默认关闭。打开后本机 8765 端口提供截屏/点击/滑动/视图树/日志/客体列表，免口令，只给自己调试用；不用时关掉。手机对手机（Minis 在模拟器里）先试本机 127.0.0.1，不通试模拟器网关地址或局域网地址；助手远程连走东京中继，把下面远程ID告诉助手即可，不用同 Wi-Fi。地址按本机当前网络显示，换机器/换 Wi-Fi 自动变。")
                            .font(.footnote).foregroundColor(.gray)
                    }
                }
                .onChange(of: debugServiceEnabled) { on in
                    if on {
                        LCDebugService.shared.start()
                    } else {
                        LCDebugService.shared.stop()
                    }
                    debugAddress = LCDebugService.shared.displayAddress
                }
                Toggle(isOn: $debugWriteEnabled) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("允许远程改删沙盒文件（逐文件批准）")
                        Text("默认关闭。打开后远程 POST /write、/delete 才能入队，且每个文件都要在本机弹窗批准（路径/操作/大小/哈希）才执行；删除先移回收站，审计写 Documents/LC-DebugAudit.log。关掉时写端点直接 403。")
                            .font(.footnote).foregroundColor(.gray)
                    }
                }
                .disabled(!debugServiceEnabled)
                HStack(alignment: .top) {
                    Text("中继连接")
                    Spacer()
                    Text(LCDebugService.shared.relayStatusText)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.trailing)
                }
                if debugServiceEnabled {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(debugAddress.isEmpty ? "地址获取中…" : debugAddress)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                        Text("端点：/screenshot 截屏 · /tap?x=&y= 点击 · /swipe?x1=&y1=&x2=&y2= 滑动 · /tree 视图树 · /log 日志尾部 · /guests 客体列表。坐标为屏幕点（pt）。")
                            .font(.footnote).foregroundColor(.gray)
                    }
                }
            } header: {
                Text("调试")
            }
        }
        .onAppear {
            debugAddress = LCDebugService.shared.displayAddress
        }
        .lcGlassDetailList()
        .navigationTitle("调试")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// PhotosPicker / PhotosPickerItem 仅 iOS 16+ 可用；部署目标低于 16，
// 故抽成可用性子视图，主视图用 if #available 分支，低版本隐藏相册选择、保留文件选择。
@available(iOS 16.0, *)
private struct VCamPhotosPickerButton: View {
    let fileName: String
    let onImport: (Data?) -> Void
    @State private var item: PhotosPickerItem? = nil

    var body: some View {
        PhotosPicker(selection: $item, matching: .videos) {
            Text(fileName.isEmpty ? "从相册选择虚拟视频" : "从相册更换虚拟视频（当前：\(fileName)）")
        }
        .onChange(of: item) { newItem in
            guard let newItem else { return }
            Task {
                let data = try? await newItem.loadTransferable(type: Data.self)
                await MainActor.run { onImport(data) }
            }
        }
    }
}

// 分类详情页与设置根页同材质：深色渐变底 + 隐藏系统列表底，
// 不再是白列表跳出去。终端/源卡在根页网格里，点按链未动。
extension View {
    @ViewBuilder func lcGlassDetailList() -> some View {
        if #available(iOS 16.0, *) {
            // mac23 面板分类液态卡：行背景玻璃、去白列表、说明行限高精简。
            self.listStyle(.plain)
                .scrollContentBackground(.hidden)
                .listRowBackground(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(colors: [Color.white.opacity(0.15),
                                                      Color.white.opacity(0.06),
                                                      Color.white.opacity(0.11)],
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.26), lineWidth: 0.8))
                        .padding(.vertical, 2)
                )
                .listRowSeparator(.hidden)
                .environment(\.colorScheme, .dark)
                .foregroundColor(.white)
                .background(LinearGradient(colors: [Color(red: 0.05, green: 0.07, blue: 0.16),
                                                    Color(red: 0.10, green: 0.08, blue: 0.22),
                                                    Color(red: 0.03, green: 0.10, blue: 0.18)],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing)
                    .ignoresSafeArea())
        } else {
            self
        }
    }
}
