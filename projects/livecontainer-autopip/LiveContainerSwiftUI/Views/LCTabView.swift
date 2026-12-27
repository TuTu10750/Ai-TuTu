//
//  TabView.swift
//  LiveContainerSwiftUI
//
//  Created by s s on 2024/8/21.
//

import Foundation
import SwiftUI

struct LCTabView: View {
    @State var errorShow = false
    @State var crashReportShow = false
    @State var errorInfo = ""
    
    @EnvironmentObject var sharedModel : SharedModel
    @EnvironmentObject var sceneDelegate: SceneDelegate
    @State var shouldToggleMainWindowOpen = false
    @Environment(\.scenePhase) var scenePhase
    @StateObject var downloadHelper = DownloadHelper()

    let pub = NotificationCenter.default.publisher(for: UIScene.didDisconnectNotification)
    
    // mac16 定版：去掉系统 TabBar，根页面常驻叠放（保住各自导航栈与
    // 源页的深链/加载逻辑），底部只剩悬浮 Dock 纯图标切页。
    // 「源」不再是 Dock 入口，只从设置卡片进（selectedTab == .sources
    // 时按副页处理：无 Dock、双边滑回设置）。
    @ObservedObject private var dockState = LCDockState.shared
    // 三图标平时不露：侧边滑入才呼出侧栏，点选/超时/退后台自动收回。
    @State private var sideRailRevealed = false
    @State private var sideRailOnRight = false
    @State private var sideRailHideGeneration = 0

    private var dockVisible: Bool {
        dockState.subpageDepth == 0 && !dockState.overlayOpen
            && sharedModel.selectedTab != .sources
    }

    var body: some View {
        ZStack {
            rootPage(.apps) { LCAppListView() }
            if DataManager.shared.model.multiLCStatus != 2 {
                rootPage(.tweaks) { LCTweaksView() }
                // 源页常驻但无 Dock 入口；从设置卡片切进来，双边滑返回设置。
                rootPage(.sources) {
                    // REV3 A3: 副页返回只挂边缘条带，不再全屏拖动三方抢手势。
                    LCSourcesView()
                        .overlay(LCEdgeSwipeBackStrips {
                            sharedModel.selectedTab = .settings
                        })
                }
            }
            rootPage(.settings) { LCSettingsView() }
        }
        // 三图标平时隐藏不露（无底 Dock、无常驻侧栏）：应用/模块页从
        // 左右边缘内滑呼出侧栏，点选后立刻收回，4 秒不操作自动收回。
        // 设置/源页边缘滑是返回手势，不呼出；客体开着时由轮盘侧栏
        // （MultitaskDock）接管，三图标跟在轮盘上方，同样平时不露。
        .overlay {
            if dockState.subpageDepth == 0 && !dockState.overlayOpen
                && sharedModel.selectedTab != .settings
                && sharedModel.selectedTab != .sources {
                HStack(spacing: 0) {
                    sideRailEdgeStrip(fromRight: false)
                    Spacer()
                    sideRailEdgeStrip(fromRight: true)
                }
            }
        }
        .overlay(alignment: sideRailOnRight ? .trailing : .leading) {
            if sideRailRevealed, dockState.subpageDepth == 0,
               !dockState.overlayOpen,
               sharedModel.selectedTab != .settings,
               sharedModel.selectedTab != .sources {
                LCSideRail(selectedTab: $sharedModel.selectedTab,
                           showTweaks: DataManager.shared.model.multiLCStatus != 2,
                           onSelect: { hideSideRail() })
                    .padding(sideRailOnRight ? .trailing : .leading, 6)
                    .transition(.move(edge: sideRailOnRight ? .trailing : .leading)
                        .combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.86),
                   value: sideRailRevealed)
        .onReceive(NotificationCenter.default.publisher(
            for: UIApplication.willResignActiveNotification)) { _ in
            hideSideRail()
        }
        // 三指上下只应用页生效：页签/副页变化即广播门控给 PiPManager
        // （另一路消费 LCPiPThreeFingerEnabled），设置页出现时禁用。
        .onChange(of: sharedModel.selectedTab) { _ in
            hideSideRail()
            postThreeFingerGate()
        }
        .onChange(of: dockState.subpageDepth) { _ in
            postThreeFingerGate()
        }
        .onAppear { postThreeFingerGate() }
        .downloadAlert(helper: downloadHelper)
        .environmentObject(downloadHelper)
        .alert("lc.common.error".loc, isPresented: $errorShow){
            Button("lc.common.ok".loc, action: {
            })
            Button("lc.common.copy".loc, action: {
                copyError()
            })
        } message: {
            Text(errorInfo)
        }
        .sheet(isPresented: $crashReportShow) {
            NavigationView {
                ScrollView {
                    Text(errorInfo)
                        .font(.system(size: 12).monospaced())
                        .fixedSize(horizontal: false, vertical: false)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        if #available(iOS 16.0, *) {
                            if let log = UserDefaults.lcShared().url(forKey: "LC32BitTranslationLayerLogFile") {
                                ShareLink(item: log)
                            } else {
                                ShareLink(item: errorInfo)
                            }
                        } else {
                            Button("lc.common.copy".loc) {
                                copyError()
                            }
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("lc.common.ok".loc, action: {
                            crashReportShow = false
                        })
                    }
                }
                .navigationTitle("lc.common.error".loc)
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .task {
            // mac19 启动即实例化 PiPManager，三指双向手势立刻装上 keyWindow
            // （旧版懒创建，没人碰 shared 就没手势）。
            if #available(iOS 16.0, *) { _ = PiPManager.shared }
            closeDuplicatedWindow()
            checkLastLaunchError()
            checkTeamId()
            checkAndSaveBundleId()
            checkGetTaskAllow()
            checkPrivateContainerBookmark()
        }
        .onReceive(pub) { out in
            if let scene1 = sceneDelegate.window?.windowScene, let scene2 = out.object as? UIWindowScene, scene1 == scene2 {
                if shouldToggleMainWindowOpen {
                    DataManager.shared.model.mainWindowOpened = false
                }
            }
        }
        .onOpenURL { url in
            dispatchURL(url: url)
        }
    }
    
    private func postThreeFingerGate() {
        let enabled = sharedModel.selectedTab == .apps
            && dockState.subpageDepth == 0
        NotificationCenter.default.post(
            name: Notification.Name("LCPiPThreeFingerEnabled"),
            object: nil, userInfo: ["enabled": enabled])
    }

    private func revealSideRail(fromRight: Bool) {
        sideRailOnRight = fromRight
        sideRailRevealed = true
        sideRailHideGeneration += 1
        let generation = sideRailHideGeneration
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            if generation == sideRailHideGeneration { hideSideRail() }
        }
    }

    private func hideSideRail() {
        sideRailHideGeneration += 1
        if sideRailRevealed { sideRailRevealed = false }
    }

    // 边缘呼出条带：只认横向内滑，纵向滑动不呼出、不拖动侧栏；
    // simultaneous 不抢桌面左右分页。
    private func sideRailEdgeStrip(fromRight: Bool) -> some View {
        Color.clear
            .frame(width: 20)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        guard abs(dx) > 48, abs(dx) > abs(dy) * 1.4 else { return }
                        if (fromRight && dx < 0) || (!fromRight && dx > 0) {
                            revealSideRail(fromRight: fromRight)
                        }
                    }
            )
    }

    @ViewBuilder
    private func rootPage<Content: View>(_ tab: LCTabIdentifier,
                                         @ViewBuilder content: () -> Content) -> some View {
        let isSelected = sharedModel.selectedTab == tab
        content()
            .opacity(isSelected ? 1 : 0)
            .allowsHitTesting(isSelected)
            .accessibilityHidden(!isSelected)
            .zIndex(isSelected ? 1 : 0)
    }


    func dispatchURL(url: URL) {
        repeat {
            if url.isFileURL {
                sharedModel.selectedTab = .apps
                break
            }
            if url.scheme?.lowercased() == "sidestore" {
                sharedModel.selectedTab = .apps
                break
            }
            
            guard let host = url.host?.lowercased() else {
                return
            }
            
            switch host {
            case "livecontainer-launch", "install", "open-web-page", "open-url":
                sharedModel.selectedTab = .apps
            case "certificate":
                sharedModel.selectedTab = .settings
            case "source":
                // 源已收进设置；多开第二实例没有源页，回设置根页。
                sharedModel.selectedTab = DataManager.shared.model.multiLCStatus != 2 ? .sources : .settings
            default:
                return
            }
            
        } while(false)

        sharedModel.deepLink = url
    }
    
    func closeDuplicatedWindow() {
        if let session = sceneDelegate.window?.windowScene?.session, DataManager.shared.model.mainWindowOpened {
            UIApplication.shared.requestSceneSessionDestruction(session, options: nil) { e in
                print(e)
            }
        } else {
            shouldToggleMainWindowOpen = true
        }
        DataManager.shared.model.mainWindowOpened = true
    }
    
    func checkLastLaunchError() {
        var errorStr = UserDefaults.standard.string(forKey: "error")
        
        if errorStr == nil && UserDefaults.standard.bool(forKey: "SigningInProgress") {
            errorStr = "lc.signer.crashDuringSignErr".loc
            UserDefaults.standard.removeObject(forKey: "SigningInProgress")
        }
        
        guard let errorStr else {
            return
        }
        UserDefaults.standard.removeObject(forKey: "error")
        errorInfo = errorStr
        crashReportShow = true
    }
    
    func copyError() {
        UIPasteboard.general.string = errorInfo
    }
    
    func checkTeamId() {
        if let certificateTeamId = UserDefaults.standard.string(forKey: "LCCertificateTeamId") {
            if DataManager.shared.model.multiLCStatus != 2 {
                return
            }
            
            guard let primaryLCTeamId = Bundle.main.infoDictionary?["PrimaryLiveContainerTeamId"] as? String else {
                print("Unable to find PrimaryLiveContainerTeamId")
                return
            }
            if certificateTeamId != primaryLCTeamId {
                errorInfo = "lc.settings.multiLC.teamIdMismatch".loc
                errorShow = true
                return
            }
            return
        }
        
        guard let currentTeamId = LCSharedUtils.teamIdentifier() else {
            print("Failed to determine team id.")
            return
        }
        
        if DataManager.shared.model.multiLCStatus == 2 {
            guard let primaryLCTeamId = Bundle.main.infoDictionary?["PrimaryLiveContainerTeamId"] as? String else {
                print("Unable to find PrimaryLiveContainerTeamId")
                return
            }
            if currentTeamId != primaryLCTeamId {
                errorInfo = "lc.settings.multiLC.teamIdMismatch".loc
                errorShow = true
                return
            }
        }
        UserDefaults.standard.set(currentTeamId, forKey: "LCCertificateTeamId")
    }
    
    func checkAndSaveBundleId() {
        if DataManager.shared.model.multiLCStatus == 2 {
            let scheme = UserDefaults.lcAppUrlScheme() ?? ""
            LCUtils.appGroupUserDefault.set(Bundle.main.bundleIdentifier, forKey: "LCBundleID.\(scheme)")
        }
        
        if UserDefaults.standard.bool(forKey: "LCBundleIdChecked") {
            return
        }
        
        let task = SecTaskCreateFromSelf(nil)
        guard let value = SecTaskCopyValueForEntitlement(task, "application-identifier" as CFString, nil), let appIdentifier = value.takeRetainedValue() as? String else {
            errorInfo = "Unable to determine application-identifier"
            errorShow = true
            return
        }
        
        guard let bundleId = Bundle.main.bundleIdentifier else {
            return
        }
        
        var correctBundleId = ""
        if appIdentifier.count > 11 {
            let startIndex = appIdentifier.index(appIdentifier.startIndex, offsetBy: 11)
            correctBundleId = String(appIdentifier[startIndex...])
        }
        
        if(bundleId != correctBundleId) {
            errorInfo = "lc.settings.bundleIdMismatch %@ %@".localizeWithFormat(bundleId, correctBundleId)
            errorShow = true
        }
        UserDefaults.standard.set(true, forKey: "LCBundleIdChecked")
    }
    
    func checkGetTaskAllow() {
        let task = SecTaskCreateFromSelf(nil)
        guard let value = SecTaskCopyValueForEntitlement(task, "get-task-allow" as CFString, nil), (value.takeRetainedValue() as? NSNumber)?.boolValue ?? false else {
            errorInfo = "lc.settings.notDevCert".loc
            errorShow = true
            return
        }
    }
    
    func checkPrivateContainerBookmark() {
        if sharedModel.multiLCStatus == 2 {
            return
        }
        if LCUtils.appGroupUserDefault.object(forKey: "LCLaunchExtensionPrivateDocBookmark") != nil {
            return
        }
        
        guard let bookmark = LCUtils.bookmark(for: LCPath.docPath) else {
            errorInfo = "Failed to create bookmark for Documents folder?"
            errorShow = true
            return
        }
        LCUtils.appGroupUserDefault.set(bookmark, forKey: "LCLaunchExtensionPrivateDocBookmark")
    }
}


// MARK: - 悬浮 Dock（mac16 定版）
// 纯图标、无标题、图标本身无底色：应用=黑色几何标志（浅描边+中心高光点，
// 对照预览 SVG 路径）、模块=积木线框、设置=齿轮线框。
// 选中态只给一层淡白高光垫（预览 .on 态），不做图标底砖。

/// Dock 显隐状态：副页（lcSubpage）计数 + 浮窗开关，任一成立 Dock 退场。
/// REV3 A10: overlayOpen 单写入者——private(set)，只有 recomputeOverlay
/// 合并三路输入（客体/扇形锁定/隐藏解锁）后写入，禁止各处直接赋值。
final class LCDockState: ObservableObject {
    static let shared = LCDockState()
    @Published private(set) var subpageDepth = 0
    @Published private(set) var overlayOpen = false
    private init() {}

    func recomputeOverlay(hasGuests: Bool, fanLocked: Bool,
                          hiddenUnlocked: Bool) {
        let value = hasGuests || fanLocked || hiddenUnlocked
        if overlayOpen != value { overlayOpen = value }
    }

    func enterSubpage() { subpageDepth += 1 }
    func leaveSubpage() { subpageDepth = max(0, subpageDepth - 1) }
    /// 回前台对账复位（计数卡死时 Dock 永远不回来）。
    func resetSubpageDepth() { subpageDepth = 0 }
}

/// REV3 A3: 副页双边滑返回只挂左右 24pt 边缘条带，内容区拖动
/// （列表滚动/滑杆/开关）不再被全屏 DragGesture 抢。
struct LCEdgeSwipeBackStrips: View {
    var width: CGFloat = 24
    var action: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            strip(isLeft: true)
            Spacer()
            strip(isLeft: false)
        }
    }
    private func strip(isLeft: Bool) -> some View {
        Color.clear
            .frame(width: width)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        guard abs(dx) > 48, abs(dx) > abs(dy) * 1.4 else { return }
                        if (isLeft && dx > 0) || (!isLeft && dx < 0) {
                            action()
                        }
                    }
            )
    }
}

/// 副页修饰：出现时 Dock 隐藏，双边滑返回上一页。
/// 用在各文件里能控制到的 NavigationLink 目的地外层；
/// 目的地内部再往深处 push 的页面（其他文件）不在此计数内。
struct LCSubpageModifier: ViewModifier {
    @Environment(\.presentationMode) private var presentationMode
    @State private var counted = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                if !counted {
                    counted = true
                    LCDockState.shared.enterSubpage()
                }
            }
            .onDisappear {
                if counted {
                    counted = false
                    LCDockState.shared.leaveSubpage()
                }
            }
            // REV3 A3: 返回手势只挂边缘条带，不全屏抢拖动。
            .overlay(LCEdgeSwipeBackStrips {
                presentationMode.wrappedValue.dismiss()
            })
    }
}

extension View {
    func lcSubpage() -> some View { modifier(LCSubpageModifier()) }
}

struct LCDockBar: View {
    @Binding var selectedTab: LCTabIdentifier
    var showTweaks: Bool

    var body: some View {
        HStack(spacing: 6) {
            dockButton(.apps) { LCAppMarkIcon() }
            Spacer()
            if showTweaks {
                dockButton(.tweaks) { LCModuleMarkIcon() }
                Spacer()
            }
            dockButton(.settings) { LCGearMarkIcon() }
        }
        .padding(.horizontal, 20)
        .frame(height: 70)
        .frame(maxWidth: 330)
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.30),
                                              Color.white.opacity(0.10),
                                              Color.white.opacity(0.20)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .stroke(LinearGradient(colors: [Color.white.opacity(0.65),
                                                Color.white.opacity(0.15),
                                                Color.white.opacity(0.40)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 24, y: 10)
        .padding(.horizontal, 24)
    }

    private func dockButton<Icon: View>(_ tab: LCTabIdentifier,
                                        @ViewBuilder icon: () -> Icon) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.22)) { selectedTab = tab }
        } label: {
            icon()
                .frame(width: 56, height: 56)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(selectedTab == tab ? Color.white.opacity(0.30) : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// 应用几何标志：两块互锁多边形，坐标逐字对照预览 SVG（viewBox 100）。
private struct LCAppMarkShape: Shape {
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

private struct LCAppMarkIcon: View {
    var body: some View {
        ZStack {
            LCAppMarkShape()
                .fill(LinearGradient(colors: [Color(red: 0.23, green: 0.25, blue: 0.30),
                                              Color(red: 0.07, green: 0.08, blue: 0.11),
                                              Color(red: 0.02, green: 0.03, blue: 0.04)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            LCAppMarkShape()
                .stroke(Color.white.opacity(0.9), lineWidth: 1.1)
            Circle()
                .fill(Color.white.opacity(0.92))
                .frame(width: 3, height: 3)
        }
        .frame(width: 38, height: 38)
        .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
    }
}

// 模块积木：六边形立方线框 + 顶面内线 + 中心点，对照预览 SVG。
private struct LCModuleMarkIcon: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x / 100 * w, y: y / 100 * h)
            }
            return ZStack {
                Path { path in
                    path.move(to: pt(50, 14)); path.addLine(to: pt(84, 33))
                    path.addLine(to: pt(84, 67)); path.addLine(to: pt(50, 86))
                    path.addLine(to: pt(16, 67)); path.addLine(to: pt(16, 33))
                    path.closeSubpath()
                    path.move(to: pt(16, 33)); path.addLine(to: pt(50, 52))
                    path.addLine(to: pt(84, 33))
                    path.move(to: pt(50, 52)); path.addLine(to: pt(50, 86))
                }
                .stroke(Color.white, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                Path { path in
                    path.move(to: pt(33, 23.5)); path.addLine(to: pt(50, 33))
                    path.addLine(to: pt(67, 23.5))
                }
                .stroke(Color.white.opacity(0.75), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                Circle()
                    .fill(Color.white)
                    .frame(width: 3.2, height: 3.2)
                    .position(pt(50, 33))
            }
        }
        .frame(width: 38, height: 38)
        .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
    }
}

// 设置齿轮：圆环 + 八辐条 + 中心点，对照预览 SVG，无底色。
private struct LCGearMarkIcon: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x / 100 * w, y: y / 100 * h)
            }
            return ZStack {
                Circle()
                    .stroke(Color.white, lineWidth: 2.4)
                    .frame(width: w * 0.34, height: h * 0.34)
                    .position(pt(50, 50))
                Path { path in
                    let spokes: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                        (50, 12, 50, 25), (50, 75, 50, 88),
                        (12, 50, 25, 50), (75, 50, 88, 50),
                        (23, 23, 32, 32), (68, 68, 77, 77),
                        (77, 23, 68, 32), (32, 68, 23, 77)
                    ]
                    for spoke in spokes {
                        path.move(to: pt(spoke.0, spoke.1))
                        path.addLine(to: pt(spoke.2, spoke.3))
                    }
                }
                .stroke(Color.white, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                Circle()
                    .fill(Color.white)
                    .frame(width: 4, height: 4)
                    .position(pt(50, 50))
            }
        }
        .frame(width: 38, height: 38)
        .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
    }
}

// mac19 侧栏固定区：应用/模块/设置三固定图标竖排 + 画中画显式按钮。
struct LCSideRail: View {
    @Binding var selectedTab: LCTabIdentifier
    var showTweaks: Bool
    var onSelect: () -> Void = {}
    var body: some View {
        VStack(spacing: 4) {
            railButton(.apps, system: "square.grid.2x2.fill")
            if showTweaks { railButton(.tweaks, system: "hexagon") }
            railButton(.settings, system: "gearshape")
            Divider().frame(width: 24)
            Button {
                if #available(iOS 16.0, *) {
                    if PiPManager.shared.isAutoPiPActive {
                        PiPManager.shared.stopPiP()
                    } else {
                        PiPManager.shared.startAutoPiP()
                    }
                }
                onSelect()
            } label: {
                Image(systemName: "pip.enter")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("画中画")
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.ultraThinMaterial))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .stroke(Color.white.opacity(0.45), lineWidth: 1))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
    }
    private func railButton(_ tab: LCTabIdentifier, system: String) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.22)) { selectedTab = tab }
            onSelect()
        } label: {
            Image(systemName: system)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selectedTab == tab ? Color.white.opacity(0.32) : Color.clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
