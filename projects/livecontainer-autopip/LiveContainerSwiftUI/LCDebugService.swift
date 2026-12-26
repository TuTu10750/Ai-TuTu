//
//  LCDebugService.swift
//  LiveContainerSwiftUI
//
//  局域网调试服务（mac13）：开关默认关（设置页「调试」组，key
//  LCDebugServiceEnabled，存 AppGroup suite），开才监听 8765。
//  免口令、端点直白——只给自己在局域网调试用，不用时关掉开关。
//  地址/日志/截屏/客体全部取本机当前状态：IP 运行时枚举 en0，
//  不写死任何机器的 IP/设备信息，包分享给别人显示的是他那台机器。
//  无代码执行端点。日志走 LCPiPLog 同通道进 Documents/LC-AutoPiP.log。
//
//  端点（坐标为屏幕点 pt）：
//    GET /                说明 + 本机信息
//    GET /screenshot      主窗口截图 PNG
//    GET /tap?x=&y=       合成点击（HID，照 TweakLoader/LCAutoClick.m 的路子）
//    GET /swipe?x1=&y1=&x2=&y2=  合成滑动
//    GET /tree            视图树文本
//    GET /log?lines=200   LC-AutoPiP.log 尾部
//    GET /files?path=[&depth=1&limit=500]  列目录（path 见下，缺省 Documents）
//    GET /file?path=[&offset=&max=&truncate=1&base64=1]  读文件（限大小）
//    GET /logs            列已知日志；/logs?name=LC-AutoPiP.log&lines=200 读尾部
//                         （也可 /logs?path=...&lines=200）
//    GET /sandbox         容器根目录 + 每个 Guest App 的 bundle/数据目录
//    GET /guests          运行中客体 + 已装应用列表（含隐藏）
//    GET /status          中继状态 + 运行中客体
//    GET /open?app=名字或bundleId[&multitask=0]  打开客体（隐藏的也开；
//                         默认多任务窗口，multitask=0 按 App 默认/经典模式）
//    GET /switch?app=     切到运行中客体
//    GET /home            最小化全部客体、回宿主主界面并亮 Dock
//    GET /close?app=      关客体（虚拟窗口：SIGTERM，3 秒后 SIGKILL 兜底）
//  /tap /swipe 坐标 = 宿主窗口 pt（与 /screenshot、/tree 同一坐标系）；
//  客体窗口是宿主窗口的子视图，点客体就按截图上看到的位置点。
//  path 写法（/files /file /logs）：相对路径以 Documents 为根，如
//  Data/Application/<folder>/Documents/x.log；group: 前缀 = AppGroup 里的
//  LiveContainer 目录，grouproot: = AppGroup 容器根，home: = 宿主容器根，
//  guest:<folder>/... = 该客体数据目录；也可给沙盒内绝对路径。
//  解析后（含符号链接）必须落在宿主容器/AppGroup/客体数据目录内，
//  穿越到沙盒外一律 403。只读，无写/删端点。
//

import Foundation
import UIKit
import Network
import Darwin
import Combine

final class LCDebugService: ObservableObject {
    static let shared = LCDebugService()
    static let port: UInt16 = 8765
    static let enabledKey = "LCDebugServiceEnabled"

    private var listener: NWListener?
    private var relay: NWConnection?
    private var relayBuffer = Data()
    static let relayHost = "18.180.69.110"
    static let relayPort: UInt16 = 8766

    /// 本机随机设备 ID（每台机器各的，存 AppGroup，设置页显示给助手认机器）。
    static var deviceID: String {
        let d = LCUtils.appGroupUserDefault
        if let id = d.string(forKey: "LCDebugDeviceID"), !id.isEmpty { return id }
        let id = String(format: "%08x", UInt32.random(in: 0...UInt32.max))
        d.set(id, forKey: "LCDebugDeviceID")
        return id
    }
    private let queue = DispatchQueue(label: "com.kdt.lc.debugservice")
    private var touchID: UInt32 = 1

    private init() {}

    // LCPiPLog 是 printf 式格式串，进日志前把 % 转义防路径/错误串里的 % 崩。
    private func log(_ s: String) {
        LCPiPLogString(s)
    }

    var isRunning: Bool { listener != nil }

    /// 中继连接状态（设置页直接读/观察）：已连/连接中/重连中/未连 + 远程ID。
    /// 只在主线程写（setRelayStatus 负责切），设置页和 /status 读。
    @Published private(set) var relayStatusText: String =
        "未连 · 远程ID \(LCDebugService.deviceID)"
    private var relayAttemptedOnce = false

    private func setRelayStatus(_ state: String) {
        let text = "\(state) · 远程ID \(Self.deviceID)"
        if Thread.isMainThread {
            if relayStatusText != text { relayStatusText = text }
        } else {
            DispatchQueue.main.async { [weak self] in
                guard let self, self.relayStatusText != text else { return }
                self.relayStatusText = text
            }
        }
    }

    /// 设置页显示的本机地址：本机回环 + 局域网两个都给。
    /// 手机对手机（Minis 在同一台手机的安卓模拟器里）优先试 127.0.0.1；
    /// 虚拟机 NAT 下客体的 127.0.0.1 是它自己、到不了宿主，
    /// 那就试网关地址（安卓里看默认网关，通常 10.0.2.2 一类）或下面局域网 IP。
    var displayAddress: String {
        var lines = ["本机 http://127.0.0.1:\(Self.port)"]
        if let ip = Self.localIPv4() {
            lines.append("局域网 http://\(ip):\(Self.port)")
        } else {
            lines.append("局域网 http://<本机局域网IP>:\(Self.port)（没枚举到 en0，先连 Wi-Fi）")
        }
        lines.append("远程ID \(Self.deviceID)（助手经东京中继连，不用同 Wi-Fi）")
        return lines.joined(separator: "\n")
    }

    func startIfEnabled() {
        if LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey) {
            start()
        }
    }

    func start() {
        queue.async { [weak self] in
            guard let self, self.listener == nil else { return }
            do {
                let params = NWParameters.tcp
                params.allowLocalEndpointReuse = true
                params.includePeerToPeer = false
                // 不设 requiredInterface/localEndpoint：NWListener 默认绑所有接口
                // （含 127.0.0.1 回环 + en0 局域网），手机对手机本机直连才通。
                let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: Self.port)!)
                listener.newConnectionHandler = { [weak self] conn in
                    self?.handle(conn)
                }
                listener.stateUpdateHandler = { state in
                    switch state {
                    case .ready:
                        self.log("debug service listening port \(Self.port)")
                    case .failed(let err):
                        self.log("debug service failed \(err.localizedDescription)")
                    default:
                        break
                    }
                }
                self.listener = listener
                listener.start(queue: self.queue)
                self.startRelay()
            } catch {
                self.log("debug service start error \(error.localizedDescription)")
            }
        }
    }

    func stop() {
        queue.async { [weak self] in
            self?.listener?.cancel()
            self?.listener = nil
            self?.relay?.cancel()
            self?.relay = nil
            self?.relayAttemptedOnce = false
            self?.setRelayStatus("未连")
            self?.log("debug service stopped")
        }
    }

    // MARK: - 本机 IP（en0 优先，运行时枚举不写死）

    static func localIPv4() -> String? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        var fallback: String?
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let cur = ptr {
            defer { ptr = cur.pointee.ifa_next }
            guard let addr = cur.pointee.ifa_addr, addr.pointee.sa_family == sa_family_t(AF_INET) else { continue }
            let name = String(cString: cur.pointee.ifa_name)
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let ok = getnameinfo(addr, socklen_t(addr.pointee.sa_len),
                                 &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
            guard ok == 0 else { continue }
            let ip = String(cString: host)
            if name == "en0" { return ip }
            if name.hasPrefix("en"), fallback == nil { fallback = ip }
        }
        return fallback
    }

    // MARK: - HTTP

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        conn.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, _, _ in
            guard let self else { conn.cancel(); return }
            let raw = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            let firstLine = raw.components(separatedBy: "\r\n").first ?? ""
            let parts = firstLine.split(separator: " ")
            guard parts.count >= 2 else {
                self.respond(conn, status: 400, type: "text/plain; charset=utf-8", body: Data("bad request\n".utf8))
                return
            }
            let method = String(parts[0])
            let target = String(parts[1])
            guard method == "GET" else {
                self.respond(conn, status: 405, type: "text/plain; charset=utf-8", body: Data("only GET\n".utf8))
                return
            }
            self.route(conn, target: target)
        }
    }

    private static func reasonPhrase(_ status: Int) -> String {
        [200: "OK", 202: "Accepted", 400: "Bad Request", 403: "Forbidden",
         404: "Not Found", 405: "Method Not Allowed", 413: "Payload Too Large",
         500: "Internal Server Error", 501: "Not Implemented"][status] ?? "OK"
    }

    private func respond(_ conn: NWConnection, status: Int, type: String, body: Data) {
        let reason = Self.reasonPhrase(status)
        var head = "HTTP/1.1 \(status) \(reason)\r\n"
        head += "Content-Type: \(type)\r\n"
        head += "Content-Length: \(body.count)\r\n"
        head += "Connection: close\r\n\r\n"
        var out = Data(head.utf8)
        out.append(body)
        conn.send(content: out, completion: .contentProcessed { _ in conn.cancel() })
    }

    private func text(_ conn: NWConnection, _ status: Int, _ s: String) {
        respond(conn, status: status, type: "text/plain; charset=utf-8", body: Data(s.utf8))
    }

    private func route(_ conn: NWConnection, target: String) {
        let (status, type, body) = routeData(target: target)
        respond(conn, status: status, type: type, body: body)
    }

    private func routeData(target: String) -> (Int, String, Data) {
        let comps = URLComponents(string: target)
        let path = comps?.path ?? target
        var query: [String: String] = [:]
        for item in comps?.queryItems ?? [] { query[item.name] = item.value ?? "" }
        log("debug GET \(path)")
        func t(_ status: Int, _ s: String) -> (Int, String, Data) {
            (status, "text/plain; charset=utf-8", Data(s.utf8))
        }
        switch path {
        case "/", "/help":
            return t(200, helpText())
        case "/screenshot":
            return screenshotResult(method: query["method"],
                                    debug: query["debug"] == "1")
        case "/tap":
            guard let x = query["x"].flatMap(Double.init),
                  let y = query["y"].flatMap(Double.init) else {
                return t(400, "usage: /tap?x=100&y=200 (pt)\n")
            }
            let (ok, msg) = tap(at: CGPoint(x: x, y: y))
            return t(ok ? 200 : 500, msg + "\n")
        case "/swipe":
            guard let x1 = query["x1"].flatMap(Double.init),
                  let y1 = query["y1"].flatMap(Double.init),
                  let x2 = query["x2"].flatMap(Double.init),
                  let y2 = query["y2"].flatMap(Double.init) else {
                return t(400, "usage: /swipe?x1=100&y1=600&x2=100&y2=200 (pt)\n")
            }
            let (ok, msg) = swipe(from: CGPoint(x: x1, y: y1), to: CGPoint(x: x2, y: y2))
            return t(ok ? 200 : 500, msg + "\n")
        case "/tree":
            return t(200, viewTreeText())
        case "/log":
            let lines = query["lines"].flatMap(Int.init) ?? 200
            if let tail = logTail(lines: max(1, min(lines, 2000))) { return t(200, tail) }
            return t(404, "LC-AutoPiP.log not found yet\n")
        case "/files":
            return filesResult(path: query["path"],
                               depth: query["depth"].flatMap(Int.init) ?? 1,
                               limit: query["limit"].flatMap(Int.init) ?? 500)
        case "/file":
            return fileResult(path: query["path"],
                              offset: query["offset"].flatMap(Int64.init) ?? 0,
                              maxBytes: query["max"].flatMap(Int64.init),
                              truncate: query["truncate"] == "1",
                              base64: query["base64"] == "1")
        case "/logs":
            return logsResult(name: query["name"], path: query["path"],
                              lines: query["lines"].flatMap(Int.init) ?? 200)
        case "/sandbox":
            return t(200, sandboxText())
        case "/guests":
            return t(200, guestsText())
        case "/status":
            return t(200, statusText())
        case "/open":
            guard let app = query["app"], !app.isEmpty else {
                return t(400, "usage: /open?app=<name or bundleId>[&multitask=0]\n")
            }
            let (status, msg) = openApp(query: app, multitaskParam: query["multitask"])
            return t(status, msg + "\n")
        case "/switch":
            guard let app = query["app"], !app.isEmpty else {
                return t(400, "usage: /switch?app=<name or bundleId>\n")
            }
            let (status, msg) = switchApp(query: app)
            return t(status, msg + "\n")
        case "/home":
            let (status, msg) = goHome()
            return t(status, msg + "\n")
        case "/close":
            guard let app = query["app"], !app.isEmpty else {
                return t(400, "usage: /close?app=<name or bundleId>\n")
            }
            let (status, msg) = closeApp(query: app)
            return t(status, msg + "\n")
        default:
            return t(404, "unknown endpoint \(path)\ntry /\n")
        }
    }

    // MARK: - 远程中继（助手不在局域网：本机主动外连东京机，助手经服务器转发命令）

    private func startRelay() {
        guard relay == nil else { return }
        setRelayStatus(relayAttemptedOnce ? "重连中" : "连接中")
        relayAttemptedOnce = true
        let conn = NWConnection(host: NWEndpoint.Host(Self.relayHost),
                                port: NWEndpoint.Port(rawValue: Self.relayPort)!,
                                using: .tcp)
        relay = conn
        relayBuffer = Data()
        conn.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.setRelayStatus("已连")
                self.log("debug relay connected id=\(Self.deviceID)")
                conn.send(content: Data("HELLO \(Self.deviceID)\n".utf8),
                          completion: .contentProcessed { _ in })
                self.relayReceive(conn)
            case .waiting:
                self.setRelayStatus("重连中")
            case .failed, .cancelled:
                if self.relay === conn { self.relay = nil }
                // stop() 主动取消也会走到这里：开关关/监听没了就不报重连中，
                // 状态保持 stop() 写的「未连」。
                if self.listener != nil,
                   LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey) {
                    self.setRelayStatus("重连中")
                }
                self.scheduleRelayReconnect()
            default:
                break
            }
        }
        conn.start(queue: queue)
    }

    private func scheduleRelayReconnect() {
        if listener != nil,
           LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey) {
            setRelayStatus("重连中")
        }
        queue.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self,
                  LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey),
                  self.listener != nil else { return }
            self.startRelay()
        }
    }

    private func relayReceive(_ conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                self.relayBuffer.append(data)
                self.drainRelayRequests(conn)
            }
            if isComplete || error != nil {
                conn.cancel()
                if self.relay === conn { self.relay = nil }
                self.scheduleRelayReconnect()
                return
            }
            self.relayReceive(conn)
        }
    }

    private func drainRelayRequests(_ conn: NWConnection) {
        let sep = Data("\r\n\r\n".utf8)
        while let range = relayBuffer.range(of: sep) {
            let head = relayBuffer.subdata(in: 0..<range.upperBound)
            relayBuffer.removeSubrange(0..<range.upperBound)
            let raw = String(data: head, encoding: .utf8) ?? ""
            let parts = (raw.components(separatedBy: "\r\n").first ?? "").split(separator: " ")
            guard parts.count >= 2, String(parts[0]) == "GET" else { continue }
            let (status, type, body) = routeData(target: String(parts[1]))
            let reason = Self.reasonPhrase(status)
            var out = Data("HTTP/1.1 \(status) \(reason)\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nConnection: keep-alive\r\n\r\n".utf8)
            out.append(body)
            conn.send(content: out, completion: .contentProcessed { _ in })
        }
    }

    private func helpText() -> String {
        let dev = UIDevice.current
        return """
        LiveContainer debug service
        address:
        \(displayAddress)
        same-phone (Minis in Android VM): try 127.0.0.1 first; under VM NAT
        guest 127.0.0.1 is itself, then try the VM gateway IP (e.g. 10.0.2.2)
        or the LAN address above, same port \(Self.port).
        device: \(dev.name) / \(dev.model) / iOS \(dev.systemVersion)
        relay: \(relayStatusText)
        endpoints:
          GET /screenshot[?method=draw|draw0|snapshot|layer][&debug=1]
              multi-method capture, blank/white frames are detected and
              the next method is tried; debug=1 returns per-method scores
              as text instead of PNG.
          GET /tap?x=&y=
          GET /swipe?x1=&y1=&x2=&y2=
          GET /tree
          GET /log?lines=200
          GET /files[?path=<path>&depth=1..3&limit=500]
              list a directory (default Documents). path: relative to
              Documents (e.g. Data/Application/<folder>/Documents), or
              group:<rel> (AppGroup LiveContainer dir), grouproot:<rel>,
              home:<rel>, guest:<folder>/<rel>, or an absolute path
              inside the sandbox. Escaping the sandbox (incl. symlinks)
              is 403. Read-only.
          GET /file?path=<path>[&offset=0&max=1048576&truncate=1&base64=1]
              read a file, raw bytes. Default max 1MiB, hard cap 2MiB;
              bigger files are 413 unless you slice with offset/max or
              pass truncate=1.
          GET /logs[?name=<log file name>|path=<path>&lines=200]
              no params: list known logs (host LC-AutoPiP.log, AppGroup
              guest-probe.log, each guest's Documents/*.log, ...).
              With name/path: tail of that log (max 2000 lines / 1MiB).
          GET /sandbox
              container roots + every guest app's bundle and data
              directories, with ready-to-use /files?path= values.
          GET /guests
          GET /status
          GET /open?app=<name or bundleId>[&multitask=0]
              open guest app (hidden apps included); default multitask
              window so this service stays alive, multitask=0 uses the
              app default / classic mode. Async: 202, then poll /status,
              launch errors land in /log.
          GET /switch?app=<name or bundleId>   bring running guest to front
          GET /home                            minimize guests, back to host
          GET /close?app=<name or bundleId>    terminate guest (virtual window)
        coordinates are host-window points (pt), same space as /screenshot
        and /tree; guest windows are subviews of the host window, so tap a
        guest at the position you see in the screenshot.

        """
    }

    // MARK: - 主线程取本机当前状态

    private func onMain<T>(_ work: @escaping () -> T) -> T {
        if Thread.isMainThread { return work() }
        return DispatchQueue.main.sync { work() }
    }

    private func mainWindow() -> UIWindow? {
        onMain {
            let scenes = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
            let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
            return scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
        }
    }

    // MARK: - 截图（多路兜底 + 白帧检测）
    //
    // 白屏常见成因：afterScreenUpdates:false 时画面还没上屏；客体是远程
    // layer（多任务虚拟窗口），drawHierarchy 画不到、只剩宿主白底；
    // 客体在另一个 window 里，只截 key window 截不到。所以四路依次试：
    // drawHierarchy(true) → snapshotView(true) → layer.render →
    // drawHierarchy(false)，每路把当前 scene 的全部可见 window 按
    // windowLevel 合成到一张图，缩采样测白/黑占比与颜色数，判白帧就
    // 换下一路；全白也返回质量最高的一张（真白页不误报失败），
    // 各路分数进日志，?debug=1 直接回文本分数方便远程定层。

    private struct ShotScore {
        var whiteRatio: Double
        var blackRatio: Double
        var distinctColors: Int
        var stdDev: Double
        var isBlank: Bool {
            whiteRatio > 0.98 || blackRatio > 0.98
                || (distinctColors <= 2 && stdDev < 2)
        }
        var quality: Double {
            (1 - whiteRatio - blackRatio) * 1000
                + Double(min(distinctColors, 512)) + stdDev
        }
        var text: String {
            String(format: "white=%.3f black=%.3f colors=%d std=%.1f blank=%@",
                   whiteRatio, blackRatio, distinctColors, stdDev,
                   isBlank ? "yes" : "no")
        }
    }

    private func scoreImage(_ image: UIImage) -> ShotScore? {
        guard let cg = image.cgImage, cg.width > 0, cg.height > 0 else { return nil }
        let w = 64
        let h = max(1, min(64, 64 * cg.height / cg.width))
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &pixels, width: w, height: h,
                                  bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var white = 0, black = 0
        var colors = Set<UInt32>()
        var sum = 0.0, sumSq = 0.0
        let n = w * h
        for i in 0..<n {
            let r = pixels[i * 4], g = pixels[i * 4 + 1], b = pixels[i * 4 + 2]
            if r > 245, g > 245, b > 245 { white += 1 }
            if r < 10, g < 10, b < 10 { black += 1 }
            colors.insert((UInt32(r >> 4) << 8) | (UInt32(g >> 4) << 4) | UInt32(b >> 4))
            let lum = 0.2126 * Double(r) + 0.7152 * Double(g) + 0.0722 * Double(b)
            sum += lum
            sumSq += lum * lum
        }
        let mean = sum / Double(n)
        let variance = max(0, sumSq / Double(n) - mean * mean)
        return ShotScore(whiteRatio: Double(white) / Double(n),
                         blackRatio: Double(black) / Double(n),
                         distinctColors: colors.count,
                         stdDev: variance.squareRoot())
    }

    private func screenshotResult(method: String?, debug: Bool) -> (Int, String, Data) {
        let allMethods = ["draw", "snapshot", "layer", "draw0"]
        let methods: [String]
        if let method, !method.isEmpty {
            guard allMethods.contains(method) else {
                return (400, "text/plain; charset=utf-8",
                        Data("usage: /screenshot?method=draw|snapshot|layer|draw0[&debug=1]\n".utf8))
            }
            methods = [method]
        } else {
            methods = allMethods
        }
        let result: (png: Data?, report: String) = onMain {
            let scenes = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
            let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
            guard let scene else { return (nil, "no window scene") }
            let windows = scene.windows
                .filter { !$0.isHidden && $0.alpha > 0.01
                    && $0.bounds.width > 0 && $0.bounds.height > 0 }
                .sorted { $0.windowLevel.rawValue < $1.windowLevel.rawValue }
            guard let main = windows.first(where: { $0.isKeyWindow }) ?? windows.first
            else { return (nil, "no visible window") }
            var report = "windows=\(windows.count) canvas="
                + "\(Int(main.bounds.width))x\(Int(main.bounds.height))pt\n"
            for (i, win) in windows.enumerated() {
                let f = win.frame
                report += "  window[\(i)] \(type(of: win)) "
                    + "frame=(\(Int(f.origin.x)),\(Int(f.origin.y)),"
                    + "\(Int(f.size.width))x\(Int(f.size.height))) "
                    + "level=\(win.windowLevel.rawValue) key=\(win.isKeyWindow)\n"
            }
            let format = UIGraphicsImageRendererFormat()
            format.scale = main.screen.scale
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(bounds: main.bounds, format: format)
            var best: (png: Data, score: ShotScore, method: String)?
            for m in methods {
                let image = renderer.image { rctx in
                    (main.backgroundColor ?? .systemBackground).setFill()
                    rctx.fill(main.bounds)
                    for win in windows {
                        rctx.cgContext.saveGState()
                        rctx.cgContext.translateBy(
                            x: win.frame.origin.x - main.frame.origin.x,
                            y: win.frame.origin.y - main.frame.origin.y)
                        switch m {
                        case "draw":
                            win.drawHierarchy(in: win.bounds, afterScreenUpdates: true)
                        case "draw0":
                            win.drawHierarchy(in: win.bounds, afterScreenUpdates: false)
                        case "snapshot":
                            if let snap = win.snapshotView(afterScreenUpdates: true) {
                                snap.drawHierarchy(in: snap.bounds,
                                                   afterScreenUpdates: false)
                            } else {
                                win.drawHierarchy(in: win.bounds,
                                                  afterScreenUpdates: true)
                            }
                        default: // layer
                            win.layer.render(in: rctx.cgContext)
                        }
                        rctx.cgContext.restoreGState()
                    }
                }
                guard let png = image.pngData(), let score = self.scoreImage(image)
                else {
                    report += "method=\(m) failed to render\n"
                    continue
                }
                report += "method=\(m) bytes=\(png.count) \(score.text)\n"
                if best == nil || score.quality > best!.score.quality {
                    best = (png, score, m)
                }
                if !score.isBlank { break }
            }
            guard let best else { return (nil, report) }
            report += "chosen=\(best.method) blank=\(best.score.isBlank)\n"
            return (best.png, report)
        }
        log("debug /screenshot " + result.report
            .components(separatedBy: "\n").filter { !$0.isEmpty }
            .joined(separator: " | "))
        if debug {
            return (result.png == nil ? 500 : 200,
                    "text/plain; charset=utf-8", Data(result.report.utf8))
        }
        if let png = result.png { return (200, "image/png", png) }
        return (500, "text/plain; charset=utf-8",
                Data("screenshot failed: \(result.report)\n".utf8))
    }

    private func viewTreeText() -> String {
        guard let window = mainWindow() else { return "no window\n" }
        return onMain {
            var lines: [String] = []
            func walk(_ view: UIView, _ depth: Int) {
                if lines.count >= 2000 || depth > 14 { return }
                let f = view.frame
                var line = String(repeating: "  ", count: depth)
                line += "\(type(of: view)) frame=(\(Int(f.origin.x)),\(Int(f.origin.y)),\(Int(f.size.width))x\(Int(f.size.height)))"
                if view.isHidden { line += " hidden" }
                if view.alpha < 0.99 { line += " alpha=\(String(format: "%.2f", view.alpha))" }
                if let label = view as? UILabel, let t = label.text, !t.isEmpty {
                    line += " text=\"\(t.prefix(40))\""
                }
                if let button = view as? UIButton, let t = button.currentTitle, !t.isEmpty {
                    line += " title=\"\(t.prefix(40))\""
                }
                if let aid = view.accessibilityIdentifier, !aid.isEmpty {
                    line += " id=\(aid)"
                }
                lines.append(line)
                for sub in view.subviews { walk(sub, depth + 1) }
            }
            walk(window, 0)
            lines.append("远程ID \(Self.deviceID)（助手经东京中继连，不用同 Wi-Fi）")
        return lines.joined(separator: "\n") + "\n"
        }
    }

    private func logTail(lines: Int) -> String? {
        let docs = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        let path = (docs as NSString).appendingPathComponent("LC-AutoPiP.log")
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else { return nil }
        let all = content.components(separatedBy: "\n")
        return all.suffix(lines).joined(separator: "\n")
    }

    private func guestsText() -> String {
        onMain {
            var out = "running guests (dock):\n"
            if #available(iOS 16.0, *) {
                let dockApps = MultitaskDockManager.shared.apps
                if dockApps.isEmpty { out += "  (none)\n" }
                for app in dockApps {
                    out += "  \(app.appName) uuid=\(app.appUUID)\n"
                }
            } else {
                out += "  (dock needs iOS 16+)\n"
            }
            out += "multitask containers order:\n"
            let containers = MultitaskManager.orderedContainers()
            out += containers.isEmpty ? "  (none)\n" : containers.map { "  \($0)\n" }.joined()
            out += "installed apps:\n"
            for model in DataManager.shared.model.apps {
                out += "  \(model.displayName) \(model.appInfo.bundleIdentifier() ?? "?")\n"
            }
            let hidden = DataManager.shared.model.hiddenApps
            if !hidden.isEmpty {
                out += "hidden apps (still openable via /open):\n"
                for model in hidden {
                    out += "  \(model.displayName) \(model.appInfo.bundleIdentifier() ?? "?")\n"
                }
            }
            return out
        }
    }

    // MARK: - 沙盒文件（/files /file /logs /sandbox，只读）
    //
    // 数据目录结构（查 Shared.swift / LCContainer.swift）：私有客体在
    // Documents/Data/Application/<folder>，共享客体在 AppGroup 的
    // LiveContainer/Data/Application/<folder>，folder 即容器 folderName；
    // 客体 home 就是该目录（Documents/Library/tmp 在其下）。少数容器
    // 用书签指到外部目录（resolvedContainerURL），按客体数据目录放行。
    // 模型快照在主线程取，文件 IO 在调试队列做，不挡窗口/主线程。

    private struct ContainerSnapshot {
        var folderName: String
        var name: String
        var isShared: Bool
        var isDefault: Bool
        var isSelected: Bool
        var isBookmark: Bool
        var url: URL
    }

    private struct GuestSnapshot {
        var name: String
        var bundleID: String
        var hidden: Bool
        var shared: Bool
        var relativeBundlePath: String?
        var bundlePath: String?
        var containers: [ContainerSnapshot]
    }

    private func guestSnapshots() -> (guests: [GuestSnapshot], running: Set<String>) {
        onMain {
            var running = Set(MultitaskManager.orderedContainers())
            if #available(iOS 16.0, *) {
                for app in MultitaskDockManager.shared.apps { running.insert(app.appUUID) }
            }
            func snap(_ model: LCAppModel, hidden: Bool) -> GuestSnapshot {
                GuestSnapshot(
                    name: model.displayName,
                    bundleID: model.appInfo.bundleIdentifier() ?? "?",
                    hidden: hidden,
                    shared: model.uiIsShared,
                    relativeBundlePath: model.appInfo.relativeBundlePath,
                    bundlePath: model.appInfo.bundlePath(),
                    containers: model.uiContainers.map { c in
                        ContainerSnapshot(
                            folderName: c.folderName,
                            name: c.name,
                            isShared: c.isShared,
                            isDefault: c.folderName == model.uiDefaultDataFolder,
                            isSelected: c.folderName == model.uiSelectedContainer?.folderName,
                            isBookmark: c.resolvedContainerURL != nil,
                            url: c.containerURL)
                    })
            }
            let guests = DataManager.shared.model.apps.map { snap($0, hidden: false) }
                + DataManager.shared.model.hiddenApps.map { snap($0, hidden: true) }
            return (guests, running)
        }
    }

    private var homeURL: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true) }
    private var groupRootURL: URL? { LCSharedUtils.appGroupPath() }

    /// 规范化：先词法标准化，再把已存在的最长前缀解符号链接后拼回剩余
    /// 部分——目标不存在时也能挡住「链接目录 + 新文件名」式穿越。
    private func canonicalURL(_ url: URL) -> URL {
        let std = url.standardizedFileURL
        var existing = std
        var rest: [String] = []
        while !FileManager.default.fileExists(atPath: existing.path),
              existing.path != "/" {
            rest.insert(existing.lastPathComponent, at: 0)
            existing = existing.deletingLastPathComponent()
        }
        var resolved = existing.resolvingSymlinksInPath().standardizedFileURL
        for comp in rest { resolved.appendPathComponent(comp) }
        return resolved.standardizedFileURL
    }

    private func isUnder(_ url: URL, _ root: URL) -> Bool {
        let u = url.pathComponents
        let r = root.pathComponents
        return u.count >= r.count && Array(u.prefix(r.count)) == r
    }

    /// 允许的根：宿主容器、AppGroup 容器、每个客体数据目录（书签外部
    /// 目录靠这一条）。全部规范化后去重。
    private func allowedRoots(guests: [GuestSnapshot]) -> [URL] {
        var roots = [canonicalURL(homeURL)]
        if let group = groupRootURL { roots.append(canonicalURL(group)) }
        for guest in guests {
            for c in guest.containers { roots.append(canonicalURL(c.url)) }
        }
        var seen = Set<String>()
        return roots.filter { seen.insert($0.path).inserted }
    }

    /// path 参数 → 沙盒内 URL。返回 (url, nil) 或 (nil, (状态码, 说明))。
    private func resolveSandboxPath(_ raw: String?,
                                    guests: [GuestSnapshot])
        -> (URL?, (Int, String)?) {
        let path = (raw ?? "").trimmingCharacters(in: .whitespaces)
        if path.contains("\0") { return (nil, (400, "path contains NUL")) }
        let candidate: URL
        if path.isEmpty || path == "." || path == "/" {
            candidate = LCPath.docPath
        } else if path.hasPrefix("guest:") {
            let rest = String(path.dropFirst("guest:".count))
            let folder = rest.split(separator: "/", maxSplits: 1).first.map(String.init) ?? ""
            guard let container = guests.flatMap({ $0.containers })
                .first(where: { $0.folderName == folder }) else {
                return (nil, (404, "no guest container folder '\(folder)' (see /sandbox)"))
            }
            let tail = rest.dropFirst(folder.count).drop(while: { $0 == "/" })
            candidate = tail.isEmpty ? container.url
                : container.url.appendingPathComponent(String(tail))
        } else if let colon = path.firstIndex(of: ":"),
                  ["doc", "docs", "group", "grouproot", "home", "tmp", "library"]
                    .contains(String(path[..<colon]).lowercased()) {
            let key = String(path[..<colon]).lowercased()
            let tail = path[path.index(after: colon)...].drop(while: { $0 == "/" })
            let base: URL
            switch key {
            case "doc", "docs": base = LCPath.docPath
            case "group": base = LCPath.lcGroupDocPath
            case "grouproot":
                guard let group = groupRootURL else {
                    return (nil, (404, "no app group container on this install"))
                }
                base = group
            case "tmp": base = homeURL.appendingPathComponent("tmp")
            case "library": base = homeURL.appendingPathComponent("Library")
            default: base = homeURL
            }
            candidate = tail.isEmpty ? base
                : base.appendingPathComponent(String(tail))
        } else if path == "~" || path.hasPrefix("~/") {
            let tail = path.dropFirst(path == "~" ? 1 : 2)
            candidate = tail.isEmpty ? homeURL
                : homeURL.appendingPathComponent(String(tail))
        } else if path.hasPrefix("/") {
            candidate = URL(fileURLWithPath: path)
        } else {
            candidate = LCPath.docPath.appendingPathComponent(path)
        }
        let resolved = canonicalURL(candidate)
        guard allowedRoots(guests: guests).contains(where: { isUnder(resolved, $0) })
        else {
            return (nil, (403, "path escapes sandbox: \(path)\n"
                + "allowed: host container, app group, guest data dirs (see /sandbox)"))
        }
        return (resolved, nil)
    }

    /// 给人复制的 path= 写法：优先 Documents 相对，其次 group:/home:/grouproot:，
    /// 都套不上（书签外部目录）就给绝对路径。
    private func aliasPath(for url: URL) -> String {
        let target = canonicalURL(url)
        let bases: [(URL, String)] = [
            (LCPath.docPath, ""),
            (LCPath.lcGroupDocPath, "group:"),
            (homeURL, "home:"),
            (groupRootURL ?? homeURL, "grouproot:"),
        ]
        for (base, prefix) in bases {
            let root = canonicalURL(base)
            guard isUnder(target, root) else { continue }
            let rel = target.pathComponents.dropFirst(root.pathComponents.count)
                .joined(separator: "/")
            if prefix.isEmpty && rel.isEmpty { return "." }
            return prefix + rel
        }
        return target.path
    }

    private func encodedQueryValue(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~/:")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }

    private func isoDate(_ date: Date?) -> String {
        guard let date else { return "-" }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: date)
    }

    private func entryInfo(_ url: URL)
        -> (isDir: Bool, isLink: Bool, size: Int64, modified: Date?) {
        let values = try? url.resourceValues(forKeys: [
            .isDirectoryKey, .isSymbolicLinkKey, .fileSizeKey,
            .contentModificationDateKey])
        return (values?.isDirectory ?? false,
                values?.isSymbolicLink ?? false,
                Int64(values?.fileSize ?? 0),
                values?.contentModificationDate)
    }

    private func filesResult(path: String?, depth: Int, limit: Int)
        -> (Int, String, Data) {
        func t(_ status: Int, _ s: String) -> (Int, String, Data) {
            (status, "text/plain; charset=utf-8", Data(s.utf8))
        }
        let (guests, _) = guestSnapshots()
        let (url, error) = resolveSandboxPath(path, guests: guests)
        if let error { return t(error.0, error.1 + "\n") }
        guard let url else { return t(500, "path resolution failed\n") }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        else { return t(404, "not found: \(url.path)\n") }
        guard isDir.boolValue else {
            return t(400, "not a directory: \(url.path)\n"
                + "read it with /file?path=\(encodedQueryValue(aliasPath(for: url)))\n")
        }
        let maxDepth = max(1, min(depth, 3))
        let maxEntries = max(1, min(limit, 2000))
        var lines = ["dir: \(url.path)",
                     "path=\(aliasPath(for: url)) depth=\(maxDepth) limit=\(maxEntries)"]
        var count = 0
        var truncated = false
        func walk(_ dir: URL, _ level: Int, _ prefix: String) {
            guard !truncated else { return }
            let entries = (try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey,
                                             .fileSizeKey, .contentModificationDateKey],
                options: [])) ?? []
            let sorted = entries
                .map { (url: $0, info: entryInfo($0)) }
                .sorted {
                    if $0.info.isDir != $1.info.isDir { return $0.info.isDir }
                    return $0.url.lastPathComponent
                        .localizedStandardCompare($1.url.lastPathComponent)
                        == .orderedAscending
                }
            for (entry, info) in sorted {
                if count >= maxEntries { truncated = true; return }
                count += 1
                let kind = info.isLink ? "l" : (info.isDir ? "d" : "f")
                let size = info.isDir ? "-" : "\(info.size)"
                var line = "\(kind) \(size) \(isoDate(info.modified)) "
                    + String(repeating: "  ", count: level - 1)
                    + prefix + entry.lastPathComponent + (info.isDir ? "/" : "")
                if info.isLink,
                   let dest = try? FileManager.default
                       .destinationOfSymbolicLink(atPath: entry.path) {
                    line += " -> \(dest)"
                }
                lines.append(line)
                if info.isDir && !info.isLink && level < maxDepth {
                    walk(entry, level + 1, prefix + entry.lastPathComponent + "/")
                }
            }
        }
        walk(url, 1, "")
        lines.append("entries=\(count)\(truncated ? " truncated (raise limit, max 2000)" : "")")
        return t(200, lines.joined(separator: "\n") + "\n")
    }

    private func fileResult(path: String?, offset: Int64, maxBytes: Int64?,
                            truncate: Bool, base64: Bool) -> (Int, String, Data) {
        func t(_ status: Int, _ s: String) -> (Int, String, Data) {
            (status, "text/plain; charset=utf-8", Data(s.utf8))
        }
        guard let path, !path.isEmpty else {
            return t(400, "usage: /file?path=<path>[&offset=0&max=1048576"
                + "&truncate=1&base64=1] (paths: see /sandbox)\n")
        }
        let (guests, _) = guestSnapshots()
        let (url, error) = resolveSandboxPath(path, guests: guests)
        if let error { return t(error.0, error.1 + "\n") }
        guard let url else { return t(500, "path resolution failed\n") }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        else { return t(404, "not found: \(url.path)\n") }
        guard !isDir.boolValue else {
            return t(400, "is a directory: \(url.path)\n"
                + "list it with /files?path=\(encodedQueryValue(aliasPath(for: url)))\n")
        }
        let size = entryInfo(url).size
        let cap: Int64 = 2 * 1024 * 1024
        let limit = max(1, min(maxBytes ?? 1024 * 1024, cap))
        guard offset >= 0 else { return t(400, "offset must be >= 0\n") }
        if size > 0 && offset >= size {
            return t(400, "offset \(offset) beyond end of file (size=\(size))\n")
        }
        let available = size - offset
        if available > limit && !truncate {
            return t(413, "file too large: size=\(size) offset=\(offset) "
                + "max=\(limit) (hard cap \(cap))\n"
                + "slice it: /file?path=\(encodedQueryValue(aliasPath(for: url)))"
                + "&offset=\(offset)&max=\(limit)&truncate=1\n"
                + "or read the tail of a log with /logs?path=...&lines=200\n")
        }
        let toRead = Int(min(available, limit))
        guard let handle = try? FileHandle(forReadingFrom: url) else {
            return t(500, "cannot open: \(url.path)\n")
        }
        defer { try? handle.close() }
        do {
            try handle.seek(toOffset: UInt64(offset))
            let data = try handle.read(upToCount: toRead) ?? Data()
            if base64 {
                return t(200, data.base64EncodedString() + "\n")
            }
            let ext = url.pathExtension.lowercased()
            let types = ["txt": "text/plain; charset=utf-8",
                         "log": "text/plain; charset=utf-8",
                         "json": "application/json",
                         "plist": "application/x-plist",
                         "xml": "application/xml",
                         "png": "image/png", "jpg": "image/jpeg",
                         "jpeg": "image/jpeg", "gif": "image/gif",
                         "pdf": "application/pdf"]
            let isBinary = data.prefix(8192).contains(0)
            let type = types[ext] ?? (isBinary
                ? "application/octet-stream" : "text/plain; charset=utf-8")
            return (200, type, data)
        } catch {
            return t(500, "read failed: \(error.localizedDescription)\n")
        }
    }

    /// 已知日志：宿主 LC-AutoPiP.log、AppGroup guest-probe.log、各客体
    /// Documents/*.log 等浅层扫描，去重后按修改时间倒序。
    private func discoveredLogs(guests: [GuestSnapshot]) -> [URL] {
        var candidates: [URL] = [LCPath.docPath.appendingPathComponent("LC-AutoPiP.log")]
        if let group = groupRootURL {
            candidates.append(group.appendingPathComponent("guest-probe.log"))
        }
        func scanLogs(in dir: URL) {
            let entries = (try? FileManager.default.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: nil, options: [])) ?? []
            candidates += entries.filter { $0.pathExtension.lowercased() == "log" }
        }
        scanLogs(in: LCPath.docPath)
        scanLogs(in: LCPath.lcGroupDocPath)
        if let group = groupRootURL { scanLogs(in: group) }
        for guest in guests {
            for c in guest.containers {
                scanLogs(in: c.url)
                scanLogs(in: c.url.appendingPathComponent("Documents"))
                scanLogs(in: c.url.appendingPathComponent("Library/Logs"))
            }
        }
        var seen = Set<String>()
        return candidates
            .map { canonicalURL($0) }
            .filter { url in
                var isDir: ObjCBool = false
                return FileManager.default.fileExists(atPath: url.path,
                                                      isDirectory: &isDir)
                    && !isDir.boolValue && seen.insert(url.path).inserted
            }
            .sorted {
                (entryInfo($0).modified ?? .distantPast)
                    > (entryInfo($1).modified ?? .distantPast)
            }
    }

    private func logsResult(name: String?, path: String?, lines: Int)
        -> (Int, String, Data) {
        func t(_ status: Int, _ s: String) -> (Int, String, Data) {
            (status, "text/plain; charset=utf-8", Data(s.utf8))
        }
        let (guests, _) = guestSnapshots()
        if (name ?? "").isEmpty && (path ?? "").isEmpty {
            let logs = discoveredLogs(guests: guests)
            var out = "known logs (\(logs.count)), newest first; "
                + "read tail: /logs?name=<name>&lines=200 "
                + "or /logs?path=<path>&lines=200\n"
            if logs.isEmpty { out += "  (none found yet)\n" }
            for url in logs {
                let info = entryInfo(url)
                out += "\(url.lastPathComponent) size=\(info.size) "
                    + "modified=\(isoDate(info.modified)) "
                    + "path=\(aliasPath(for: url))\n"
            }
            return t(200, out)
        }
        let url: URL
        if let path, !path.isEmpty {
            let (resolved, error) = resolveSandboxPath(path, guests: guests)
            if let error { return t(error.0, error.1 + "\n") }
            guard let resolved else { return t(500, "path resolution failed\n") }
            url = resolved
        } else {
            let wanted = name ?? ""
            let hits = discoveredLogs(guests: guests)
                .filter { $0.lastPathComponent == wanted }
            if hits.isEmpty {
                return t(404, "log not found: \(wanted) (see /logs)\n")
            }
            if hits.count > 1 {
                return t(400, "ambiguous log name '\(wanted)', use path=:\n"
                    + hits.map { "  path=\(aliasPath(for: $0))" }
                        .joined(separator: "\n") + "\n")
            }
            url = hits[0]
        }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir),
              !isDir.boolValue else {
            return t(404, "log not found: \(url.path)\n")
        }
        let wantLines = max(1, min(lines, 2000))
        let size = entryInfo(url).size
        let readBytes = Int(min(size, 1024 * 1024))
        guard let handle = try? FileHandle(forReadingFrom: url) else {
            return t(500, "cannot open: \(url.path)\n")
        }
        defer { try? handle.close() }
        do {
            try handle.seek(toOffset: UInt64(size - Int64(readBytes)))
            let data = try handle.read(upToCount: readBytes) ?? Data()
            var text = String(decoding: data, as: UTF8.self)
            if size > Int64(readBytes), let nl = text.firstIndex(of: "\n") {
                text = String(text[text.index(after: nl)...])
            }
            let all = text.components(separatedBy: "\n")
            let tail = all.suffix(wantLines).joined(separator: "\n")
            let header = "[log \(url.lastPathComponent) size=\(size) "
                + "path=\(aliasPath(for: url)) tail lines<=\(wantLines) "
                + "bytes<=\(readBytes)]\n"
            return t(200, header + tail + (tail.hasSuffix("\n") ? "" : "\n"))
        } catch {
            return t(500, "read failed: \(error.localizedDescription)\n")
        }
    }

    private func sandboxText() -> String {
        let (guests, running) = guestSnapshots()
        let fm = FileManager.default
        func describe(_ label: String, _ url: URL) -> String {
            let exists = fm.fileExists(atPath: url.path)
            return "\(label): \(url.path) exists=\(exists) "
                + "path=\(aliasPath(for: url))\n"
        }
        var out = "sandbox roots:\n"
        out += describe("  host home", homeURL)
        out += describe("  documents", LCPath.docPath)
        if let group = groupRootURL {
            out += describe("  app group", group)
        } else {
            out += "  app group: (none)\n"
        }
        out += describe("  group livecontainer", LCPath.lcGroupDocPath)
        out += "key directories:\n"
        for (label, url) in [
            ("applications (private)", LCPath.bundlePath),
            ("guest data (private)", LCPath.dataPath),
            ("guest appgroup (private)", LCPath.appGroupPath),
            ("tweaks (private)", LCPath.tweakPath),
            ("applications (shared)", LCPath.lcGroupBundlePath),
            ("guest data (shared)", LCPath.lcGroupDataPath),
            ("guest appgroup (shared)", LCPath.lcGroupAppGroupPath),
            ("tweaks (shared)", LCPath.lcGroupTweakPath),
        ] {
            out += describe("  " + label, url)
        }
        out += "guest apps (\(guests.count)):\n"
        if guests.isEmpty { out += "  (none installed)\n" }
        var claimedFolders = Set<String>()
        for guest in guests {
            out += "- \(guest.name) \(guest.bundleID)"
                + "\(guest.hidden ? " [hidden]" : "")"
                + "\(guest.shared ? " [shared]" : " [private]")\n"
            if let bundlePath = guest.bundlePath {
                let bundleURL = URL(fileURLWithPath: bundlePath)
                out += "    bundle: \(bundlePath) "
                    + "exists=\(fm.fileExists(atPath: bundlePath)) "
                    + "path=\(aliasPath(for: bundleURL))\n"
            } else if let rel = guest.relativeBundlePath {
                out += "    bundle: Applications/\(rel)\n"
            }
            if guest.containers.isEmpty {
                out += "    containers: (none yet, created on first launch)\n"
            }
            for c in guest.containers {
                claimedFolders.insert(c.folderName)
                let exists = fm.fileExists(atPath: c.url.path)
                out += "    container folder=\(c.folderName) name=\(c.name)"
                    + "\(c.isDefault ? " [default]" : "")"
                    + "\(c.isSelected ? " [selected]" : "")"
                    + "\(c.isShared ? " [shared]" : "")"
                    + "\(c.isBookmark ? " [bookmark]" : "")"
                    + "\(running.contains(c.folderName) ? " [running]" : "")\n"
                out += "      data: \(c.url.path) exists=\(exists) "
                    + "path=\(aliasPath(for: c.url))\n"
                out += "      list: /files?path="
                    + "\(encodedQueryValue(aliasPath(for: c.url)))\n"
                if exists {
                    let top = ((try? fm.contentsOfDirectory(atPath: c.url.path)) ?? [])
                        .sorted()
                    out += "      top: \(top.prefix(30).joined(separator: " "))"
                        + "\(top.count > 30 ? " …(\(top.count) total)" : "")\n"
                }
            }
        }
        var orphans: [String] = []
        for root in [LCPath.dataPath, LCPath.lcGroupDataPath] {
            let names = (try? fm.contentsOfDirectory(atPath: root.path)) ?? []
            for name in names.sorted() where !claimedFolders.contains(name) {
                orphans.append("\(aliasPath(for: root))/\(name)")
            }
        }
        out += "unclaimed data folders (\(orphans.count)):\n"
        out += orphans.isEmpty ? "  (none)\n"
            : orphans.prefix(100).map { "  path=\($0)\n" }.joined()
        out += "read: /files?path=<path>  /file?path=<path>  "
            + "/logs?name=<name>&lines=200\n"
        return out
    }

    // MARK: - 语义命令（/open /switch /home /close /status）
    //
    // 启动链复用 LCAppModel.runApp（签名/JIT/多任务/经典模式全在里面），
    // 查找范围含 DataManager 的 hiddenApps——隐藏 App 爸爸远程也能开。
    // 注意 runApp 不查 isLocked，锁定的 App 经这里同样能开；本服务开关
    // 默认关、开着才监听，等于开关就是这把钥匙，不用时关掉。

    private enum AppResolve {
        case found(LCAppModel, hidden: Bool)
        case ambiguous([String])
        case notFound
    }

    /// 按名字/bundleId 找已装 App（主线程调）。精确匹配优先，其次前缀、包含；
    /// 同一档多个命中报 ambiguous 让调用方把名字写全，不瞎猜开哪个。
    private func resolveApp(_ query: String) -> AppResolve {
        let q = query.trimmingCharacters(in: .whitespaces)
        // arm32EmuApps 与 apps/hiddenApps 是同一批模型的重复登记，不并进来，
        // 免得精确匹配命中两次误报 ambiguous。
        let all: [(LCAppModel, Bool)] =
            DataManager.shared.model.apps.map { ($0, false) }
            + DataManager.shared.model.hiddenApps.map { ($0, true) }
        func matches(_ tier: Int) -> [(LCAppModel, Bool)] {
            all.filter { model, _ in
                let name = model.displayName
                let bundle = model.appInfo.bundleIdentifier() ?? ""
                let rel = model.appInfo.relativeBundlePath ?? ""
                switch tier {
                case 0:
                    return name == q
                        || bundle.caseInsensitiveCompare(q) == .orderedSame
                        || rel.caseInsensitiveCompare(q) == .orderedSame
                case 1:
                    return name.lowercased().hasPrefix(q.lowercased())
                default:
                    return name.lowercased().contains(q.lowercased())
                        || bundle.lowercased().contains(q.lowercased())
                }
            }
        }
        for tier in 0...2 {
            let hit = matches(tier)
            if hit.count == 1 { return .found(hit[0].0, hidden: hit[0].1) }
            if hit.count > 1 {
                return .ambiguous(hit.map {
                    "\($0.0.displayName) (\($0.0.appInfo.bundleIdentifier() ?? "?"))\($0.1 ? " [hidden]" : "")"
                })
            }
        }
        return .notFound
    }

    private func openApp(query: String, multitaskParam: String?) -> (Int, String) {
        // 默认多任务窗口：经典模式会把宿主顶掉、调试服务跟着没，远程连不上后续。
        // multitask=0 才按 App 自己的默认（可能经典模式）。
        let multitask: Bool? = (multitaskParam == "0" || multitaskParam == "false") ? nil : true
        let resolved = onMain { self.resolveApp(query) }
        switch resolved {
        case .notFound:
            return (404, "app not found: \(query) (see /guests)")
        case .ambiguous(let names):
            return (400, "ambiguous app '\(query)', be specific:\n" + names.joined(separator: "\n"))
        case .found(let model, let hidden):
            let name = model.displayName
            let bundle = model.appInfo.bundleIdentifier() ?? "?"
            if model.isAppRunning {
                return (200, "\(name) (\(bundle)) is already launching")
            }
            log("debug /open \(name) \(bundle) hidden=\(hidden) multitask=\(String(describing: multitask))")
            Task { @MainActor [weak self] in
                do {
                    try await model.runApp(multitask: multitask)
                    self?.log("debug /open done \(name)")
                } catch {
                    self?.log("debug /open failed \(name): \(error)")
                }
            }
            return (202, "opening \(name) (\(bundle))\(hidden ? " [hidden]" : "")"
                + " multitask=\(multitask == true ? "1" : "default");"
                + " poll /status, errors land in /log")
        }
    }

    /// 运行中客体的容器 UUID：先对 Dock（名字/bundleId/UUID 直配），
    /// 再按已装 App 的容器对 orderedContainers/appDict。主线程调。
    private func runningGuestUUID(query: String) -> (uuid: String, name: String)? {
        if #available(iOS 16.0, *) {
            for app in MultitaskDockManager.shared.apps {
                if app.appUUID == query || app.appName == query
                    || app.appInfo?.bundleIdentifier()?.caseInsensitiveCompare(query) == .orderedSame {
                    return (app.appUUID, app.appName)
                }
            }
        }
        guard case .found(let model, _) = resolveApp(query) else { return nil }
        var folders = model.uiContainers.map { $0.folderName }
        if let def = model.uiDefaultDataFolder, !folders.contains(def) { folders.append(def) }
        let running = Set(MultitaskManager.orderedContainers())
        if #available(iOS 16.0, *) {
            for app in MultitaskDockManager.shared.apps where folders.contains(app.appUUID) {
                return (app.appUUID, app.appName)
            }
        }
        for folder in folders where running.contains(folder) {
            return (folder, model.displayName)
        }
        if #available(iOS 16.1, *) {
            for folder in folders where MultitaskWindowManager.appDict[folder] != nil {
                return (folder, model.displayName)
            }
        }
        return nil
    }

    private func switchApp(query: String) -> (Int, String) {
        onMain {
            guard let guest = self.runningGuestUUID(query: query) else {
                return (404, "guest not running: \(query) (use /open?app=... first, see /status)")
            }
            var found = false
            if #available(iOS 16.1, *) {
                found = MultitaskWindowManager.openExistingAppWindow(dataUUID: guest.uuid)
            }
            if !found, #available(iOS 16.0, *) {
                found = MultitaskDockManager.shared.bringMultitaskViewToFront(uuid: guest.uuid)
            }
            if found {
                self.log("debug /switch \(guest.name) uuid=\(guest.uuid)")
                return (200, "switched to \(guest.name)")
            }
            return (500, "\(guest.name) is running but its window was not found to bring front")
        }
    }

    private func goHome() -> (Int, String) {
        onMain {
            var minimized = 0
            if #available(iOS 16.0, *) {
                minimized = MultitaskDockManager.shared.apps.count
                MultitaskDockManager.shared.minimizeAllWindows()
                MultitaskDockManager.shared.showDockFromHidden()
                MultitaskDockManager.shared.showDock()
            }
            self.mainWindow()?.makeKeyAndVisible()
            self.log("debug /home minimized=\(minimized)")
            return (200, "home: minimized \(minimized) guest window(s), host front, dock shown")
        }
    }

    private func closeApp(query: String) -> (Int, String) {
        onMain {
            guard let guest = self.runningGuestUUID(query: query) else {
                return (404, "guest not running: \(query) (see /status)")
            }
            // 虚拟窗口：Dock 里有视图 → DecoratedAppSceneViewController.appSceneVC
            // .terminate()（SIGTERM，3 秒后 SIGKILL；退出清理走原有链摘 Dock）。
            if #available(iOS 16.0, *),
               let dockApp = MultitaskDockManager.shared.apps.first(where: { $0.appUUID == guest.uuid }),
               let decorated = dockApp.view?._viewDelegate() as? DecoratedAppSceneViewController {
                decorated.appSceneVC.terminate()
                self.log("debug /close \(guest.name) uuid=\(guest.uuid)")
                return (200, "closing \(guest.name): SIGTERM sent (SIGKILL after 3s if needed); poll /status")
            }
            // 原生窗口模式客体是独立 scene，本服务拿不到它的 session 销毁入口，
            // 不假装关掉——切虚拟窗口模式或手动关。
            return (501, "\(guest.name) runs in a native window; /close only wired for virtual-window guests")
        }
    }

    private func statusText() -> String {
        var out = "relay: \(relayStatusText)\n"
        out += "listener: \(isRunning ? "listening port \(Self.port)" : "stopped")\n"
        out += "address:\n\(displayAddress)\n"
        out += guestsText()
        return out
    }

    // MARK: - 合成触摸（HID，签名/流程照 TweakLoader/LCAutoClick.m LCSendTouch）

    private typealias CreateDigitizer = @convention(c) (
        UnsafeRawPointer?, UInt64, UInt32, UInt32, UInt32, UInt32, UInt32,
        CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Bool, Bool, UInt32
    ) -> UnsafeMutableRawPointer?
    private typealias CreateFinger = @convention(c) (
        UnsafeRawPointer?, UInt64, UInt32, UInt32, UInt32,
        CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Bool, Bool, UInt32
    ) -> UnsafeMutableRawPointer?
    private typealias SetInteger = @convention(c) (UnsafeMutableRawPointer, UInt32, Int32) -> Void
    private typealias SetFloat = @convention(c) (UnsafeMutableRawPointer, UInt32, CGFloat) -> Void
    private typealias AppendEvent = @convention(c) (UnsafeMutableRawPointer, UnsafeMutableRawPointer, UInt32) -> Void
    private typealias SetDigitizerInfo = @convention(c) (
        UnsafeMutableRawPointer, UInt32, Bool, Bool, UnsafeRawPointer?, Double, Float
    ) -> Void
    private typealias SetSenderID = @convention(c) (UnsafeMutableRawPointer, UInt64) -> Void

    private struct HIDSymbols {
        var createDigitizer: CreateDigitizer?
        var createFinger: CreateFinger?
        var setInt: SetInteger?
        var setFloat: SetFloat?
        var append: AppendEvent?
        var setDigitizer: SetDigitizerInfo?
        var setSender: SetSenderID?
    }

    private lazy var hid: HIDSymbols = {
        var sym = HIDSymbols()
        let iokit = dlopen("/System/Library/PrivateFrameworks/IOKit.framework/IOKit", RTLD_LAZY)
            ?? dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY)
        func load<T>(_ handle: UnsafeMutableRawPointer?, _ name: String) -> T? {
            guard let raw = dlsym(handle, name) ?? dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else {
                return nil
            }
            return unsafeBitCast(raw, to: T.self)
        }
        sym.createDigitizer = load(iokit, "IOHIDEventCreateDigitizerEvent")
        sym.createFinger = load(iokit, "IOHIDEventCreateDigitizerFingerEvent")
        sym.setInt = load(iokit, "IOHIDEventSetIntegerValue")
        sym.setFloat = load(iokit, "IOHIDEventSetFloatValue")
        sym.append = load(iokit, "IOHIDEventAppendEvent")
        sym.setSender = load(iokit, "IOHIDEventSetSenderID")
        let bbs = dlopen("/System/Library/PrivateFrameworks/BackBoardServices.framework/BackBoardServices", RTLD_LAZY)
        sym.setDigitizer = load(bbs, "BKSHIDEventSetDigitizerInfo")
        return sym
    }()

    /// 发一个触摸相位（down=true 按下/移动，false 抬起）。失败返回原因，不假装成功。
    private func sendTouch(window: UIWindow, point: CGPoint, down: Bool, id: UInt32) -> String? {
        let sym = hid
        guard let createDigitizer = sym.createDigitizer,
              let createFinger = sym.createFinger,
              let append = sym.append,
              let setDigitizer = sym.setDigitizer else {
            return "HID symbols unavailable on this device"
        }
        let t = mach_absolute_time()
        let rangeMask: UInt32 = 1 << 0
        let touchMask: UInt32 = 1 << 1
        guard let hand = createDigitizer(nil, t, 3, 0, 0, touchMask, 0,
                                         0, 0, 0, 0, 0, false, down, 0) else {
            return "IOHIDEventCreateDigitizerEvent returned nil"
        }
        sym.setInt?(hand, 0xB0019, 1)
        sym.setSender?(hand, 0x123456789)
        if let finger = createFinger(nil, t, id, 2, rangeMask | touchMask,
                                     point.x, point.y, 0, 0, 0, down, down, 0) {
            sym.setFloat?(finger, 0xB0014, 5.0)
            sym.setFloat?(finger, 0xB0015, 5.0)
            append(hand, finger, 0)
        }
        // 窗口 contextId（私有 _contextId，照 LCAutoClick LCContextIdForWindow）
        var contextID: UInt32 = 0
        let ctxSel = NSSelectorFromString("_contextId")
        if window.responds(to: ctxSel), let imp = window.method(for: ctxSel) {
            typealias CtxFn = @convention(c) (AnyObject, Selector) -> UInt32
            contextID = unsafeBitCast(imp, to: CtxFn.self)(window, ctxSel)
        }
        setDigitizer(hand, contextID, false, false, nil, 0, 0)
        let app = UIApplication.shared
        let enqueueSel = NSSelectorFromString("_enqueueHIDEvent:")
        guard app.responds(to: enqueueSel), let imp = app.method(for: enqueueSel) else {
            return "_enqueueHIDEvent: unavailable"
        }
        typealias EnqueueFn = @convention(c) (AnyObject, Selector, UnsafeMutableRawPointer) -> Void
        unsafeBitCast(imp, to: EnqueueFn.self)(app, enqueueSel, hand)
        return nil
    }

    private func tap(at point: CGPoint) -> (Bool, String) {
        guard let window = mainWindow() else { return (false, "no window") }
        guard window.bounds.contains(point) else {
            return (false, "point outside window \(Int(window.bounds.width))x\(Int(window.bounds.height))")
        }
        touchID += 1
        let id = touchID
        let err = onMain { self.sendTouch(window: window, point: point, down: true, id: id) }
        if let err { return (false, "tap failed: \(err)") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            _ = self?.sendTouch(window: window, point: point, down: false, id: id)
        }
        return (true, "tap \(Int(point.x)),\(Int(point.y)) sent"
            + " (host window \(Int(window.bounds.width))x\(Int(window.bounds.height)) pt)")
    }

    private func swipe(from: CGPoint, to: CGPoint) -> (Bool, String) {
        guard let window = mainWindow() else { return (false, "no window") }
        guard window.bounds.contains(from), window.bounds.contains(to) else {
            return (false, "point outside window \(Int(window.bounds.width))x\(Int(window.bounds.height))")
        }
        touchID += 1
        let id = touchID
        let err = onMain { self.sendTouch(window: window, point: from, down: true, id: id) }
        if let err { return (false, "swipe failed: \(err)") }
        let steps = 10
        for i in 1...steps {
            let frac = CGFloat(i) / CGFloat(steps)
            let p = CGPoint(x: from.x + (to.x - from.x) * frac,
                            y: from.y + (to.y - from.y) * frac)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03 * Double(i)) { [weak self] in
                _ = self?.sendTouch(window: window, point: p, down: true, id: id)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03 * Double(steps + 1)) { [weak self] in
            _ = self?.sendTouch(window: window, point: to, down: false, id: id)
        }
        return (true, "swipe \(Int(from.x)),\(Int(from.y)) -> \(Int(to.x)),\(Int(to.y)) sent")
    }
}
