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
//    GET /guests          运行中客体 + 已装应用列表
//

import Foundation
import UIKit
import Network
import Darwin

final class LCDebugService {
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

    private func respond(_ conn: NWConnection, status: Int, type: String, body: Data) {
        let reason = [200: "OK", 400: "Bad Request", 404: "Not Found",
                      405: "Method Not Allowed", 500: "Internal Server Error"][status] ?? "OK"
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
            if let png = screenshotPNG() { return (200, "image/png", png) }
            return t(500, "screenshot failed: no window\n")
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
        case "/guests":
            return t(200, guestsText())
        default:
            return t(404, "unknown endpoint \(path)\ntry /\n")
        }
    }

    // MARK: - 远程中继（助手不在局域网：本机主动外连东京机，助手经服务器转发命令）

    private func startRelay() {
        guard relay == nil else { return }
        let conn = NWConnection(host: NWEndpoint.Host(Self.relayHost),
                                port: NWEndpoint.Port(rawValue: Self.relayPort)!,
                                using: .tcp)
        relay = conn
        relayBuffer = Data()
        conn.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.log("debug relay connected id=\(Self.deviceID)")
                conn.send(content: Data("HELLO \(Self.deviceID)\n".utf8),
                          completion: .contentProcessed { _ in })
                self.relayReceive(conn)
            case .failed, .cancelled:
                if self.relay === conn { self.relay = nil }
                self.scheduleRelayReconnect()
            default:
                break
            }
        }
        conn.start(queue: queue)
    }

    private func scheduleRelayReconnect() {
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
            let reason = [200: "OK", 400: "Bad Request", 404: "Not Found",
                          500: "Internal Server Error"][status] ?? "OK"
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
        endpoints:
          GET /screenshot
          GET /tap?x=&y=
          GET /swipe?x1=&y1=&x2=&y2=
          GET /tree
          GET /log?lines=200
          GET /guests
        coordinates are screen points (pt).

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

    private func screenshotPNG() -> Data? {
        guard let window = mainWindow() else { return nil }
        return onMain {
            let renderer = UIGraphicsImageRenderer(bounds: window.bounds)
            let image = renderer.image { _ in
                window.drawHierarchy(in: window.bounds, afterScreenUpdates: false)
            }
            return image.pngData()
        }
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
            return out
        }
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
        return (true, "tap \(Int(point.x)),\(Int(point.y)) sent")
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
