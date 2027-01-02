//
//  MultitaskDockView.swift
//  LiveContainer
//
//  Created by boa-z on 2025/6/28.
//

import Foundation
import SwiftUI
import UIKit
import Combine

// MARK: - App Info Provider
class AppInfoProvider {
    
    static let shared = AppInfoProvider()
    
    private var infoCacheByUUID = [String: LCAppInfo]()
    private var infoCacheByName = [String: LCAppInfo]()
    private let cacheQueue = DispatchQueue(label: "com.livecontainer.appinfoprovider.cachequeue", attributes: .concurrent)
    
    private init() {}
    
    public func findAppInfo(appName: String, dataUUID: String) -> LCAppInfo? {
        if let appInfo = findAppInfoFromSharedModel(appName: appName, dataUUID: dataUUID) {
            return appInfo
        }
        if let appInfo = findAppInfo(byUUID: dataUUID) {
            return appInfo
        }
        return findAppInfo(byName: appName)
    }
    
    public func findAppInfo(byUUID dataUUID: String) -> LCAppInfo? {
        if let cachedInfo = cacheQueue.sync(execute: { infoCacheByUUID[dataUUID] }) {
            return cachedInfo
        }
        
        guard let appGroupPath = LCSharedUtils.appGroupPath()?.path else { return nil }
        
        let searchPaths = [
            "\(appGroupPath)/LiveContainer/Data/Application/\(dataUUID)/LCAppInfo.plist",
            "\(appGroupPath)/Containers/\(dataUUID)/LCAppInfo.plist",
            "\(FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.path ?? "")/Data/Application/\(dataUUID)/LCAppInfo.plist"
        ]
        
        for path in searchPaths {
            if FileManager.default.fileExists(atPath: path),
               let appInfoDict = NSDictionary(contentsOfFile: path),
               let bundlePath = appInfoDict["bundlePath"] as? String,
               let appInfo = LCAppInfo(bundlePath: bundlePath) {
                
                cacheQueue.async(flags: .barrier) { self.infoCacheByUUID[dataUUID] = appInfo }
                return appInfo
            }
        }
        return nil
    }

    public func findAppInfo(byName appName: String) -> LCAppInfo? {
        if let cachedInfo = cacheQueue.sync(execute: { infoCacheByName[appName] }) {
            return cachedInfo
        }

        var searchPaths: [String] = []
        if let appGroupPath = LCSharedUtils.appGroupPath()?.path {
            searchPaths.append("\(appGroupPath)/LiveContainer/Applications")
        }
        if let docPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.path {
            searchPaths.append("\(docPath)/Applications")
        }

        for appsPath in searchPaths {
            guard let appDirs = try? FileManager.default.contentsOfDirectory(atPath: appsPath) else { continue }
            
            for appDir in appDirs where appDir.hasSuffix(".app") {
                if let appInfo = LCAppInfo(bundlePath: "\(appsPath)/\(appDir)"), appInfo.displayName() == appName {
                    cacheQueue.async(flags: .barrier) { self.infoCacheByName[appName] = appInfo }
                    return appInfo
                }
            }
        }
        return nil
    }

    private func findAppInfoFromSharedModel(appName: String, dataUUID: String) -> LCAppInfo? {
        let allApps = DataManager.shared.model.apps + DataManager.shared.model.hiddenApps
        
        for appModel in allApps {
            if appModel.appInfo.containers.contains(where: { $0.folderName == dataUUID }) {
                return appModel.appInfo
            }
        }
        
        for appModel in allApps {
            if appModel.appInfo.displayName() == appName {
                return appModel.appInfo
            }
        }
        return nil
    }
    
    public func clearCache() {
        cacheQueue.async(flags: .barrier) {
            self.infoCacheByUUID.removeAll()
            self.infoCacheByName.removeAll()
        }
    }
}

// MARK: - App Model for Dock
@objc class DockAppModel: NSObject, ObservableObject, Identifiable {
    let id = UUID()
    @objc let appName: String
    @objc let appUUID: String
    let appInfo: LCAppInfo?
    let view: UIView?
    
    @objc init(appName: String, appUUID: String, appInfo: LCAppInfo? = nil, view: UIView?) {
        self.appName = appName
        self.appUUID = appUUID
        self.appInfo = appInfo
        self.view = view
        super.init()
    }
}


// MARK: - MultitaskDockView Manager（mac16 定版：侧栏左轮圆盘）
// 有 App 开着时底栏彻底变侧栏：固定三小图标竖排贴边不转 + 左轮圆盘扇形露
// 3 个 App，上下滑转盘切换；侧边全长灵敏呼出，贴边真隐形无提示，轮盘第一层。
// 扇形键显示期间（LCFanLockChanged）侧栏禁用防误触。持机手：设置
// LCHoldingHand 优先，否则触摸侧推断 LCHoldingHandInferred；从非持机侧呼出
// 260ms 后自动跑到持机侧。对照 lc-full-ui-preview.html。
@available(iOS 16.0, *)
@objc public class MultitaskDockManager: NSObject, ObservableObject {
    @objc public static let shared = MultitaskDockManager()
    static var lastModalYieldLog108: TimeInterval = 0 // mac155 让行账节流

    @Published var apps: [DockAppModel] = [] { didSet { publishFerrisState() } }
    @Published var isVisible: Bool = false
    @Published @objc var isCollapsed: Bool = false
    @Published var isDockHidden: Bool = true
    // mac13 面板 P0：最近拉到前台的客体 UUID（右边缘滑切换/恢复按钮的锚点）。
    var lastBroughtUUID: String? = nil
    @Published var settingsChanged: Bool = false

    // 侧栏轮盘状态
    @Published var railVisible: Bool = false
    @Published var railSideRight: Bool = true
    @Published var railAnchorY: CGFloat = 0 // mac36 从滑出位置出来:手指高度锚点
    @Published var wheelPos: Double = 0
    // mac80 长按锁中间:锁定的appUUID,外圈边框显示,不弹窗
    @Published var pipLockedMiddleUUID: String? =
        LCUtils.appGroupUserDefault.string(forKey: "LCPiPLockedMiddleUUID")
    // mac81 摩天轮顺序+前台发布给PiP:转谁谁前台,其余顺序前三上画中画
    func publishFerrisState() {
        let order = apps.map { $0.appUUID }
        LCUtils.appGroupUserDefault.set(order, forKey: "LCFerrisOrderUUIDs")
        let idx = min(max(Int(wheelPos.rounded()), 0), max(apps.count - 1, 0))
        let fg = lastBroughtUUID ?? (apps.indices.contains(idx) ? apps[idx].appUUID : nil)
        if let fg { LCUtils.appGroupUserDefault.set(fg, forKey: "LCFerrisForegroundUUID") }
        NSLog("[LCDock] mac155 probe ferris-order fg=%@ order=%@", fg ?? "-", order.joined(separator: ","))
    }
    func togglePiPLockMiddle(uuid: String) {
        if pipLockedMiddleUUID == uuid {
            pipLockedMiddleUUID = nil
            LCUtils.appGroupUserDefault.removeObject(forKey: "LCPiPLockedMiddleUUID")
        } else {
            pipLockedMiddleUUID = uuid
            LCUtils.appGroupUserDefault.set(uuid, forKey: "LCPiPLockedMiddleUUID")
        }
        LCUtils.appGroupUserDefault.synchronize()
        NSLog("[LCDock] mac155 probe lock-middle uuid=%@ locked=%d",
              uuid, pipLockedMiddleUUID != nil ? 1 : 0)
    }
    @Published var fanLocked: Bool = false
    var wheelDragged: Bool = false
    private var railAutoHideGeneration: Int = 0
    private var edgeGestureTriggered: Set<String> = []
    private var leftEdgeGesture: UIScreenEdgePanGestureRecognizer?
    private var rightEdgeGesture: UIScreenEdgePanGestureRecognizer?
    private var windowTapGesture: UITapGestureRecognizer?
    private var edgePanGesture: UIPanGestureRecognizer?
    // mac155 边缘透明触摸带探针:左右 12pt 透明带(不吃触摸)+
    // keyWindow 旁听 pan 记落点分布/判定/误吃,只探针不改呼出路。
    private var edgeBandProbeGesture: UIPanGestureRecognizer?
    private var edgeBandLeftView: UIView?
    private var edgeBandRightView: UIView?
    private var edgeBandProbeLogged = false
    // mac155 批一探针总开关:默认开,LCMac155Probe=NO 关。
    var mac155ProbeOn: Bool {
        LCUtils.appGroupUserDefault.object(forKey: "LCMac155Probe") == nil
            || LCUtils.appGroupUserDefault.bool(forKey: "LCMac155Probe")
    }
    private var fanLockGeneration = 0
    private var cancellables: Set<AnyCancellable> = []

    @objc public var windowHostingView = VirtualWindowsHostView()
    internal var hostingController: UIHostingController<AnyView>?

    public struct Constants {
        static let railWidth: CGFloat = 108
        static let railHeight: CGFloat = 468 // mac155 下组三键贴边隐藏占位,栏高跟涨不挤轮盘
        static let wheelHeight: CGFloat = 212
        static let wheelRadius: CGFloat = 90 // mac31 摩天轮图标挂轮缘
        static let wheelStepDegrees: Double = 48
        static let edgeSwipeThreshold: CGFloat = 10
        // mac155 边缘三常数收口(原散三处):pan 兜底起手带 40、
        // 贴边 tap 呼出带 72、内滑判定 10(上行);透明带探针宽 12。
        // 口径不变:tap 路 force87 明示放宽不收紧。
        static let edgePanOriginWidth: CGFloat = 40
        static let edgeTapRevealWidth: CGFloat = 72
        static let edgeBandProbeWidth: CGFloat = 12
        static let standardAnimationDuration: TimeInterval = 0.3
        static let longAnimationDuration: TimeInterval = 0.4
        static let shortAnimationDuration1: TimeInterval = 0.15
        static let shortAnimationDuration2: TimeInterval = 0.1
        static let standardSpringDamping: CGFloat = 0.8
        static let showHideSpringDamping: CGFloat = 0.7
        static let standardSpringVelocity: CGFloat = 0.3
        static let showHideSpringVelocity: CGFloat = 0.5
        static let initialScale: CGFloat = 0.8
        static let bringToFrontScale: CGFloat = 1.02
    }

    // mac21 侧 Dock 栏调整：LCDockWidth 绑轮盘大小（48...120，80=原尺寸）。
    public var wheelScale: CGFloat {
        let v = LCUtils.appGroupUserDefault.double(forKey: "LCDockWidth")
        let base = v >= 20 ? v : 80
        return min(1.5, max(0.4, CGFloat(base / 80))) // mac81 最小尺寸再加小
    }
    public var railWidth: CGFloat { Constants.railWidth * wheelScale }
    // mac155 栏高与内容同口径:上下组固定高88/122不随轮盘缩放,旧468*scale
    // 与内容和对不上,整栏溢出居中移位,把手标志与实际落点不符。
    public var railHeight: CGFloat { wheelHeight + 248 }
    public var wheelHeight: CGFloat { Constants.wheelHeight * wheelScale }
    public var wheelRadius: CGFloat { Constants.wheelRadius * wheelScale }
    public var dockWidth: CGFloat { railWidth }
    public var adaptiveIconSize: CGFloat { 44 }

    // REV3 A8: keyWindow 正确取法——前台 scene 里找 isKeyWindow，
    // 不拿 connectedScenes.first/windows.first（可能是客体或后台 scene）。
    public var keyWindow: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        let ordered = scenes.sorted {
            ($0.activationState == .foregroundActive ? 0 : 1)
                < ($1.activationState == .foregroundActive ? 0 : 1)
        }
        for scene in ordered {
            if let key = scene.windows.first(where: { $0.isKeyWindow }) {
                return key
            }
        }
        return ordered.first?.windows.first
    }

    /// 客体是否在前台可见（宿主层置顶/边缘手势门控的共同判据）。
    var hasForegroundGuest: Bool {
        apps.contains { app in
            guard let view = app.view else { return false }
            return !view.isHidden && view.alpha > 0.05
        }
    }

    // REV3 A8: 禁止无条件 bringToFront——只客体前台时宿主层置顶，
    // 回桌面/设置时宿主层不盖宿主界面与开关。
    func bringHostingToFrontIfGuestForeground() {
        assertLayerOrder150(reason: "hosting-front", forceChrome: false)
    }

    // mac155 层序唯一收口:Dock rail 最高 > 窗控组 > 客体窗 > 桌面。
    // 所有切层/提层/开窗/关窗/最大化/最小化/PiP 回来/隐藏面板路径
    // 统一走这里,rail 无条件复位最上(不带 railVisible 条件——旧版
    // rail 隐藏时切层不跟,下次滑出被客体窗压底下点不中,就是
    // Arue 说的「有时候被压」)。窗控主人同步在宿主层内部完成。
    // 模态 presented 在场整层让行不提宿主/rail,免盖选择器。
    private var lastLayerSig150 = ""
    func assertLayerOrder150(reason: String, forceChrome: Bool) {
        guard let kw = keyWindow else { return }
        let modal = kw.rootViewController?.presentedViewController != nil
        // mac155 解锁会话!=面板在场:隐藏应用解锁后整段会话
        // isHiddenAppUnlocked恒true,客体前台时面板不在画面上,
        // 窗控却全程yield切谁都不出(Blued/一刻真机实锤)。
        // 只在无客体前台(面板真在场)时让行。
        let hiddenPanel = DataManager.shared.model.isHiddenAppUnlocked && !hasForegroundGuest
        windowHostingView.lcSetHiddenPanelUnlocked150(hiddenPanel)
        if modal {
            windowHostingView.lcSyncChrome150Force(false, reason: reason)
            return
        }
        if hasForegroundGuest {
            if windowHostingView.superview !== kw {
                kw.addSubview(windowHostingView)
            }
            if !hiddenPanel {
                kw.bringSubviewToFront(windowHostingView)
            }
        }
        if forceChrome && railVisible {
            // mac155 扇形三键锚当前头像:按轮盘几何算头像中心
            // (宿主坐标),ObjC 侧朝屏幕中心扇形展开。force 只来自
            // 点已在顶层头像,此时 wheelPos 已对准该客体。
            let sc = wheelScale
            let railF = railFrame(visible: true, right: railSideRight)
            let cx = railSideRight ? railWidth + 32 * sc : -32 * sc
            let ang = (railSideRight ? 180.0 : 0.0) * Double.pi / 180
            let ax = railF.origin.x + 4 + cx + CGFloat(cos(ang)) * wheelRadius
            let ay = railF.origin.y + 8 + 88 + 8 + wheelHeight / 2
            windowHostingView.lcChromeAnchor155 = CGPoint(x: ax, y: ay)
            windowHostingView.lcChromeSideRight155 = railSideRight
            windowHostingView.lcChromeAnchorValid155 = true
            NSLog("[LCDock] mac155 probe chrome-anchor side=%@ avatar=%.0f,%.0f",
                  railSideRight ? "right" : "left", ax, ay)
        }
        windowHostingView.lcSyncChrome150Force(forceChrome, reason: reason)
        if let rail = hostingController?.view {
            if rail.superview == nil {
                kw.addSubview(rail)
            }
            if rail.superview === kw {
                kw.bringSubviewToFront(rail)
            }
        }
        let hostIdx = kw.subviews.firstIndex(of: windowHostingView) ?? -1
        let railIdx = hostingController.flatMap { kw.subviews.firstIndex(of: $0.view) } ?? -1
        let rootIdx = kw.rootViewController.flatMap { kw.subviews.firstIndex(of: $0.view) } ?? -1
        let sig = "\(reason)-\(hostIdx)-\(railIdx)-\(rootIdx)-\(kw.subviews.count)-\(windowHostingView.lcChromeOwnerUUID150 ?? "-")-\(forceChrome ? 1 : 0)"
        if sig != lastLayerSig150 {
            lastLayerSig150 = sig
            NSLog("[LCDock] mac155 probe layer-order reason=%@ zHost=%d zRail=%d zRoot=%d subviews=%d owner=%@ force=%d railVisible=%d hiddenPanel=%d",
                  reason, hostIdx, railIdx, rootIdx, kw.subviews.count,
                  windowHostingView.lcChromeOwnerUUID150 ?? "-",
                  forceChrome ? 1 : 0, railVisible ? 1 : 0,
                  hiddenPanel ? 1 : 0)
        }
    }

    @objc private func layerOrderAssertRequested150(_ note: Notification) {
        let reason = note.userInfo?["reason"] as? String ?? "notify"
        let force = (note.userInfo?["force"] as? NSNumber)?.boolValue ?? false
        DispatchQueue.main.async { [weak self] in
            self?.assertLayerOrder150(reason: reason, forceChrome: force)
        }
    }

    public var safeAreaInsets: UIEdgeInsets {
        keyWindow?.safeAreaInsets ?? .zero
    }

    // 持机手：设置优先，其次触摸侧推断，缺省右手（预览定版）。
    var handSideRight: Bool {
        let defaults = LCUtils.appGroupUserDefault
        if let setting = defaults.string(forKey: "LCHoldingHand"), !setting.isEmpty {
            return setting != "left"
        }
        if let inferred = defaults.string(forKey: "LCHoldingHandInferred") {
            return inferred != "left"
        }
        return true
    }

    private func noteTouchSide(right: Bool) {
        let defaults = LCUtils.appGroupUserDefault
        // mac17: 每次从哪侧呼出就更新推断（旧版只记第一次，误判左手后永远左手）。
        let setting = defaults.string(forKey: "LCHoldingHand")
        guard setting == nil || setting!.isEmpty else { return }
        defaults.set(right ? "right" : "left", forKey: "LCHoldingHandInferred")
    }

    override init() {
        super.init()
        // mac17: 宿主层直接挂 keyWindow。旧版挂 SwiftUI 根视图第一个子视图，
        // mac16 根页面叠放后窗口被桌面盖住（侧栏显示开着、窗口看不见）。
        // REV3 A8: 不强解 keyWindow（init 时窗口可能没建好），没窗口先不挂，
        // 回前台对账/加客体时再挂。
        if let kw = keyWindow {
            kw.addSubview(self.windowHostingView)
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(reconcileAfterBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        setupDockView()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.setupEdgeGestureRecognizers(); self?.installRail() }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDefaultsDidChange),
            name: UserDefaults.didChangeNotification,
            object: LCUtils.appGroupUserDefault
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(deviceOrientationDidChange),
            name: UIDevice.orientationDidChangeNotification,
            object: nil
        )
        // 扇形键显示期间禁用侧栏防误触，回收才恢复。
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(fanLockChanged(_:)),
            name: Notification.Name("LCFanLockChanged"),
            object: nil
        )
        // mac155 ObjC 提层/关窗/最大化/PiP 回来发通知,层序统一收口。
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(layerOrderAssertRequested150(_:)),
            name: Notification.Name("LCLayerOrderAssert150"),
            object: nil
        )
        // 底栏显隐借 LCDockState.overlayOpen（LCTabView 的 dockVisible 已读它）：
        // 有 App / 扇形键锁定 / 隐藏应用已解锁，任一成立底栏退场。
        // LCAppListView 会在解锁变化时覆写 overlayOpen，这里订阅后重新断言。
        DataManager.shared.model.$isHiddenAppUnlocked
            .sink { [weak self] unlocked in
                // mac155 解锁变化只触发层序重断言,让行口径在
                // assertLayerOrder150 内按面板真在场算,不直写解锁态。
                DispatchQueue.main.async {
                    self?.syncBottomDock()
                    self?.assertLayerOrder150(reason: "hidden-unlock-change", forceChrome: false)
                }
            }
            .store(in: &cancellables)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func deviceOrientationDidChange() {
        DispatchQueue.main.async {
            if self.isVisible {
                self.updateDockFrame()
            }
        }
    }

    @objc private func userDefaultsDidChange() {
        DispatchQueue.main.async {
            self.settingsChanged.toggle()
            if self.isVisible {
                self.updateDockFrame()
            }
        }
    }

    @objc private func fanLockChanged(_ note: Notification) {
        // mac155 窗控切层自动展开,不再锁 Dock:旧口径 fan 开就
        // fanLocked+hideRail,自动展开后每次切层 Dock 被收走且边缘
        // 滑呼出被门控挡 3 秒。层序已定 Dock 最高、窗控次之,两者
        // 不打架,锁定整套停用,边缘手势恒活。
        let fanOpen155 = (note.userInfo?["open"] as? NSNumber)?.boolValue ?? false
        DispatchQueue.main.async {
            self.fanLocked = false
            self.leftEdgeGesture?.isEnabled = true
            self.rightEdgeGesture?.isEnabled = true
            self.edgePanGesture?.isEnabled = true
            // mac155 扇形锚头像:展开期间暂停 dock 自动收回,
            // 一起在场;窗控收起后重新计时 1.8 秒收栏。
            if fanOpen155 {
                self.railAutoHideGeneration += 1
            } else if self.railVisible {
                self.armRailAutoHide()
            }
            self.syncBottomDock()
        }
    }

    // 有 App 时底栏彻底不存在（三图标只在侧栏竖排），全部关闭才回来；
    // 扇形键显示期间底栏同样禁用防误触。
    // REV3 A10: overlayOpen 单写入者——只有 LCDockState.recompute 能写，
    // 这里把三路输入（客体/扇形锁定/隐藏解锁）合并后统一断言。
    // mac22 隐藏面板置顶：解锁时宿主根视图提到客窗层之上（面板不被
    // App 窗口挡），锁定后客窗恢复置顶。轮盘始终最上。
    @objc public func setHiddenPanelFront(_ front: Bool) {
        // mac155 让行口径由 assertLayerOrder150 按面板真在场算,
        // 这里不直写解锁态(客体前台时面板不在场不让行)。
        windowHostingView.lcSetHiddenPanelUnlocked150(front && !hasForegroundGuest)
        DispatchQueue.main.async {
            guard let kw = self.keyWindow else { return }
            if front {
                if let root = kw.rootViewController?.view, root.superview === kw {
                    kw.bringSubviewToFront(root)
                }
                // 面板在客体层之上、Dock 之下;窗控已按状态收起让行。
                self.assertLayerOrder150(reason: "hidden-panel-front", forceChrome: false)
            } else {
                self.assertLayerOrder150(reason: "hidden-panel-close", forceChrome: false) // mac155 面板关不自动出
            }
        }
    }

    func syncBottomDock() {
        LCDockState.shared.recomputeOverlay(
            hasGuests: !apps.isEmpty,
            fanLocked: fanLocked,
            hiddenUnlocked: DataManager.shared.model.isHiddenAppUnlocked)
    }

    // REV3 A7 回前台对账：重挂宿主层（仅客体前台置顶）+ 边缘手势，
    // 复位 fanLocked/rail/subpageDepth，取消 rail 半截动画按终值落位。
    @objc func reconcileAfterBecomeActive() {
        DispatchQueue.main.async {
            self.fanLocked = false
            self.edgeGestureTriggered.removeAll()
            self.railVisible = self.dockAlwaysShow
            self.isDockHidden = !self.dockAlwaysShow
            self.railAutoHideGeneration += 1
            self.hostingController?.view.layer.removeAllAnimations()
            self.applyRailFrame(animated: false)
            LCDockState.shared.resetSubpageDepth()
            if let kw = self.keyWindow,
               self.windowHostingView.superview !== kw {
                kw.addSubview(self.windowHostingView)
            }
            self.bringHostingToFrontIfGuestForeground()
            self.setupEdgeGestureRecognizers()
            if !self.isVisible { self.installRail() }
            self.syncBottomDock()
        }
    }

    private func setupDockView() {
        DispatchQueue.main.async {
            let dockView = AnyView(MultitaskDockSwiftView()
                .environmentObject(self))
            self.hostingController = UIHostingController(rootView: dockView)
            self.hostingController?.view.backgroundColor = .clear
            self.hostingController?.view.alpha = 0
            self.hostingController?.view.isUserInteractionEnabled = false
        }
    }

    // MARK: - 侧栏轮盘显隐

    private func railFrame(visible: Bool, right: Bool) -> CGRect {
        guard let keyWindow else { return .zero }
        let screen = keyWindow.bounds
        let width = railWidth
        let height = min(railHeight, screen.height)
        // mac36 从滑出位置出来:栏中心对准手指滑出高度,钳安全区内;没锚点才居中。
        let wantedY = railAnchorY > 0 ? railAnchorY - height / 2
                                      : (screen.height - height) / 2
        let y = min(max(safeAreaInsets.top, wantedY),
                    max(safeAreaInsets.top, screen.height - height - safeAreaInsets.bottom))
        let x: CGFloat
        if visible {
            x = right ? screen.width - width : 0
        } else {
            // 贴边真隐形：整栏滑出屏外，不留任何提示标志。
            x = right ? screen.width + 30 : -width - 38
        }
        return CGRect(x: x, y: y, width: width, height: height)
    }

    private func applyRailFrame(animated: Bool) {
        guard let hostingController else { return }
        let frame = railFrame(visible: railVisible, right: railSideRight)
        if animated {
            UIView.animate(withDuration: 0.5, delay: 0,
                           usingSpringWithDamping: 0.86, initialSpringVelocity: 0.3,
                           options: [.curveEaseOut, .beginFromCurrentState]) {
                hostingController.view.frame = frame
                hostingController.view.alpha = self.railVisible ? 1 : 0
            }
        } else {
            hostingController.view.frame = frame
            hostingController.view.alpha = railVisible ? 1 : 0
        }
        hostingController.view.isUserInteractionEnabled = railVisible
        // mac155 专项探针:dock栏几何定层。栏frame/可见/侧别/交互开关
        // 变化才记,对照真手指落点看标志与实际命中区偏多少。
        let sig92 = "\(Int(frame.origin.x)),\(Int(frame.origin.y)),\(Int(frame.width))x\(Int(frame.height)) vis=\(railVisible ? 1 : 0) right=\(railSideRight ? 1 : 0)"
        if sig92 != lastRailSig92 {
            lastRailSig92 = sig92
            NSLog("[LCDock] mac155 probe dock-rail frame=%@ alpha=%.2f interact=%d",
                  NSCoder.string(for: frame), hostingController.view.alpha,
                  hostingController.view.isUserInteractionEnabled ? 1 : 0)
            LCFerrisEvidence("dock-probe", "rail \(sig92)")
        }
    }
    private var lastRailSig92 = ""

    private func updateDockFrame(animated: Bool = true) {
        applyRailFrame(animated: animated)
    }

    // 第一个 App 打开时装好侧栏（贴边隐形待命，不自动弹出）+ 两侧全长感应。
    private func installRail() {
        guard let keyWindow, let hostingController else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                if let self, !self.isVisible { self.installRail() }
            }
            return
        }
        if hostingController.view.superview == nil {
            keyWindow.addSubview(hostingController.view)
        }
        isVisible = true
        applyRailFrame(animated: false)
        setupEdgeGestureRecognizers()
        assertLayerOrder150(reason: "install-rail", forceChrome: false)
        syncBottomDock()
    }

    func showRail(fromRight: Bool, anchorY: CGFloat = 0, force87: Bool = false) {
        // 设置/源页侧滑是返回，不呼出轮盘侧栏；三图标只跟轮盘一起出。
        let tab = DataManager.shared.model.selectedTab
        // mac155 贴边点按是用户明示呼出,不许fanLocked/页签门控吞掉
        // (真手指41,263 hitTest nil点不开实锤);滑动呼出仍走门控。
        guard force87 || (!fanLocked && tab != .settings && tab != .sources
              && LCDockState.shared.subpageDepth == 0) else {
            NSLog("[LCDock] showRail blocked fanLocked=%d tab=%@ depth=%d",
                  fanLocked ? 1 : 0, String(describing: tab), LCDockState.shared.subpageDepth)
            LCFerrisEvidence("dock-probe",
                "showRail-blocked fanLocked=\(fanLocked ? 1 : 0) tab=\(tab) depth=\(LCDockState.shared.subpageDepth)")
            return
        }
        NSLog("[LCDock] showRail fromRight=%d apps=%d", fromRight ? 1 : 0, apps.count)
        noteTouchSide(right: fromRight)
        // 轮盘对准当前前台 App。
        if let uuid = lastBroughtUUID,
           let index = apps.firstIndex(where: { $0.appUUID == uuid }), !wheelDragged {
            wheelPos = Double(index)
        }
        wheelPos = min(max(wheelPos, 0), Double(max(apps.count - 1, 0)))
        railSideRight = fromRight
        if anchorY > 0 { railAnchorY = anchorY } // mac36 滑出高度锚点
        railVisible = true
        isDockHidden = false
        if let keyWindow, let hostingController {
            if hostingController.view.superview == nil {
                keyWindow.addSubview(hostingController.view)
            }
            // 轮盘第一层：盖住所有 App 窗口。
            keyWindow.bringSubviewToFront(hostingController.view)
        }
        assertLayerOrder150(reason: "show-rail", forceChrome: false)
        applyRailFrame(animated: true)
        // mac36 从哪侧滑出就停哪侧哪高度,不再260ms跳持机侧。
        armRailAutoHide()
    }

    func hideRail(force: Bool = false) {
        if dockAlwaysShow && !force { return } // mac81 长显只force才收
        guard railVisible else { return }
        railVisible = false
        isDockHidden = true
        railAutoHideGeneration += 1
        applyRailFrame(animated: true)
    }

    var dockAlwaysShow: Bool {
        LCUtils.appGroupUserDefault.bool(forKey: "LCDockAlwaysShow")
    }
    func armRailAutoHide() {
        if dockAlwaysShow { return } // mac81 长显不自动收
        railAutoHideGeneration += 1
        let generation = railAutoHideGeneration
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in // mac39 上下贴边隐藏别久露
            guard let self, generation == self.railAutoHideGeneration else { return }
            self.hideRail()
        }
    }

    // MARK: - 边缘感应与全局点按

    // 侧边全长灵敏呼出：两侧屏幕边缘 pan，内滑超 14pt 且横向占优即呼出。
    // 全局点按不拦截触摸，只负责扇形键点别处回收 + 点侧栏外收栏。
    private func setupEdgeGestureRecognizers() {
        guard let keyWindow else { return }
        removeEdgeGestureRecognizers()

        let left = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(handleEdgeSwipe(_:)))
        left.edges = .left
        left.name = "LCRailEdgeLeft"
        left.isEnabled = !fanLocked
        // REV3 A3: 不取消客体/开关触摸 + shouldBegin 上下文门控，
        // 副页/设置/无客体前台时边缘 pan 不识别、不吞触摸。
        left.cancelsTouchesInView = false
        left.delegate = self
        keyWindow.addGestureRecognizer(left)
        leftEdgeGesture = left

        let right = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(handleEdgeSwipe(_:)))
        right.edges = .right
        right.name = "LCRailEdgeRight"
        right.isEnabled = !fanLocked
        right.cancelsTouchesInView = false
        right.delegate = self
        keyWindow.addGestureRecognizer(right)
        rightEdgeGesture = right

        // mac24 侧 Dock 兜底：普通 pan 认边缘起手内滑，系统边缘手势
        // 被客体/全面屏手势吃掉时这条还能呼出。
        let edgePan = UIPanGestureRecognizer(target: self, action: #selector(handleEdgePanFallback(_:)))
        edgePan.name = "LCRailEdgePanFallback"
        edgePan.cancelsTouchesInView = false
        edgePan.delegate = self
        edgePan.isEnabled = !fanLocked
        keyWindow.addGestureRecognizer(edgePan)
        edgePanGesture = edgePan

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleWindowTap(_:)))
        tap.name = "LCFanDismissTap"
        tap.cancelsTouchesInView = false
        tap.delaysTouchesBegan = false
        tap.delegate = self
        keyWindow.addGestureRecognizer(tap)
        windowTapGesture = tap

        // mac155 边缘透明带探针:带本体透明且不吃触摸(画面可铺入
        // 不留白边),判定靠旁听 pan 记账;cancels 全关,客体边缘
        // 点按/返回手势照常,误吃率由构造为 0、日志量化落点分布。
        // dock 出来后判定记 released(带解放),不拦 rail 内操作。
        if mac155ProbeOn {
            let bandW = Constants.edgeBandProbeWidth
            let bh = keyWindow.bounds.height
            let bw = keyWindow.bounds.width
            for (isRight, existing) in [(false, edgeBandLeftView), (true, edgeBandRightView)] {
                let band = existing ?? UIView()
                band.frame = CGRect(x: isRight ? bw - bandW : 0, y: 0,
                                    width: bandW, height: bh)
                band.backgroundColor = .clear
                band.isOpaque = false
                band.isUserInteractionEnabled = false
                band.accessibilityIdentifier = isRight ? "LCEdgeBandRight155" : "LCEdgeBandLeft155"
                if band.superview !== keyWindow { keyWindow.addSubview(band) }
                if isRight { edgeBandRightView = band } else { edgeBandLeftView = band }
            }
            let probe = UIPanGestureRecognizer(target: self,
                action: #selector(handleEdgeBandProbe155(_:)))
            probe.name = "LCEdgeBandProbe155"
            probe.cancelsTouchesInView = false
            probe.delaysTouchesBegan = false
            probe.delaysTouchesEnded = false
            probe.delegate = self
            keyWindow.addGestureRecognizer(probe)
            edgeBandProbeGesture = probe
        }
    }

    // mac155 edge-band 探针处理:只记账不触发。起手距边 <=72 才记
    // (分布分 12 内/12-40/40-72 三档定带宽),内滑过 10 且横向
    // 占优记 would-dock,否则 release-guest;rail 已出记 released。
    @objc private func handleEdgeBandProbe155(_ gesture: UIPanGestureRecognizer) {
        guard mac155ProbeOn, let view = gesture.view else { return }
        let loc = gesture.location(in: view)
        let t = gesture.translation(in: view)
        let originX = loc.x - t.x
        let originY = loc.y - t.y
        let w = view.bounds.width
        let edgeDist = min(originX, w - originX)
        switch gesture.state {
        case .began:
            edgeBandProbeLogged = false
            if edgeDist <= Constants.edgeTapRevealWidth {
                let zone = edgeDist <= Constants.edgeBandProbeWidth ? "band12"
                    : (edgeDist <= Constants.edgePanOriginWidth ? "12-40" : "40-72")
                NSLog("[LCDock] mac155 probe edge-band began origin=%.0f,%.0f edgeDist=%.0f zone=%@ railVisible=%d",
                      originX, originY, edgeDist, zone, railVisible ? 1 : 0)
            }
        case .changed, .ended:
            guard !edgeBandProbeLogged,
                  edgeDist <= Constants.edgeTapRevealWidth else { return }
            let fromRight = originX > w / 2
            let inward = fromRight ? -t.x : t.x
            let decided = inward > Constants.edgeSwipeThreshold
                || abs(t.y) > Constants.edgeSwipeThreshold
            guard decided || gesture.state == .ended else { return }
            edgeBandProbeLogged = true
            let verdict = railVisible ? "released-dock-out"
                : (inward > Constants.edgeSwipeThreshold && inward > abs(t.y)
                   ? "would-dock" : "release-guest")
            NSLog("[LCDock] mac155 probe edge-band verdict=%@ origin=%.0f,%.0f edgeDist=%.0f inward=%.0f dy=%.0f railVisible=%d misEat=0",
                  verdict, originX, originY, edgeDist, inward, t.y,
                  railVisible ? 1 : 0)
            LCFerrisEvidence("edge-band",
                "verdict=\(verdict) edgeDist=\(Int(edgeDist)) inward=\(Int(inward))")
        default:
            break
        }
    }

    private func removeEdgeGestureRecognizers() {
        for gesture in [leftEdgeGesture, rightEdgeGesture, windowTapGesture, edgePanGesture, edgeBandProbeGesture] {
            if let gesture {
                gesture.view?.removeGestureRecognizer(gesture)
            }
        }
        leftEdgeGesture = nil
        rightEdgeGesture = nil
        windowTapGesture = nil
        edgePanGesture = nil
        edgeBandProbeGesture = nil
        edgeBandLeftView?.removeFromSuperview()
        edgeBandRightView?.removeFromSuperview()
        edgeBandLeftView = nil
        edgeBandRightView = nil
    }

    @objc private func handleEdgeSwipe(_ gesture: UIScreenEdgePanGestureRecognizer) {
        let name = gesture.name ?? ""
        switch gesture.state {
        case .changed:
            guard !edgeGestureTriggered.contains(name) else { return } // mac29 fan开也滑Dock
            let translation = gesture.translation(in: gesture.view)
            let fromRight = gesture.edges == .right
            let inward = fromRight ? -translation.x : translation.x
            let onSubpage = LCDockState.shared.subpageDepth > 0
                || DataManager.shared.model.selectedTab == .sources
            if !onSubpage && inward > Constants.edgeSwipeThreshold && inward > abs(translation.y) * 1.0 {
                edgeGestureTriggered.insert(name)
                showRail(fromRight: fromRight, anchorY: gesture.location(in: gesture.view).y)
            }
        case .ended, .cancelled, .failed:
            edgeGestureTriggered.remove(name)
        default:
            break
        }
    }

    @objc private func handleEdgePanFallback(_ gesture: UIPanGestureRecognizer) {
        guard gesture.state == .changed, !railVisible, // mac29 fan开也滑Dock
              let view = gesture.view else { return }
        let start = gesture.location(in: view)
        let t = gesture.translation(in: view)
        let originX = start.x - t.x
        let fromRight = originX > view.bounds.width - Constants.edgePanOriginWidth
        let fromLeft = originX < Constants.edgePanOriginWidth
        guard fromRight || fromLeft else { return }
        let inward = fromRight ? -t.x : t.x
        if inward > Constants.edgeSwipeThreshold, inward > abs(t.y) * 1.0,
           LCDockState.shared.subpageDepth == 0 {
            showRail(fromRight: fromRight, anchorY: start.y)
        }
    }

    @objc private func handleWindowTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended, let view = gesture.view else { return }
        let point = gesture.location(in: view)
        // mac155 专项探针:dock/置顶落点定层。每tap记落点/栏可见/栏框/
        // 是否落栏内/贴边距,对照图标位置看点击与图标对不对得上。
        NSLog("[LCDock] mac155 probe dock-tap point=%.0f,%.0f railVisible=%d railFrame=%@ inRail=%d edgeDist=%.0f apps=%d",
              point.x, point.y, railVisible ? 1 : 0,
              hostingController.map { NSCoder.string(for: $0.view.frame) } ?? "-",
              (hostingController?.view.frame.contains(point) ?? false) ? 1 : 0,
              min(point.x, view.bounds.width - point.x), apps.count)
        // 扇形键点别处回收：窗口自己判断点是否落在键/标志/角区上。
        NotificationCenter.default.post(
            name: Notification.Name("LCFanDismissRequested"),
            object: nil,
            userInfo: ["point": NSValue(cgPoint: point)]
        )
        // mac155 点击置顶:点哪个app哪个上层。mac81 用 sup.convert(v.frame)
        // 在 transform 下算错框、z 跨父层乱比,点 Altare 露出部分判不中/
        // 判中盖住的那个。改用 bounds 换算真实视觉框,只比同宿主层 z;
        // 宿主层 hitTest 触摸落点同步置顶是主路,这里旁听兜底。
        // mac155 dock 区 click-front 让行:rail 可见且落点在 rail
        // frame 内时跳过提层段(Dokkan 扇形抢层根因),fanDismiss
        // 上面已发、点栏外收栏下面照判;顺序先让行再贴边呼出。
        let dockYield155 = railVisible
            && (hostingController?.view.frame.contains(point) ?? false)
        if dockYield155 {
            if mac155ProbeOn {
                NSLog("[LCDock] mac155 probe dock-touch-yield point=%.0f,%.0f railFrame=%@ apps=%d",
                      point.x, point.y,
                      hostingController.map { NSCoder.string(for: $0.view.frame) } ?? "-",
                      apps.count)
                LCFerrisEvidence("dock-touch-yield",
                    "point=\(Int(point.x)),\(Int(point.y))")
            }
        }
        var hitApp: DockAppModel? = nil
        var hitZ = -1
        var candidates = 0
        for app in apps where !dockYield155 {
            guard let v = app.view, !v.isHidden, v.alpha > 0.05,
                  v.superview != nil else { continue }
            let frameInWindow = v.convert(v.bounds, to: view)
            if frameInWindow.contains(point) {
                candidates += 1
                // mac155 z序修:app.view未必是宿主层直子,firstIndex恒nil->0
                // 全员同z点谁都判最后迭代那个。沿父链找到宿主层直子比z。
                var top85: UIView = v
                while let sup85 = top85.superview, sup85 !== windowHostingView { top85 = sup85 }
                let z = windowHostingView.subviews.firstIndex(of: top85) ?? 0
                if z >= hitZ { hitZ = z; hitApp = app }
            }
        }
        if let hitApp, let v = hitApp.view {
            bringHostingToFrontIfGuestForeground()
            // mac155 置顶提整窗:旧只提v一层,父链上层仍被别的窗盖住
            // 点了不置顶。沿父链逐层bringSubviewToFront到宿主层。
            var node86: UIView? = v
            while let cur86 = node86, let sup86 = cur86.superview {
                sup86.bringSubviewToFront(cur86)
                if sup86 === windowHostingView { break }
                node86 = sup86
            }
            lastBroughtUUID = hitApp.appUUID
            if let idx = apps.firstIndex(where: { $0.appUUID == hitApp.appUUID }) {
                wheelPos = Double(idx)
            }
            publishFerrisState()
            assertLayerOrder150(reason: "window-tap-raise", forceChrome: false)
            NSLog("[LCDock] mac155 probe bring-to-front dock-tap uuid=%@ candidates=%d z=%d point=%.0f,%.0f",
                  hitApp.appUUID, candidates, hitZ, point.x, point.y)
            LCFerrisEvidence("bring-to-front",
                             "via=dock-tap uuid=\(hitApp.appUUID) candidates=\(candidates)")
        } else {
            NSLog("[LCDock] mac155 probe click-front miss point=%.0f,%.0f apps=%d",
                  point.x, point.y, apps.count)
        }
        if railVisible, let hostingController,
           !hostingController.view.frame.contains(point) {
            hideRail()
        }
        // mac155 上方dock点不开修:栏收起时贴边中段点按也呼出(旧只有
        // 边缘内滑,点半截摩天轮hitTest nil没反应)。只认贴边18pt+
        // 纵向中段,客体触摸不取消照常送达。
        if !railVisible { // mac155 fanLocked不挡贴边点按呼出
            let w85 = view.bounds.width, h85 = view.bounds.height
            // mac155 贴边区18->48pt/纵向0.18-0.85:摩天轮半截露在
            // 屏外约40pt宽,真手指点356,705不在旧18pt中段里,
            // hitTest nil点不开实锤。放宽认半截轮盘本体。
            let edge85 = point.x > w85 - Constants.edgeTapRevealWidth
                || point.x < Constants.edgeTapRevealWidth // mac155 死区72pt收口Constants,force87放宽口径不变
            if edge85, point.y > h85 * 0.12, point.y < h85 * 0.90 {
                NSLog("[LCDock] mac155 probe dock-edge-tap-reveal point=%.0f,%.0f", point.x, point.y)
                LCFerrisEvidence("dock-edge-tap-reveal", "point=\(Int(point.x)),\(Int(point.y))")
                showRail(fromRight: point.x > w85 / 2, anchorY: point.y, force87: true)
            }
        }
    }

    // MARK: - Running apps

    @objc public func addRunningApp(_ appName: String, appUUID: String, view: UIView?) {
        let appInfo = AppInfoProvider.shared.findAppInfo(appName: appName, dataUUID: appUUID)
        addRunningAppWithInfo(appInfo, appUUID: appUUID, view: view)
    }

    @objc public func addRunningAppWithInfo(_ appInfo: LCAppInfo?, appUUID: String, view: UIView?) {
        guard isDockEnabled() else { return }
        if apps.contains(where: { $0.appUUID == appUUID }) {
            return
        }
        let appName = appInfo?.displayName() ?? "Unknown App"
        let appModel = DockAppModel(appName: appName, appUUID: appUUID, appInfo: appInfo, view: view)
        DispatchQueue.main.async {
            self.apps.append(appModel)
            self.lastBroughtUUID = appUUID
            if let kw = self.keyWindow,
               self.windowHostingView.superview !== kw {
                kw.addSubview(self.windowHostingView)
            }
            // 新客体刚打开即最上,窗控直接展开。
            self.assertLayerOrder150(reason: "add-app", forceChrome: false) // mac155 打开新客体不出窗控
            view?.isHidden = false
            view?.alpha = 1
            if self.apps.count == 1 {
                self.installRail()
            } else if self.isVisible {
                self.updateDockFrame()
            }
            self.syncBottomDock()
        }
    }

    @objc public func removeRunningApp(_ appUUID: String) {
        guard isDockEnabled() else { return }
        DispatchQueue.main.async {
            self.apps.removeAll { $0.appUUID == appUUID }
            if self.lastBroughtUUID == appUUID {
                self.lastBroughtUUID = self.apps.last?.appUUID
            }
            self.wheelPos = min(self.wheelPos, Double(max(self.apps.count - 1, 0)))
            if self.isVisible {
                self.updateDockFrame()
            }
            self.assertLayerOrder150(reason: "remove-app", forceChrome: false)
            self.syncBottomDock()
        }
    }

    // 外部显式呼出（调试服务等）：从持机侧滑出轮盘。
    @objc public func showDock() {
        guard isDockEnabled() else { return }
        DispatchQueue.main.async {
            if !self.isVisible {
                self.installRail()
            }
            self.showRail(fromRight: self.handSideRight)
        }
    }

    // 全部 App 关闭：侧栏滑出屏外、摘掉边缘感应，底栏回来。
    @objc public func hideDock() {
        DispatchQueue.main.async {
            self.railVisible = false
            self.isDockHidden = true
            self.applyRailFrame(animated: true)
            self.syncBottomDock()
        }
    }

    @objc public func animateFrame(to finalFrame: CGRect) {
        guard let hostingController = self.hostingController else { return }
        UIView.animate(withDuration: Constants.standardAnimationDuration) {
            hostingController.view.frame = finalFrame
        }
    }

    @objc public func updateFrameAfterAnimation(finalOffset: CGSize) {
        guard let hostingController = self.hostingController else { return }
        hostingController.view.frame = hostingController.view.frame.offsetBy(dx: finalOffset.width, dy: finalOffset.height)
    }

    func calculateTargetX(isDockHidden: Bool, isOnRightSide: Bool, dockWidth: CGFloat, screenWidth: CGFloat) -> CGFloat {
        if isOnRightSide {
            return isDockHidden ? screenWidth + 30 : screenWidth - dockWidth
        } else {
            return isDockHidden ? -dockWidth - 38 : 0
        }
    }

    // MARK: - 轮盘/固定区动作

    func selectWheelApp(at index: Int) {
        guard apps.indices.contains(index) else { return }
        wheelPos = Double(index)
        lastBroughtUUID = apps[index].appUUID
        publishFerrisState()
        _ = bringMultitaskViewToFront(uuid: apps[index].appUUID)
        publishFerrisState()
        armRailAutoHide()
    }

    // 固定三图标：直接进该页，窗口最小化保留，底栏仍彻底不存在。
    func fixedTabTapped(_ tab: LCTabIdentifier) {
        minimizeAllWindows()
        DataManager.shared.model.selectedTab = tab
        hideRail()
    }

    // 回桌面：窗口全部最小化保留。
    func homeTapped() {
        minimizeAllWindows()
        DataManager.shared.model.selectedTab = .apps
        hideRail()
    }

    // mac155 全部最小化清屏:主页键上面一键清屏回桌面,不关app。
    func minimizeAllTapped() {
        guard !fanLocked else { return }
        minimizeAllWindows()
        DataManager.shared.model.selectedTab = .apps
        NSLog("[LCDock] mac155 probe minimize-all apps=%d", apps.count)
        armRailAutoHide()
    }

    // Find and bring corresponding multitask view to front
    func bringMultitaskViewToFront(uuid: String, from center: CGPoint? = nil) -> Bool {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene else {
            return false
        }
        for window in windowScene.windows {
            if let targetView = findMultitaskView(in: window, withUUID: uuid) {
                lastBroughtUUID = uuid
                publishFerrisState()
                passURLSchemeToView(targetView)
                animateViewAppearance(targetView, from: center, in: window)
                return true
            }
        }
        return false
    }

    private func passURLSchemeToView(_ view: UIView) {
        if let launchUrl = UserDefaults.standard.string(forKey: "launchAppUrlScheme") {
            UserDefaults.standard.removeObject(forKey: "launchAppUrlScheme")
            if let decoratedVC = view._viewDelegate() as? DecoratedAppSceneViewController {
                decoratedVC.appSceneVC.openURLScheme(launchUrl)
            }
        }
    }

    private func animateViewAppearance(_ view: UIView, from center: CGPoint?, in window: UIWindow) {
        let isHidden = view.isHidden || view.alpha < 0.1
        let decoratedVC = view._viewDelegate() as? DecoratedAppSceneViewController
        let isMaximized = decoratedVC?.isMaximized ?? false

        // when a fullscreen multitask app is brought to front, optionally hide other windows
        if UserDefaults.lcShared().bool(forKey: "LCMaxOneAppOnStage") && isMaximized {
            MultitaskDockManager.shared.minimizeAllWindows(except: decoratedVC)
        }

        if isHidden {
            view.layer.removeAllAnimations()
            view.isHidden = true
            view.transform = .identity
            var origFrame = view.frame
            // mac23 最小化点图标恢复：最小化后 frame 可能缩成小框，
            // 恢复时小框就给默认居中窗口尺寸，不原样缩回去看不见。
            if origFrame.width < 90 || origFrame.height < 90 {
                let host = window.bounds.size
                let w = min(host.width * 0.84, 360)
                let h = min(host.height * 0.72, 640)
                origFrame = CGRect(x: (host.width - w) / 2,
                                   y: max(54, (host.height - h) / 2),
                                   width: w, height: h)
            }
            let pipManager = PiPManager.shared!
            if let decoratedVC = view._viewDelegate(), pipManager.isPiP(withDecoratedVC: decoratedVC) {
                pipManager.stopPiP()
            } else {
                view.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
                view.isHidden = false
                let smaller = min(view.frame.size.width, view.frame.size.height)
                view.frame.size = CGSize(width: smaller, height: smaller)
                if let center { view.center = center }
            }

            self.bringViewToFront(view, in: window)
            UIView.animate(
                withDuration: Constants.standardAnimationDuration,
                delay: 0,
                usingSpringWithDamping: 1.0,
                initialSpringVelocity: 0,
                options: .curveEaseInOut,
                animations: {
                    view.alpha = 1.0
                    view.isHidden = false
                    view.transform = .identity
                    view.frame = origFrame
                }
            )
        } else {
            bringViewToFront(view, in: window)

            UIView.animate(withDuration: Constants.shortAnimationDuration1, animations: {
                let scale = Constants.bringToFrontScale
                view.transform = CGAffineTransform(scaleX: scale, y: scale)
            }) { _ in
                UIView.animate(withDuration: Constants.shortAnimationDuration2) {
                    view.transform = .identity
                }
            }
        }
    }

    private func bringViewToFront(_ view: UIView, in window: UIWindow) {
        // mac155 窗控触发改形态(Arue 定):点 Dock 非顶层客体只切
        // 上来不出窗控,再点一下(已在顶层)才出。先判目标是否已是
        // 可见最上窗,再提层收口。
        let wasTop152 = view.superview?.subviews.reversed().first {
            !$0.isHidden && $0.alpha > 0.01 && $0.isUserInteractionEnabled &&
            $0.bounds.width > 0 && $0.bounds.height > 0
        } === view
        if let superview = view.superview {
            superview.bringSubviewToFront(view)
        }
        assertLayerOrder150(reason: "dock-bring-front", forceChrome: wasTop152)
    }

    private func findMultitaskView(in view: UIView, withUUID uuid: String) -> UIView? {
        apps.first { $0.appUUID == uuid }?.view
    }

    @objc public func minimizeAllWindows(except: DecoratedAppSceneViewController? = nil) {
        DispatchQueue.main.async {
            self.apps.forEach { app in
                if let vc = app.view?._viewDelegate() as? DecoratedAppSceneViewController,
                   vc != except {
                    app.view?.layer.removeAllAnimations()
                    vc.minimizeWindow()
                }
            }
            // 全最小化窗控全收;留一窗时主人转移到它。
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                self?.assertLayerOrder150(reason: "minimize-all", forceChrome: false)
            }
        }
    }

    @objc public func toggleDockCollapse() {
        DispatchQueue.main.async {
            self.isCollapsed.toggle()
            self.notifyDockCollapseChanged()
        }
    }

    @objc public func notifyDockCollapseChanged() {
        // find fullscreen apps and hide its UINavigationBar
        self.apps.forEach { app in
            if let vc = app.view?._viewDelegate() as? DecoratedAppSceneViewController, vc.isMaximized {
                vc.updateVerticalConstraints()
            }
        }
    }

    @objc public func toggleDockVisibility() {
        DispatchQueue.main.async {
            if self.railVisible {
                self.hideRail()
            } else {
                self.showRail(fromRight: self.handSideRight)
            }
        }
    }

    @objc public func showDockFromHidden() {
        DispatchQueue.main.async {
            self.showRail(fromRight: self.handSideRight)
        }
    }

    @objc public func hideDockToSide() {
        DispatchQueue.main.async {
            self.hideRail()
        }
    }

    // mac13 面板 P0：按 MultitaskManager 注册顺序循环切客体（只切 dock 里有的）。
    @objc public func cycleToNextGuest() {
        DispatchQueue.main.async {
            guard self.apps.count > 1 else {
                if let only = self.apps.first {
                    _ = self.bringMultitaskViewToFront(uuid: only.appUUID)
                }
                return
            }
            let dockUUIDs = Set(self.apps.map { $0.appUUID })
            var candidate = MultitaskManager.nextContainer(after: self.lastBroughtUUID)
            var hops = 0
            while let c = candidate, !dockUUIDs.contains(c), hops < 32 {
                candidate = MultitaskManager.nextContainer(after: c)
                hops += 1
            }
            if let target = candidate, dockUUIDs.contains(target) {
                _ = self.bringMultitaskViewToFront(uuid: target)
            } else if let first = self.apps.first {
                _ = self.bringMultitaskViewToFront(uuid: first.appUUID)
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    // mac13 面板 P0 恢复按钮：把最近客体拉回前台（最小化全部之后一键回来）。
    @objc public func restoreGuests() {
        DispatchQueue.main.async {
            let target = self.lastBroughtUUID.flatMap { uuid in
                self.apps.first { $0.appUUID == uuid }?.appUUID
            } ?? self.apps.first?.appUUID
            if let target {
                _ = self.bringMultitaskViewToFront(uuid: target)
            }
        }
    }

    // MARK: - Multitask Mode Check
    private func isDockEnabled() -> Bool {
        let multitaskMode = MultitaskMode(rawValue: LCUtils.appGroupUserDefault.integer(forKey: "LCMultitaskMode")) ?? .virtualWindow
        return multitaskMode == .virtualWindow
    }
}

@available(iOS 16.0, *)
extension MultitaskDockManager: UIGestureRecognizerDelegate {
    // 全局点按只旁听：与客体/按钮的手势同时识别，不拦截任何触摸。
    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                                  shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // mac25 侧Dock滑不出修：边缘手势与桌面分页/水层/客体同时识别，
        // 不再被先赢的手势 fail 掉。
        return gestureRecognizer.name == "LCFanDismissTap"
            || gestureRecognizer.name == "LCEdgeBandProbe155"
            || gestureRecognizer.name == "LCRailEdgePanFallback"
            || gestureRecognizer.name == "LCRailEdgeLeft"
            || gestureRecognizer.name == "LCRailEdgeRight"
    }

    // mac155 文件模态让行:客体弹文件选择器时共享区举旗(时间戳,
    // 客体15s续旗),旗新鲜(<45s)时宿主全窗手势(edgePan/windowTap/
    // 边缘pan)不识别,不跟系统远程视图抢触摸;旗过期自动恢复,
    // 已过功能(侧滑呼Dock/点别处收栏)平时原样不动。
    private func guestModalPickerYield108() -> Bool {
        let at = LCUtils.appGroupUserDefault.double(
            forKey: "LCGuestModalPicker108At")
        guard at > 0 else { return false }
        let age = Date().timeIntervalSince1970 - at
        return age >= 0 && age < 45
    }

    // REV3 A3: 边缘 pan 上下文门控——副页/源页/设置页/无客体前台/
    // 扇形键锁定期间不识别，触摸原样留给开关、滑杆与客体。
    public func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer.name == "LCRailEdgePanFallback"
            || gestureRecognizer.name == "LCEdgeBandProbe155"
            || gestureRecognizer.name == "LCFanDismissTap"
            || gestureRecognizer.name == "LCRailEdgeLeft"
            || gestureRecognizer.name == "LCRailEdgeRight" {
            if guestModalPickerYield108() {
                // mac155 让行账5秒节流防刷屏挤tail
                let now108 = Date().timeIntervalSince1970
                if now108 - MultitaskDockManager.lastModalYieldLog108 > 5 {
                    MultitaskDockManager.lastModalYieldLog108 = now108
                    LCFerrisEvidence("modal-yield",
                        "dock gesture=\(gestureRecognizer.name ?? "-") yielded")
                }
                return false
            }
        }
        guard gestureRecognizer.name == "LCRailEdgeLeft"
                || gestureRecognizer.name == "LCRailEdgeRight" else {
            return true
        }
        // mac22: 无应用/应用最小化也能侧滑出轮盘（旧门控要求有前台客体，
        // 桌面上怎么滑都出不来）。只挡扇形锁定/副页/设置源页。
        if fanLocked { return false }
        if LCDockState.shared.subpageDepth > 0 { return false }
        let tab = DataManager.shared.model.selectedTab
        if tab == .sources || tab == .settings { return false }
        return true
    }
}

// MARK: - 侧栏左轮圆盘（mac16 定版）
// 圆盘半藏在屏幕边缘外，侧滑扇形露出 3 个 App，上下滑转盘切换；固定三小
// 图标竖排贴边不转（有 App 时底栏三图标只在这里）；贴边真隐形无提示。
// 尺寸/角度逐项对照 lc-full-ui-preview.html：栏宽 132、轮盘高 252、盘径
// 224、半径 92、步进 48°、App 钮 44、固定钮 34。
@available(iOS 16.0, *)
public struct MultitaskDockSwiftView: View {
    @EnvironmentObject var dockManager: MultitaskDockManager
    @ObservedObject private var sharedModel = DataManager.shared.model
    @State private var wheelDragStartPos: Double? = nil
    @State private var wheelDragMoved: CGFloat = 0
    @State private var fixedRevealed = false // mac155 上面键贴边隐藏,点才出来
    @State private var bottomRevealed83 = false // mac155 画中画/最小化/主页三键贴边隐藏,点才出来

    private var right: Bool { dockManager.railSideRight }
    private var edgeAlignment: Alignment { right ? .trailing : .leading }

    public var body: some View {
        VStack(spacing: 0) {
            // mac23 左右 Dock 过渡：逐个缩小滑入/滑出，不硬切。
            fixedSection
                .opacity(dockManager.railVisible ? 1 : 0)
                .scaleEffect(dockManager.railVisible ? 1 : 0.6,
                             anchor: right ? .trailing : .leading)
                .offset(x: dockManager.railVisible ? 0 : (right ? 140 : -140)) // mac39 顶dock整栏滑出贴边全隐藏
                .animation(.spring(response: 0.42, dampingFraction: 0.82).delay(0.02),
                           value: dockManager.railVisible)
            Color.clear.frame(height: 8) // mac155 摩天轮上下白线去掉,留间距不跳位
            wheel
                .opacity(dockManager.railVisible ? 1 : 0)
                .scaleEffect(dockManager.railVisible ? 1 : 0.72,
                             anchor: right ? .trailing : .leading)
                .offset(x: dockManager.railVisible ? 0 : (right ? 140 : -140)) // mac39 摩天轮/主页键整栏滑出
                .animation(.spring(response: 0.5, dampingFraction: 0.82).delay(0.09),
                           value: dockManager.railVisible)
            Color.clear.frame(height: 8) // mac155 摩天轮上下白线去掉,留间距不跳位
            // mac155 画中画键从顶部挪下,与全部最小化/主页成组贴边隐藏,
            // 点把手三键才滑出来4秒收回;顶部只剩模块/设置不挤好点。
            bottomSection83
                .padding(.top, 6)
                .opacity(dockManager.railVisible ? 1 : 0)
                .scaleEffect(dockManager.railVisible ? 1 : 0.72,
                             anchor: right ? .trailing : .leading)
                .offset(x: dockManager.railVisible ? 0 : (right ? 140 : -140))
                .animation(.spring(response: 0.5, dampingFraction: 0.82).delay(0.09),
                           value: dockManager.railVisible)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .frame(width: dockManager.railWidth, height: dockManager.railHeight)
        // 往外滑回收（轮盘上下滑是旋转，横向占优才回收）。
        // 侧栏本体禁纵向拖动/滚动：任何拖动都不给栏加 offset，
        // 纵向只转轮盘，栏位置恒定居中，不上下滑动。
        .simultaneousGesture(
            DragGesture(minimumDistance: 30)
                .onChanged { _ in }
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > 24, abs(dx) > abs(dy) else { return }
                    if (right && dx > 0) || (!right && dx < 0) {
                        dockManager.hideRail()
                    }
                }
        )
        .animation(.spring(response: 0.45, dampingFraction: 0.86), value: dockManager.railSideRight)
    }

    private var separator: some View {
        Rectangle()
            .fill(Color.white.opacity(0.5))
            .frame(width: 28, height: 1)
            .padding(.top, 7)
            .padding(right ? .trailing : .leading, 12)
            .frame(maxWidth: .infinity, alignment: edgeAlignment)
    }

    // mac155 上面三键贴边隐藏:只露贴边小把手,点把手三键才滑出来,
    // 4秒没操作自动收回贴边;栏收起时复位隐藏。
    private var fixedSection: some View {
        Group {
            if fixedRevealed {
                fixedIcons
                    .transition(.move(edge: right ? .trailing : .leading)
                        .combined(with: .opacity))
            } else {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                        fixedRevealed = true
                    }
                    NSLog("[LCDock] mac155 probe dock-top-reveal")
                    LCFerrisEvidence("dock-top-reveal", "module+settings")
                    dockManager.armRailAutoHide()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                        withAnimation { fixedRevealed = false }
                    }
                } label: {
                    Image(systemName: right ? "chevron.left" : "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 16, height: 36) // mac155 指示块视觉缩小
                        .background(RoundedRectangle(cornerRadius: 5)
                            .fill(.ultraThinMaterial))
                        .overlay(RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.white.opacity(0.5), lineWidth: 1))
                        .frame(width: 48, height: 72) // mac155 命中区放大不涨视觉
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(right ? .trailing : .leading, 0)
                .frame(maxWidth: .infinity, alignment: edgeAlignment)
                .frame(height: 88, alignment: right ? .trailing : .leading) // mac155 把手中心y=44与展开两键组中心(22/66)同心,不靠端
            }
        }
        .onChange(of: dockManager.railVisible) { visible in
            if !visible { fixedRevealed = false }
        }
    }

    // mac155 全部最小化清屏键:主页键正上方。
    private var minimizeAllButton: some View {
        Button {
            dockManager.minimizeAllTapped()
        } label: {
            Image(systemName: "rectangle.stack.badge.minus")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 34, height: 34)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(Color.white.opacity(0.25)))
                .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                .shadow(color: .black.opacity(0.3), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .padding(right ? .trailing : .leading, 6)
        .frame(maxWidth: .infinity, alignment: edgeAlignment)
    }

    // 固定图标：模块/设置竖排贴边，不跟轮盘转。
    private var fixedIcons: some View {
        // mac155 画中画挪到下组,顶部两键间距拉开、命中框放大好点,
        // 图标本体仍小(17pt字形不变,只涨命中区)。
        VStack(spacing: 0) { // mac155 两选项命中44x2=88与标志同心,不错位
            if DataManager.shared.model.multiLCStatus != 2 {
                fixedButton(.tweaks) {
                    Image(systemName: "hexagon")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(Color(red: 0.16, green: 0.18, blue: 0.22))
                }
            }
            fixedButton(.settings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(Color(red: 0.16, green: 0.18, blue: 0.22))
            }
        }
        .padding(0)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.34),
                                              Color.white.opacity(0.13),
                                              Color.white.opacity(0.24)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .stroke(Color.white.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
        .padding(right ? .trailing : .leading, 0)
        .frame(maxWidth: .infinity, alignment: edgeAlignment)
        // 固定区纵向拖动只吞不移：侧栏不上下滑，轮盘转就够。
        .simultaneousGesture(DragGesture(minimumDistance: 12).onChanged { _ in })
    }

    private func fixedButton<Icon: View>(_ tab: LCTabIdentifier,
                                         @ViewBuilder icon: () -> Icon) -> some View {
        Button {
            dockManager.fixedTabTapped(tab) // mac155 顶工具栏两选项不许fanLocked吞点
            dockManager.armRailAutoHide()
        } label: {
            icon()
                .frame(width: 44, height: 44) // mac155 命中44与图标同心,图标不涨
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(sharedModel.selectedTab == tab ? Color.white.opacity(0.32) : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // mac155 下组三键(画中画/全部最小化/主页)贴边隐藏:只露小把手,
    // 点把手滑出来,4秒没操作收回贴边;栏收起复位隐藏。
    private var bottomSection83: some View {
        Group {
            if bottomRevealed83 {
                VStack(spacing: 10) {
                    pipButton83
                    minimizeAllButton
                    homeButton
                }
                .transition(.move(edge: right ? .trailing : .leading)
                    .combined(with: .opacity))
            } else {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                        bottomRevealed83 = true
                    }
                    dockManager.armRailAutoHide()
                    NSLog("[LCDock] mac155 probe dock-bottom-reveal")
                    LCFerrisEvidence("dock-bottom-reveal", "pip+minimizeAll+home")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                        withAnimation { bottomRevealed83 = false }
                    }
                } label: {
                    Image(systemName: right ? "chevron.left" : "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 16, height: 36) // mac155 指示块视觉缩小
                        .background(RoundedRectangle(cornerRadius: 5)
                            .fill(.ultraThinMaterial))
                        .overlay(RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.white.opacity(0.5), lineWidth: 1))
                        .frame(width: 48, height: 72) // mac155 命中区放大不涨视觉
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(right ? .trailing : .leading, 0)
                .frame(maxWidth: .infinity, alignment: edgeAlignment)
                .frame(height: 122, alignment: right ? .trailing : .leading) // mac155 把手中心y=61与展开三键组中心(17/61/105)同心,不靠端
            }
        }
        .onChange(of: dockManager.railVisible) { visible in
            if !visible { bottomRevealed83 = false }
        }
    }

    // mac155 画中画键(原顶部,现下组第一键):手势坏了也能开整容器画中画。
    private var pipButton83: some View {
        Button {
            let manager = PiPManager.shared! // mac155 下组键不许fanLocked吞点
            if manager.isAutoPiPActive { manager.stopPiP() } else { manager.startAutoPiP() }
            dockManager.armRailAutoHide()
        } label: {
            Image(systemName: "pip.enter")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 34, height: 34)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(Color.white.opacity(0.25)))
                .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                .shadow(color: .black.opacity(0.3), radius: 8, y: 3)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .padding(right ? .trailing : .leading, 6)
        .frame(maxWidth: .infinity, alignment: edgeAlignment)
    }

    private var homeButton: some View {
        Button {
            guard !dockManager.fanLocked else { return }
            dockManager.homeTapped()
        } label: {
            Image(systemName: "house")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 34, height: 34)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(Color.white.opacity(0.25)))
                .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                .shadow(color: .black.opacity(0.3), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .padding(right ? .trailing : .leading, 6)
        .frame(maxWidth: .infinity, alignment: edgeAlignment)
    }

    // 左轮圆盘：盘心在栏外（右侧栏 cx=164、左侧栏 cx=-32，相对轮盘宽 132），
    // 只扇形露出 3 个 App；上下滑转盘，松手吸附并选中。
    private var wheel: some View {
        let cx: CGFloat = right ? dockManager.railWidth + 32 * dockManager.wheelScale : -32 * dockManager.wheelScale
        let cy: CGFloat = dockManager.wheelHeight / 2
        return ZStack {
            disc
                .position(x: cx, y: cy)
            ForEach(Array(dockManager.apps.enumerated()), id: \.element.id) { index, app in
                wheelAppButton(index: index, app: app, cx: cx, cy: cy)
            }
            if dockManager.apps.indices.contains(Int(dockManager.wheelPos.rounded())) {
                Text(dockManager.apps[Int(dockManager.wheelPos.rounded())].appName)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.7), radius: 2, y: 1)
                    .lineLimit(1)
                    .position(x: dockManager.railWidth / 2, y: dockManager.wheelHeight - 6)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: dockManager.railWidth, height: dockManager.wheelHeight)
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard !dockManager.fanLocked else { return }
                    if wheelDragStartPos == nil {
                        wheelDragStartPos = dockManager.wheelPos
                        wheelDragMoved = 0
                        dockManager.wheelDragged = false
                    }
                    let dy = value.translation.height
                    let dx = value.translation.width
                    // 方向锁：横向占优不转盘（留给往外滑回收），
                    // 纵向占优才转，侧栏本体永不跟手上下移。
                    guard abs(dy) > abs(dx) * 1.2 else { return }
                    wheelDragMoved = max(wheelDragMoved, abs(dy))
                    if wheelDragMoved > 6 {
                        dockManager.wheelDragged = true
                    }
                    let count = dockManager.apps.count
                    guard count > 0, let start = wheelDragStartPos else { return }
                    // 上滑轮盘上转选下一个，下滑反之（预览 dy/52）。
                    dockManager.wheelPos = min(max(start - Double(dy) / 52, 0), Double(count - 1))
                    dockManager.armRailAutoHide()
                }
                .onEnded { _ in
                    guard wheelDragStartPos != nil else { return }
                    wheelDragStartPos = nil
                    let snapped = Int(dockManager.wheelPos.rounded())
                    dockManager.wheelPos = Double(snapped)
                    if dockManager.wheelDragged {
                        dockManager.selectWheelApp(at: snapped)
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        dockManager.wheelDragged = false
                    }
                }
        )
    }

    // mac33 摩天轮支架辐条: 不要一整块背板(旧版 ultraThinMaterial
    // 整圆填充+渐变盖住桌面), 只留轮缘双环 + 辐条 + 轮毂 + 下方
    // A 字支架腿, 盘面透空。辐条角度跟座舱步进 48° 对齐, 随
    // wheelPos 一起转; 支架腿不转(在旋转组外)。
    private var disc: some View {
        let diameter = 188 * dockManager.wheelScale
        let radius = diameter / 2
        return ZStack {
            // A 字支架: 两腿自轮毂向下方两侧撑开 + 横档, 不随轮转。
            ForEach([-1.0, 1.0], id: \.self) { side in
                Capsule()
                    .fill(LinearGradient(colors: [Color.white.opacity(0.75),
                                                  Color.white.opacity(0.35)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 4, height: radius * 1.05)
                    .offset(y: radius * 0.48)
                    .rotationEffect(.degrees(side * 24))
            }
            Capsule()
                .fill(Color.white.opacity(0.4))
                .frame(width: radius * 0.86, height: 3)
                .offset(y: radius * 0.78)
            // 旋转组: 辐条 + 轮缘 + 轮毂
            ZStack {
                ForEach(0..<8, id: \.self) { i in
                    Capsule()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: 3, height: radius - 6)
                        .offset(y: -(radius - 6) / 2)
                        .rotationEffect(.degrees(Double(i) * 48))
                }
                Circle()
                    .stroke(Color.white.opacity(0.35), lineWidth: 1)
                    .padding(14)
                Circle()
                    .stroke(LinearGradient(colors: [Color.white.opacity(0.85),
                                                    Color.white.opacity(0.35)],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing),
                            lineWidth: 3)
                // 辐条外端座舱挂点小圆
                ForEach(0..<8, id: \.self) { i in
                    Circle()
                        .fill(Color.white.opacity(0.8))
                        .frame(width: 6, height: 6)
                        .offset(y: -radius + 2)
                        .rotationEffect(.degrees(Double(i) * 48))
                }
                // 盘心轮毂
                Circle()
                    .fill(RadialGradient(colors: [Color.white.opacity(0.9),
                                                  Color.white.opacity(0.3),
                                                  Color.black.opacity(0.18)],
                                         center: UnitPoint(x: 0.35, y: 0.3),
                                         startRadius: 0, endRadius: 18))
                    .frame(width: 26, height: 26)
                    .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 1))
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
            }
            .rotationEffect(.degrees((right ? 1 : -1) * dockManager.wheelPos * MultitaskDockManager.Constants.wheelStepDegrees))
        }
        .frame(width: diameter, height: diameter)
        .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
        .allowsHitTesting(false)
    }

    private func wheelAppButton(index: Int, app: DockAppModel, cx: CGFloat, cy: CGFloat) -> some View {
        let d = Double(index) - dockManager.wheelPos
        let ad = abs(d)
        let angle = (right ? 180 - d * 48 : d * 48) * Double.pi / 180
        let x = cx + CGFloat(cos(angle)) * dockManager.wheelRadius
        let y = cy + CGFloat(sin(angle)) * dockManager.wheelRadius
        let scale = max(0.72, 1.0 - ad * 0.16) // mac155 图标整体缩小
        let opacity = ad <= 1.15 ? 1.0 : max(0, 1 - (ad - 1.15) * 2.2)
        let isCurrent = Int(dockManager.wheelPos.rounded()) == index
        let isMinimized = app.view?.isHidden ?? false
        return Button {
            guard !dockManager.fanLocked, !dockManager.wheelDragged else { return }
            dockManager.selectWheelApp(at: index)
        } label: {
            ZStack {
                // mac31 摩天轮吊杆: 竖直垂着, 座舱(图标)保持正向
                VStack(spacing: 0) {
                    Circle().fill(Color.white.opacity(0.8)).frame(width: 5, height: 5)
                    Rectangle().fill(Color.white.opacity(0.55)).frame(width: 2, height: 14)
                }
                .offset(y: -26)
                WheelAppIconView(app: app)
                .frame(width: 32, height: 32) // mac155 dock图标缩小
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 1.5))
                .overlay(
                    Circle()
                        .stroke(isCurrent ? Color.white : Color.clear, lineWidth: 2)
                        .padding(-2)
                )
                // mac80 锁定外圈边框:多一层液态蓝白环,不弹窗
                .overlay(
                    // mac81 框贴合图标贴边,淡蓝满速发光仅框,图标不发光
                    Circle()
                        .stroke(dockManager.pipLockedMiddleUUID == app.appUUID
                                ? Color(red: 0.55, green: 0.80, blue: 1.0) : Color.clear, lineWidth: 2.5)
                        .padding(-0.75) // mac155 锁框无缝贴合图标边缘
                        .shadow(color: dockManager.pipLockedMiddleUUID == app.appUUID
                                ? Color(red: 0.45, green: 0.75, blue: 1.0) : Color.clear,
                                radius: 7)
                        .shadow(color: dockManager.pipLockedMiddleUUID == app.appUUID
                                ? Color(red: 0.65, green: 0.88, blue: 1.0) : Color.clear,
                                radius: 14)
                )
                .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                .saturation(isMinimized ? 0.5 : 1)
                .frame(width: 52, height: 52) // mac155 轮盘钮命中52图标仍32
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        // mac80 长按锁/解锁中间槽,普通点按照旧换入
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.55)
                .onEnded { _ in
                    guard !dockManager.fanLocked, !dockManager.wheelDragged else { return }
                    dockManager.togglePiPLockMiddle(uuid: app.appUUID)
                }
        )
        .scaleEffect(scale)
        .opacity(opacity)
        .position(x: x, y: y)
        .zIndex(Double(20 - Int((ad * 2).rounded())))
        .allowsHitTesting(ad <= 1.4)
    }

    public init() {}
}

// 应用几何标志小图（坐标对照预览 SVG / 底栏同款，LCTabView 里是 private 故此处重绘）。
private struct RailAppMarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 100, sy = rect.height / 100
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        path.move(to: pt(54, 10)); path.addLine(to: pt(87, 29))
        path.addLine(to: pt(87, 68)); path.addLine(to: pt(70, 78))
        path.addLine(to: pt(70, 45)); path.addLine(to: pt(54, 54))
        path.closeSubpath()
        path.move(to: pt(46, 90)); path.addLine(to: pt(13, 71))
        path.addLine(to: pt(13, 32)); path.addLine(to: pt(30, 22))
        path.addLine(to: pt(30, 55)); path.addLine(to: pt(46, 46))
        path.closeSubpath()
        return path
    }
}

private struct RailAppMarkIcon: View {
    var body: some View {
        ZStack {
            RailAppMarkShape()
                .fill(LinearGradient(colors: [Color(red: 0.23, green: 0.25, blue: 0.30),
                                              Color(red: 0.07, green: 0.08, blue: 0.11),
                                              Color(red: 0.02, green: 0.03, blue: 0.04)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RailAppMarkShape()
                .stroke(Color.white.opacity(0.9), lineWidth: 1.1)
            Circle()
                .fill(Color.white.opacity(0.92))
                .frame(width: 2, height: 2)
        }
        .frame(width: 22, height: 22)
        .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
    }
}

// 轮盘 App 图标：复用图标缓存与 AppInfoProvider，与旧 Dock 图标同加载路。
@available(iOS 16.0, *)
struct WheelAppIconView: View {
    let app: DockAppModel
    @State private var appIcon: UIImage?
    @AppStorage("darkModeIcon", store: LCUtils.appGroupUserDefault) var darkModeIcon = false

    var body: some View {
        Group {
            if let icon = appIcon {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Color(red: 0.20, green: 0.26, blue: 0.38)
                    Text(String(app.appName.prefix(1)))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }
            }
        }
        .onAppear { loadAppIcon() }
    }

    private func loadAppIcon() {
        let cacheKey = "\(app.appName)_\(app.appUUID)"
        if let cachedIcon = IconCacheManager.shared.getIcon(for: cacheKey) {
            appIcon = cachedIcon
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            var finalIcon: UIImage?
            if let appInfo = app.appInfo {
                finalIcon = appInfo.iconIsDarkIcon(darkModeIcon)
            } else if let foundAppInfo = AppInfoProvider.shared.findAppInfo(appName: app.appName, dataUUID: app.appUUID) {
                finalIcon = foundAppInfo.iconIsDarkIcon(darkModeIcon)
            }
            DispatchQueue.main.async {
                if let icon = finalIcon {
                    appIcon = icon
                    IconCacheManager.shared.setIcon(icon, for: cacheKey)
                }
            }
        }
    }
}

// MARK: - Collapsed Dock View
@available(iOS 16.0, *)
struct CollapsedDockView: View {
    let isHidden: Bool
    @EnvironmentObject var dockManager: MultitaskDockManager
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.blue.opacity(isHidden ? 0.4 : 0.8),
                            Color.blue.opacity(isHidden ? 0.3 : 0.6)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: dockManager.adaptiveIconSize, height: dockManager.adaptiveIconSize)
            
            Group {
                if isHidden {
                    Image(systemName: "eye.slash")
                        .foregroundColor(.white.opacity(0.8))
                        .font(.system(size: dockManager.adaptiveIconSize * 0.35, weight: .bold))
                } else {
                    Image(systemName: "chevron.up")
                        .foregroundColor(.white)
                        .font(.system(size: dockManager.adaptiveIconSize * 0.4, weight: .bold))
                }
            }
            .shadow(color: .black.opacity(0.3), radius: 1, x: 0, y: 1)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(isHidden ? 0.2 : 0.3), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 3, x: 0, y: 2)
        .scaleEffect(isHidden ? 0.9 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHidden)
        .animation(.spring(response: MultitaskDockManager.Constants.longAnimationDuration, dampingFraction: MultitaskDockManager.Constants.standardSpringDamping), value: dockManager.adaptiveIconSize)
    }
}

// MARK: - Collapse Button View
@available(iOS 16.0, *)
struct CollapseButtonView: View {
    @EnvironmentObject var dockManager: MultitaskDockManager
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)  
                .fill(Color.gray.opacity(0.8))
                .frame(width: dockManager.adaptiveIconSize, height: dockManager.adaptiveIconSize)
            
            Image(systemName: "chevron.down")
                .foregroundColor(.white)
                .font(.system(size: dockManager.adaptiveIconSize * 0.4, weight: .semibold))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)  
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .animation(.spring(response: MultitaskDockManager.Constants.longAnimationDuration, dampingFraction: MultitaskDockManager.Constants.standardSpringDamping), value: dockManager.adaptiveIconSize)
    }
}

// MARK: - Minimize All Button View
@available(iOS 16.0, *)
struct MinimizeAllButtonView: View {
    @EnvironmentObject var dockManager: MultitaskDockManager
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.8))
                .frame(width: dockManager.adaptiveIconSize, height: dockManager.adaptiveIconSize)
            
            Image(systemName: "rectangle.stack.badge.minus")
                .foregroundColor(.white)
                .font(.system(size: dockManager.adaptiveIconSize * 0.4, weight: .semibold))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Restore Button View（mac13 面板 P0：最小化后一键恢复最近客体）
@available(iOS 16.0, *)
struct RestoreButtonView: View {
    @EnvironmentObject var dockManager: MultitaskDockManager

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.8))
                .frame(width: dockManager.adaptiveIconSize, height: dockManager.adaptiveIconSize)

            Image(systemName: "rectangle.on.rectangle")
                .foregroundColor(.white)
                .font(.system(size: dockManager.adaptiveIconSize * 0.4, weight: .semibold))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Picture in Picture toggle
@available(iOS 16.0, *)
struct PiPButtonView: View {
    @EnvironmentObject var dockManager: MultitaskDockManager
    @State private var isActive = false

    var body: some View {
        // 用 Button：点击必响应，拖拽/滑动时自动取消，不会误触
        Button {
            let manager = PiPManager.shared!
            if manager.isPiP {
                manager.stopPiP()
            } else {
                manager.startAutoPiP()
            }
            isActive = manager.isPiP
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(isActive ? Color.blue.opacity(0.9) : Color.gray.opacity(0.8))
                    .frame(width: dockManager.adaptiveIconSize, height: dockManager.adaptiveIconSize)

                Image(systemName: isActive ? "pip.exit" : "pip.enter")
                    .foregroundColor(.white)
                    .font(.system(size: dockManager.adaptiveIconSize * 0.4, weight: .semibold))
            }
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LCAutoPiPStateChanged"))) { _ in
            isActive = PiPManager.shared!.isPiP
        }
    }
}

// MARK: - Icon Cache Manager
class IconCacheManager {
    static let shared = IconCacheManager()
    private var cache: [String: UIImage] = [:]
    private let cacheQueue = DispatchQueue(label: "icon.cache.queue", attributes: .concurrent)
    
    private init() {}
    
    func getIcon(for key: String) -> UIImage? {
        return cacheQueue.sync {
            return cache[key]
        }
    }
    
    func setIcon(_ icon: UIImage, for key: String) {
        cacheQueue.async(flags: .barrier) {
            self.cache[key] = icon
        }
    }
    
    func clearCache() {
        cacheQueue.async(flags: .barrier) {
            self.cache.removeAll()
        }
    }
}
// MARK: - App Icon View
@available(iOS 16.0, *)
struct AppIconView: View {
    let app: DockAppModel
    @State private var isPressed = false
    @State private var appIcon: UIImage?
    @State private var isLoading = true
    @EnvironmentObject var dockManager: MultitaskDockManager
    @AppStorage("darkModeIcon", store: LCUtils.appGroupUserDefault) var darkModeIcon = false
    
    private var iconSize: CGFloat {
        return dockManager.adaptiveIconSize
    }
    
    var body: some View {
        Group {
            if isLoading && appIcon == nil {
                LoadingIconView()
            } else if let icon = appIcon {
                IconImageView(icon: icon)
            } else {
                RoundedRectangle(cornerRadius: 16)
                .fill(Color.gray.opacity(0.3))
            }
        }
        .frame(width: iconSize, height: iconSize)
        .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 3)
        .scaleEffect(isPressed ? 1.15 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: isPressed)
        .animation(.easeInOut(duration: MultitaskDockManager.Constants.standardAnimationDuration), value: dockManager.settingsChanged)
        .onAppear {
            loadAppIcon()
        }
        .onPressGesture(
            onPress: { 
                isPressed = true
            },
            onRelease: { location in 
                isPressed = false
                let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                impactFeedback.impactOccurred()
                let _ = dockManager.bringMultitaskViewToFront(uuid: app.appUUID, from: location)
            }
        )
        .contentShape(Rectangle())
    }
    
    private func loadAppIcon() {
        let cacheKey = "\(app.appName)_\(app.appUUID)"
        
        if let cachedIcon = IconCacheManager.shared.getIcon(for: cacheKey) {
            self.appIcon = cachedIcon
            self.isLoading = false
            return
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            var finalIcon: UIImage?
            
            if let appInfo = self.app.appInfo {
                finalIcon = appInfo.iconIsDarkIcon(darkModeIcon)
            } else {
                if let foundAppInfo = AppInfoProvider.shared.findAppInfo(appName: self.app.appName, dataUUID: self.app.appUUID) {
                    finalIcon = foundAppInfo.iconIsDarkIcon(darkModeIcon)
                }
            }
            
            DispatchQueue.main.async {
                self.isLoading = false
                if let icon = finalIcon {
                    self.appIcon = icon
                    IconCacheManager.shared.setIcon(icon, for: cacheKey)
                }
            }
        }
    }
}

// MARK: - Press Gesture Helper
extension View {
    func onPressGesture(onPress: @escaping () -> Void, onRelease: @escaping (_ location: CGPoint) -> Void) -> some View {
        self.simultaneousGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .onChanged { value in
                    if value.translation == CGSize.zero {
                        onPress()
                    }
                }
                .onEnded { value in
                    onRelease(value.startLocation)
                }
        )
    }
}

// MARK: - Loading Icon View
struct LoadingIconView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.3))
            
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(1.2)
        }
    }
}
