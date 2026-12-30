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
//    GET /pip?action=start|stop|status   整容器 PiP 远程控制+状态区分
//    GET /window[?app=&action=maximize|restore|minimize|status]
//    GET /settings?page=  切 tab / 进设置二级页
//    GET /events[?limit=] 结构化事件（操作ID/时间戳/类型/详情）
//    POST /write?path=&sha256=  body=内容（写开关默认关；开关开=用户授权，
//                                     自动批准不弹大卡，顶部小横幅显示文件）
//    POST /delete?path=&sha256=        （同上，删除先移回收站，保留七天
//                                     启动/回前台自动清过期）
//    GET /approvals       批准队列状态
//  /tap /swipe 坐标 = 宿主窗口 pt（与 /screenshot、/tree 同一坐标系）；
//  客体窗口是宿主窗口的子视图，点客体就按截图上看到的位置点。
//  path 写法（/files /file /logs）：相对路径以 Documents 为根，如
//  Data/Application/<folder>/Documents/x.log；group: 前缀 = AppGroup 里的
//  LiveContainer 目录，grouproot: = AppGroup 容器根，home: = 宿主容器根，
//  guest:<folder>/... = 该客体数据目录；也可给沙盒内绝对路径。
//  解析后（含符号链接）必须落在宿主容器/AppGroup/客体数据目录内，
//  穿越到沙盒外一律 403。写/删另有独立开关 LCDebugWriteEnabled
//  （默认关，关时 403）；开关开即用户授权，自动批准不弹大卡，改删时
//  顶部小横幅显示文件 + 审计日志保留。未授权范围（.app 内/证书/审计/
//  回收站本身）绝对不动，执行前复验开关与 SHA256。
//

import Foundation
import UIKit
import Network
import Darwin
import Combine
import CryptoKit

/// REV3 E 结构化事件记录：统一操作ID、时间戳全量、类型、详情。
/// 点击链/窗口状态/主线程卡顿/PiP帧/沙盒变化都记，/events 导出。
final class LCEventLog {
    static let shared = LCEventLog()
    struct Event {
        var opID: String
        var timestamp: Date
        var type: String
        var detail: String
    }
    private var events: [Event] = []
    private var counter: UInt64 = 0
    private let lock = NSLock()
    private init() {}

    @discardableResult
    func record(type: String, detail: String, opID: String? = nil) -> String {
        lock.lock()
        counter += 1
        let id = opID ?? String(format: "op-%06llu", counter)
        events.append(Event(opID: id, timestamp: Date(),
                            type: type, detail: detail))
        if events.count > 500 { events.removeFirst(events.count - 500) }
        lock.unlock()
        return id
    }

    func exportText(limit: Int) -> String {
        lock.lock()
        let slice = Array(events.suffix(max(1, min(limit, 500))))
        lock.unlock()
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var out = "events=\(slice.count)\n"
        for e in slice {
            let detail = e.detail
                .replacingOccurrences(of: "\n", with: "\\n")
            out += "\(f.string(from: e.timestamp)) \(e.opID) \(e.type) \(detail)\n"
        }
        return out
    }

    var count: Int {
        lock.lock(); defer { lock.unlock() }
        return events.count
    }
}

final class LCDebugService: ObservableObject {
    static let shared = LCDebugService()
    static let port: UInt16 = 8765
    static let enabledKey = "LCDebugServiceEnabled"
    /// REV3 D 沙盒改删独立开关，默认关。
    static let writeEnabledKey = "LCDebugWriteEnabled"
    static let maxWriteBytes = 4 * 1024 * 1024

    private var listener: NWListener?
    private var relay: NWConnection?
    // mac104 中继改走域名wss(CF隧道->东京WS桥8768->原中继8766),
    // HELLO/PING以WS text帧发、HTTP请求binary帧收、响应binary回,
    // 协议不变;旧IP:8766直连保留兜底,WS失败自动切回、TCP断再试WS。
    private var relayWS: URLSessionWebSocketTask?
    private var relayUseWSNext = true
    static var relayWSURL: String {
        let v = LCUtils.appGroupUserDefault.string(forKey: "LCRelayWSURL") ?? ""
        return v.isEmpty ? "wss://relay.tutopool.loc.cc/" : v
    }
    // mac104 token校验防冒充:桥验X-Ferris-Token头,不对直接401。
    // defaults可覆盖轮换;内置值只防路人冒充设备ID,不当强密钥吹。
    static var relayToken: String {
        let v = LCUtils.appGroupUserDefault.string(forKey: "LCRelayToken") ?? ""
        return v.isEmpty ? "dd712fc8a01cd848e1f1c1eaf330c3e9f8baaa597830c2ce" : v
    }
    private var relayBuffer = Data()
    // mac35: 东京机静态IP已换18.180.44.114,旧IP写死致远程离线;可配置覆盖防再换IP含错门
    static var relayHost: String {
        let v = LCUtils.appGroupUserDefault.string(forKey: "LCRelayHost") ?? ""
        return v.isEmpty ? "18.180.44.114" : v
    }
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

    // REV3 D 逐文件批准队列（只在主线程读写，弹窗串行呈现）。
    struct Approval {
        var id: String
        var op: String            // write / delete
        var alias: String
        var url: URL
        var size: Int
        var bodySHA256: String    // write: 新内容哈希；delete: 现文件哈希
        var expectedSHA256: String
        var status: String        // pending/approved/rejected/done/failed
        var detail: String
        var created: Date
        var body: Data?
    }
    private var approvals: [Approval] = []
    private var presentingApprovalID: String? = nil
    // mac20 顶部小横幅（替代批准大卡）：串行显示改删文件，不挡触摸。
    private var bannerView: UIView? = nil
    private var bannerLabel: UILabel? = nil
    private var bannerQueue: [String] = []
    private var bannerShowing = false
    // mac34: 横幅只在真有远程请求进来时弹（中继自己连上不算接入），
    // 断线重连不重置，10分钟冷却去重，防30秒断连循环反复跳假接入。
    private var lastRemoteBannerAt: Date? = nil
    private var trashForegroundObserver: NSObjectProtocol? = nil
    private var trashCleanupRunning = false

    // REV3 E 主线程卡顿探针：queue 每秒 ping 主线程，延迟>0.5s 记事件。
    private var stallTimer: DispatchSourceTimer? = nil
    private var lastMainPingSent: Date? = nil
    private(set) var lastMainStallMs: Int = 0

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
    // mac36 远程保连: 心跳PING/PONG+僵尸连接判定。旧看门狗只看relay==nil,
    // 后台/NAT把连接掐了本机却没收到FIN时relay非nil装活,永远不重连(几轮连不上根)。
    private var relayLastPongAt: Date?
    private var relayLastPingAt: Date?
    // mac37 7秒断循环: 记录是否真ready过+连接时刻,断开原因全记日志。
    private var relayWasReady = false
    private var relayConnectedAt: Date?
    private var relayLoggedFirstPong = false
    private var relayBgTask: UIBackgroundTaskIdentifier = .invalid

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
        // mac20 回收站保留七天：启动检查一次，回前台再检查，过期真删
        // （只删 LC-DebugTrash 内过期文件，审计保留）。与调试开关无关，
        // 回收站是宿主自己的诊断垃圾，过期清理不碰任何 App 文件。
        cleanupExpiredTrash(reason: "launch")
        if trashForegroundObserver == nil {
            trashForegroundObserver = NotificationCenter.default.addObserver(
                forName: UIApplication.didBecomeActiveNotification,
                object: nil, queue: .main) { [weak self] _ in
                self?.cleanupExpiredTrash(reason: "foreground")
                // mac34 回前台立刻拉中继(后台挂起watchdog不跑,回来别装死离线)
                guard let self, self.listener != nil,
                      LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey),
                      self.relay == nil, self.relayWS == nil else { return }
                self.queue.async { [weak self] in self?.startRelay() }
            }
            // mac36 退后台/挂画中画: 开后台任务续命+立刻心跳探活,
            // 回前台先查僵尸(超25秒没PONG直接取消重连,不等看门狗)。
            NotificationCenter.default.addObserver(
                forName: UIApplication.didEnterBackgroundNotification,
                object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                if self.relayBgTask == .invalid {
                    self.relayBgTask = UIApplication.shared.beginBackgroundTask(
                        withName: "LCRelayKeepAlive") { [weak self] in
                        guard let self else { return }
                        UIApplication.shared.endBackgroundTask(self.relayBgTask)
                        self.relayBgTask = .invalid
                    }
                }
                self.queue.async { [weak self] in self?.relayPing(force: true) }
            }
            NotificationCenter.default.addObserver(
                forName: UIApplication.willEnterForegroundNotification,
                object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                if self.relayBgTask != .invalid {
                    UIApplication.shared.endBackgroundTask(self.relayBgTask)
                    self.relayBgTask = .invalid
                }
                self.queue.async { [weak self] in self?.relayStaleCheck() }
            }
        }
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
                self.startRelayWatchdog()
                self.startStallWatchdog()
            } catch {
                self.log("debug service start error \(error.localizedDescription)")
            }
        }
    }

    func stop() {
        queue.async { [weak self] in
            self?.stallTimer?.cancel()
            self?.stallTimer = nil
            self?.listener?.cancel()
            self?.listener = nil
            self?.relay?.cancel()
            self?.relay = nil
            self?.relayWS?.cancel(with: .goingAway, reason: nil)
            self?.relayWS = nil
            self?.relayUseWSNext = true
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

    // REV3 D: HTTP 扩 POST+body 解析（直连）。先读满 header，再按
    // Content-Length 读满 body（上限 maxWriteBytes+64K），才路由。
    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        var buffer = Data()
        func receiveMore() {
            conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) {
                [weak self] data, _, isComplete, error in
                guard let self else { conn.cancel(); return }
                if let data { buffer.append(data) }
                if buffer.count > Self.maxWriteBytes + 65536 {
                    self.respond(conn, status: 413,
                                 type: "text/plain; charset=utf-8",
                                 body: Data("payload too large\n".utf8))
                    return
                }
                if let parsed = Self.parseHTTPRequest(buffer) {
                    self.route(conn, method: parsed.method,
                               target: parsed.target, body: parsed.body)
                    return
                }
                if isComplete || error != nil {
                    self.respond(conn, status: 400,
                                 type: "text/plain; charset=utf-8",
                                 body: Data("bad request\n".utf8))
                    return
                }
                receiveMore()
            }
        }
        receiveMore()
    }

    /// 解析完整 HTTP 请求（header+body 齐了才返回，非 nil）。
    private static func parseHTTPRequest(_ buffer: Data)
        -> (method: String, target: String, body: Data, consumed: Int)? {
        let sep = Data("\r\n\r\n".utf8)
        guard let range = buffer.range(of: sep) else { return nil }
        let head = String(data: buffer.subdata(in: 0..<range.lowerBound),
                          encoding: .utf8) ?? ""
        let lines = head.components(separatedBy: "\r\n")
        let parts = (lines.first ?? "").split(separator: " ")
        guard parts.count >= 2 else { return nil }
        var contentLength = 0
        for line in lines.dropFirst() {
            let kv = line.split(separator: ":", maxSplits: 1)
            if kv.count == 2,
               kv[0].trimmingCharacters(in: .whitespaces).lowercased()
                   == "content-length" {
                contentLength = Int(kv[1].trimmingCharacters(
                    in: .whitespaces)) ?? 0
            }
        }
        let bodyStart = range.upperBound
        guard buffer.count >= bodyStart + contentLength else { return nil }
        let body = contentLength > 0
            ? buffer.subdata(in: bodyStart..<(bodyStart + contentLength))
            : Data()
        return (String(parts[0]), String(parts[1]), body,
                bodyStart + contentLength)
    }

    private static func reasonPhrase(_ status: Int) -> String {
        [200: "OK", 202: "Accepted", 400: "Bad Request", 403: "Forbidden",
         404: "Not Found", 405: "Method Not Allowed", 409: "Conflict",
         413: "Payload Too Large",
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

    private func route(_ conn: NWConnection, method: String,
                       target: String, body: Data) {
        let (status, type, respBody) = routeData(method: method,
                                                 target: target, body: body)
        respond(conn, status: status, type: type, body: respBody)
    }

    private func routeData(method: String, target: String,
                           body: Data) -> (Int, String, Data) {
        let comps = URLComponents(string: target)
        let path = comps?.path ?? target
        var query: [String: String] = [:]
        for item in comps?.queryItems ?? [] { query[item.name] = item.value ?? "" }
        let opID = LCEventLog.shared.record(
            type: "http", detail: "\(method) \(path)")
        // mac20 日志精简：高频只读轮询不逐行落盘（事件日志仍记），
        // 关键操作（写/删/PiP/打开关闭）照记不被轮询淹。
        let pollPaths: Set<String> = ["/status", "/log", "/logs", "/events",
            "/approvals", "/guests", "/sandbox", "/tree", "/files", "/semantic"]
        if !(method == "GET" && pollPaths.contains(path)) {
            log("debug \(method) \(path) \(opID)")
        }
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
        case "/semantic":
            return t(200, semanticText())
        case "/taptext":
            guard let text = query["text"], !text.isEmpty else {
                return t(400, "usage: /taptext?text=<button label>\n")
            }
            let (ok, msg) = tapText(text)
            return t(ok ? 200 : 404, msg + "\n")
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
        case "/pip":
            guard method == "GET" else { return t(405, "only GET\n") }
            let (status, msg) = pipCommand(action: query["action"] ?? "status")
            return t(status, msg + "\n")
        case "/window":
            guard method == "GET" else { return t(405, "only GET\n") }
            let (status, msg) = windowCommand(app: query["app"],
                                              action: query["action"] ?? "status")
            return t(status, msg + "\n")
        case "/settings":
            guard method == "GET" else { return t(405, "only GET\n") }
            let (status, msg) = settingsCommand(page: query["page"] ?? "")
            return t(status, msg + "\n")
        case "/events":
            guard method == "GET" else { return t(405, "only GET\n") }
            let limit = query["limit"].flatMap(Int.init) ?? 200
            return t(200, LCEventLog.shared.exportText(limit: limit))
        case "/approvals":
            guard method == "GET" else { return t(405, "only GET\n") }
            return t(200, approvalsText())
        case "/write":
            guard method == "POST" else {
                return t(405, "only POST /write?path=&sha256= body=content\n")
            }
            let (status, msg) = enqueueWrite(path: query["path"],
                                             expectedSHA: query["sha256"] ?? "",
                                             body: body, opID: opID)
            return t(status, msg + "\n")
        case "/delete":
            guard method == "POST" else {
                return t(405, "only POST /delete?path=&sha256=\n")
            }
            let (status, msg) = enqueueDelete(path: query["path"],
                                              expectedSHA: query["sha256"] ?? "",
                                              opID: opID)
            return t(status, msg + "\n")
        default:
            return t(404, "unknown endpoint \(path)\ntry /\n")
        }
    }

    // MARK: - 远程中继（助手不在局域网：本机主动外连东京机，助手经服务器转发命令）

    // mac104 WS主路(retrigger5:runner排队取消x5):域名固定、证书自动、路径切换不断长连接。
    private func startRelayWS() {
        guard relayWS == nil, relay == nil,
              let url = URL(string: Self.relayWSURL) else {
            relayUseWSNext = false
            startRelay()
            return
        }
        setRelayStatus(relayAttemptedOnce ? "重连中" : "连接中")
        relayAttemptedOnce = true
        var req = URLRequest(url: url)
        req.setValue(Self.relayToken, forHTTPHeaderField: "X-Ferris-Token")
        req.setValue(Self.deviceID, forHTTPHeaderField: "X-Ferris-Device")
        let task = URLSession.shared.webSocketTask(with: req)
        relayWS = task
        relayBuffer = Data()
        relayWasReady = false
        relayConnectedAt = Date()
        relayLoggedFirstPong = false
        relayLastPongAt = Date()
        relayLastPingAt = Date()
        task.resume()
        // HELLO/PING走text帧,协议与TCP版逐字相同。
        task.send(.string("HELLO \(Self.deviceID)\nPING\n")) { [weak self] err in
            guard let self else { return }
            self.queue.async {
                if let err {
                    let ns = err as NSError
                    self.log("debug relay ws hello send error domain=\(ns.domain) code=\(ns.code) \(err.localizedDescription) closeCode=\(task.closeCode.rawValue) http=\((task.response as? HTTPURLResponse)?.statusCode ?? -1)")
                    self.relayWSFailed(task, reason: "hello-send-\(ns.domain)-\(ns.code)")
                } else {
                    // mac104 send成功只是排队,不算连上;PONG到才算ready
                    self.log("debug relay mac104 ws hello queued id=\(Self.deviceID) url=\(Self.relayWSURL) http=\((task.response as? HTTPURLResponse)?.statusCode ?? -1)")
                }
            }
        }
        relayWSReceive(task)
        // 10秒没PONG算WS路不通,切旧IP直连兜底,不死等。
        queue.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self, self.relayWS === task, !self.relayLoggedFirstPong else { return }
            self.log("debug relay ws no pong in 10s, fallback tcp")
            self.relayWSFailed(task, reason: "no-pong")
        }
    }

    private func relayWSFailed(_ task: URLSessionWebSocketTask, reason: String) {
        guard relayWS === task else { return }
        let alive = relayConnectedAt.map { Int(Date().timeIntervalSince($0)) } ?? -1
        log("debug relay ws disconnected alive=\(alive)s reason=\(reason) fallback=tcp")
        relayWS = nil
        relayWasReady = false
        relayConnectedAt = nil
        task.cancel(with: .goingAway, reason: nil)
        relayUseWSNext = false
        if listener != nil,
           LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey) {
            setRelayStatus("重连中")
            scheduleRelayReconnect()
        }
    }

    private func relayWSReceive(_ task: URLSessionWebSocketTask) {
        task.receive { [weak self] result in
            guard let self else { return }
            self.queue.async {
                guard self.relayWS === task else { return }
                switch result {
                case .failure(let err):
                    let ns = err as NSError
                    self.log("debug relay ws receive error domain=\(ns.domain) code=\(ns.code) \(err.localizedDescription) closeCode=\(task.closeCode.rawValue) closeReason=\(task.closeReason.map { String(data: $0, encoding: .utf8) ?? "\($0.count)B" } ?? "-") http=\((task.response as? HTTPURLResponse)?.statusCode ?? -1) state=\(task.state.rawValue)") // mac104 客户端也记closeReason与桥对账
                    self.relayWSFailed(task, reason: "receive-\(ns.domain)-\(ns.code)-close\(task.closeCode.rawValue)")
                case .success(let msg):
                    self.relayLastPongAt = Date()
                    switch msg {
                    case .data(let data):
                        self.relayBuffer.append(data)
                    case .string(let s):
                        self.relayBuffer.append(Data(s.utf8))
                    @unknown default:
                        break
                    }
                    if let pong = "PONG\n".data(using: .utf8) {
                        while let r = self.relayBuffer.range(of: pong) {
                            self.relayBuffer.removeSubrange(r)
                            if !self.relayLoggedFirstPong {
                                self.relayLoggedFirstPong = true
                                self.relayWasReady = true
                                self.setRelayStatus("已连")
                                self.log("debug relay ws pong ok (域名路真通)")
                            }
                        }
                    }
                    if !self.relayBuffer.isEmpty { self.drainRelayRequests() }
                    self.relayWSReceive(task)
                }
            }
        }
    }

    private func sendRelayText(_ s: String) {
        if let task = relayWS {
            task.send(.string(s)) { _ in }
        } else {
            relay?.send(content: Data(s.utf8), completion: .contentProcessed { _ in })
        }
    }

    private func sendRelayData(_ data: Data) {
        if let task = relayWS {
            task.send(.data(data)) { _ in }
        } else {
            relay?.send(content: data, completion: .contentProcessed { _ in })
        }
    }

    private func startRelay() {
        guard relay == nil, relayWS == nil else { return }
        if relayUseWSNext {
            startRelayWS()
            return
        }
        setRelayStatus(relayAttemptedOnce ? "重连中" : "连接中")
        relayAttemptedOnce = true
        let tcp = NWProtocolTCP.Options()
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 15
        tcp.keepaliveInterval = 10
        tcp.keepaliveCount = 3
        tcp.noDelay = true
        let params = NWParameters(tls: nil, tcp: tcp)
        params.allowLocalEndpointReuse = true
        let conn = NWConnection(host: NWEndpoint.Host(Self.relayHost),
                                port: NWEndpoint.Port(rawValue: Self.relayPort)!,
                                using: params)
        relay = conn
        relayBuffer = Data()
        conn.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.relayWasReady = true
                self.relayConnectedAt = Date()
                self.relayLoggedFirstPong = false
                self.relayLastPongAt = Date()
                self.relayLastPingAt = Date()
                self.setRelayStatus("已连")
                self.log("debug relay mac104 connected id=\(Self.deviceID) host=\(Self.relayHost):\(Self.relayPort)")
                // mac37 HELLO后立刻PING验PONG,别等看门狗10秒才知道含错门。
                conn.send(content: Data("HELLO \(Self.deviceID)\nPING\n".utf8),
                          completion: .contentProcessed { [weak self] err in
                              if let err { self?.log("debug relay hello send error \(err.localizedDescription)") }
                          })
                // mac22: 中继连上只是本机外连通道就绪，没人接入，不弹横幅；
                // 真有远程请求进来才在 drainRelayRequests 弹。
                self.relayReceive(conn)
            case .waiting(let err):
                self.log("debug relay waiting wasReady=\(self.relayWasReady) err=\(err.localizedDescription)")
                self.setRelayStatus("重连中")
                if self.relayWasReady {
                    // mac37 已ready后waiting多是切网/VPN路径抖动,NWConnection
                    // 自己会恢复;旧版无条件6秒cancel=连上约7秒就断循环嫌疑。
                    // 不取消,靠PING/PONG僵尸判定(25秒)兜底真死连接。
                    self.relayPing(force: true)
                } else {
                    // mac26 waiting 卡住不自愈：6秒后取消重连（PiP/后台也跑 queue）
                    self.queue.asyncAfter(deadline: .now() + 6) { [weak self] in
                        guard let self, self.relay === conn, !self.relayWasReady else { return }
                        self.log("debug relay waiting timeout cancel (never ready)")
                        conn.cancel()
                    }
                }
            case .failed, .cancelled:
                let alive = self.relayConnectedAt.map { Int(Date().timeIntervalSince($0)) } ?? -1
                self.log("debug relay disconnected alive=\(alive)s wasReady=\(self.relayWasReady) state=\(state)")
                self.relayWasReady = false
                self.relayConnectedAt = nil
                if self.relay === conn { self.relay = nil }
                self.relayUseWSNext = true // mac104 TCP断了下轮先试域名wss
                // stop() 主动取消也会走到这里：开关关/监听没了就不报重连中，
                // 状态保持 stop() 写的「未连」。
                if self.listener != nil,
                   LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey) {
                    self.setRelayStatus("重连中")
                }
                self.scheduleRelayReconnect()
            case .preparing, .setup:
                self.log("debug relay state=\(state)")
            default:
                break
            }
        }
        conn.start(queue: queue)
    }

    private var relayWatchdogStarted = false
    private func startRelayWatchdog() {
        guard !relayWatchdogStarted else { return }
        relayWatchdogStarted = true
        func tick() {
            queue.asyncAfter(deadline: .now() + 5) { [weak self] in
                guard let self else { return }
                // mac26 PiP/后台断线自动重连看门狗
                if self.listener != nil,
                   LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey) {
                    if self.relay == nil && self.relayWS == nil { self.startRelay() }
                    else { self.relayStaleCheck(); self.relayPing(force: false) }
                }
                tick()
            }
        }
        tick()
    }
    private func scheduleRelayReconnect() {
        if listener != nil,
           LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey) {
            setRelayStatus("重连中")
        }
        queue.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self,
                  LCUtils.appGroupUserDefault.bool(forKey: Self.enabledKey),
                  self.listener != nil else { return }
            self.startRelay()
        }
    }

    // mac36 心跳: 10秒一PING,服务器回PONG;25秒没PONG判僵尸取消重连。
    private func relayPing(force: Bool) {
        guard relay != nil || relayWS != nil else { return }
        if !force, let last = relayLastPingAt,
           Date().timeIntervalSince(last) < 5 { return } // mac37 5秒一PING保NAT
        relayLastPingAt = Date()
        sendRelayText("PING\n") // mac104 WS走text帧/TCP走裸流,协议不变
    }
    private func relayStaleCheck() {
        guard relay != nil || relayWS != nil, let last = relayLastPongAt else { return }
        if Date().timeIntervalSince(last) > 25 {
            log("debug relay zombie stale=\(Int(Date().timeIntervalSince(last)))s, cancel+reconnect")
            if let task = relayWS {
                relayWSFailed(task, reason: "zombie")
            } else {
                let conn = relay
                relay = nil
                relayUseWSNext = true
                conn?.cancel()
                scheduleRelayReconnect()
            }
        }
    }

    private func relayReceive(_ conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                self.relayLastPongAt = Date()
                self.relayBuffer.append(data)
                // mac36 剥PONG心跳行,别喂HTTP解析器。
                if let pong = "PONG\n".data(using: .utf8) {
                    while let r = self.relayBuffer.range(of: pong) {
                        self.relayBuffer.removeSubrange(r)
                        if !self.relayLoggedFirstPong {
                            self.relayLoggedFirstPong = true
                            self.log("debug relay pong ok (server真通)")
                        }
                    }
                }
                if !self.relayBuffer.isEmpty { self.drainRelayRequests() }
            }
            if isComplete || error != nil {
                let alive = self.relayConnectedAt.map { Int(Date().timeIntervalSince($0)) } ?? -1
                self.log("debug relay receive ended alive=\(alive)s complete=\(isComplete) err=\(error?.localizedDescription ?? "nil")")
                conn.cancel()
                if self.relay === conn { self.relay = nil }
                self.relayUseWSNext = true
                self.scheduleRelayReconnect()
                return
            }
            self.relayReceive(conn)
        }
    }

    // REV3 D: 中继同样解析 POST+body（等 Content-Length 齐了再路由）。
    private func drainRelayRequests() {
        // 缓冲超上限仍解析不出完整请求 = 坏请求，清掉防中继卡死。
        if relayBuffer.count > Self.maxWriteBytes + 65536 {
            relayBuffer.removeAll()
            return
        }
        while let parsed = Self.parseHTTPRequest(relayBuffer) {
            relayBuffer.removeSubrange(0..<parsed.consumed)
            if lastRemoteBannerAt.map({ Date().timeIntervalSince($0) > 600 }) ?? true {
                lastRemoteBannerAt = Date()
                showBanner("远程设备已接入")
            }
            let (status, type, body) = routeData(method: parsed.method,
                                                 target: parsed.target,
                                                 body: parsed.body)
            let reason = Self.reasonPhrase(status)
            var out = Data("HTTP/1.1 \(status) \(reason)\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nConnection: keep-alive\r\n\r\n".utf8)
            out.append(body)
            sendRelayData(out) // mac104 响应WS binary帧/TCP裸流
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
          GET /semantic   mac39 semantic tree: label|frame|center (host+guest accessibility)
          GET /taptext?text=<label>  mac39 tap by label, returns match + after-state verify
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
          GET /pip?action=start|stop|status
              whole-container PiP; status distinguishes accepted/started/
              visible/frame_updated/stale/failed with last frame PTS/age.
          GET /window[?app=<name or bundleId>&action=maximize|restore|minimize|status]
              no app: list all guest windows (frame/hidden/pid/running).
          GET /settings?page=apps|tweaks|sources|settings|多任务|画中画|美颜|音频|虚拟视频|保活|调试|终端|源
          GET /events[?limit=200]  structured events (op id/timestamp/type)
          POST /write?path=<path>&sha256=<expected current sha256|none>
              body=content. Needs LCDebugWriteEnabled (default off, 403)
              write switch on = user authorization: auto-approved, no
              big alert card, top banner shows the file, audit kept.
              202 + approval id, poll /approvals.
          POST /delete?path=<path>&sha256=<expected current sha256>
              same gate; delete moves file to LC-DebugTrash (kept 7 days,
              expired entries auto-deleted on launch/foreground).
          GET /approvals           approval queue status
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
    // mac26 主线程被 PiP 截帧堵时不无限等：超时返回兜底，远程不断
    private func onMainTimeout<T>(_ fallback: T, seconds: Double = 2.5,
                                  _ work: @escaping () -> T) -> T {
        if Thread.isMainThread { return work() }
        let sem = DispatchSemaphore(value: 0)
        var result: T? = nil
        DispatchQueue.main.async { result = work(); sem.signal() }
        if sem.wait(timeout: .now() + seconds) == .timedOut { return fallback }
        return result ?? fallback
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

    /// REV3 B: 客区单独评分（裁客体 rect 区域再 scoreImage）。
    private func scoreRegion(_ image: UIImage, rect: CGRect) -> ShotScore? {
        guard let cg = image.cgImage else { return nil }
        let scaleX = CGFloat(cg.width) / max(image.size.width, 1)
        let scaleY = CGFloat(cg.height) / max(image.size.height, 1)
        let px = CGRect(x: rect.origin.x * scaleX,
                        y: rect.origin.y * scaleY,
                        width: rect.size.width * scaleX,
                        height: rect.size.height * scaleY)
            .intersection(CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
        guard px.size.width >= 4, px.size.height >= 4,
              let cropped = cg.cropping(to: px) else { return nil }
        return scoreImage(UIImage(cgImage: cropped))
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
            var best: (png: Data, score: ShotScore, method: String,
                       image: UIImage)?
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
                    best = (png, score, m, image)
                }
                if !score.isBlank { break }
            }
            guard var best else { return (nil, report) }
            report += "chosen=\(best.method) blank=\(best.score.isBlank)\n"
            // REV3 B /screenshot 复用合成：宿主图 + 客体镜像缓存帧按
            // rect 贴上，标注帧龄；白帧评分按客区单独算。
            if #available(iOS 16.0, *) {
                let frames = PiPManager.shared!.guestMirrorFrames() ?? []
                var drawn = 0
                for frame in frames {
                    guard let guestImage = frame["image"] as? UIImage,
                          let rectValue = frame["rect"] as? NSValue,
                          (frame["hidden"] as? NSNumber)?.boolValue != true
                    else { continue }
                    let rect = rectValue.cgRectValue
                    guard rect.size.width >= 2, rect.size.height >= 2
                    else { continue }
                    let age = (frame["age"] as? NSNumber)?.doubleValue ?? -1
                    let seq = (frame["seq"] as? NSNumber)?.intValue ?? 0
                    let bundle = frame["bundleId"] as? String ?? "?"
                    if let guestScore = self.scoreRegion(guestImage,
                        rect: CGRect(origin: .zero, size: guestImage.size)) {
                        report += "guest \(bundle) seq=\(seq) "
                            + "age=\(String(format: "%.2f", age))s "
                            + "rect=(\(Int(rect.origin.x)),\(Int(rect.origin.y)),"
                            + "\(Int(rect.size.width))x\(Int(rect.size.height))) "
                            + "score \(guestScore.text)\n"
                    }
                    let renderer2 = UIGraphicsImageRenderer(
                        bounds: CGRect(origin: .zero, size: best.image.size),
                        format: format)
                    let base = best.image
                    best.image = renderer2.image { _ in
                        base.draw(at: .zero)
                        guestImage.draw(in: rect)
                    }
                    drawn += 1
                }
                if drawn > 0, let png = best.image.pngData() {
                    best.png = png
                    report += "composite guests=\(drawn)\n"
                    LCEventLog.shared.record(type: "screenshot",
                        detail: "composite guests=\(drawn) method=\(best.method)")
                }
            }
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


    // mac39 语义树(点字直达回验!!!):宿主+客体无障碍元素(label/frame/center),点字直达
    // 不猜坐标;动作后立刻回验状态变化(市面大模型三招补齐)。
    private struct SemanticItem {
        var label: String; var value: String; var frame: CGRect
        var traits: UInt64; var order: Int
    }
    private func semanticItems() -> [SemanticItem] {
        guard let window = mainWindow() else { return [] }
        return onMain {
            var items: [SemanticItem] = []
            var seen = Set<String>()
            var order = 0
            func add(label: String?, value: String?, frame: CGRect, traits: UIAccessibilityTraits) {
                guard let label, !label.trimmingCharacters(in: .whitespaces).isEmpty,
                      frame.width > 2, frame.height > 2,
                      frame.intersects(window.bounds) else { return }
                let key = "\(label)|\(Int(frame.origin.x)),\(Int(frame.origin.y)),\(Int(frame.width))x\(Int(frame.height))"
                guard !seen.contains(key) else { return }
                seen.insert(key); order += 1
                items.append(SemanticItem(label: label, value: value ?? "",
                                          frame: frame, traits: traits.rawValue, order: order))
            }
            func walkElement(_ el: Any, depth: Int) {
                guard depth < 12, items.count < 600 else { return }
                if let e = el as? UIAccessibilityElement {
                    add(label: e.accessibilityLabel, value: e.accessibilityValue,
                        frame: e.accessibilityFrame, traits: e.accessibilityTraits)
                }
                if let nsobj = el as? NSObject,
                   let els = nsobj.value(forKey: "accessibilityElements") as? [Any] {
                    for child in els { walkElement(child, depth: depth + 1) }
                }
            }
            func walk(_ view: UIView, depth: Int) {
                guard depth < 16, items.count < 600 else { return }
                // mac40 不剪隐藏子树:PiP客窗壳隐藏但客体内标签还要读;
                // 只剪全透明。
                let frame = view.convert(view.bounds, to: window)
                var label = view.accessibilityLabel
                if label == nil, let b = view as? UIButton { label = b.currentTitle }
                if label == nil, let l = view as? UILabel { label = l.text }
                if label == nil { label = view.accessibilityIdentifier }
                add(label: label, value: view.accessibilityValue,
                    frame: frame, traits: view.accessibilityTraits)
                walkElement(view, depth: 0)
                for sub in view.subviews { walk(sub, depth: depth + 1) }
            }
            // mac40 合成项:运行客窗名+窗框(客体语义读不到时点字至少命中窗)。
            if #available(iOS 16.0, *) {
                for app in MultitaskDockManager.shared.apps {
                    if let v = app.view, let w = v.window {
                        add(label: app.appName, value: "window",
                            frame: v.convert(v.bounds, to: w), traits: .button)
                    }
                }
            }
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            for scene in scenes {
                for win in scene.windows where !win.isHidden { walk(win, depth: 0) }
            }
            return items
        }
    }
    private func semanticText() -> String {
        let items = semanticItems()
        var out = "semantic count=\(items.count)\n"
        for it in items {
            let f = it.frame
            out += "\(it.label) | value=\(it.value) | frame=\(Int(f.origin.x)),\(Int(f.origin.y)),\(Int(f.width))x\(Int(f.height)) | center=\(Int(f.midX)),\(Int(f.midY)) | traits=\(it.traits)\n"
        }
        return out
    }
    private func tapText(_ text: String) -> (Bool, String) {
        let before = semanticItems()
        let exact = before.filter { $0.label == text }
        let pool = exact.isEmpty ? before.filter { $0.label.contains(text) } : exact
        guard let hit = pool.min(by: {
            ($0.frame.width * $0.frame.height) < ($1.frame.width * $1.frame.height)
        }) else {
            // mac40 点字兜底:字是已装应用名就直接开,不猜坐标不报404。
            let (status, msg) = openApp(query: text, multitaskParam: nil)
            if status == 200 {
                Thread.sleep(forTimeInterval: 0.45)
                let after = semanticItems()
                return (true, "taptext open-app \(text) \(msg) semanticBefore=\(before.count) after=\(after.count)")
            }
            return (false, "taptext not found: \(text) semantic=\(before.count)")
        }
        let center = CGPoint(x: hit.frame.midX, y: hit.frame.midY)
        let (ok, msg) = tap(at: center)
        guard ok else { return (false, "taptext \(hit.label) \(msg)") }
        Thread.sleep(forTimeInterval: 0.45) // 动作后立刻回验,不等下一轮猜
        let after = semanticItems()
        let beforeLabels = Set(before.map { $0.label })
        let afterLabels = Set(after.map { $0.label })
        let changed = beforeLabels != afterLabels || before.count != after.count
        return (true, "taptext hit=\(hit.label) center=\(Int(center.x)),\(Int(center.y)) "
            + "frame=\(Int(hit.frame.origin.x)),\(Int(hit.frame.origin.y)),\(Int(hit.frame.width))x\(Int(hit.frame.height)) "
            + "semanticBefore=\(before.count) after=\(after.count) changed=\(changed) "
            + "stillPresent=\(afterLabels.contains(hit.label))")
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

    // MARK: - REV3 远程端点（/pip /window /settings /events）

    private func pipCommand(action: String) -> (Int, String) {
        onMain {
            guard #available(iOS 16.0, *) else {
                return (501, "PiP needs iOS 16+")
            }
            let manager = PiPManager.shared!
            switch action {
            case "start":
                let reason: String? = manager.requestStartAutoPiP()
                LCEventLog.shared.record(
                    type: "pip",
                    detail: "start \(reason == nil ? "accepted" : "rejected: \(reason!)")")
                if let reason {
                    return (409, "pip start rejected: \(reason)\n"
                        + self.pipStatusText(manager))
                }
                return (202, "pip start accepted\n" + self.pipStatusText(manager))
            case "stop":
                let reason: String? = manager.requestStopPiP()
                LCEventLog.shared.record(
                    type: "pip",
                    detail: "stop \(reason == nil ? "accepted" : "rejected: \(reason!)")")
                if let reason {
                    return (409, "pip stop rejected: \(reason)\n"
                        + self.pipStatusText(manager))
                }
                return (202, "pip stop accepted\n" + self.pipStatusText(manager))
            case "status":
                return (200, self.pipStatusText(manager))
            default:
                return (400, "usage: /pip?action=start|stop|status")
            }
        }
    }

    @available(iOS 16.0, *)
    private func pipStatusText(_ manager: PiPManager) -> String {
        let info = manager.autoPiPStatusInfo() ?? [:]
        func v(_ key: String) -> String {
            if let n = info[key] as? NSNumber {
                return n.stringValue
            }
            return "\(info[key] ?? "-")"
        }
        var out = "pip state=\(v("state")) isAutoPiPActive=\(v("isAutoPiPActive"))"
        out += " isPiPActive=\(v("isPiPActive")) possible=\(v("possible"))"
        out += " supported=\(v("supported")) windows=\(v("windows"))\n"
        out += "frame hostSeq=\(v("hostFrameSeq")) attemptSeq=\(v("hostAttemptSeq"))"
        out += " guestSeq=\(v("guestFrameSeq")) lastPTS=\(v("lastFramePTS"))"
        out += " frameAge=\(v("frameAge")) stale=\(v("stale"))\n"
        let err = v("lastError")
        if !err.isEmpty && err != "-" { out += "lastError=\(err)\n" }
        out += "diagnostics:\n\(v("diagnostics"))"
        return out
    }

    /// 运行中客体窗口快照（主线程）：名字/uuid/decorated。
    @available(iOS 16.0, *)
    private func guestWindows()
        -> [(name: String, uuid: String, decorated: DecoratedAppSceneViewController)] {
        MultitaskDockManager.shared.apps.compactMap { app in
            guard let decorated = app.view?._viewDelegate()
                as? DecoratedAppSceneViewController else { return nil }
            return (app.appName, app.appUUID, decorated)
        }
    }

    @available(iOS 16.0, *)
    private func windowStatusLine(
        _ w: (name: String, uuid: String,
              decorated: DecoratedAppSceneViewController)) -> String {
        let d = w.decorated
        let f = d.view.frame
        let svc = d.appSceneVC
        return "\(w.name) uuid=\(w.uuid) bundle=\(svc?.bundleId ?? "?")"
            + " pid=\(svc?.pid ?? 0) isAppRunning=\(svc?.isAppRunning ?? false)"
            + " hidden=\(d.view.isHidden) alpha=\(String(format: "%.2f", d.view.alpha))"
            + " maximized=\(d.isMaximized)"
            + " frame=(\(Int(f.origin.x)),\(Int(f.origin.y)),"
            + "\(Int(f.size.width))x\(Int(f.size.height)))"
    }

    private func windowCommand(app: String?, action: String) -> (Int, String) {
        onMain {
            guard #available(iOS 16.0, *) else {
                return (501, "window control needs iOS 16+")
            }
            let windows = self.guestWindows()
            guard let app, !app.isEmpty else {
                if action != "status" {
                    return (400, "usage: /window?app=<name or bundleId>"
                        + "&action=maximize|restore|minimize|status")
                }
                if windows.isEmpty { return (200, "windows: (none running)") }
                return (200, "windows:\n" + windows
                    .map { "  " + self.windowStatusLine($0) }
                    .joined(separator: "\n"))
            }
            let hits = windows.filter {
                $0.name == app || $0.uuid == app
                    || $0.decorated.appSceneVC?.bundleId?
                        .caseInsensitiveCompare(app) == .orderedSame
            }
            guard hits.count == 1, let target = hits.first else {
                if hits.isEmpty {
                    return (404, "guest window not running: \(app) (see /window)")
                }
                return (400, "ambiguous app '\(app)': "
                    + hits.map { $0.name }.joined(separator: ", "))
            }
            let d = target.decorated
            switch action {
            case "status":
                return (200, self.windowStatusLine(target))
            case "maximize":
                // 先读 isMaximized 再决定调不调 toggle，避免反向缩小。
                if d.isMaximized {
                    return (200, "already maximized\n"
                        + self.windowStatusLine(target))
                }
                d.view.isHidden = false
                d.view.alpha = 1
                d.maximizeWindow()
                LCEventLog.shared.record(type: "window",
                    detail: "maximize \(target.name)")
                return (202, "maximizing \(target.name)\n"
                    + self.windowStatusLine(target))
            case "restore":
                if !d.isMaximized && !d.view.isHidden {
                    return (200, "already restored\n"
                        + self.windowStatusLine(target))
                }
                d.view.isHidden = false
                d.view.alpha = 1
                if d.isMaximized { d.maximizeWindow() }
                LCEventLog.shared.record(type: "window",
                    detail: "restore \(target.name)")
                return (202, "restoring \(target.name)\n"
                    + self.windowStatusLine(target))
            case "minimize":
                if d.view.isHidden {
                    return (200, "already minimized\n"
                        + self.windowStatusLine(target))
                }
                d.minimizeWindow()
                LCEventLog.shared.record(type: "window",
                    detail: "minimize \(target.name)")
                return (202, "minimizing \(target.name)\n"
                    + self.windowStatusLine(target))
            default:
                return (400, "usage: /window?app=&action=maximize|restore|minimize|status")
            }
        }
    }

    private func settingsCommand(page: String) -> (Int, String) {
        onMain {
            let model = DataManager.shared.model
            let subpages = ["多任务", "画中画", "美颜", "音频",
                            "虚拟视频", "保活", "调试", "终端"]
            switch page {
            case "apps", "桌面", "应用":
                model.selectedTab = .apps
            case "tweaks", "模块":
                model.selectedTab = .tweaks
            case "sources", "源":
                model.selectedTab = .sources
            case "settings", "设置":
                model.selectedTab = .settings
            case let p where subpages.contains(p):
                model.selectedTab = .settings
                // selection 在 LCFeatureSettingsView，通知进二级页。
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    NotificationCenter.default.post(
                        name: Notification.Name("LCSettingsNavigate"),
                        object: nil, userInfo: ["page": p])
                }
            default:
                return (400, "usage: /settings?page=apps|tweaks|sources|settings|"
                    + subpages.joined(separator: "|") + "|源")
            }
            LCEventLog.shared.record(type: "settings",
                                     detail: "page=\(page)")
            return (202, "settings page=\(page) accepted tab=\(model.selectedTab)")
        }
    }

    // MARK: - mac20 顶部小横幅 + 回收站七天清理

    /// 顶部小横幅：改删/清理时显示文件，不弹大卡、不挡触摸，串行队列
    /// 逐条显示（批量清理每个文件都露脸）。无窗口（后台）时只记日志审计。
    private func showBanner(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.bannerQueue.append(text)
            self.log("banner \(text)")
            self.showNextBanner()
        }
    }

    private func showNextBanner() {
        guard !bannerShowing, !bannerQueue.isEmpty else { return }
        guard let window = mainWindow() else {
            bannerQueue.removeAll()
            return
        }
        bannerShowing = true
        let text = bannerQueue.removeFirst()
        if bannerView == nil {
            let view = UIView()
            view.backgroundColor = UIColor.black.withAlphaComponent(0.28)
            view.layer.cornerRadius = 16
            view.isUserInteractionEnabled = false
            let label = UILabel()
            label.textColor = .white
            label.font = .systemFont(ofSize: 13, weight: .medium)
            label.numberOfLines = 2
            label.lineBreakMode = .byTruncatingMiddle
            view.addSubview(label)
            bannerView = view
            bannerLabel = label
        }
        guard let view = bannerView, let label = bannerLabel else {
            bannerShowing = false
            return
        }
        let top = window.safeAreaInsets.top + 8
        view.frame = CGRect(x: 12, y: top,
                            width: max(120, window.bounds.width - 24),
                            height: 36)
        view.autoresizingMask = [.flexibleWidth]
        label.frame = view.bounds.insetBy(dx: 12, dy: 4)
        label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        label.text = text
        view.alpha = 0
        window.addSubview(view)
        UIView.animate(withDuration: 0.2) { view.alpha = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            guard let self else { return }
            UIView.animate(withDuration: 0.2, animations: {
                view.alpha = 0
            }) { _ in
                view.removeFromSuperview()
                self.bannerShowing = false
                self.showNextBanner()
            }
        }
    }

    /// 回收站保留七天：启动/回前台检查，过期真删。只动 LC-DebugTrash
    /// 内普通文件（路径前缀复验），目录跳过；入回收站时间优先取文件名前缀
    /// 时间戳（删除时写入），否则修改时间。审计逐条保留。
    private func cleanupExpiredTrash(reason: String) {
        queue.async { [weak self] in
            guard let self, !self.trashCleanupRunning else { return }
            self.trashCleanupRunning = true
            defer { self.trashCleanupRunning = false }
            let fm = FileManager.default
            let trash = LCPath.docPath
                .appendingPathComponent("LC-DebugTrash", isDirectory: true)
            guard let names = try? fm.contentsOfDirectory(atPath: trash.path),
                  !names.isEmpty else { return }
            let trashPrefix = trash.standardizedFileURL.path + "/"
            let cutoff = Date().addingTimeInterval(-7 * 24 * 3600)
            var deleted: [String] = []
            for name in names {
                let url = trash.appendingPathComponent(name)
                guard url.standardizedFileURL.path.hasPrefix(trashPrefix)
                else { continue }
                let info = self.entryInfo(url)
                if info.isDir { continue }
                var entered = info.modified
                if let stampText = name.split(separator: "-").first,
                   let stamp = TimeInterval(stampText),
                   stamp > 1_000_000_000,
                   stamp < Date().timeIntervalSince1970 + 86400 {
                    entered = Date(timeIntervalSince1970: stamp)
                }
                guard let entered, entered < cutoff else { continue }
                do {
                    try fm.removeItem(at: url)
                    deleted.append(name)
                    self.auditLog("TRASH-EXPIRE DELETE file=\(name) "
                        + "entered=\(self.isoDate(entered)) reason=\(reason)")
                } catch {
                    self.auditLog("TRASH-EXPIRE FAILED file=\(name) "
                        + "\(error.localizedDescription)")
                }
            }
            if !deleted.isEmpty {
                LCEventLog.shared.record(type: "sandbox",
                    detail: "trash expire deleted=\(deleted.count) "
                        + "reason=\(reason) files=\(deleted.joined(separator: ","))")
                self.log("trash cleanup deleted=\(deleted.count) "
                    + "expired>7d reason=\(reason)")
                self.showBanner("回收站清理：已删 \(deleted.count) 个过期文件"
                    + "（保留七天）\n\(deleted.first ?? "")")
            }
        }
    }

    // MARK: - REV3 D 沙盒改删（开关默认关；开关开=授权自动批准+横幅+审计）

    private var writeEnabled: Bool {
        LCUtils.appGroupUserDefault.bool(forKey: Self.writeEnabledKey)
    }

    private func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func fileSHA256(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return sha256Hex(data)
    }

    /// 禁改：.app bundle 内任何文件、LCContainerInfo.plist、证书/签名文件、
    /// 审计日志与回收站本身。
    private func forbiddenWriteReason(_ url: URL) -> String? {
        let comps = url.pathComponents
        if comps.contains(where: { $0.hasSuffix(".app") }) {
            return "inside .app bundle"
        }
        if comps.contains("_CodeSignature") { return "code signature" }
        let name = url.lastPathComponent
        if name == "LCContainerInfo.plist" { return "LCContainerInfo.plist" }
        if name == "LC-DebugAudit.log" { return "debug audit log" }
        if comps.contains("LC-DebugTrash") { return "debug trash" }
        let ext = url.pathExtension.lowercased()
        if ["p12", "cer", "crt", "mobileprovision", "provisionprofile"]
            .contains(ext) {
            return "certificate/signing file"
        }
        if name.lowercased().contains("certificate")
            || name.lowercased().contains("signing") {
            return "certificate/signing file"
        }
        return nil
    }

    private func auditLog(_ line: String) {
        let docs = LCPath.docPath
        let url = docs.appendingPathComponent("LC-DebugAudit.log")
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let text = "\(f.string(from: Date())) \(line)\n"
        if let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: Data(text.utf8))
        } else {
            try? Data(text.utf8).write(to: url, options: .atomic)
        }
    }

    private func enqueueWrite(path: String?, expectedSHA: String,
                              body: Data, opID: String) -> (Int, String) {
        guard writeEnabled else {
            LCEventLog.shared.record(type: "sandbox",
                detail: "write rejected 403 write-disabled path=\(path ?? "")",
                opID: opID)
            return (403, "sandbox write disabled (LCDebugWriteEnabled off)")
        }
        guard let path, !path.isEmpty else {
            return (400, "usage: POST /write?path=<path>&sha256=<expected|none> body=content")
        }
        guard body.count <= Self.maxWriteBytes else {
            return (413, "body too large: \(body.count) > \(Self.maxWriteBytes)")
        }
        let (guests, _) = guestSnapshots()
        let (url, error) = resolveSandboxPath(path, guests: guests)
        if let error { return error }
        guard let url else { return (500, "path resolution failed") }
        if let reason = forbiddenWriteReason(url) {
            return (403, "forbidden: \(reason): \(aliasPath(for: url))")
        }
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(
            atPath: url.path, isDirectory: &isDir)
        if exists && isDir.boolValue {
            return (400, "is a directory: \(aliasPath(for: url))")
        }
        // 期望 SHA256 前置校验：现有文件哈希须等于 sha256=，
        // 新文件须 sha256=none（或不带）。
        let expected = expectedSHA.lowercased()
        if exists {
            guard let current = fileSHA256(url) else {
                return (500, "cannot hash existing file")
            }
            if !expected.isEmpty && expected != current {
                return (409, "sha256 mismatch: expected=\(expected) "
                    + "current=\(current) path=\(aliasPath(for: url))")
            }
        } else if !expected.isEmpty && expected != "none" {
            return (409, "file does not exist but sha256=\(expected) "
                + "(use sha256=none for new file)")
        }
        let approval = Approval(
            id: opID, op: "write", alias: aliasPath(for: url), url: url,
            size: body.count, bodySHA256: sha256Hex(body),
            expectedSHA256: expected, status: "pending", detail: "",
            created: Date(), body: body)
        return enqueueApproval(approval)
    }

    private func enqueueDelete(path: String?, expectedSHA: String,
                               opID: String) -> (Int, String) {
        guard writeEnabled else {
            LCEventLog.shared.record(type: "sandbox",
                detail: "delete rejected 403 write-disabled path=\(path ?? "")",
                opID: opID)
            return (403, "sandbox write disabled (LCDebugWriteEnabled off)")
        }
        guard let path, !path.isEmpty else {
            return (400, "usage: POST /delete?path=<path>&sha256=<expected>")
        }
        let (guests, _) = guestSnapshots()
        let (url, error) = resolveSandboxPath(path, guests: guests)
        if let error { return error }
        guard let url else { return (500, "path resolution failed") }
        if let reason = forbiddenWriteReason(url) {
            return (403, "forbidden: \(reason): \(aliasPath(for: url))")
        }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(
            atPath: url.path, isDirectory: &isDir) else {
            return (404, "not found: \(aliasPath(for: url))")
        }
        guard !isDir.boolValue else {
            return (400, "is a directory (per-file only): \(aliasPath(for: url))")
        }
        guard let current = fileSHA256(url) else {
            return (500, "cannot hash existing file")
        }
        let expected = expectedSHA.lowercased()
        if !expected.isEmpty && expected != current {
            return (409, "sha256 mismatch: expected=\(expected) "
                + "current=\(current) path=\(aliasPath(for: url))")
        }
        let size = Int(entryInfo(url).size)
        let approval = Approval(
            id: opID, op: "delete", alias: aliasPath(for: url), url: url,
            size: size, bodySHA256: current,
            expectedSHA256: expected, status: "pending", detail: "",
            created: Date(), body: nil)
        return enqueueApproval(approval)
    }

    private func enqueueApproval(_ approval: Approval) -> (Int, String) {
        onMain {
            self.approvals.append(approval)
            if self.approvals.count > 50 {
                self.approvals.removeFirst(self.approvals.count - 50)
            }
        }
        LCEventLog.shared.record(type: "sandbox",
            detail: "\(approval.op) queued id=\(approval.id) "
                + "path=\(approval.alias) size=\(approval.size) "
                + "sha256=\(approval.bodySHA256)",
            opID: approval.id)
        auditLog("\(approval.id) \(approval.op) QUEUED path=\(approval.alias) "
            + "size=\(approval.size) sha256=\(approval.bodySHA256)")
        DispatchQueue.main.async { [weak self] in
            self?.presentNextApproval()
        }
        return (202, "queued id=\(approval.id) "
            + "op=\(approval.op) path=\(approval.alias) "
            + "size=\(approval.size) sha256=\(approval.bodySHA256); "
            + "write switch on = authorized, auto-approved with top "
            + "banner on device, poll /approvals")
    }

    private func approvalsText() -> String {
        onMain {
            var out = "writeEnabled=\(self.writeEnabled) "
                + "approvals=\(self.approvals.count)\n"
            for a in self.approvals.suffix(50) {
                out += "\(a.id) \(a.status) \(a.op) path=\(a.alias) "
                    + "size=\(a.size) sha256=\(a.bodySHA256)"
                    + (a.detail.isEmpty ? "" : " detail=\(a.detail)") + "\n"
            }
            return out
        }
    }

    /// mac20 批准改顶部小横幅：写开关开即用户授权，自动批准不弹大卡；
    /// 改删前横幅显示文件，执行后横幅报结果，审计全程保留。开关中途关掉
    /// 则拒绝执行（未授权绝对不动）。串行处理，一个完再下一个。
    private func presentNextApproval() {
        guard presentingApprovalID == nil,
              let next = approvals.first(where: { $0.status == "pending" })
        else { return }
        presentingApprovalID = next.id
        guard writeEnabled else {
            if let idx = approvals.firstIndex(where: { $0.id == next.id }) {
                approvals[idx].status = "rejected"
                approvals[idx].body = nil
                approvals[idx].detail = "write switch off at approve time"
            }
            auditLog("\(next.id) \(next.op) REJECTED write-disabled "
                + "path=\(next.alias)")
            LCEventLog.shared.record(type: "sandbox",
                detail: "\(next.op) rejected write-disabled id=\(next.id)",
                opID: next.id)
            showBanner("已拒绝（写开关已关）：\(next.alias)")
            presentingApprovalID = nil
            presentNextApproval()
            return
        }
        auditLog("\(next.id) \(next.op) AUTO-APPROVED "
            + "(write switch on = user authorization, banner shown) "
            + "path=\(next.alias) size=\(next.size) "
            + "sha256=\(next.bodySHA256)")
        showBanner("\(next.op == "delete" ? "清理" : "写入")：\(next.alias)")
        decideApproval(id: next.id, approved: true)
    }

    private func decideApproval(id: String, approved: Bool) {
        // presentingApprovalID 持有到执行完成，批量改删严格串行，
        // 横幅逐文件显示不交错。
        guard let idx = approvals.firstIndex(where: { $0.id == id }) else {
            presentingApprovalID = nil
            presentNextApproval()
            return
        }
        if !approved {
            presentingApprovalID = nil
            approvals[idx].status = "rejected"
            approvals[idx].body = nil
            auditLog("\(id) \(approvals[idx].op) REJECTED path=\(approvals[idx].alias)")
            LCEventLog.shared.record(type: "sandbox",
                detail: "\(approvals[idx].op) rejected id=\(id)",
                opID: id)
            presentNextApproval()
            return
        }
        approvals[idx].status = "approved"
        let approval = approvals[idx]
        // 执行在调试队列做 IO，结果回主线程更新队列状态。
        queue.async { [weak self] in
            guard let self else { return }
            let (ok, detail) = self.executeApproval(approval)
            DispatchQueue.main.async {
                if let i = self.approvals.firstIndex(
                    where: { $0.id == id }) {
                    self.approvals[i].status = ok ? "done" : "failed"
                    self.approvals[i].detail = detail
                    self.approvals[i].body = nil
                }
                self.showBanner(ok
                    ? "完成：\(approval.alias)"
                    : "失败：\(approval.alias) \(detail)")
                self.presentingApprovalID = nil
                self.presentNextApproval()
            }
        }
    }

    private func executeApproval(_ approval: Approval) -> (Bool, String) {
        // 批准时复验：开关仍开、路径仍合法、期望哈希仍对得上。
        guard writeEnabled else {
            auditLog("\(approval.id) \(approval.op) FAILED write-disabled-at-execute")
            return (false, "write disabled at execute time")
        }
        if let reason = forbiddenWriteReason(approval.url) {
            auditLog("\(approval.id) \(approval.op) FAILED forbidden \(reason)")
            return (false, "forbidden: \(reason)")
        }
        let fm = FileManager.default
        let exists = fm.fileExists(atPath: approval.url.path)
        if !approval.expectedSHA256.isEmpty
            && approval.expectedSHA256 != "none" {
            guard exists, fileSHA256(approval.url) == approval.expectedSHA256
            else {
                auditLog("\(approval.id) \(approval.op) FAILED sha256-changed")
                LCEventLog.shared.record(type: "sandbox",
                    detail: "\(approval.op) failed sha256-changed id=\(approval.id)",
                    opID: approval.id)
                return (false, "sha256 changed since queue (409 equivalent)")
            }
        }
        do {
            if approval.op == "write" {
                guard let body = approval.body else {
                    return (false, "body missing")
                }
                let dir = approval.url.deletingLastPathComponent()
                try fm.createDirectory(at: dir,
                                       withIntermediateDirectories: true)
                // 原子写：同目录临时文件 + replace/move。
                let tmp = dir.appendingPathComponent(
                    ".lc-debug-write-\(approval.id).tmp")
                try body.write(to: tmp, options: .atomic)
                if exists {
                    _ = try fm.replaceItemAt(approval.url,
                                             withItemAt: tmp)
                } else {
                    try fm.moveItem(at: tmp, to: approval.url)
                }
                auditLog("\(approval.id) write DONE path=\(approval.alias) "
                    + "size=\(body.count) sha256=\(approval.bodySHA256)")
                LCEventLog.shared.record(type: "sandbox",
                    detail: "write done id=\(approval.id) path=\(approval.alias)",
                    opID: approval.id)
                return (true, "written \(body.count) bytes")
            } else {
                // 删除先移回收站目录，不直接删。
                let trash = LCPath.docPath
                    .appendingPathComponent("LC-DebugTrash", isDirectory: true)
                try fm.createDirectory(at: trash,
                                       withIntermediateDirectories: true)
                let stamp = Int(Date().timeIntervalSince1970)
                let dest = trash.appendingPathComponent(
                    "\(stamp)-\(approval.id)-\(approval.url.lastPathComponent)")
                try fm.moveItem(at: approval.url, to: dest)
                auditLog("\(approval.id) delete DONE path=\(approval.alias) "
                    + "trash=\(dest.lastPathComponent) "
                    + "sha256=\(approval.bodySHA256)")
                LCEventLog.shared.record(type: "sandbox",
                    detail: "delete done id=\(approval.id) "
                        + "path=\(approval.alias) trash=\(dest.lastPathComponent)",
                    opID: approval.id)
                return (true, "moved to LC-DebugTrash/\(dest.lastPathComponent)")
            }
        } catch {
            auditLog("\(approval.id) \(approval.op) FAILED \(error.localizedDescription)")
            LCEventLog.shared.record(type: "sandbox",
                detail: "\(approval.op) failed id=\(approval.id) \(error.localizedDescription)",
                opID: approval.id)
            return (false, error.localizedDescription)
        }
    }

    // MARK: - REV3 E 主线程卡顿探针

    private func startStallWatchdog() {
        guard stallTimer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 1, repeating: 1)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            if let sent = self.lastMainPingSent {
                let delay = Date().timeIntervalSince(sent)
                if delay > 0.5 {
                    self.lastMainStallMs = Int(delay * 1000)
                    LCEventLog.shared.record(type: "main-stall",
                        detail: "main thread unresponsive \(self.lastMainStallMs)ms")
                }
            }
            self.lastMainPingSent = Date()
            let sent = self.lastMainPingSent
            DispatchQueue.main.async { [weak self] in
                if self?.lastMainPingSent == sent {
                    self?.lastMainPingSent = nil
                }
            }
        }
        timer.resume()
        stallTimer = timer
    }

    private func statusText() -> String {
        var out = "relay: \(relayStatusText)\n"
        out += "listener: \(isRunning ? "listening port \(Self.port)" : "stopped")\n"
        out += "address:\n\(displayAddress)\n"
        // REV3 E: /status 扩 PiP/窗口/主线程/沙盒写状态。
        out += "writeEnabled=\(writeEnabled) events=\(LCEventLog.shared.count) "
        out += "lastMainStallMs=\(lastMainStallMs)\n"
        out += onMainTimeout("main busy (PiP capture), status partial\n") { () -> String in
            var extra = ""
            if #available(iOS 16.0, *) {
                extra += self.pipStatusText(PiPManager.shared!)
                let windows = self.guestWindows()
                extra += "windows=\(windows.count)\n"
                for w in windows {
                    extra += "  " + self.windowStatusLine(w) + "\n"
                }
            }
            extra += "approvals pending="
            extra += "\(self.approvals.filter { $0.status == "pending" }.count)\n"
            return extra
        }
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
        LCEventLog.shared.record(type: "tap",
            detail: "tap \(Int(point.x)),\(Int(point.y))")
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
        LCEventLog.shared.record(type: "swipe",
            detail: "swipe \(Int(from.x)),\(Int(from.y))->\(Int(to.x)),\(Int(to.y))")
        return (true, "swipe \(Int(from.x)),\(Int(from.y)) -> \(Int(to.x)),\(Int(to.y)) sent")
    }
}
