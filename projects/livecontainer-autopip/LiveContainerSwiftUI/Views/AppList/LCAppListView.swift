//
//  ContentView.swift
//  LiveContainerSwiftUI
//
//  Created by s s on 2024/8/21.
//

import Combine
import CoreMotion
import SwiftUI
import UniformTypeIdentifiers

class SearchContext: ObservableObject {
    @Published var query: String = ""
    @Published var debouncedQuery: String = ""
    @Published var isTyping: Bool = false

    private var cancellables = Set<AnyCancellable>()

    init() {
        $query
            .debounce(for: .seconds(0.2), scheduler: DispatchQueue.main)
            .sink { [weak self] value in
                self?.isTyping = true
                self?.debouncedQuery = value
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    self?.isTyping = false
                }
            }
            .store(in: &cancellables)
    }
}

struct AppReplaceOption : Hashable {
    var isReplace: Bool
    var nameOfFolderToInstall: String
    var appToReplace: LCAppModel?
}

// 主屏网格格子（mac13 面板 P0，参数对照 linkpass-panel-preview.html：
// 4列/列距16/行距20/边距20/图标60圆角16/标签12pt）。
struct LCAppGridCell: View {
    @ObservedObject var model: LCAppModel
    var delegate: LCAppBannerDelegate
    var onError: (String) -> Void
    // mac16 编辑模式：抖动 + 长按进编辑 + 编辑态点按进应用设置
    // （原长按菜单的「打开/应用设置」由此承接，桌面不再弹菜单）。
    var isEditing = false
    var jiggleAlternate = false
    var onLongPress: () -> Void = {}
    var onEditTap: () -> Void = {}
    @AppStorage("darkModeIcon", store: LCUtils.appGroupUserDefault) private var darkModeIcon = false
    @State private var jiggling = false
    @State private var longPressFiredAt: Date?

    var body: some View {
        VStack(spacing: 6) {
            Image(uiImage: model.appInfo.iconIsDarkIcon(darkModeIcon))
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 5, y: 3)
                .rotationEffect(.degrees(isEditing ? (jiggling ? 1.4 : -1.4) : 0))
            // mac26 去掉 app 名字，只要图标
            EmptyView()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            // 长按进编辑后松手的那一下不算点按，避免误进设置/误启动。
            if let firedAt = longPressFiredAt, Date().timeIntervalSince(firedAt) < 0.6 { return }
            if isEditing { onEditTap() } else { runTapped() }
        }
        .onLongPressGesture(minimumDuration: 0.5) {
            guard !isEditing else { return }
            longPressFiredAt = Date()
            onLongPress()
        }
        .onAppear { if isEditing { startJiggle() } }
        .onChange(of: isEditing) { editing in
            if editing {
                startJiggle()
            } else {
                withAnimation(.easeInOut(duration: 0.15)) { jiggling = false }
            }
        }
    }

    private func startJiggle() {
        jiggling = jiggleAlternate
        withAnimation(.easeInOut(duration: 0.14).repeatForever(autoreverses: true)) {
            jiggling = !jiggleAlternate
        }
    }

    private func runTapped() {
        if #available(iOS 16.0, *),
           let currentDataFolder = model.uiSelectedContainer?.folderName,
           MultitaskManager.isUsing(container: currentDataFolder) {
            var found = false
            if #available(iOS 16.1, *) {
                found = MultitaskWindowManager.openExistingAppWindow(dataUUID: currentDataFolder)
            }
            if !found {
                found = MultitaskDockManager.shared.bringMultitaskViewToFront(uuid: currentDataFolder)
            }
            if found { return }
        }
        Task {
            if model.appInfo.isLocked && !DataManager.shared.model.isHiddenAppUnlocked {
                do {
                    if !(try await LCUtils.authenticateUser()) { return }
                } catch {
                    onError(error.localizedDescription)
                    return
                }
            }
            do {
                try await model.runApp()
            } catch {
                onError(error.localizedDescription)
            }
        }
    }
}


// MARK: - 桌面组件（mac16 定版）
// 隐藏应用：主页面不显示任何信息，三指下滑触发面容识别，
// 识别对了出现浮窗面板，里面隐藏App网格（爸爸定版，取消锁图标）。
// 桌面不做仿真状态栏、不做大标题、不做下滑搜索。
struct LCThreeFingerSwipeDown: UIViewRepresentable {
    var action: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(action: action) }
    func makeUIView(context: Context) -> UIView {
        let v = UIView(); v.isUserInteractionEnabled = false
        DispatchQueue.main.async {
            guard let host = v.window ?? UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) else { return }
            // REV3 A4 防重复：同名手势先摘旧再挂，视图重建不叠加。
            for old in host.gestureRecognizers ?? []
            where old.name == "LCThreeFingerDown" {
                host.removeGestureRecognizer(old)
            }
            // mac17: 三指拖动抢占桌面滚动（旧 UISwipe 识别不到、桌面在滑）。
            let g = UIPanGestureRecognizer(target: context.coordinator,
                                           action: #selector(Coordinator.fired(_:)))
            g.name = "LCThreeFingerDown"
            g.minimumNumberOfTouches = 3; g.maximumNumberOfTouches = 3
            g.cancelsTouchesInView = false // mac148 三指不取消单指,导入/搜索触摸被吞嫌疑
            g.delegate = context.coordinator
            host.addGestureRecognizer(g)
            context.coordinator.gesture = g
        }
        return v
    }
    func updateUIView(_ uiView: UIView, context: Context) { context.coordinator.action = action }
    // REV3 A4: 补 dismantle，视图拆除时摘手势，不再永挂 keyWindow
    // 与三指上滑互相 fail。
    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        if let g = coordinator.gesture {
            g.view?.removeGestureRecognizer(g)
            coordinator.gesture = nil
        }
    }
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var action: () -> Void; var gesture: UIPanGestureRecognizer?; var firedOnce = false
        init(action: @escaping () -> Void) { self.action = action }
        @objc func fired(_ g: UIPanGestureRecognizer) {
            if g.state == .began { firedOnce = false }
            guard g.state == .changed, !firedOnce else { return }
            let t = g.translation(in: g.view)
            guard t.y > 48, abs(t.y) > abs(t.x) * 1.2 else { return }
            firedOnce = true
            action()
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { false }
        // REV3 A4 方向+上下文门控：只在桌面根页、非副页时认三指下滑；
        // 快速上滑（开 PiP 方向）直接不识别，留给三指上滑手势。
        func gestureRecognizerShouldBegin(
            _ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if LCDockState.shared.subpageDepth > 0 { return false }
            if DataManager.shared.model.selectedTab != .apps { return false }
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer
            else { return true }
            let v = pan.velocity(in: pan.view)
            if hypot(v.x, v.y) < 60 { return true }
            return v.y > 0 && abs(v.y) > abs(v.x) * 1.2
        }
    }
}

// 时钟卡片：时间 + 日期居中，液态玻璃，不显示应用数。
struct LCClockWidget: View {
    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()
    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "M月d日 EEEE"
        return f
    }()

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 20)) { context in
            VStack(spacing: 4) {
                Text(Self.timeFormatter.string(from: context.date))
                    .font(.system(size: 38, weight: .light))
                    .monospacedDigit()
                Text(Self.dateFormatter.string(from: context.date))
                    .font(.system(size: 14, weight: .medium))
                    .opacity(0.95)
            }
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)
            .foregroundColor(.white)
            .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(colors: [Color.white.opacity(0.30),
                                                  Color.white.opacity(0.10),
                                                  Color.white.opacity(0.20)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(LinearGradient(colors: [Color.white.opacity(0.60),
                                                    Color.white.opacity(0.15),
                                                    Color.white.opacity(0.40)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.28), radius: 20, y: 8)
        }
    }
}

// mac24 液态水桌布：照《液态水桌布制作流程-照文字做》逐字。
// 网格按格距换算 GW=round(宽/2.0) GH=round(高/2.16)，不硬拉 166x190；
// 着色 shade=(L-R)*1.5+(U-D)*2.1，白 alpha min(165,shade*125)、
// 灰120 alpha min(52,-shade*46)，预乘写入，layer linear 平滑；
// 静止 calm 30 帧停机清 contents，几乎看不见水；无环境扰动、无扫光、
// 减弱动态不门控。玻璃三层+边缘色散三环，点击 3 环波纹。
final class LCWaterUIView: UIView {
    private var gw = 0
    private var gh = 0
    private var cur: [Float] = []
    private var prev: [Float] = []
    private var pixels: [UInt8] = []
    private var link: CADisplayLink?
    private var calmFrames = 0
    private var frameCount = 0
    private let baseLayer = CAGradientLayer()
    private let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialLight))
    private let glassLayer = CAGradientLayer()
    private let reflectLayer = CAGradientLayer()
    private let waterLayer = CALayer()
    private var edgeRings: [UIView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        // mac28 流程第十节：底下保留真实壁纸层在玻璃之下，透不出判失败。
        // 容器原壁纸是彩色渐变+柔光；浅灰白底采不到内容只剩奶白大波。
        // 用有色但清透的壁纸渐变（蓝青->粉桃->暖黄），水本身仍纯透明无色，
        // 白高光/淡灰影在有色底上看得见，静止透出壁纸。
        baseLayer.colors = [UIColor(red: 0.45, green: 0.72, blue: 0.95, alpha: 1).cgColor,
                            UIColor(red: 0.98, green: 0.72, blue: 0.78, alpha: 1).cgColor,
                            UIColor(red: 1.00, green: 0.86, blue: 0.62, alpha: 1).cgColor]
        baseLayer.locations = [0, 0.55, 1]
        baseLayer.startPoint = CGPoint(x: 0, y: 0)
        baseLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(baseLayer)
        blurView.alpha = 0.62 // mac27 玻璃三层逐字 ultraThin 0.62
        blurView.isUserInteractionEnabled = false
        addSubview(blurView)
        glassLayer.colors = [UIColor.white.withAlphaComponent(0.30).cgColor,
                             UIColor.white.withAlphaComponent(0.10).cgColor,
                             UIColor.white.withAlphaComponent(0.20).cgColor]
        glassLayer.locations = [0, 0.45, 1]
        glassLayer.startPoint = CGPoint(x: 0, y: 0)
        glassLayer.endPoint = CGPoint(x: 0.75, y: 1)
        layer.addSublayer(glassLayer)
        reflectLayer.colors = [UIColor.white.withAlphaComponent(0.28).cgColor,
                               UIColor.white.withAlphaComponent(0).cgColor,
                               UIColor.white.withAlphaComponent(0.14).cgColor]
        reflectLayer.locations = [0, 0.55, 1]
        reflectLayer.startPoint = CGPoint(x: 0, y: 0)
        reflectLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(reflectLayer)
        // 边缘色散三环：红1.6/蓝3.2/白1.2，贴四边。
        let chroma: [(CGFloat, UIColor)] = [
            (1.6, UIColor(red: 1.0, green: 0.43, blue: 0.43, alpha: 0.42)),
            (3.2, UIColor(red: 0.43, green: 0.75, blue: 1.0, alpha: 0.32)),
            (1.2, UIColor.white.withAlphaComponent(0.85))] // mac27 色散三环恢复逐字
        for (width, color) in chroma {
            let ring = UIView()
            ring.isUserInteractionEnabled = false
            ring.backgroundColor = .clear
            ring.layer.borderWidth = width
            ring.layer.borderColor = color.cgColor
            ring.layer.cornerCurve = .continuous
            addSubview(ring)
            edgeRings.append(ring)
        }
        waterLayer.isOpaque = false
        waterLayer.contentsGravity = .resize
        waterLayer.magnificationFilter = .linear
        waterLayer.minificationFilter = .linear
        waterLayer.cornerCurve = .continuous
        waterLayer.masksToBounds = true
        layer.addSublayer(waterLayer)
        // mac28 扰动单发：只认桌面 DragGesture 通知（全局坐标），
        // 水面自己不再挂 tap，避免同一次点击双发扰动叠成奶白大波。
        NotificationCenter.default.addObserver(
            self, selector: #selector(disturbRequested(_:)),
            name: Notification.Name("LCWaterDisturbRequest"), object: nil)
        // mac25 挂PiP/退后台停水模拟，主线程让给PiP截帧治抽搐。
        NotificationCenter.default.addObserver(
            self, selector: #selector(stopAll),
            name: UIApplication.willResignActiveNotification, object: nil)
        // mac33 内存警告释放水网格/像素缓冲(旧版只停 link, 数组常驻)。
        NotificationCenter.default.addObserver(
            self, selector: #selector(releaseForMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        NSLog("[LCWater] judge reduceMotion=%d glass=ultraThinLight0.62",
              UIAccessibility.isReduceMotionEnabled ? 1 : 0)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        baseLayer.frame = bounds
        blurView.frame = bounds
        glassLayer.frame = bounds
        reflectLayer.frame = bounds
        waterLayer.frame = bounds
        for ring in edgeRings {
            ring.frame = bounds
            ring.layer.cornerRadius = 0 // mac30 全屏桌布不切底边，旧 48 圆角把底裁了
        }
        waterLayer.cornerRadius = 0
        guard bounds.width > 40, bounds.height > 40 else { return }
        let wantGW = max(8, Int((bounds.width / 2.0).rounded()))
        let wantGH = max(8, Int((bounds.height / 2.16).rounded()))
        if wantGW != gw || wantGH != gh {
            gw = wantGW; gh = wantGH
            cur = [Float](repeating: 0, count: gw * gh)
            prev = [Float](repeating: 0, count: gw * gh)
            pixels = [UInt8](repeating: 0, count: gw * gh * 4)
            waterLayer.contents = nil
            NSLog("[LCWater] grid %dx%d bounds=%.0fx%.0f", gw, gh, bounds.width, bounds.height)
        }
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopAll() }
    }
    @objc func releaseForMemoryWarning() {
        stopAll()
        cur = []; prev = []; pixels = []
        gw = 0; gh = 0 // 下次 layout/disturb 按 bounds 重建网格
        NSLog("[LCWater] memory warning released grid")
    }
    @objc func stopAll() {
        link?.invalidate(); link = nil
        for i in cur.indices { cur[i] = 0; prev[i] = 0 }
        waterLayer.contents = nil
        NSLog("[LCWater] stop frames=%d", frameCount)
        frameCount = 0
    }
    private func startLink() {
        guard link == nil, window != nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(step))
        l.preferredFramesPerSecond = 60 // mac27 流程逐字60，calm30帧清场，PiP时willResign停
        l.add(to: .main, forMode: .common)
        link = l
    }
    func disturb(at point: CGPoint, radius: Int, strength: Float) {
        if gw <= 2 || gh <= 2 { layoutIfNeeded() } // mac33 内存警告释放后重建
        guard gw > 2, gh > 2, bounds.width > 0, bounds.height > 0 else { return }
        let cx = Int(point.x / bounds.width * CGFloat(gw))
        let cy = Int(point.y / bounds.height * CGFloat(gh))
        for dy in -radius...radius {
            for dx in -radius...radius {
                let x = cx + dx, y = cy + dy
                guard x > 0, x < gw - 1, y > 0, y < gh - 1 else { continue }
                let d = sqrt(Float(dx * dx + dy * dy))
                guard d < Float(radius) else { continue }
                prev[y * gw + x] += strength * cos(d / Float(radius) * Float.pi / 2)
            }
        }
        calmFrames = 0
        startLink()
    }
    @objc private func step() {
        guard gw > 2, gh > 2 else { return }
        // mac148 掉帧优化:水网格约220x442=9.7万格,步进+着色每帧
        // 主线程两遍全扫,Swift 数组下标边界检查是单帧爆点之一。
        // 改裸指针循环,公式/参数/效果一字不动。
        var maxAbs: Float = 0
        let gwLocal = gw, ghLocal = gh
        cur.withUnsafeBufferPointer { curBuf in
            prev.withUnsafeMutableBufferPointer { prevBuf in
                guard let c = curBuf.baseAddress, let pr = prevBuf.baseAddress else { return }
                for y in 1..<(ghLocal - 1) {
                    let row = y * gwLocal
                    for x in 1..<(gwLocal - 1) {
                        let i = row + x
                        let v = ((c[i - 1] + c[i + 1] + c[i - gwLocal] + c[i + gwLocal]) / 2 - pr[i]) * 0.985
                        pr[i] = v
                        let av = abs(v)
                        if av > maxAbs { maxAbs = av }
                    }
                }
            }
        }
        swap(&cur, &prev)
        frameCount += 1
        renderWater()
        if maxAbs <= 0.012 {
            calmFrames += 1
            if calmFrames >= 30 {
                link?.invalidate(); link = nil
                waterLayer.contents = nil
                NSLog("[LCWater] calm stop frames=%d", frameCount)
                frameCount = 0
            }
        } else {
            calmFrames = 0
        }
    }
    private static let waterColorSpace = CGColorSpaceCreateDeviceRGB()
    private func renderWater() {
        let gwLocal = gw, ghLocal = gh
        cur.withUnsafeBufferPointer { curBuf in
            pixels.withUnsafeMutableBufferPointer { pixBuf in
                guard let c = curBuf.baseAddress, let px = pixBuf.baseAddress else { return }
                for y in 1..<(ghLocal - 1) {
                    let row = y * gwLocal
                    for x in 1..<(gwLocal - 1) {
                        let i = row + x
                        let shade = (c[i - 1] - c[i + 1]) * 1.5 + (c[i - gwLocal] - c[i + gwLocal]) * 2.1
                        let o = i * 4
                        if shade > 0 {
                            let a = UInt8(min(165, shade * 125))
                            px[o] = a; px[o + 1] = a; px[o + 2] = a; px[o + 3] = a
                        } else {
                            let a = UInt8(min(52, -shade * 46))
                            let g = UInt8(Float(120) * Float(a) / 255)
                            px[o] = g; px[o + 1] = g; px[o + 2] = g; px[o + 3] = a
                        }
                    }
                }
            }
        }
        guard let provider = CGDataProvider(data: Data(bytes: pixels, count: pixels.count) as CFData),
              let img = CGImage(width: gw, height: gh, bitsPerComponent: 8, bitsPerPixel: 32,
                                bytesPerRow: gw * 4, space: Self.waterColorSpace,
                                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                                provider: provider, decode: nil, shouldInterpolate: true,
                                intent: .defaultIntent) else { return }
        waterLayer.contents = img
    }
    @objc private func disturbRequested(_ note: Notification) {
        guard let x = note.userInfo?["x"] as? CGFloat,
              let y = note.userInfo?["y"] as? CGFloat else { return }
        handleTap(at: CGPoint(x: x, y: y), postIconWave: false)
    }
    @objc private func tapped(_ gesture: UITapGestureRecognizer) {
        handleTap(at: gesture.location(in: self), postIconWave: true)
    }
    private var lastTapAt: TimeInterval = 0
    private var lastTapPoint: CGPoint = .zero
    private func handleTap(at point: CGPoint, postIconWave: Bool) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        // mac27 去重：水面tap与桌面DragGesture同一次点击双发，扰动翻倍成灰团
        let now = Date().timeIntervalSinceReferenceDate
        if now - lastTapAt < 0.5, hypot(point.x - lastTapPoint.x, point.y - lastTapPoint.y) < 90 { return }
        lastTapAt = now; lastTapPoint = point
        disturb(at: point, radius: 10, strength: 14)
        disturb(at: CGPoint(x: point.x - 26, y: point.y - 18), radius: 8, strength: 6)
        NSLog("[LCWater] ripple at %.0f,%.0f", point.x, point.y)
        // mac26 点击白圈去掉，只留水波扰动+图标冲量
        if postIconWave {
            NotificationCenter.default.post(name: Notification.Name("LCWaterTap"),
                                            object: nil,
                                            userInfo: ["x": point.x, "y": point.y])
        }
    }
}

struct LCWaterWallpaper: UIViewRepresentable {
    func makeUIView(context: Context) -> LCWaterUIView { LCWaterUIView() }
    func updateUIView(_ uiView: LCWaterUIView, context: Context) {}
}


// MARK: - mac30 图标物理桌面（UIDynamicAnimator 系统引擎，Julio Gravity 同路）
// 旧自写圆碰撞（LCIconBody + Task 步进 + 位置分离）整套退役：堆叠/睡眠/
// 碰撞交系统管，不再主线程每帧全量重渲染。参数见
// graviboard-deep-2026-12-27.md A 路，真机再调。
struct LCPhysicsIconItem {
    let key: String
    let app: LCAppModel
    let icon: UIImage?
}

// 物理图标本体：外层 64 归 animator 管 center/旋转，内层 60 图管入场
// 缩放透明，两套 transform 不打架。去名字只要图标。
final class LCPhysicsIconView: UIView {
    let key: String
    private(set) var app: LCAppModel
    var onTap: ((LCAppModel) -> Void)?
    var onLongPress: ((LCAppModel) -> Void)? // mac36 长按应用快捷菜单带app
    private let imageView = UIImageView()
    private var longPressFiredAt: Date?

    init(item: LCPhysicsIconItem) {
        key = item.key
        app = item.app
        super.init(frame: CGRect(x: 0, y: 0, width: 64, height: 64))
        imageView.frame = CGRect(x: 2, y: 2, width: 60, height: 60)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 16
        imageView.layer.cornerCurve = .continuous
        imageView.image = item.icon
        imageView.isUserInteractionEnabled = false
        // 入场顶栏小透明：先缩到 0.2 全透明，交给重力后放大显形。
        imageView.alpha = 0
        imageView.transform = CGAffineTransform(scaleX: 0.2, y: 0.2)
        addSubview(imageView)
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 5
        layer.shadowOffset = CGSize(width: 0, height: 3)
        layer.shadowPath = UIBezierPath(roundedRect: imageView.frame,
                                        cornerRadius: 16).cgPath
        // mac40 语义树:纯图标也要有名字,点字直达靠它。
        isAccessibilityElement = true
        accessibilityLabel = item.app.displayName
        accessibilityTraits = .button
        addGestureRecognizer(UITapGestureRecognizer(
            target: self, action: #selector(handleTap)))
        let longPress = UILongPressGestureRecognizer(
            target: self, action: #selector(handleLongPress(_:)))
        longPress.minimumPressDuration = 0.35 // mac148 // mac148 长按菜单别等太久被分页滑动抢
        longPress.allowableMovement = 30 // mac148
        longPress.cancelsTouchesInView = false
        addGestureRecognizer(longPress)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(item: LCPhysicsIconItem) {
        app = item.app
        accessibilityLabel = item.app.displayName
        if imageView.image !== item.icon { imageView.image = item.icon }
    }

    func playEntrance(delay: TimeInterval) {
        UIView.animate(withDuration: 0.45, delay: delay,
                       usingSpringWithDamping: 0.75, initialSpringVelocity: 0.4,
                       options: [.allowUserInteraction]) { [weak self] in
            self?.imageView.alpha = 1
            self?.imageView.transform = .identity
        }
    }

    @objc private func handleTap() {
        // 长按进编辑后松手那一下不算点按，避免误启动（同网格格子）。
        if let firedAt = longPressFiredAt,
           Date().timeIntervalSince(firedAt) < 0.6 { return }
        onTap?(app)
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        longPressFiredAt = Date()
        NSLog("[LCDesktop] mac148 probe desktop-longpress-menu app=%@", app.displayName)
        onLongPress?(app)
    }
}

// 一页一个 animator 只管本页图标，治旧版跨页同坐标系互撞。
// 离页/进编辑/退后台停体感；编辑时拆 behaviors 图标原地不动，
// 退出编辑重挂 behaviors 从原位置继续堆，不重新掉一遍。
final class LCPhysicsDesktopView: UIView {
    var onTapApp: ((LCAppModel) -> Void)?
    var onLongPress: ((LCAppModel) -> Void)?
    var onEmptyTap: ((CGPoint) -> Void)?
    var onEmptyLongPress: (() -> Void)? // mac36 长按桌面任意处进编辑

    private var animator: UIDynamicAnimator?
    private var gravity: UIGravityBehavior?
    private var collision: UICollisionBehavior?
    private var itemBehavior: UIDynamicItemBehavior?
    private var iconViews: [String: LCPhysicsIconView] = [:]
    private var pendingItems: [LCPhysicsIconItem] = []
    private var memoryReleased = false
    private var isActivePage = false
    private var isPausedForEditing = false
    private let motionManager = CMMotionManager()
    private var pendingDirty148 = true
    private var lastLayoutBounds148 = CGRect.zero
    private var lastSafeBottom148: CGFloat = -1
    private var frameLink148: CADisplayLink?
    private var frameLastTs148: CFTimeInterval = 0
    private var frameCount148 = 0
    private var frameWorstMs148: Double = 0
    private var frameDropCount148 = 0
    private var frameWindowStart148: CFTimeInterval = 0
    private var filteredDirection = CGVector(dx: 0, dy: 1)
    private var appliedDirection = CGVector(dx: 0, dy: 1)
    private var observers: [NSObjectProtocol] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        // 点空处水波：不取消 touches，分页滑动照常；落在图标上不触发。
        let tap = UITapGestureRecognizer(
            target: self, action: #selector(handleBackgroundTap(_:)))
        tap.cancelsTouchesInView = false
        addGestureRecognizer(tap)
        // mac36 长按桌面空白进编辑(落在图标上不触发,图标长按走快捷菜单)
        let emptyLong = UILongPressGestureRecognizer(
            target: self, action: #selector(handleBackgroundLongPress(_:)))
        emptyLong.minimumPressDuration = 0.35 // mac148 长按别被分页滑动抢
        emptyLong.allowableMovement = 30
        emptyLong.cancelsTouchesInView = false
        addGestureRecognizer(emptyLong)
        observers.append(NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil, queue: .main) { [weak self] _ in self?.stopMotion() })
        observers.append(NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil, queue: .main) { [weak self] _ in self?.startMotionIfNeeded() })
        // mac33 内存警告拆物理 behaviors+停体感(图标原地不动),
        // 下次 sync(翻页/编辑切换/数据刷新)才重挂, 不立刻重建。
        observers.append(NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.memoryReleased = true
            self.stopMotion()
            self.teardownBehaviors()
            NSLog("[LCPhysics] memory warning released behaviors icons=%d", self.iconViews.count)
        })
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    deinit { observers.forEach { NotificationCenter.default.removeObserver($0) } }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 80, bounds.height > 80 else { return }
        if !memoryReleased { ensureAnimator() } // mac33 警告后 layout 不立刻重建物理
        // mac148 掉帧优化:layout 每帧被 SwiftUI/物理触发布局时,
        // 旧版每遍重设碰撞边界+全量 sync 图标,间歇抢主线程。
        // 边界只在尺寸/安全区真变时重设,sync 只在数据真变时跑。
        if bounds != lastLayoutBounds148 || safeAreaInsets.bottom != lastSafeBottom148 {
            lastLayoutBounds148 = bounds
            lastSafeBottom148 = safeAreaInsets.bottom
            applyFloorBoundary()
        }
        if pendingDirty148 { syncPendingItems() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopMotion(); stopFrameProbe148() }
        else { startMotionIfNeeded(); if isActivePage { startFrameProbe148() } }
    }

    func teardown() {
        stopFrameProbe148()
        stopMotion()
        teardownBehaviors()
        animator = nil
    }

    func sync(items: [LCPhysicsIconItem], isActivePage active: Bool, isEditing editing: Bool) {
        if memoryReleased {
            memoryReleased = false
            if !editing { ensureAnimator(); setupBehaviors() }
        }
        // mac148 SwiftUI updateUIView 高频调用:图标集合没变就不
        // 全量 sync(旧版每遍遍历更新每个图标+闭包重绑)。
        let newKeys148 = items.map { $0.key }
        let oldKeys148 = pendingItems.map { $0.key }
        if newKeys148 != oldKeys148 { pendingDirty148 = true }
        pendingItems = items
        if editing != isPausedForEditing {
            isPausedForEditing = editing
            if editing {
                teardownBehaviors()
                stopMotion()
            } else {
                // mac38 编辑完成/返回:图标先回到编辑网格位置再物理掉下去,
                // 不闪回编辑前堆叠位置。
                for (index, item) in pendingItems.enumerated() {
                    if let icon = iconViews[item.key] {
                        icon.transform = .identity
                        icon.center = spawnPoint(index: index)
                    }
                }
                ensureAnimator()
                setupBehaviors()
                startMotionIfNeeded()
            }
        }
        if active != isActivePage {
            isActivePage = active
            if active { startMotionIfNeeded(); startFrameProbe148() }
            else { stopMotion(); stopFrameProbe148() }
        }
        if bounds.width > 80, bounds.height > 80 {
            ensureAnimator()
            if pendingDirty148 { syncPendingItems() }
        }
    }

    private func ensureAnimator() {
        guard animator == nil, bounds.width > 80, bounds.height > 80 else { return }
        animator = UIDynamicAnimator(referenceView: self)
        if !isPausedForEditing { setupBehaviors() }
    }

    private func setupBehaviors() {
        guard let animator, gravity == nil else { return }
        let icons = Array(iconViews.values).map { $0 as UIDynamicItem }
        let gravityBehavior = UIGravityBehavior(items: icons)
        gravityBehavior.magnitude = 1.9 // mac31 图标加重重量感
        gravityBehavior.gravityDirection = appliedDirection
        let collisionBehavior = UICollisionBehavior(items: icons)
        collisionBehavior.collisionMode = .everything // 互撞 + 四墙
        let behavior = UIDynamicItemBehavior(items: icons)
        behavior.elasticity = 0.22 // mac31 少弹更沉
        behavior.friction = 0.65
        behavior.resistance = 0.7 // mac31 阻尼压住不飘
        behavior.angularResistance = 0.9
        behavior.allowsRotation = true
        behavior.density = 2.2 // mac31 密度加重
        animator.addBehavior(gravityBehavior)
        animator.addBehavior(collisionBehavior)
        animator.addBehavior(behavior)
        gravity = gravityBehavior
        collision = collisionBehavior
        itemBehavior = behavior
        applyFloorBoundary()
    }

    private func teardownBehaviors() {
        animator?.removeAllBehaviors()
        gravity = nil
        collision = nil
        itemBehavior = nil
    }

    // 底界修正：容器 bounds 含安全区时地板抬到安全区之上再留 12，
    // 图标不沉到 home 条/分页点底下被切；容器不含安全区时只留 12。
    private func applyFloorBoundary() {
        collision?.setTranslatesReferenceBoundsIntoBoundary(
            with: UIEdgeInsets(top: 0, left: 0,
                               bottom: safeAreaInsets.bottom + 12, right: 0))
    }

    private func syncPendingItems() {
        guard bounds.width > 80, bounds.height > 80 else { return }
        pendingDirty148 = false
        let wanted = Dictionary(uniqueKeysWithValues: pendingItems.map { ($0.key, $0) })
        for key in Array(iconViews.keys) where wanted[key] == nil {
            guard let icon = iconViews[key] else { continue }
            gravity?.removeItem(icon)
            collision?.removeItem(icon)
            itemBehavior?.removeItem(icon)
            icon.removeFromSuperview()
            iconViews[key] = nil
        }
        for (index, item) in pendingItems.enumerated() {
            if let existing = iconViews[item.key] {
                existing.update(item: item)
                existing.onTap = onTapApp
                existing.onLongPress = onLongPress
                continue
            }
            let icon = LCPhysicsIconView(item: item)
            icon.onTap = onTapApp
            icon.onLongPress = onLongPress
            icon.center = spawnPoint(index: index)
            addSubview(icon)
            iconViews[item.key] = icon
            gravity?.addItem(icon)
            collision?.addItem(icon)
            itemBehavior?.addItem(icon)
            icon.playEntrance(delay: min(0.5, Double(index) * 0.04))
            // 初速向下 + 小横向散开，交给重力互撞堆底，不钉位置。
            let vx = CGFloat(sin(Double(index) * 12.9898) * 60)
            itemBehavior?.addLinearVelocity(CGPoint(x: vx, y: 40), for: icon)
        }
    }

    private func spawnPoint(index: Int) -> CGPoint {
        let columns = max(1, Int(bounds.width / 76))
        let col = index % columns
        let row = index / columns
        let x = min(max(42 + CGFloat(col) * 76, 36), max(36, bounds.width - 36))
        let y = min(48 + CGFloat(row) * 76, max(48, bounds.height - 120))
        return CGPoint(x: x, y: y)
    }

    private func startMotionIfNeeded() {
        guard isActivePage, !isPausedForEditing, window != nil,
              motionManager.isDeviceMotionAvailable,
              !motionManager.isDeviceMotionActive else { return }
            // mac148 体感 60->30Hz:回调在主队列,60Hz 持续唤醒
            // animator 是间歇掉帧嫌疑之一;低通后 30Hz 手感不变。
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            // Motion 模式 a = gravity + userAcceleration * 0.70，方向 (a.x, -a.y)。
            let raw = CGVector(
                dx: CGFloat(motion.gravity.x + motion.userAcceleration.x * 0.70),
                dy: CGFloat(-(motion.gravity.y + motion.userAcceleration.y * 0.70)))
            // 低通 alpha 0.2：手抖噪声不直通，静止拿着重力方向不抖。
            self.filteredDirection.dx += (raw.dx - self.filteredDirection.dx) * 0.2
            self.filteredDirection.dy += (raw.dy - self.filteredDirection.dy) * 0.2
            // 死区 0.02：方向没真变不更新，静止时 animator 自停不常醒乱晃。
            let delta = hypot(self.filteredDirection.dx - self.appliedDirection.dx,
                              self.filteredDirection.dy - self.appliedDirection.dy)
            guard delta >= 0.025 else { return }
            self.appliedDirection = self.filteredDirection
            self.gravity?.gravityDirection = self.appliedDirection
        }
    }

    // mac148 帧率探针:只在活动页挂 displayLink 记帧间隔,5 秒
    // 一行汇总(平均fps/最差帧ms/掉帧数>34ms),证明修没修,不刷屏。
    private func startFrameProbe148() {
        guard frameLink148 == nil, window != nil else { return }
        frameLastTs148 = 0; frameCount148 = 0
        frameWorstMs148 = 0; frameDropCount148 = 0
        frameWindowStart148 = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(frameTick148(_:)))
        link.add(to: .main, forMode: .common)
        frameLink148 = link
    }
    private func stopFrameProbe148() {
        frameLink148?.invalidate(); frameLink148 = nil
    }
    @objc private func frameTick148(_ link: CADisplayLink) {
        let ts = link.timestamp
        if frameLastTs148 > 0 {
            let ms = (ts - frameLastTs148) * 1000
            frameCount148 += 1
            if ms > frameWorstMs148 { frameWorstMs148 = ms }
            if ms > 34 { frameDropCount148 += 1 }
        }
        frameLastTs148 = ts
        if ts - frameWindowStart148 >= 5 {
            let fps = Double(frameCount148) / max(0.1, ts - frameWindowStart148)
            // mac148 改道 LCPiPLogString 进 LC-AutoPiP.log:此前只
            // NSLog,日志文件零行,掉帧修没修无账可查。过滤层已豁免。
            LCPiPLogString(String(format: "mac148 probe desktop-fps fps=%.1f worstMs=%.1f drops=%d frames=%d icons=%d",
                                  fps, frameWorstMs148, frameDropCount148, frameCount148, iconViews.count))
            frameCount148 = 0; frameWorstMs148 = 0; frameDropCount148 = 0
            frameWindowStart148 = ts
        }
    }

    private func stopMotion() {
        if motionManager.isDeviceMotionActive {
            motionManager.stopDeviceMotionUpdates()
        }
    }

    @objc private func handleBackgroundLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        let point = gesture.location(in: self)
        // mac148 长按菜单改道:图标自身长按被分页滑动抢/物理层吞,
        // 证据0条。桌面层长按能触发,落图标上直接派菜单不返回。
        if let icon86 = iconViews.values.first(where: {
            abs($0.center.x - point.x) <= 48 && abs($0.center.y - point.y) <= 48 // mac148 长按判定半径放大
        }) {
            NSLog("[LCDesktop] mac148 probe desktop-longpress-menu via=desktop app=%@", icon86.app.displayName)
            LCFerrisEvidence("desktop-longpress-menu", "via=desktop app=\(icon86.app.displayName)")
            onLongPress?(icon86.app)
            return
        }
        onEmptyLongPress?()
    }

    @objc private func handleBackgroundTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: self)
        // 落在图标上不触发水波，图标自己开应用。用 center 判，
        // 旋转中 frame 不可靠。
        if iconViews.values.contains(where: {
            abs($0.center.x - point.x) <= 34 && abs($0.center.y - point.y) <= 34
        }) { return }
        onEmptyTap?(point)
        applyWaveImpulse(at: point)
    }

    private func applyWaveImpulse(at point: CGPoint) {
        // 水波冲量加在速度上不改位置：径向、按距离延迟衰减、带上抛，
        // 沿用旧公式，执行换 addLinearVelocity。
        for icon in iconViews.values {
            let dx = icon.center.x - point.x
            let dy = icon.center.y - point.y
            let distance = max(1, hypot(dx, dy))
            let delay = Double(distance) / 600.0
            let magnitude = 260 * exp(-Double(distance) / 220.0)
            let velocity = CGPoint(
                x: dx / distance * CGFloat(magnitude),
                y: dy / distance * CGFloat(magnitude) - CGFloat(magnitude) * 0.35)
            let angular = CGFloat(dx / distance) * 1.2
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak icon] in
                guard let self, let icon, let itemBehavior = self.itemBehavior else { return }
                itemBehavior.addLinearVelocity(velocity, for: icon)
                itemBehavior.addAngularVelocity(angular, for: icon)
            }
        }
        NSLog("[LCPhysics] wave impulse at %.0f,%.0f icons=%d",
              point.x, point.y, iconViews.count)
    }
}

struct LCPhysicsDesktopPage: UIViewRepresentable {
    var items: [LCPhysicsIconItem]
    var isActivePage: Bool
    var isEditing: Bool
    var onTapApp: (LCAppModel) -> Void
    var onLongPress: (LCAppModel) -> Void
    var onEmptyTap: (CGPoint) -> Void
    var onEmptyLongPress: () -> Void = {}

    final class Coordinator {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> LCPhysicsDesktopView {
        let view = LCPhysicsDesktopView()
        apply(to: view)
        return view
    }

    func updateUIView(_ uiView: LCPhysicsDesktopView, context: Context) {
        apply(to: uiView)
    }

    static func dismantleUIView(_ uiView: LCPhysicsDesktopView, coordinator: Coordinator) {
        uiView.teardown()
    }

    private func apply(to view: LCPhysicsDesktopView) {
        view.onTapApp = onTapApp
        view.onLongPress = onLongPress
        view.onEmptyTap = onEmptyTap
        view.onEmptyLongPress = onEmptyLongPress
        view.sync(items: items, isActivePage: isActivePage, isEditing: isEditing)
    }
}

struct LCAppListView : View, LCAppBannerDelegate, LCAppModelDelegate {
    @State var didAppear = false
    // ipa choosing stuff
    @State var choosingIPA = false
    @State var errorShow = false
    @State var errorInfo = ""
    
    // ipa installing stuff
    @State var installprogressVisible = false
    @State var installProgressPercentage : Float = 0.0
    @State var installObserver : NSKeyValueObservation?
    
    @State var installOptions: [AppReplaceOption]
    @StateObject var installReplaceAlert = AlertHelper<AppReplaceOption>()
    
    @State var webViewOpened = false
    @State var webViewURL : URL = URL(string: "about:blank")!
    @StateObject private var webViewUrlInput = InputHelper()
    
    @EnvironmentObject var downloadHelper: DownloadHelper
    @StateObject private var installUrlInput = InputHelper()
    
    @State private var jitLog = ""
    @StateObject private var jitAlert = YesNoHelper()
    
    @StateObject private var runWhenMultitaskAlert = YesNoHelper()
    
    @StateObject private var generatedIconStyleSelector = AlertHelper<GeneratedIconStyle>()
    
    @State var safariViewOpened = false
    @State var safariViewURL = URL(string: "https://google.com")!
    
    @State private var navigateTo : AnyView?
    @State private var isNavigationActive = false
    
    @State private var helpPresent = false
    
    @State private var customSortViewPresent = false
    
    @EnvironmentObject private var sharedModel : SharedModel
    @EnvironmentObject private var sharedAppSortManager : LCAppSortManager
    
    @AppStorage("LCMultitaskMode", store: LCUtils.appGroupUserDefault) var multitaskMode: MultitaskMode = .virtualWindow
    @AppStorage("darkModeIcon", store: LCUtils.appGroupUserDefault) private var darkModeIcon = false
    
    @State private var isViewAppeared = false
    // 隐藏面板生命周期对账：退后台时面板开着就先锁，回前台再补关一次。
    @State private var hiddenPanelOpenAtResign = false
    @State private var hiddenPanelResignDate: Date? = nil

    // mac16 桌面编辑模式：长按抖动 + 拖动换位，顺序复用现有
    // 自定义排序机制（LCCustomSortOrder）持久化。
    @State private var isEditingDesktop = false
    @State private var desktopPage = 0
    @State private var hiddenDropIn = false
    // mac30 图标物理状态全在每页 LCPhysicsDesktopView 里（animator/体感/
    // 水波），SwiftUI 侧不再存刚体、不再每帧重渲染。
    @State private var desktopOrder: [LCAppModel] = []
    @State private var draggingApp: LCAppModel?
    @State private var shortcutApp: LCAppModel? // mac36 长按应用快捷菜单
    @State private var shredderCandidate: LCAppModel? // mac36 粉碎机待确认卸载
    
    @ObservedObject var searchContext: SearchContext = SearchContext()
    var sortedApps: [LCAppModel] {
        return sharedAppSortManager.sortedApps
    }
    
    var sortedHiddenApps: [LCAppModel] {
        return sharedAppSortManager.sortedHiddenApps
    }
    
    var filteredApps: [LCAppModel] {
        let apps = sortedApps
        if searchContext.debouncedQuery.isEmpty {
            return apps
        } else {
            return apps.filter { app in
                app.appInfo.displayName().localizedCaseInsensitiveContains(searchContext.debouncedQuery) ||
                app.appInfo.bundleIdentifier()!.localizedCaseInsensitiveContains(searchContext.debouncedQuery)
            }
        }
    }
    
    // 桌面实际显示顺序：编辑/拖动期间以本地顺序为准，
    // 非编辑态由下方 onChange 与排序结果同步。
    var displayedApps: [LCAppModel] {
        let base = desktopOrder.isEmpty ? filteredApps : desktopOrder
        // mac25 隐藏一直显示：面容过后隐藏应用并入桌面跟日常一起掉落，
        // 本次活动一直显示，不再单次 overlay。
        guard sharedModel.isHiddenAppUnlocked else { return base }
        let baseIds = Set(base.map { $0.appInfo.bundleIdentifier() ?? $0.displayName })
        return base + filteredHiddenApps.filter {
            !baseIds.contains($0.appInfo.bundleIdentifier() ?? $0.displayName)
        }
    }
    func iconKey(_ app: LCAppModel) -> String {
        app.appInfo.bundleIdentifier() ?? app.displayName
    }

    var filteredHiddenApps: [LCAppModel] {
        let apps = sortedHiddenApps
        if searchContext.debouncedQuery.isEmpty || !sharedModel.isHiddenAppUnlocked {
            return apps
        } else {
            return apps.filter { app in
                app.appInfo.displayName().localizedCaseInsensitiveContains(searchContext.debouncedQuery) ||
                app.appInfo.bundleIdentifier()!.localizedCaseInsensitiveContains(searchContext.debouncedQuery)
            }
        }
    }
    
    init() {
        _installOptions = State(initialValue: [])
    }
    
    var body: some View {
        NavigationView {
            // mac19 桌面不上下滑动：时钟固定，应用左右分页，
            // 应用多了自动增页，没满一页无小白点（pageDots 按实际页数）。
            VStack(spacing: 0) {
                // mac21 桌面顶部时钟卡去掉（原生顶栏看时间），只留图标；
                // 图标不固定排序：掉落物理堆叠（越狱演示式），点图标开应用，
                // 长按进编辑时回网格。应用多了左右分页，没满一页无小白点。
                NavigationLink(
                    destination: navigateTo,
                    isActive: $isNavigationActive,
                    label: { EmptyView() })
                .hidden()
                GeometryReader { geo in
                    let wide = (LCUtils.appGroupUserDefault.object(forKey: "LCWideLayout") as? Bool ?? true)
                    let columns = geo.size.width >= 700 ? 8 : (wide ? 5 : 4)
                    let rows = max(3, Int((geo.size.height - 30) / 102))
                    let perPage = max(1, columns * rows)
                    let pages = max(1, (displayedApps.count + perPage - 1) / perPage)
                    TabView(selection: $desktopPage) {
                        ForEach(0..<pages, id: \.self) { page in
                            let pageApps = Array(displayedApps.enumerated().filter {
                                $0.offset >= page * perPage && $0.offset < (page + 1) * perPage
                            })
                            ZStack {
                                // mac30 每页一个 UIDynamicAnimator 只管本页图标；
                                // 长按进编辑回网格（物理层隐藏+拆 behaviors 原地停），
                                // 完成退出从原位置继续堆。隐藏应用解锁后并入
                                // displayedApps 照常同页掉落。
                                LCPhysicsDesktopPage(
                                    items: pageApps.map { _, app in
                                        LCPhysicsIconItem(
                                            key: iconKey(app), app: app,
                                            icon: app.appInfo.iconIsDarkIcon(darkModeIcon))
                                    },
                                    isActivePage: page == desktopPage
                                        && sharedModel.selectedTab == .apps,
                                    isEditing: isEditingDesktop,
                                    onTapApp: { app in runAppFromDesktop(app) },
                                    onLongPress: { app in shortcutApp = app }, // mac36 长按应用快捷菜单
                                    onEmptyTap: { point in
                                        // 水面是全屏坐标，桌面是 geo 坐标，
                                        // 换算全局再发，波心对准手指。
                                        let origin = geo.frame(in: .global).origin
                                        NotificationCenter.default.post(
                                            name: Notification.Name("LCWaterDisturbRequest"),
                                            object: nil,
                                            userInfo: ["x": point.x + origin.x,
                                                       "y": point.y + origin.y])
                                    },
                                    onEmptyLongPress: { enterDesktopEditMode() }) // mac36 长按桌面进编辑
                                .opacity(isEditingDesktop ? 0 : 1)
                                .allowsHitTesting(!isEditingDesktop)
                                if isEditingDesktop {
                                    ForEach(pageApps, id: \.element) { index, app in
                                        let local = index - page * perPage
                                        let col = local % columns
                                        let row = local / columns
                                        let cellW = geo.size.width / CGFloat(columns)
                                        desktopCell(app: app, index: index)
                                            .frame(width: 64)
                                            .position(x: cellW * (CGFloat(col) + 0.5),
                                                      y: 70 + CGFloat(row) * 102)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .tag(page)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .onChange(of: pages) { newPages in
                        if desktopPage >= newPages { desktopPage = max(0, newPages - 1) }
                    }
                    .overlay(alignment: .bottom) {
                        if pages > 1 {
                            HStack(spacing: 6) {
                                ForEach(0..<pages, id: \.self) { page in
                                    Circle()
                                        .fill(Color.white.opacity(page == desktopPage ? 1 : 0.4))
                                        .frame(width: 7, height: 7)
                                }
                            }
                            .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                            .padding(.bottom, 10)
                        }
                    }
                }
                if displayedApps.isEmpty {
                    Text(sharedModel.multiLCStatus == 2 ? "lc.appList.convertToSharedToShowInLC2".loc : "lc.appList.installTip".loc)
                        .padding(.horizontal)
                        .foregroundColor(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                }
                if sharedModel.multiLCStatus == 2 {
                    Text("lc.appList.manageInPrimaryTip".loc).foregroundColor(.white.opacity(0.85)).padding()
                }
            }
            .background(wallpaperBackground.ignoresSafeArea())
            // mac19 三指下滑统一在 PiPManager，发通知到这里扫脸（App 内也触发）。
            // 三指只应用页生效：设置/源/副页时 PiPManager 就算发了通知也不扫脸不开面板。
            .onReceive(NotificationCenter.default.publisher(
                for: Notification.Name("LCHiddenAppsFaceIDRequest"))) { _ in
                guard sharedModel.selectedTab == .apps,
                      LCDockState.shared.subpageDepth == 0 else { return }
                if sharedModel.isHiddenAppUnlocked {
                    lockHiddenApps()
                } else {
                    Task { await authenticateUser() }
                }
            }
            // 隐藏面板后台返回自动关：退后台（willResign）先锁上，
            // 回前台（didBecomeActive）对账再补关。扫脸时面板还没开，
            // resign 时 unlocked=false 不误关刚扫开的面板。
            // mac25 隐藏本次活动一直显示：becomeActive/enterBackground/
            // dismiss 通知都不关，掉落跟日常一起；再三指下滑才收。
            .onReceive(NotificationCenter.default.publisher(
                for: Notification.Name("LCHiddenAppsDismissRequest"))) { _ in
                NSLog("[LCHidden] dismiss ignored session-always unlocked=%d",
                      sharedModel.isHiddenAppUnlocked ? 1 : 0)
            }
            // mac19 无底栏：分页点在网格区内 overlay，不再留 Dock 空间。
            .overlay(alignment: .top) {
                if isEditingDesktop {
                    desktopEditBar
                } else if installprogressVisible {
                    installProgressCapsule
                }
            }
            // mac36 编辑页底部粉碎机: 拖图标到这里=卸载(先确认,数据保留)
            .overlay(alignment: .bottom) {
                if isEditingDesktop {
                    Image(systemName: "trash.fill") // mac38 只留垃圾桶标志不带说明
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 64, height: 64)
                        .background(Color.red.opacity(0.85), in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                    .shadow(color: .black.opacity(0.35), radius: 14, y: 5)
                    .padding(.bottom, 26)
                    .onDrop(of: [.text], isTargeted: nil) { _ in
                        if let app = draggingApp { shredderCandidate = app }
                        draggingApp = nil
                        return true
                    }
                }
            }
            // mac36 长按应用快捷菜单: 美颜/自动点击开关+完整菜单
            .confirmationDialog(
                shortcutApp?.displayName ?? "",
                isPresented: Binding(get: { shortcutApp != nil },
                                     set: { if !$0 { shortcutApp = nil } }),
                titleVisibility: .visible) {
                if let app = shortcutApp {
                    Button(LCUtils.appGroupUserDefault.bool(forKey: "LCBeautyEnabled")
                           ? "关闭美颜" : "开启美颜") {
                        let d = LCUtils.appGroupUserDefault
                        d.set(!d.bool(forKey: "LCBeautyEnabled"), forKey: "LCBeautyEnabled")
                        shortcutApp = nil
                    }
                    Button(app.uiAutoClickEnabled ? "关闭自动点击" : "开启自动点击") {
                        app.uiAutoClickEnabled.toggle()
                        shortcutApp = nil
                    }
                    Button("完整菜单（包名/沙盒等）") {
                        shortcutApp = nil
                        openNavigationView(view: AnyView(LCAppSettingsView(model: app)))
                    }
                }
                Button("取消", role: .cancel) { shortcutApp = nil }
            }
            .alert("卸载应用？", isPresented: Binding(
                get: { shredderCandidate != nil },
                set: { if !$0 { shredderCandidate = nil } })) {
                Button("取消", role: .cancel) { shredderCandidate = nil }
                Button("卸载", role: .destructive) {
                    if let app = shredderCandidate { shredderUninstall(app) }
                    shredderCandidate = nil
                }
            } message: {
                Text("将卸载 \(shredderCandidate?.displayName ?? "")，沙盒数据保留。")
            }
            .navigationBarProgressBar(show:$installprogressVisible, progress: $installProgressPercentage)
            .coordinateSpace(name: "scroll")
            .onAppear {
                if desktopOrder.isEmpty { desktopOrder = filteredApps }
                if !didAppear {
                    onAppear()
                }
            }
            .onChange(of: filteredApps.map(\.displayName)) { _ in
                if !isEditingDesktop { desktopOrder = filteredApps }
            }
            .onChange(of: sharedModel.selectedTab) { newTab in
                if isEditingDesktop { exitDesktopEditMode() }
                // mac25 本次活动一直显示，切页不关隐藏。
            }
            .onChange(of: sharedModel.isHiddenAppUnlocked) { unlocked in
                // REV3 A10: overlayOpen 单写入者，经 Dock 合并断言。
                if #available(iOS 16.0, *) {
                    MultitaskDockManager.shared.syncBottomDock()
                    // mac22 隐藏面板置顶：面板在 SwiftUI 根视图里，客窗宿主层
                    // 挂 keyWindow 盖在根视图之上会挡住面板；解锁时把根视图
                    // 提到客窗之上，锁定后恢复客窗置顶。
                    MultitaskDockManager.shared.setHiddenPanelFront(unlocked)
                }
            }
            
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .alert("lc.common.error".loc, isPresented: $errorShow){
            Button("lc.common.ok".loc, action: {
            })
            Button("lc.common.copy".loc, action: {
                copyError()
            })
        } message: {
            Text(errorInfo)
        }
        .betterFileImporter(isPresented: $choosingIPA, types: [.ipa, .tipa, .item], multiple: false, callback: { fileUrls in
            // mac148 应用导入选文件没反应:类型过滤把文件灰掉/回调空
            // 都静默。放宽到任意文件可选,回调校验扩展名并报错,
            // 不再点了没反应。
            NSLog("[LCImport] mac148 probe import-picked count=%d first=%@", fileUrls.count, fileUrls.first?.lastPathComponent ?? "-")
            guard let url = fileUrls.first else {
                errorInfo = "lc.appList.urlFileIsNotIpaError".loc
                errorShow = true
                return
            }
            let ext = url.pathExtension.lowercased()
            guard ext == "ipa" || ext == "tipa" else {
                errorInfo = "lc.appList.urlFileIsNotIpaError".loc + " (\(url.lastPathComponent))"
                errorShow = true
                return
            }
            Task { await startInstallApp(url) }
        }, onDismiss: {
            choosingIPA = false
        })
        .alert("lc.appList.installation".loc, isPresented: $installReplaceAlert.show) {
            ForEach(installOptions, id: \.self) { installOption in
                Button(role: installOption.isReplace ? .destructive : nil, action: {
                    installReplaceAlert.close(result: installOption)
                }, label: {
                    Text(installOption.isReplace ? installOption.nameOfFolderToInstall : "lc.appList.installAsNew".loc)
                })
            
            }
            Button(role: .cancel, action: {
                installReplaceAlert.close(result: nil)
            }, label: {
                Text("lc.appList.abortInstallation".loc)
            })
        } message: {
            Text("lc.appList.installReplaceTip".loc)
        }
        .alert("lc.webView.runApp".loc, isPresented: $runWhenMultitaskAlert.show) {
            Button(role: .destructive) {
                runWhenMultitaskAlert.close(result: true)
            } label: {
                Text("lc.common.continue".loc)
            }
            Button("lc.common.cancel".loc, role: .cancel) {
                runWhenMultitaskAlert.close(result: false)
            }
        } message: {
            Text("lc.appBanner.confirmRunWhenMultitasking".loc)
        }
        .alert("lc.appList.generatedIconStyleSelector.title".loc, isPresented:$generatedIconStyleSelector.show) {
            Button {
                generatedIconStyleSelector.close(result: .Light)
            } label: {
                Text("lc.appList.generatedIconStyleSelector.light".loc)
            }
            Button {
                generatedIconStyleSelector.close(result: .Dark)
            } label: {
                Text("lc.appList.generatedIconStyleSelector.dark".loc)
            }
            Button {
                generatedIconStyleSelector.close(result: .Original)
            } label: {
                Text("lc.appList.generatedIconStyleSelector.original".loc)
            }
            Button("lc.common.cancel".loc, role: .cancel) {
                generatedIconStyleSelector.close(result: nil)
            }
        }
        .textFieldAlert(
            isPresented: $webViewUrlInput.show,
            title:  "lc.appList.enterUrlTip".loc,
            text: $webViewUrlInput.initVal,
            placeholder: "scheme://",
            action: { newText in
                webViewUrlInput.close(result: newText)
            },
            actionCancel: {_ in
                webViewUrlInput.close(result: nil)
            }
        )
        .textFieldAlert(
            isPresented: $installUrlInput.show,
            title:  "lc.appList.installUrlInputTip".loc,
            text: $installUrlInput.initVal,
            placeholder: "https://",
            action: { newText in
                installUrlInput.close(result: newText)
            },
            actionCancel: {_ in
                installUrlInput.close(result: nil)
            }
        )
        .sheet(isPresented: $jitAlert.show, onDismiss: {
            jitAlert.close(result: false)
        }) {
            JITEnablingModal
        }
        .onChange(of: jitAlert.show) { newValue in
            sharedModel.isJITModalOpen = newValue
        }
        .fullScreenCover(isPresented: $webViewOpened) {
            LCWebView(url: $webViewURL, isPresent: $webViewOpened, itmsServicesHandler: { urlStr in
                await installFromPlist(urlStr: urlStr)
            })
        }
        .fullScreenCover(isPresented: $safariViewOpened) {
            SafariView(url: $safariViewURL)
        }
        .sheet(isPresented: $helpPresent) {
            LCHelpView(isPresent: $helpPresent)
        }
        .sheet(isPresented: $customSortViewPresent) {
            LCCustomSortView()
        }
        .onAppear() {
            if !isViewAppeared {
                if let webpageUrlStr = UserDefaults.standard.string(forKey: "webPageToOpen") {
                    Task { await openWebView(urlString: webpageUrlStr) }
                    UserDefaults.standard.set(nil, forKey: "webPageToOpen")
                }
                
                guard sharedModel.selectedTab == .apps, let link = sharedModel.deepLink else { return }
                sharedModel.deepLink = nil
                handleURL(url: link)
                isViewAppeared = true
            }
        }
        .onChange(of: sharedModel.deepLink) { link in
            guard sharedModel.selectedTab == .apps, let link else { return }
            sharedModel.deepLink = nil
            handleURL(url: link)
        }
        .onDrop(of: [.url], isTargeted: nil) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, error in
                guard let url else { return }
                Task {
                    guard let urlToOpen = await webViewUrlInput.open(initVal: url.absoluteString), urlToOpen != "" else {
                        return
                    }
                    await openWebView(urlString: urlToOpen)
                }
            }
            return true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.InstallAppNotification)) { obj in
            if let obj2 = obj.object as? [String: Any], let installUrl = obj2["url"] as? URL {
                Task { await installFromUrl(urlStr: installUrl.absoluteString) }
            }
        }

    }
    

    // 壁纸渐变背景（仿真手机面板）：深蓝紫渐变 + 两团柔光。
    private var wallpaperBackground: some View {
        LCWaterWallpaper()
    }

    // 分页点 + 给悬浮 Dock（LCTabView 层）让出的底部空间。
    // Dock 本体已收进 LCTabView，桌面只留分页点。
    private var pageDotsAndDockSpacer: some View {
        VStack(spacing: 8) {
            let pages = min(7, max(1, (displayedApps.count + 23) / 24))
            HStack(spacing: 6) {
                ForEach(0..<pages, id: \.self) { page in
                    Circle()
                        .fill(Color.white.opacity(page == 0 ? 1 : 0.4))
                        .frame(width: 7, height: 7)
                }
            }
            .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
            Color.clear.frame(height: 82)
        }
        .padding(.bottom, 4)
    }

    // 编辑模式顶栏：原导航栏角落入口（安装/链接/帮助/排序）收进这里，
    // 桌面常态不露任何角落按钮；右侧「完成」退出（对照预览）。
    private var desktopEditBar: some View {
        HStack(spacing: 14) {
            if sharedModel.multiLCStatus != 2 {
                Menu {
                    Button("lc.appList.installFromIpa".loc, systemImage: "doc.badge.plus", action: {
                        choosingIPA = true
                    })
                    Button("lc.appList.installFromUrl".loc, systemImage: "link.badge.plus", action: {
                        Task { await startInstallFromUrl() }
                    })
                } label: {
                    Image(systemName: "plus")
                }
            }
            if UserDefaults.sideStoreExist() {
                Button {
                    LCUtils.openSideStore(delegate: self)
                } label: {
                    IconImageView(icon: BuiltInSideStoreAppInfo.shared.iconIsDarkIcon(darkModeIcon))
                        .frame(width: 20, height: 20)
                }
            } else {
                Button {
                    helpPresent = true
                } label: {
                    Image(systemName: "questionmark")
                }
            }
            Button {
                Task { await onOpenWebViewTapped() }
            } label: {
                Image(systemName: "link")
            }
            Menu {
                Picker("Sort by", selection: $sharedAppSortManager.appSortType) {
                    ForEach(AppSortType.allCases, id: \.self) { sortType in
                        Label(sortType.displayName, systemImage: sortType.systemImage)
                            .tag(sortType)
                    }
                }
                .onChange(of: sharedAppSortManager.appSortType) { newValue in
                    if newValue == .custom {
                        customSortViewPresent = true
                    }
                }
                if sharedAppSortManager.appSortType == .custom {
                    Divider()
                    Button {
                        customSortViewPresent = true
                    } label: {
                        Label("lc.appList.sort.customManage".loc, systemImage: "slider.horizontal.3")
                    }
                }
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle")
            }
            Spacer()
            Text("拖动摆放 · 点按进设置")
                .font(.system(size: 12))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .opacity(0.85)
            Button("完成") { exitDesktopEditMode() }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.black)
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.92), in: Capsule())
        }
        .font(.system(size: 17, weight: .semibold))
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
        .shadow(color: .black.opacity(0.30), radius: 18, y: 6)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var installProgressCapsule: some View {
        HStack(spacing: 10) {
            ProgressView().progressViewStyle(.circular)
            Text("\(Int(installProgressPercentage * 100))%")
                .font(.system(size: 14, weight: .semibold))
                .monospacedDigit()
        }
        .foregroundColor(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
        .padding(.top, 8)
    }

    @ViewBuilder
    private func desktopCell(app: LCAppModel, index: Int) -> some View {
        let cell = LCAppGridCell(model: app, delegate: self, onError: { msg in
            errorInfo = msg
            errorShow = true
        }, isEditing: isEditingDesktop,
           jiggleAlternate: index % 2 == 1,
           onLongPress: { enterDesktopEditMode() },
           onEditTap: {
               openNavigationView(view: AnyView(LCAppSettingsView(model: app)))
           })
        if isEditingDesktop {
            cell
                .opacity(draggingApp == app ? 0.35 : 1)
                .onDrag {
                    draggingApp = app
                    let id = sharedAppSortManager.getUniqueIdentifier(for: app) ?? app.displayName
                    return NSItemProvider(object: id as NSString)
                }
                .onDrop(of: [.text], delegate: LCDesktopReorderDropDelegate(
                    item: app,
                    items: $desktopOrder,
                    dragging: $draggingApp,
                    onReorder: { persistDesktopOrder() }
                ))
        } else {
            cell
        }
    }

    // 物理图标点按开应用：与网格格子 runTapped 同逻辑（多任务已开先
    // 找回窗口、锁定应用先认证）。
    private func runAppFromDesktop(_ app: LCAppModel) {
        if #available(iOS 16.0, *),
           let currentDataFolder = app.uiSelectedContainer?.folderName,
           MultitaskManager.isUsing(container: currentDataFolder) {
            var found = false
            if #available(iOS 16.1, *) {
                found = MultitaskWindowManager.openExistingAppWindow(dataUUID: currentDataFolder)
            }
            if !found {
                found = MultitaskDockManager.shared.bringMultitaskViewToFront(uuid: currentDataFolder)
            }
            if found { return }
        }
        Task {
            if app.appInfo.isLocked && !DataManager.shared.model.isHiddenAppUnlocked {
                do {
                    if !(try await LCUtils.authenticateUser()) { return }
                } catch {
                    errorInfo = error.localizedDescription
                    errorShow = true
                    return
                }
            }
            do {
                try await app.runApp()
            } catch {
                errorInfo = error.localizedDescription
                errorShow = true
            }
        }
    }

    private func enterDesktopEditMode() {
        guard !isEditingDesktop else { return }
        desktopOrder = filteredApps
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.easeInOut(duration: 0.22)) { isEditingDesktop = true }
    }

    // mac36 粉碎机卸载: 删bundle+移出列表,沙盒数据保留(彻底删走完整菜单)
    private func shredderUninstall(_ app: LCAppModel) {
        do {
            if let bundlePath = app.appInfo.bundlePath() {
                try FileManager.default.removeItem(atPath: bundlePath)
            }
            removeApp(app: app)
            desktopOrder.removeAll { $0 == app }
        } catch {
            errorInfo = error.localizedDescription
            errorShow = true
        }
    }

    private func exitDesktopEditMode() {
        persistDesktopOrder()
        draggingApp = nil
        withAnimation(.easeInOut(duration: 0.22)) { isEditingDesktop = false }
    }

    // 拖动换位即时落盘：复用现有自定义排序（LCCustomSortOrder）。
    // 桌面可见应用排前面，原顺序里其余 id（隐藏应用等）相对次序保留在后面。
    private func persistDesktopOrder() {
        let visibleIds = desktopOrder.compactMap { sharedAppSortManager.getUniqueIdentifier(for: $0) }
        guard !visibleIds.isEmpty else { return }
        let restIds = sharedAppSortManager.customSortOrder.filter { !visibleIds.contains($0) }
        sharedAppSortManager.customSortOrder = visibleIds + restIds
        if sharedAppSortManager.appSortType != .custom {
            sharedAppSortManager.appSortType = .custom
        }
    }

    // 锁格子点按：未解锁走现有 FaceID/密码认证（成功后 LCUtils 置
    // mac23 隐藏应用无面板：面容通过后从顶栏左侧掉出来，
    // 小到大、透明到明显，落到桌面上方一排；点空白收回。
    // 日常应用同款入场（掉落堆叠 spring 已是此效果）。
    @ViewBuilder var hiddenDropOverlay: some View {
        ZStack(alignment: .topLeading) {
            Color.black.opacity(hiddenDropIn ? 0.18 : 0).ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { lockHiddenApps() }
            HStack(spacing: 18) {
                ForEach(Array(filteredHiddenApps.enumerated()), id: \.element) { index, app in
                    LCAppGridCell(model: app, delegate: self) { msg in
                        errorInfo = msg; errorShow = true
                    }
                    .frame(width: 76)
                    .scaleEffect(hiddenDropIn ? 1 : 0.2, anchor: .topLeading)
                    .opacity(hiddenDropIn ? 1 : 0)
                    .offset(x: hiddenDropIn ? 0 : -30,
                            y: hiddenDropIn ? 0 : -90)
                    .animation(.spring(response: 0.62, dampingFraction: 0.68)
                        .delay(Double(index) * 0.09), value: hiddenDropIn)
                }
                if filteredHiddenApps.isEmpty {
                    Text("没有隐藏应用")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                        .opacity(hiddenDropIn ? 1 : 0)
                }
            }
            .padding(.leading, 22)
            .padding(.top, 64)
        }
        .onAppear {
            hiddenDropIn = false
            DispatchQueue.main.async {
                withAnimation { hiddenDropIn = true }
            }
        }
        .onDisappear { hiddenDropIn = false }
    }

    // isHiddenAppUnlocked=true）；已解锁再点即重新锁定。
    private func toggleHiddenLock() {
        if sharedModel.isHiddenAppUnlocked {
            lockHiddenApps()
        } else {
            Task { await authenticateUser() }
        }
    }

    private func lockHiddenApps() {
        withAnimation(.easeInOut) {
            sharedModel.isHiddenAppUnlocked = false
        }
    }

    var JITEnablingModal : some View {
        NavigationView {
            ScrollViewReader { proxy in
                ScrollView {
                    Text("lc.appBanner.waitForJitMsg".loc)
                        .padding(.vertical)
                        .id(0)
                    
                    HStack {
                        Text(jitLog)
                            .font(.system(size: 12).monospaced())
                            .fixedSize(horizontal: false, vertical: false)
                            .textSelection(.enabled)
                        Spacer()
                    }
                    
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal)
                .onAppear {
                    proxy.scrollTo(0)
                }
            }
            .navigationTitle("lc.appBanner.waitForJitTitle".loc)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("lc.common.cancel".loc, role: .cancel) {
                        jitAlert.close(result: false)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        jitAlert.close(result: true)
                    } label: {
                        Text("lc.appBanner.jitLaunchNow".loc)
                    }
                }
            }
        }
    }
    
    func onOpenWebViewTapped() async {
        guard let urlToOpen = await webViewUrlInput.open(), urlToOpen != "" else {
            return
        }
        await openWebView(urlString: urlToOpen)
        
    }
    func onAppear() {
        for app in sharedModel.apps {
            app.delegate = self
        }
        for app in sharedModel.hiddenApps {
            app.delegate = self
        }
        didAppear = true
    }
    
    
    func openWebView(urlString: String) async {
        guard var urlToOpen = URLComponents(string: urlString), urlToOpen.url != nil else {
            errorInfo = "lc.appList.urlInvalidError".loc
            errorShow = true
            return
        }
        if urlToOpen.scheme == nil || urlToOpen.scheme! == "" {
            urlToOpen.scheme = "https"
        }
        
        if urlToOpen.scheme?.lowercased() == "itms-services" {
            await installFromPlist(urlStr: urlString)
            return
        }
        
        if urlToOpen.scheme != "https" && urlToOpen.scheme != "http" {
            var appToLaunch : LCAppModel? = nil
            var appListsToConsider = [sharedModel.apps]
            if sharedModel.isHiddenAppUnlocked || !LCUtils.appGroupUserDefault.bool(forKey: "LCStrictHiding") {
                appListsToConsider.append(sharedModel.hiddenApps)
            }
            appLoop:
            for appList in appListsToConsider {
                for app in appList {
                    if let schemes = app.appInfo.urlSchemes() {
                        for scheme in schemes {
                            if let scheme = scheme as? String, scheme == urlToOpen.scheme {
                                appToLaunch = app
                                break appLoop
                            }
                        }
                    }
                }
            }


            guard let appToLaunch = appToLaunch else {
                errorInfo = "lc.appList.schemeCannotOpenError %@".localizeWithFormat(urlToOpen.scheme!)
                errorShow = true
                return
            }
            
            if appToLaunch.appInfo.isLocked && !sharedModel.isHiddenAppUnlocked {
                do {
                    if !(try await LCUtils.authenticateUser()) {
                        return
                    }
                } catch {
                    errorInfo = error.localizedDescription
                    errorShow = true
                    return
                }
            }
            
            do {
                try await appToLaunch.runApp(urlStr: urlToOpen.url!.absoluteString)
            } catch {
                errorInfo = error.localizedDescription
                errorShow = true
            }
            
            return
        }
        webViewURL = urlToOpen.url!
        if webViewOpened {
            webViewOpened = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: {
                webViewOpened = true
            })
        } else {
            webViewOpened = true
        }
    }


    
    func startInstallApp(_ fileUrl:URL) async {
        do {
            self.installprogressVisible = true
            try await installIpaFile(fileUrl)
            try FileManager.default.removeItem(at: fileUrl)
        } catch {
            errorInfo = error.localizedDescription
            errorShow = true
            self.installprogressVisible = false
        }
    }
    
    nonisolated func decompress(_ path: String, _ destination: String ,_ progress: Progress) async -> Int32 {
        extract(path, destination, progress)
    }
    
    func installIpaFile(_ url:URL) async throws {
        let fm = FileManager()
        
        let installProgress = Progress.discreteProgress(totalUnitCount: 100)
        self.installProgressPercentage = 0.0
        self.installObserver = installProgress.observe(\.fractionCompleted) { p, v in
            DispatchQueue.main.async {
                self.installProgressPercentage = Float(p.fractionCompleted)
            }
        }
        let decompressProgress = Progress.discreteProgress(totalUnitCount: 100)
        installProgress.addChild(decompressProgress, withPendingUnitCount: 80)
        let payloadPath = fm.temporaryDirectory.appendingPathComponent("Payload")
        if fm.fileExists(atPath: payloadPath.path) {
            try fm.removeItem(at: payloadPath)
        }
        
        // decompress
        guard await decompress(url.path, fm.temporaryDirectory.path, decompressProgress) == 0 else {
            throw "lc.appList.urlFileIsNotIpaError".loc
        }

        let payloadContents = try fm.contentsOfDirectory(atPath: payloadPath.path)
        var appBundleName : String? = nil
        for fileName in payloadContents {
            if fileName.hasSuffix(".app") {
                appBundleName = fileName
                break
            }
        }
        guard let appBundleName = appBundleName else {
            throw "lc.appList.bundleNotFondError".loc
        }

        let appFolderPath = payloadPath.appendingPathComponent(appBundleName)
        
        guard let newAppInfo = LCAppInfo(bundlePath: appFolderPath.path) else {
            throw "lc.appList.infoPlistCannotReadError".loc
        }

        var appRelativePath = "\(newAppInfo.bundleIdentifier()!.sanitizeNonACSII()).app"
        var outputFolder = LCPath.bundlePath.appendingPathComponent(appRelativePath)
        var appToReplace : LCAppModel? = nil
        // Folder exist! show alert for user to choose which bundle to replace
        var sameBundleIdApp = sharedModel.apps.filter { app in
            return app.appInfo.bundleIdentifier()! == newAppInfo.bundleIdentifier()
        }
        if sameBundleIdApp.count == 0 {
            sameBundleIdApp = sharedModel.hiddenApps.filter { app in
                return app.appInfo.bundleIdentifier()! == newAppInfo.bundleIdentifier()
            }
            
            // we found a hidden app, we need to authenticate before proceeding
            if sameBundleIdApp.count > 0 && !sharedModel.isHiddenAppUnlocked {
                do {
                    if !(try await LCUtils.authenticateUser()) {
                        self.installprogressVisible = false
                        return
                    }
                } catch {
                    errorInfo = error.localizedDescription
                    errorShow = true
                    self.installprogressVisible = false
                    return
                }
            }
            
        }
        
        if fm.fileExists(atPath: outputFolder.path) || sameBundleIdApp.count > 0 {
            appRelativePath = "\(newAppInfo.bundleIdentifier()!)_\(Int(CFAbsoluteTimeGetCurrent())).app"
            
            self.installOptions = [AppReplaceOption(isReplace: false, nameOfFolderToInstall: appRelativePath)]
            
            for app in sameBundleIdApp {
                self.installOptions.append(AppReplaceOption(isReplace: true, nameOfFolderToInstall: app.appInfo.relativeBundlePath, appToReplace: app))
            }

            guard let installOptionChosen = await installReplaceAlert.open() else {
                // user cancelled
                self.installprogressVisible = false
                try fm.removeItem(at: payloadPath)
                return
            }
            
            if let appToReplace = installOptionChosen.appToReplace, appToReplace.uiIsShared {
                outputFolder = LCPath.lcGroupBundlePath.appendingPathComponent(installOptionChosen.nameOfFolderToInstall)
            } else {
                outputFolder = LCPath.bundlePath.appendingPathComponent(installOptionChosen.nameOfFolderToInstall)
            }
            appRelativePath = installOptionChosen.nameOfFolderToInstall
            appToReplace = installOptionChosen.appToReplace
            if installOptionChosen.isReplace {
                try fm.removeItem(at: outputFolder)
            }
        }
        // Move it!
        try fm.moveItem(at: appFolderPath, to: outputFolder)
        let finalNewApp = LCAppInfo(bundlePath: outputFolder.path)
        finalNewApp?.relativeBundlePath = appRelativePath
        
        guard let finalNewApp else {
            errorInfo = "lc.appList.appInfoInitError".loc
            errorShow = true
            return
        }
        
        // patch and sign it
        var signError : String? = nil
        var signSuccess = false
        await withUnsafeContinuation({ c in
            if appToReplace?.uiDontSign ?? false || LCUtils.appGroupUserDefault.bool(forKey: "LCDontSignApp") {
                finalNewApp.dontSign = true
            }
            finalNewApp.patchExecAndSignIfNeed(completionHandler: { success, error in
                signError = error
                signSuccess = success
                c.resume()
            }, progressHandler: { signProgress in
                installProgress.addChild(signProgress!, withPendingUnitCount: 20)
            }, forceSign: false)
        })
        
        // we leave it unsigned even if signing failed
        if let signError {
            if signSuccess {
                errorInfo = "\("lc.appList.signSuccessWithError".loc)\n\n\(signError)"
            } else {
                errorInfo = signError.loc
            }
            errorShow = true
        }
        
        if let appToReplace {
            LCAppModel.copy(fromApp: appToReplace, toAppInfo: finalNewApp)
        } else {
            // enable SDK version spoof by defalut
            finalNewApp.spoofSDKVersion = true
        }
        finalNewApp.installationDate = Date.now
        
        DispatchQueue.main.async {
            if let appToReplace {
                let newAppModel = LCAppModel(appInfo: finalNewApp, delegate: self)
                
                if appToReplace.uiIsHidden {
                    sharedModel.hiddenApps.removeAll { $0 == appToReplace }
                    sharedModel.hiddenApps.append(newAppModel)
                } else {
                    sharedModel.apps.removeAll { $0 == appToReplace }
                    sharedModel.apps.append(newAppModel)
                }

            } else {
                let newAppModel = LCAppModel(appInfo: finalNewApp, delegate: self)
                sharedModel.apps.append(newAppModel)
                
                // add url schemes
                if let urlSchemes = finalNewApp.urlSchemes(), urlSchemes.count > 0 {
                    UserDefaults.lcShared().mutableArrayValue(forKey: "LCGuestURLSchemes")
                        .addObjects(from: urlSchemes as! [Any])
                }
            }

            self.installprogressVisible = false
        }
    }
    
    func startInstallFromUrl() async {
        guard let installUrlStr = await installUrlInput.open(), installUrlStr.count > 0 else {
            return
        }
        if let url = URL(string:installUrlStr), url.scheme?.lowercased() == "itms-services" {
            await installFromPlist(urlStr: installUrlStr)
            return
        }
        await installFromUrl(urlStr: installUrlStr)
    }
    
    func installFromPlist(urlStr: String) async {
        if self.installprogressVisible {
            return
        }
        
        if sharedModel.multiLCStatus == 2 {
            errorInfo = "lc.appList.manageInPrimaryTip".loc
            errorShow = true
            return
        }
        
        var plistUrlStr = urlStr.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if plistUrlStr.lowercased().hasPrefix("itms-services://") {
            if let urlComponents = URLComponents(string: plistUrlStr),
               let queryItems = urlComponents.queryItems,
               let urlParam = queryItems.first(where: { $0.name == "url" })?.value {
                plistUrlStr = urlParam
            } else {
                errorInfo = "lc.appList.plistInvalidError".loc
                errorShow = true
                return
            }
        }
        
        guard let plistUrl = URL(string: plistUrlStr) else {
            errorInfo = "lc.appList.urlInvalidError".loc
            errorShow = true
            return
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: plistUrl)
            
            guard let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
                  let items = plist["items"] as? [[String: Any]],
                  let firstItem = items.first,
                  let assets = firstItem["assets"] as? [[String: Any]] else {
                errorInfo = "lc.appList.plistParseError".loc
                errorShow = true
                return
            }
            
            var ipaUrlStr: String?
            for asset in assets {
                if let kind = asset["kind"] as? String, kind == "software-package",
                   let url = asset["url"] as? String {
                    ipaUrlStr = url
                    break
                }
            }
            
            guard let ipaUrlStr else {
                errorInfo = "lc.appList.plistNoIpaError".loc
                errorShow = true
                return
            }
            
            await installFromUrl(urlStr: ipaUrlStr)
            
        } catch {
            errorInfo = error.localizedDescription
            errorShow = true
        }
    }
    
    func installFromUrl(urlStr: String) async {
        // ignore any install request if we are installing another app
        if self.installprogressVisible {
            return
        }
        
        if sharedModel.multiLCStatus == 2 {
            errorInfo = "lc.appList.manageInPrimaryTip".loc
            errorShow = true
            return
        }
        
        guard var installUrl = URL(string: urlStr) else {
            errorInfo = "lc.appList.urlInvalidError".loc
            errorShow = true
            return
        }
        
        self.installprogressVisible = true
        defer {
            self.installprogressVisible = false
        }
        
        if installUrl.isFileURL {
            // install from local, we directly call local install method
            let fileExtension = installUrl.pathExtension.lowercased()
            if fileExtension != "ipa" && fileExtension != "tipa" {
                errorInfo = "lc.appList.urlFileIsNotIpaError".loc
                errorShow = true
                return
            }
            
            let fm = FileManager.default
            var didStartAccessing = false
            if !fm.isReadableFile(atPath: installUrl.path),
               let bookmarkData = LCUtils.appGroupUserDefault.data(forKey: "LCLaunchExtensionFileBookmark") {
                do {
                    var isStale = false
                    let resolvedURL = try URL(
                        resolvingBookmarkData: bookmarkData,
                        options: URL.BookmarkResolutionOptions(rawValue: 1 << 10),
                        relativeTo: nil,
                        bookmarkDataIsStale: &isStale
                    )
                    installUrl = resolvedURL
                    didStartAccessing = resolvedURL.startAccessingSecurityScopedResource()
                } catch {
                    errorInfo =  "Failed to resolve shared IPA bookmark: \(error.localizedDescription)"
                    errorShow = true
                    return
                }
            }

            if !fm.isReadableFile(atPath: installUrl.path) && !didStartAccessing {
                didStartAccessing = installUrl.startAccessingSecurityScopedResource()
            }

            if !fm.isReadableFile(atPath: installUrl.path) && !didStartAccessing {
                errorInfo = "lc.appList.ipaAccessError".loc
                errorShow = true
                return
            }
            
            defer {
                if didStartAccessing {
                    installUrl.stopAccessingSecurityScopedResource()
                }
            }
            
            do {
                try await installIpaFile(installUrl)
            } catch {
                errorInfo = error.localizedDescription
                errorShow = true
            }
            
            do {
                // delete ipa if it's in inbox
                var shouldDelete = false
                if let documentsDirectory = fm.urls(for: .documentDirectory, in: .userDomainMask).first {
                    let inboxURL = documentsDirectory.appendingPathComponent("Inbox")
                    shouldDelete = installUrl.deletingLastPathComponent().standardizedFileURL == inboxURL.standardizedFileURL
                }
                if shouldDelete {
                    try fm.removeItem(at: installUrl)
                }
            } catch {
                errorInfo = error.localizedDescription
                errorShow = true
            }
            return
        }
        
        do {
            let fileManager = FileManager.default
            let destinationURL = fileManager.temporaryDirectory.appendingPathComponent(installUrl.lastPathComponent)
            if fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.removeItem(at: destinationURL)
            }
            
            try await downloadHelper.download(url: installUrl, to: destinationURL)
            if downloadHelper.cancelled {
                return
            }
            try await installIpaFile(destinationURL)
            try fileManager.removeItem(at: destinationURL)
        } catch {
            errorInfo = error.localizedDescription
            errorShow = true
        }
        
    }
    
    func removeApp(app: LCAppModel) {
        DispatchQueue.main.async {
            sharedModel.apps.removeAll { now in
                return app == now
            }
            sharedModel.hiddenApps.removeAll { now in
                return app == now
            }
            
        }
    }
    
    func changeAppVisibility(app: LCAppModel) {
        DispatchQueue.main.async {
            if app.appInfo.isHidden {
                sharedModel.apps.removeAll { now in
                    return app == now
                }
                if !sharedModel.hiddenApps.contains(app) {
                    sharedModel.hiddenApps.append(app)
                }
                UserDefaults.lcShared().mutableArrayValue(forKey: "LCGuestURLSchemes")
                    .removeObjects(in: app.appInfo.urlSchemes() as! [Any])
            } else {
                sharedModel.hiddenApps.removeAll { now in
                    return app == now
                }
                if !sharedModel.apps.contains(app) {
                    sharedModel.apps.append(app)
                }
                UserDefaults.lcShared().mutableArrayValue(forKey: "LCGuestURLSchemes")
                    .addObjects(from: app.appInfo.urlSchemes() as! [Any])
            }
            
        }
    }
    
    func launchAppWithBundleId(bundleId : String, container : String?, urlStr: String? = nil, forceJIT: Bool? = nil) async {
        if bundleId == "" {
            return
        }
        var appFound : LCAppModel? = nil
        var isFoundAppLocked = false
        for app in sharedModel.apps {
            if app.appInfo.relativeBundlePath == bundleId {
                appFound = app
                if app.appInfo.isLocked {
                    isFoundAppLocked = true
                }
                break
            }
        }
        if appFound == nil && !LCUtils.appGroupUserDefault.bool(forKey: "LCStrictHiding") {
            for app in sharedModel.hiddenApps {
                if app.appInfo.relativeBundlePath == bundleId {
                    appFound = app
                    isFoundAppLocked = true
                    break
                }
            }
        }
        
        if appFound == nil && bundleId == "builtinSideStore" {
            appFound = LCAppModel(appInfo: BuiltInSideStoreAppInfo.shared)
        }
        
        if isFoundAppLocked && !sharedModel.isHiddenAppUnlocked {
            do {
                let result = try await LCUtils.authenticateUser()
                if !result {
                    return
                }
            } catch {
                errorInfo = error.localizedDescription
                errorShow = true
                return
            }
        }
        
        guard let appFound else {
            errorInfo = "lc.appList.appNotFoundError".loc
            errorShow = true
            return
        }

        do {
            try await appFound.runApp(multitask: nil, containerFolderName: container, urlStr: urlStr, forceJIT: forceJIT)
        } catch {
            errorInfo = error.localizedDescription
            errorShow = true
        }
        
    }
    
    func authenticateUser() async {
        do {
            if !(try await LCUtils.authenticateUser()) {
                return
            }
        } catch {
            errorInfo = error.localizedDescription
            errorShow = true
            return
        }
    }
    
    func jitLaunch(appName: String, classicMode: UInt) async {
        await jitLaunch(withScript: "", appName: appName, classicMode: classicMode)
    }

    func jitLaunch(withScript script: String, appName: String, classicMode: UInt) async {
        await MainActor.run {
            jitLog = ""
        }
        let enableJITTask = Task {
            
            let _ = await LCUtils.askForJIT(withScript: script, appName: appName, classicMode: classicMode) { newMsg in
                Task { await MainActor.run {
                    self.jitLog += "\(newMsg)\n"
                }}
            }
            guard let _ = JITEnablerType(rawValue: LCUtils.appGroupUserDefault.integer(forKey: "LCJITEnablerType")) else {
                return
            }
        }
        guard let result = await jitAlert.open(), result else {
            UserDefaults.standard.removeObject(forKey: "selected")
            enableJITTask.cancel()
            return
        }
        LCSharedUtils.launchToGuestApp(withClassicMode: classicMode)

    }
    
    func jitLaunch(withPID pid: Int, withScript script: String? = nil, appName: String) async {
        await MainActor.run {
            let encodedData = script?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
                
            
            if let jitEnabler = JITEnablerType(rawValue: LCUtils.appGroupUserDefault.integer(forKey: "LCJITEnablerType")) {
                if jitEnabler == .StosDebug || jitEnabler == .StosDebugLC {
                    let encoded = encodedData.map { "&script=\($0)" } ?? ""
                    if jitEnabler == .StosDebugLC {
                        if let app = sharedModel.apps.first(where: { app in
                            return app.appInfo.urlSchemes().contains("stosdebug") &&
                            (sharedModel.multiLCStatus != 2 || app.appInfo.isShared)
                        }) {
                            if var url = URL(string: "stosdebug://enableJIT?bundleId=\(Bundle.main.bundleIdentifier!)&appName=\(appName)&pid=\(pid)&relaunchApp=false& forcePID=true\(encoded)") {
                                Task { await openWebView(urlString: url.absoluteString) }
                            }
                        } else {
                            errorInfo = "StosDebug is not found. Please install it first and switch it to shared app."
                            errorShow = true
                            return
                        }
                    } else {
                        if var url = URL(string: "stosdebug://enableJIT?bundleId=\(Bundle.main.bundleIdentifier!)&appName=\(appName)&pid=\(pid)&forcePID=true\(encoded)") {
                            UIApplication.shared.open(url)
                        }
                    }
                    return
                }
                
                let encoded = encodedData.map { "&script-data=\($0)" } ?? ""
                if let url = URL(string: "stikjit://enable-jit?bundle-id=\(Bundle.main.bundleIdentifier!)&pid=\(pid)\(encoded)") {
                    if jitEnabler == .StikJITLC {
                        if let app = sharedModel.apps.first(where: { app in
                            return app.appInfo.urlSchemes().contains("stikjit") &&
                            (sharedModel.multiLCStatus != 2 || app.appInfo.isShared)
                        }) {
                            Task { await openWebView(urlString: url.absoluteString) }
                        } else {
                            errorInfo = "StikDebug is not found. Please install it first and switch it to shared app."
                            errorShow = true
                            return
                        }
                    } else {
                        UIApplication.shared.open(url)
                    }
                }
            }
        }
    }

    func showRunWhenMultitaskAlert() async -> Bool? {
        return await runWhenMultitaskAlert.open()
    }
    
    func installMdm(data: Data) {
        safariViewURL = URL(string:"data:application/x-apple-aspen-config;base64,\(data.base64EncodedString())")!
        safariViewOpened = true
    }
    
    func openNavigationView(view: AnyView) {
        navigateTo = AnyView(view.lcSubpage())
        isNavigationActive = true
    }
    
    func promptForGeneratedIconStyle() async -> GeneratedIconStyle? {
        if #available(iOS 18.0, *) {
            return await generatedIconStyleSelector.open()
        } else {
            return .Light
        }
        
    }
    
    func closeNavigationView() {
        isNavigationActive = false
        navigateTo = nil
    }
    
    func copyError() {
        UIPasteboard.general.string = errorInfo
    }
    
    func handleURL(url : URL) {
        if url.isFileURL {
            Task { await installFromUrl(urlStr: url.absoluteString) }
            return
        }
        
        if url.scheme == "sidestore" && UserDefaults.sideStoreExist() {
            UserDefaults.standard.setValue(url.absoluteString, forKey: "launchAppUrlScheme")
            LCUtils.openSideStore(delegate: self)
            return
        }
        
        if url.host == "open-web-page" || url.host == "open-url" {
            if let urlComponent = URLComponents(url: url, resolvingAgainstBaseURL: false), let queryItem = urlComponent.queryItems?.first {
                if queryItem.value?.isEmpty ?? true {
                    return
                }
                
                if let decodedData = Data(base64Encoded: queryItem.value ?? ""),
                   let decodedUrl = String(data: decodedData, encoding: .utf8) {
                    Task { await openWebView(urlString: decodedUrl) }
                }
            }
        } else if url.host == "livecontainer-launch" {
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                var bundleId : String? = nil
                var containerName : String? = nil
                var forceJIT: Bool? = nil
                var urlStr: String? = nil
                for queryItem in components.queryItems ?? [] {
                    if queryItem.name == "bundle-name", let bundleId1 = queryItem.value {
                        bundleId = bundleId1
                    } else if queryItem.name == "container-folder-name", let containerName1 = queryItem.value {
                        containerName = containerName1
                    } else if queryItem.name == "jit", let forceJIT1 = queryItem.value {
                        if forceJIT1 == "true" {
                            forceJIT = true
                        } else if forceJIT1 == "false" {
                            forceJIT = false
                        }
                    } else if queryItem.name == "open-url" {
                        if let decodedData = Data(base64Encoded: queryItem.value ?? ""),
                           let decodedUrl = String(data: decodedData, encoding: .utf8) {
                            urlStr = decodedUrl
                        }
                    }
                }
                if let bundleId, bundleId != "ui"{
                    Task { await launchAppWithBundleId(bundleId: bundleId, container: containerName, urlStr: urlStr, forceJIT: forceJIT) }
                }
            }
        } else if url.host == "install" {
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                var installUrl : String? = nil
                for queryItem in components.queryItems ?? [] {
                    if queryItem.name == "url", let installUrl1 = queryItem.value {
                        installUrl = installUrl1
                    }
                }
                if let installUrl {
                    Task { await installFromUrl(urlStr: installUrl) }
                }
            }
        }
    }
    
}

extension View {
    func apply<V: View>(@ViewBuilder _ block: (Self) -> V) -> V { block(self) }
}

// 桌面编辑模式拖动换位：拖过目标格子即换位并落盘（iOS 主屏同手感）。
struct LCDesktopReorderDropDelegate: DropDelegate {
    let item: LCAppModel
    @Binding var items: [LCAppModel]
    @Binding var dragging: LCAppModel?
    var onReorder: () -> Void

    func dropEntered(info: DropInfo) {
        guard let dragging, dragging != item,
              let from = items.firstIndex(of: dragging),
              let to = items.firstIndex(of: item) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            items.move(fromOffsets: IndexSet(integer: from),
                       toOffset: to > from ? to + 1 : to)
        }
        onReorder()
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        dragging = nil
        onReorder()
        return true
    }
}
