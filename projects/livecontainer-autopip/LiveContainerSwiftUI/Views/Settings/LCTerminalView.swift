//
//  LCTerminalView.swift
//  LiveContainerSwiftUI
//
//  终端页（mac15）：六种模式并列可选——
//  1. SSH 服务器：配置增删改 + 密码钥匙串。SSH 内核（libssh2/NMSSH）
//     没编进工程，iOS 系统框架也没有 SSH 客户端，自写 SSH 协议栈
//     （密钥交换+加密+通道）不是一个文件能塞下的，所以本轮做不到真登录，
//     页内明说；能做的是 TCP 连通+读服务器横幅探测（不发密码）。
//  2. ADB shell（本机虚拟机）：自实现 ADB wire protocol 客户端
//     （NWConnection），默认连 127.0.0.1:5555 进 Andarium 安卓 shell，
//     连接后有 su 按钮（能不能 root 看虚拟机本身有没有 su）。
//  3. 本地命令行：内置命令作用于 LC 容器内目录（Documents/AppGroup/
//     客体目录/tmp），路径锁在沙盒内； iOS 禁止 fork/exec 任意二进制，
//     没有真 shell、跑不了脚本和外部程序，页内明说。
//  4. 端口转发：NWListener 本地监听 -> NWConnection 转发到目标
//     host:port，规则可增删启停。只在 App 前台活着，后台会被系统挂起；
//     监听绑所有网卡，局域网也能连进来，页内明说。
//  5. 文件传输：本地文件浏览/导入/导出；ADB push/pull 走 sync 协议
//     真实现；原始 TCP 收发文件（无协议头，靠对方关连接判结束）。
//  6. 原始 TCP：明文 telnet 式过渡模式，没有加密，绝不要输密码。
//
//  沙盒边界（页内同步明说）：拿不到 iOS 系统 root、进不了别的 App
//  容器、读不了系统目录；权限最大也只到 LC 自己容器 + AppGroup +
//  网络能连到的东西（虚拟机 ADB、局域网/公网服务器）。
//
//  配置存 AppGroup UserDefaults，不写死任何服务器；密码不进
//  UserDefaults——要存只存 Keychain（按服务器 UUID 分条）。
//

import SwiftUI
import Network
import Security
import UniformTypeIdentifiers

// MARK: - 服务器配置

struct LCTerminalServer: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String = ""
    var host: String = ""
    var port: Int = 22
    var username: String = ""

    var displayTitle: String {
        name.isEmpty ? host : name
    }
    var subtitle: String {
        let user = username.isEmpty ? "" : "\(username)@"
        return "\(user)\(host):\(port)"
    }
}

final class LCTerminalServerStore: ObservableObject {
    @Published private(set) var servers: [LCTerminalServer] = []
    private static let defaultsKey = "LCTerminalServers"

    init() { load() }

    func load() {
        guard let data = LCUtils.appGroupUserDefault.data(forKey: Self.defaultsKey),
              let decoded = try? JSONDecoder().decode([LCTerminalServer].self, from: data)
        else {
            servers = []
            return
        }
        servers = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(servers) {
            LCUtils.appGroupUserDefault.set(data, forKey: Self.defaultsKey)
        }
    }

    func upsert(_ server: LCTerminalServer) {
        if let idx = servers.firstIndex(where: { $0.id == server.id }) {
            servers[idx] = server
        } else {
            servers.append(server)
        }
        save()
    }

    func delete(at offsets: IndexSet) {
        for idx in offsets {
            LCTerminalKeychain.deletePassword(for: servers[idx].id)
        }
        servers.remove(atOffsets: offsets)
        save()
    }
}

// MARK: - Keychain（密码唯一落盘处）

enum LCTerminalKeychain {
    private static let service = "com.kdt.lc.terminal"

    private static func query(for id: UUID) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id.uuidString,
        ]
    }

    static func password(for id: UUID) -> String? {
        var q = query(for: id)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    static func setPassword(_ password: String, for id: UUID) -> Bool {
        deletePassword(for: id)
        guard !password.isEmpty else { return true }
        var q = query(for: id)
        q[kSecValueData as String] = Data(password.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }

    static func deletePassword(for id: UUID) {
        SecItemDelete(query(for: id) as CFDictionary)
    }
}

// MARK: - 模式与连接状态

enum LCTerminalMode: String, CaseIterable, Identifiable {
    case ssh = "SSH 服务器"
    case adb = "ADB shell（本机虚拟机）"
    case local = "本地命令行（容器内）"
    case portForward = "端口转发"
    case fileTransfer = "文件传输"
    case rawTCP = "原始 TCP（明文）"
    var id: String { rawValue }
}

enum LCTerminalPhase: Equatable {
    case idle
    case connecting
    case connected
    case disconnected(String)
    case failed(String)

    var text: String {
        switch self {
        case .idle: return "未连接"
        case .connecting: return "连接中…"
        case .connected: return "已连接"
        case .disconnected(let why): return "已断开（\(why)）"
        case .failed(let why): return "连接失败（\(why)）"
        }
    }
    var isConnected: Bool { self == .connected }
    var isBusy: Bool { self == .connecting }
}

// MARK: - ADB wire protocol 基础
//
// ADB 消息 = 24 字节小端消息头 + payload：
//   uint32 command      命令字（ASCII 四字母按小端读，如 "CNXN"）
//   uint32 arg0
//   uint32 arg1
//   uint32 data_length  payload 长度
//   uint32 data_check   payload 所有字节之和（mod 2^32），不是 CRC
//   uint32 magic        command ^ 0xFFFFFFFF
// 常用命令：CNXN 握手 / AUTH 授权 / OPEN 开流 / OKAY 流控确认 /
//           WRTE 写数据 / CLSE 关流。
// 流控：发一个 WRTE 必须等对方回 OKAY 才能发下一个；收到 WRTE
// 必须回 OKAY。OPEN 的 payload 是服务名 + '\0'，如 "shell:"、"sync:"。

enum LCADBWire {
    static let cnxn: UInt32 = 0x4E58_4E43  // "CNXN"
    static let auth: UInt32 = 0x4854_5541  // "AUTH"
    static let open: UInt32 = 0x4E45_504F  // "OPEN"
    static let okay: UInt32 = 0x5941_4B4F  // "OKAY"
    static let clse: UInt32 = 0x4553_4C43  // "CLSE"
    static let wrte: UInt32 = 0x4554_5257  // "WRTE"

    static let version: UInt32 = 0x0100_0000
    static let maxData: UInt32 = 256 * 1024
    static let headerSize = 24

    // AUTH arg0 类型：1=TOKEN（服务器发挑战）、2=SIGNATURE、3=RSAPUBLICKEY
    static let authToken: UInt32 = 1

    static func encode(command: UInt32, arg0: UInt32, arg1: UInt32,
                       payload: Data = Data()) -> Data {
        var out = Data(capacity: headerSize + payload.count)
        func le32(_ v: UInt32) {
            out.append(UInt8(v & 0xFF))
            out.append(UInt8((v >> 8) & 0xFF))
            out.append(UInt8((v >> 16) & 0xFF))
            out.append(UInt8((v >> 24) & 0xFF))
        }
        le32(command)
        le32(arg0)
        le32(arg1)
        le32(UInt32(payload.count))
        le32(payload.reduce(UInt32(0)) { $0 &+ UInt32($1) })
        le32(command ^ 0xFFFF_FFFF)
        out.append(payload)
        return out
    }

    struct Message {
        let command: UInt32
        let arg0: UInt32
        let arg1: UInt32
        let payload: Data
    }

    /// 从累积缓冲里尽量拆完整消息；半包留在 buffer 里等下一段。
    /// 头校验不过（magic/校验和/超长）返回 nil 表示协议错，调用方断开。
    static func drain(_ buffer: inout Data) -> [Message]? {
        func le32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
            UInt32(bytes[offset])
                | UInt32(bytes[offset + 1]) << 8
                | UInt32(bytes[offset + 2]) << 16
                | UInt32(bytes[offset + 3]) << 24
        }
        var messages: [Message] = []
        while buffer.count >= headerSize {
            let head = [UInt8](buffer.prefix(headerSize))
            let command = le32(head, 0)
            let arg0 = le32(head, 4)
            let arg1 = le32(head, 8)
            let length = le32(head, 12)
            let check = le32(head, 16)
            let magic = le32(head, 20)
            guard magic == (command ^ 0xFFFF_FFFF), length <= 4 * 1024 * 1024 else {
                return nil
            }
            let total = headerSize + Int(length)
            guard buffer.count >= total else { break }
            let payload = buffer.subdata(in: headerSize..<total)
            guard payload.reduce(UInt32(0), { $0 &+ UInt32($1) }) == check else {
                return nil
            }
            messages.append(Message(command: command, arg0: arg0, arg1: arg1, payload: payload))
            buffer.removeSubrange(0..<total)
        }
        return messages
    }

    static func name(of command: UInt32) -> String {
        let bytes = [UInt8(command & 0xFF), UInt8((command >> 8) & 0xFF),
                     UInt8((command >> 16) & 0xFF), UInt8((command >> 24) & 0xFF)]
        return String(decoding: bytes, as: UTF8.self)
    }
}

// MARK: - 会话状态机（SSH 探测 / ADB shell / 原始 TCP / 本地命令）

final class LCTerminalSession: ObservableObject {
    @Published private(set) var phase: LCTerminalPhase = .idle
    @Published private(set) var output: String = ""
    @Published private(set) var activeMode: LCTerminalMode = .ssh
    @Published private(set) var localCWD: URL = LCPath.docPath

    private var connection: NWConnection?
    private let queue = DispatchQueue(label: "com.kdt.lc.terminal")
    private static let maxOutputChars = 120_000
    private var connectTimeout: DispatchWorkItem?

    // ADB 流状态（只在主线程动，收包先切主线程再处理）
    private var adbBuffer = Data()
    private var adbLocalID: UInt32 = 0
    private var adbRemoteID: UInt32 = 0
    private var adbPeerMaxData: Int = 4096
    private var adbService = "shell:"
    private var adbStreamOpen = false
    private var adbAwaitingOkay = false
    private var adbSendQueue: [Data] = []

    func log(_ text: String) { append(text) }
    func clearOutput() { output = "" }

    private func append(_ text: String) {
        output += text
        if output.count > Self.maxOutputChars {
            output = String(output.suffix(Self.maxOutputChars / 2))
        }
    }

    // MARK: 连接入口

    func connect(server: LCTerminalServer, mode: LCTerminalMode,
                 adbHost: String = "127.0.0.1", adbPort: Int = 5555) {
        disconnect(silent: true)
        activeMode = mode
        switch mode {
        case .ssh:
            probeSSH(server: server)
        case .adb:
            connectADB(host: adbHost, port: adbPort)
        case .rawTCP:
            connectRawTCP(server: server)
        case .local:
            activateLocal()
        case .portForward, .fileTransfer:
            phase = .idle
            append("[\(mode.rawValue)] 在上方面板里操作，不用点连接。\n")
        }
    }

    func disconnect(silent: Bool = false) {
        connectTimeout?.cancel()
        connectTimeout = nil
        if activeMode == .adb, adbStreamOpen, let connection {
            let clse = LCADBWire.encode(command: LCADBWire.clse,
                                         arg0: adbLocalID, arg1: adbRemoteID)
            connection.send(content: clse, completion: .contentProcessed { _ in })
        }
        connection?.cancel()
        connection = nil
        adbStreamOpen = false
        adbSendQueue = []
        adbAwaitingOkay = false
        adbBuffer = Data()
        if !silent {
            phase = .disconnected("手动断开")
            append("[已断开]\n")
        } else if phase.isConnected || phase.isBusy {
            phase = .idle
        }
    }

    private func armConnectTimeout(seconds: Double, message: String) {
        connectTimeout?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.phase.isBusy else { return }
            self.phase = .failed(message)
            self.append("[超时] \(message)\n")
            self.connection?.cancel()
            self.connection = nil
        }
        connectTimeout = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    // MARK: SSH（内核未接入：只做横幅探测，绝不发密码）

    private func probeSSH(server: LCTerminalServer) {
        guard !server.host.isEmpty,
              let port = NWEndpoint.Port(rawValue: UInt16(clamping: server.port)) else {
            phase = .failed("地址或端口不对")
            return
        }
        phase = .connecting
        append("[SSH] 内核待接入（libssh2/NMSSH 没编进工程，系统也没有 SSH 客户端），"
               + "真登录做不到。下面只探测 \(server.host):\(server.port) 通不通、"
               + "读一行服务器横幅，不发用户名密码。\n")
        let conn = NWConnection(host: NWEndpoint.Host(server.host), port: port, using: .tcp)
        connection = conn
        armConnectTimeout(seconds: 8, message: "连不上 \(server.host):\(server.port)，检查地址/端口/网络")
        conn.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                guard let self, self.connection === conn else { return }
                switch state {
                case .ready:
                    conn.receive(minimumIncompleteLength: 1, maximumLength: 4096) { data, _, _, _ in
                        DispatchQueue.main.async {
                            guard self.connection === conn else { return }
                            self.connectTimeout?.cancel()
                            let banner = data.map { String(decoding: $0, as: UTF8.self) } ?? ""
                            let line = banner.split(separator: "\n").first.map(String.init) ?? ""
                            self.append("[SSH] TCP 通了，服务器横幅：\(line.isEmpty ? "（没读到）" : line)\n"
                                        + "[SSH] 到此为止：没有 SSH 内核，登不进去。密码已存钥匙串，"
                                        + "等 libssh2 编入那轮直接用。临时办法：原始 TCP 只能看横幅；"
                                        + "真要登服务器，先用别的 SSH App。\n")
                            self.phase = .disconnected("仅探测，未登录（SSH 内核待接入）")
                            conn.cancel()
                            self.connection = nil
                        }
                    }
                case .waiting(let err), .failed(let err):
                    self.connectTimeout?.cancel()
                    self.phase = .failed(err.localizedDescription)
                    self.connection = nil
                case .cancelled:
                    self.connection = nil
                default:
                    break
                }
            }
        }
        conn.start(queue: queue)
    }

    // MARK: ADB shell

    private func connectADB(host: String, port: Int) {
        let host = host.trimmingCharacters(in: .whitespaces)
        guard !host.isEmpty, (1...65535).contains(port),
              let nwPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
            phase = .failed("ADB 地址或端口不对")
            return
        }
        phase = .connecting
        adbBuffer = Data()
        adbLocalID = 1
        adbRemoteID = 0
        adbService = "shell:"
        adbStreamOpen = false
        adbAwaitingOkay = false
        adbSendQueue = []
        append("[ADB] 连接 \(host):\(port) …（Andarium 里要先开 adbd TCP 5555，"
               + "没开会超时；su 能不能用看虚拟机有没有 root）\n")
        let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        connection = conn
        armConnectTimeout(seconds: 8,
                          message: "ADB 连不上 \(host):\(port)：虚拟机没开、adbd 没开 TCP 5555、"
                                   + "或端口被改了。先在 Andarium 里确认 ADB 调试已开")
        conn.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                guard let self, self.connection === conn else { return }
                switch state {
                case .ready:
                    // CNXN 握手：arg0=协议版本，arg1=我方最大 payload，
                    // payload 是 host 横幅。不声明 shell_v2 等 feature，
                    // 对方就按老式 raw shell 给数据，省得还要拆 v2 分帧。
                    let hello = LCADBWire.encode(
                        command: LCADBWire.cnxn,
                        arg0: LCADBWire.version,
                        arg1: LCADBWire.maxData,
                        payload: Data("host::\0".utf8))
                    conn.send(content: hello, completion: .contentProcessed { _ in })
                    self.adbReceive(on: conn)
                case .waiting(let err), .failed(let err):
                    self.connectTimeout?.cancel()
                    if !self.phase.isConnected {
                        self.phase = .failed(err.localizedDescription)
                    } else {
                        self.phase = .disconnected(err.localizedDescription)
                    }
                    self.connection = nil
                    self.adbStreamOpen = false
                case .cancelled:
                    self.connection = nil
                    self.adbStreamOpen = false
                default:
                    break
                }
            }
        }
        conn.start(queue: queue)
    }

    private func adbReceive(on conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            DispatchQueue.main.async {
                guard self.connection === conn else { return }
                if let data, !data.isEmpty {
                    self.adbBuffer.append(data)
                    guard let messages = LCADBWire.drain(&self.adbBuffer) else {
                        self.append("[ADB] 协议校验失败（magic/校验和对不上），对方可能不是 adbd，断开。\n")
                        self.phase = .failed("ADB 协议校验失败")
                        self.disconnect(silent: true)
                        self.phase = .failed("ADB 协议校验失败")
                        return
                    }
                    for message in messages {
                        self.handleADB(message, on: conn)
                        if self.connection !== conn { return }
                    }
                }
                if isComplete || error != nil {
                    if self.phase.isConnected || self.phase.isBusy {
                        self.phase = .disconnected(error?.localizedDescription ?? "虚拟机关闭了连接")
                        self.append("[ADB] 连接已关闭。\n")
                    }
                    self.connection = nil
                    self.adbStreamOpen = false
                    conn.cancel()
                    return
                }
                self.adbReceive(on: conn)
            }
        }
    }

    private func handleADB(_ message: LCADBWire.Message, on conn: NWConnection) {
        switch message.command {
        case LCADBWire.cnxn:
            // arg1 = 对方最大 payload；payload 是 device 横幅（含 features）。
            adbPeerMaxData = max(1024, Int(message.arg1))
            let banner = String(decoding: message.payload, as: UTF8.self)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\0\n"))
            append("[ADB] 握手成功：\(banner.isEmpty ? "device" : banner)\n")
            openADBShell(service: adbService, on: conn)

        case LCADBWire.auth:
            // 服务器要求授权（AUTH TOKEN 挑战）。真授权要 RSA 私钥签名 +
            // 把公钥发过去等设备上点「允许」，本页没做密钥管理，做不到；
            // 明说并断开，不假装。虚拟机若关了 ADB 授权就不会走到这。
            connectTimeout?.cancel()
            append("[ADB] 虚拟机要求 ADB 授权（AUTH），本页还没做 RSA 密钥授权，做不到。\n"
                   + "办法：在 Andarium/安卓设置里关掉 ADB 授权验证（或开「USB 调试」后"
                   + "在虚拟机里确认授权弹窗），再重连。\n")
            phase = .failed("需要 ADB 授权（本页未实现 RSA 授权）")
            conn.cancel()
            connection = nil

        case LCADBWire.okay:
            if !adbStreamOpen, message.arg1 == adbLocalID {
                adbRemoteID = message.arg0
                adbStreamOpen = true
                connectTimeout?.cancel()
                phase = .connected
                append("[ADB] shell 已打开（\(adbService)）。输入命令回车发送；"
                       + "点 su 按钮可尝试提 root（虚拟机没 root 就会报 not found/permission denied）。\n")
                flushADBSendQueue(on: conn)
            } else if message.arg1 == adbLocalID {
                adbAwaitingOkay = false
                flushADBSendQueue(on: conn)
            }

        case LCADBWire.wrte:
            guard message.arg1 == adbLocalID else { return }
            let text = Self.stripANSI(String(decoding: message.payload, as: UTF8.self))
            append(text)
            let okay = LCADBWire.encode(command: LCADBWire.okay,
                                         arg0: adbLocalID, arg1: adbRemoteID)
            conn.send(content: okay, completion: .contentProcessed { _ in })

        case LCADBWire.clse:
            if !adbStreamOpen, adbService == "shell:" {
                // shell: 被拒，再试 shell,raw:（无 PTY 转换的老式服务名）
                append("[ADB] shell: 被拒，改试 shell,raw: …\n")
                adbService = "shell,raw:"
                adbLocalID &+= 1
                openADBShell(service: adbService, on: conn)
            } else {
                let reply = LCADBWire.encode(command: LCADBWire.clse,
                                              arg0: adbLocalID, arg1: adbRemoteID)
                conn.send(content: reply, completion: .contentProcessed { _ in })
                phase = .disconnected("安卓 shell 已退出")
                append("[ADB] shell 已退出（CLSE）。\n")
                adbStreamOpen = false
                conn.cancel()
                connection = nil
            }

        default:
            append("[ADB] 收到未知消息 \(LCADBWire.name(of: message.command))，忽略。\n")
        }
    }

    private func openADBShell(service: String, on conn: NWConnection) {
        let open = LCADBWire.encode(command: LCADBWire.open,
                                     arg0: adbLocalID, arg1: 0,
                                     payload: Data((service + "\0").utf8))
        conn.send(content: open, completion: .contentProcessed { _ in })
    }

    /// ADB 发送队列：WRTE 分片不超过对方 maxdata，且等 OKAY 才发下一片。
    private func enqueueADB(_ data: Data) {
        guard adbStreamOpen, let conn = connection else {
            append("[ADB 未连接，内容没发出去]\n")
            return
        }
        var offset = 0
        let chunkSize = max(512, adbPeerMaxData)
        while offset < data.count {
            let end = min(data.count, offset + chunkSize)
            adbSendQueue.append(data.subdata(in: offset..<end))
            offset = end
        }
        flushADBSendQueue(on: conn)
    }

    private func flushADBSendQueue(on conn: NWConnection) {
        guard adbStreamOpen, !adbAwaitingOkay, !adbSendQueue.isEmpty else { return }
        let chunk = adbSendQueue.removeFirst()
        adbAwaitingOkay = true
        let wrte = LCADBWire.encode(command: LCADBWire.wrte,
                                     arg0: adbLocalID, arg1: adbRemoteID,
                                     payload: chunk)
        conn.send(content: wrte, completion: .contentProcessed { [weak self] err in
            if let err {
                DispatchQueue.main.async {
                    self?.append("[ADB 发送失败 \(err.localizedDescription)]\n")
                    self?.adbAwaitingOkay = false
                }
            }
        })
    }

    /// su 按钮：连上后一键发 su。成不成看虚拟机 root 情况，输出会自己说话。
    func sendSU() {
        guard activeMode == .adb, phase.isConnected else {
            append("[su] 先连上 ADB shell 再点。\n")
            return
        }
        enqueueADB(Data("su\n".utf8))
    }

    // MARK: 原始 TCP

    private func connectRawTCP(server: LCTerminalServer) {
        guard !server.host.isEmpty,
              let port = NWEndpoint.Port(rawValue: UInt16(clamping: server.port)) else {
            phase = .failed("地址或端口不对")
            return
        }
        phase = .connecting
        append("[TCP] 明文连接 \(server.host):\(server.port) …（非 SSH，无加密，不要输密码）\n")
        let conn = NWConnection(host: NWEndpoint.Host(server.host), port: port, using: .tcp)
        connection = conn
        armConnectTimeout(seconds: 8, message: "连不上 \(server.host):\(server.port)")
        conn.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                guard let self, self.connection === conn else { return }
                switch state {
                case .ready:
                    self.connectTimeout?.cancel()
                    self.phase = .connected
                    self.append("[TCP] 已连接。输入一行回车发送；特殊键发原始字节。\n")
                    self.tcpReceive(on: conn)
                case .waiting(let err), .failed(let err):
                    self.connectTimeout?.cancel()
                    self.phase = .failed(err.localizedDescription)
                    self.connection = nil
                case .cancelled:
                    if self.phase.isConnected || self.phase.isBusy {
                        self.phase = .disconnected("已取消")
                    }
                    self.connection = nil
                default:
                    break
                }
            }
        }
        conn.start(queue: queue)
    }

    private func tcpReceive(on conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                let cleaned = Self.stripTelnetIAC(data, replyOn: conn)
                if !cleaned.isEmpty {
                    let text = Self.stripANSI(String(decoding: cleaned, as: UTF8.self))
                    DispatchQueue.main.async { self.append(text) }
                }
            }
            if isComplete || error != nil {
                DispatchQueue.main.async {
                    guard self.connection === conn else { return }
                    self.phase = .disconnected(error?.localizedDescription ?? "对方关闭")
                    self.connection = nil
                }
                conn.cancel()
                return
            }
            self.tcpReceive(on: conn)
        }
    }

    // MARK: 输入分发

    /// 发一行。本地模式直接执行内置命令；ADB 发 WRTE（PTY 自己回显，
    /// 不本地回显免得双份）；原始 TCP 本地回显 + CRLF。
    func sendLine(_ line: String) {
        switch activeMode {
        case .local:
            append("$ \(line)\n")
            runLocalCommand(line)
        case .adb:
            guard phase.isConnected else {
                append("[ADB 未连接，内容没发出去]\n")
                return
            }
            enqueueADB(Data((line + "\n").utf8))
        case .rawTCP:
            append("> \(line)\n")
            sendTCP(Data((line + "\r\n").utf8))
        case .ssh, .portForward, .fileTransfer:
            append("[当前模式不能这样发：SSH 未登录 / 转发与文件传输在上方面板操作]\n")
        }
    }

    func sendRaw(_ data: Data, label: String) {
        switch activeMode {
        case .adb:
            guard phase.isConnected else {
                append("[\(label)] ADB 未连接，没发出去\n")
                return
            }
            enqueueADB(data)
        case .rawTCP:
            guard phase.isConnected else {
                append("[\(label)] 未连接，没发出去\n")
                return
            }
            append("[\(label)]\n")
            sendTCP(data)
        case .local:
            append("[\(label)] 本地模式没有进程可发信号，特殊键无效（清屏用 clear）\n")
        default:
            append("[\(label)] 当前模式用不上特殊键\n")
        }
    }

    private func sendTCP(_ data: Data) {
        guard let connection, phase.isConnected else {
            append("[未连接，内容没发出去]\n")
            return
        }
        connection.send(content: data, completion: .contentProcessed { [weak self] err in
            if let err {
                DispatchQueue.main.async {
                    self?.append("[发送失败 \(err.localizedDescription)]\n")
                }
            }
        })
    }

    private static func stripTelnetIAC(_ data: Data, replyOn conn: NWConnection) -> Data {
        let bytes = [UInt8](data)
        var out: [UInt8] = []
        var reply: [UInt8] = []
        var i = 0
        while i < bytes.count {
            if bytes[i] == 0xFF, i + 1 < bytes.count {
                let cmd = bytes[i + 1]
                if cmd == 0xFF {
                    out.append(0xFF)
                    i += 2
                } else if (251...254).contains(cmd), i + 2 < bytes.count {
                    if cmd == 251 { reply += [0xFF, 254, bytes[i + 2]] }
                    if cmd == 253 { reply += [0xFF, 252, bytes[i + 2]] }
                    i += 3
                } else {
                    i += 2
                }
            } else {
                out.append(bytes[i])
                i += 1
            }
        }
        if !reply.isEmpty {
            conn.send(content: Data(reply), completion: .contentProcessed { _ in })
        }
        return Data(out)
    }

    private static let ansiRegex = try? NSRegularExpression(
        pattern: "\u{1B}(\\[[0-9;?]*[ -/]*[@-~]|\\][^\u{07}]*\u{07}|.)")

    static func stripANSI(_ text: String) -> String {
        guard let ansiRegex else { return text }
        let range = NSRange(text.startIndex..., in: text)
        return ansiRegex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
    }
}

// MARK: - 本地命令行（容器内内置命令）
//
// 边界写死：只能在 LC 自己的 Documents / AppGroup(LiveContainer) /
// Library / Caches / tmp 里活动（客体容器就在 Documents/Data 与
// AppGroup/Data 下面）。路径解析后逐个核对落在允许根目录内，
// 符号链接跳出去也拦。iOS 沙盒外（系统目录、别的 App、真 root）
// 一律进不去；也没有 fork/exec，外部二进制和脚本跑不了——
// 这里是内置命令解释器，不是真 shell。管道/重定向只支持
// echo 的 > 与 >>，多命令用 ; 分隔。

extension LCTerminalSession {

    static var localRoots: [(name: String, url: URL)] {
        let fm = FileManager.default
        var roots: [(String, URL)] = [
            ("Documents", LCPath.docPath),
            ("AppGroup", LCPath.lcGroupDocPath),
        ]
        if let library = fm.urls(for: .libraryDirectory, in: .userDomainMask).first {
            roots.append(("Library", library))
        }
        if let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask).first {
            roots.append(("Caches", caches))
        }
        roots.append(("tmp", fm.temporaryDirectory))
        // 去重（AppGroup 拿不到时 lcGroupDocPath 会退回 docPath）
        var seen = Set<String>()
        return roots.filter { seen.insert($0.1.standardizedFileURL.path).inserted }
    }

    func activateLocal() {
        activeMode = .local
        phase = .connected
        append("[本地] 内置命令，当前目录 \(displayPath(localCWD))\n"
               + "[本地] 只能操作 LC 容器内（Documents/AppGroup/客体目录/tmp），"
               + "沙盒外进不去、没有 root、跑不了外部程序。输 help 看命令。\n")
    }

    func jumpLocal(to url: URL) {
        guard isAllowed(url) else {
            append("[本地] \(url.path) 在沙盒允许范围外，拦下。\n")
            return
        }
        // 共享客体等目录可能还没建，跳过去前先建好，免得 ls 直接报错
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        localCWD = url.standardizedFileURL
        append("[本地] cd \(displayPath(localCWD))\n")
    }

    private func canonical(_ url: URL) -> URL {
        url.standardizedFileURL.resolvingSymlinksInPath().standardizedFileURL
    }

    func isAllowed(_ url: URL) -> Bool {
        let path = canonical(url).path
        return Self.localRoots.contains { root in
            let rootPath = canonical(root.url).path
            return path == rootPath || path.hasPrefix(rootPath + "/")
        }
    }

    func displayPath(_ url: URL) -> String {
        let path = canonical(url).path
        for root in Self.localRoots {
            let rootPath = canonical(root.url).path
            if path == rootPath { return root.name + "/" }
            if path.hasPrefix(rootPath + "/") {
                return root.name + "/" + String(path.dropFirst(rootPath.count + 1))
            }
        }
        return path
    }

    /// 解析用户给的路径：~ = Documents，@group/@containers/@shared/
    /// @tweaks/@tmp 是别名，绝对路径必须是容器内真实路径，
    /// 其余按当前目录相对解析。落到允许范围外返回 nil。
    func resolveLocal(_ arg: String) -> URL? {
        var text = arg
        let aliases: [(String, URL)] = [
            ("@group", LCPath.lcGroupDocPath),
            ("@containers", LCPath.dataPath),
            ("@shared", LCPath.lcGroupDataPath),
            ("@tweaks", LCPath.tweakPath),
            ("@docs", LCPath.docPath),
            ("@tmp", FileManager.default.temporaryDirectory),
        ]
        var base: URL?
        if text == "~" || text.hasPrefix("~/") {
            base = LCPath.docPath
            text = String(text.dropFirst(text == "~" ? 1 : 2))
        } else if let hit = aliases.first(where: { text == $0.0 || text.hasPrefix($0.0 + "/") }) {
            base = hit.1
            text = String(text.dropFirst(hit.0.count)).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        }
        let url: URL
        if let base {
            url = text.isEmpty ? base : base.appendingPathComponent(text)
        } else if text.hasPrefix("/") {
            url = URL(fileURLWithPath: text)
        } else {
            url = localCWD.appendingPathComponent(text)
        }
        let resolved = canonical(url)
        return isAllowed(resolved) ? resolved : nil
    }

    private func tokenize(_ line: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var quote: Character?
        var escaped = false
        var hasCurrent = false
        for ch in line {
            if escaped {
                current.append(ch)
                escaped = false
                hasCurrent = true
            } else if ch == "\\", quote != "'" {
                escaped = true
            } else if let q = quote {
                if ch == q { quote = nil } else { current.append(ch) }
                hasCurrent = true
            } else if ch == "'" || ch == "\"" {
                quote = ch
                hasCurrent = true
            } else if ch == " " || ch == "\t" {
                if hasCurrent { tokens.append(current); current = ""; hasCurrent = false }
            } else if ch == ">" {
                if hasCurrent { tokens.append(current); current = ""; hasCurrent = false }
                if tokens.last == ">" {
                    tokens[tokens.count - 1] = ">>"
                } else {
                    tokens.append(">")
                }
            } else {
                current.append(ch)
                hasCurrent = true
            }
        }
        if hasCurrent { tokens.append(current) }
        return tokens
    }

    func runLocalCommand(_ line: String) {
        // ; 分隔多条（引号内的 ; 不处理，够用）
        for part in line.split(separator: ";", omittingEmptySubsequences: true) {
            runOneLocal(String(part).trimmingCharacters(in: .whitespaces))
        }
    }

    private func runOneLocal(_ line: String) {
        let tokens = tokenize(line)
        guard let cmd = tokens.first else { return }
        let args = Array(tokens.dropFirst())
        let fm = FileManager.default

        func needPath(_ arg: String?) -> URL? {
            guard let arg else {
                append("\(cmd): 缺路径\n")
                return nil
            }
            guard let url = resolveLocal(arg) else {
                append("\(cmd): \(arg) 在沙盒允许范围外（只能在 Documents/AppGroup/客体目录/tmp 内），拦下。\n")
                return nil
            }
            return url
        }
        func human(_ bytes: Int64) -> String {
            ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
        }

        switch cmd {
        case "help":
            append("""
            内置命令：ls [-la] [路径] / cd <路径> / pwd / cat <文件> / head|tail [-n N] <文件>
              cp [-rf] <源> <目标> / mv <源> <目标> / rm [-rf] <路径> / mkdir [-p] <目录>
              rmdir <目录> / touch <文件> / echo <文字> [> 文件 | >> 文件]
              du [路径] / df / stat <路径> / find [路径] [关键词] / grep <词> <文件>
              wc <文件> / date / id / env / clear
            路径别名：~ =Documents，@group @containers（客体）@shared（共享客体）@tweaks @tmp
            边界：沙盒外进不去、没有 root、不能 exec 外部程序/脚本；多命令用 ; 分隔。
            \n
            """)

        case "pwd":
            append("\(displayPath(localCWD))\n\(localCWD.path)\n")

        case "cd":
            guard let url = needPath(args.first ?? "~") else { return }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
                append("cd: 不是目录或不存在：\(args.first ?? "~")\n")
                return
            }
            localCWD = url
            append("\(displayPath(url))\n")

        case "ls":
            let long = args.contains("-l") || args.contains("-la") || args.contains("-al")
            let pathArg = args.first(where: { !$0.hasPrefix("-") })
            guard let url = pathArg.flatMap({ needPath($0) }) ?? (pathArg == nil ? localCWD : nil)
            else { return }
            do {
                let names = try fm.contentsOfDirectory(atPath: url.path).sorted()
                if names.isEmpty { append("（空目录）\n"); return }
                for name in names {
                    let child = url.appendingPathComponent(name)
                    var isDir: ObjCBool = false
                    fm.fileExists(atPath: child.path, isDirectory: &isDir)
                    if long {
                        let attrs = (try? fm.attributesOfItem(atPath: child.path)) ?? [:]
                        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
                        let date = (attrs[.modificationDate] as? Date)
                            .map { Self.dateText($0) } ?? "-"
                        append("\(isDir.boolValue ? "d" : "-") \(human(size).padding(toLength: 10, withPad: " ", startingAt: 0)) \(date)  \(name)\(isDir.boolValue ? "/" : "")\n")
                    } else {
                        append("\(name)\(isDir.boolValue ? "/" : "")\n")
                    }
                }
            } catch {
                append("ls: \(error.localizedDescription)\n")
            }

        case "cat", "head", "tail":
            var rest = args
            var lineCount = 20
            if let idx = rest.firstIndex(of: "-n"), idx + 1 < rest.count {
                lineCount = Int(rest[idx + 1]) ?? 20
                rest.removeSubrange(idx...(idx + 1))
            }
            guard let url = needPath(rest.first) else { return }
            guard let data = try? Data(contentsOf: url) else {
                append("\(cmd): 读不了（不存在或是目录）\n")
                return
            }
            if data.prefix(8192).contains(0) {
                append("\(cmd): 是二进制文件（\(human(Int64(data.count)))），不往终端倒。\n")
                return
            }
            var text = String(decoding: data.prefix(256 * 1024), as: UTF8.self)
            if data.count > 256 * 1024 { text += "\n…（只显示前 256KB，全文 \(human(Int64(data.count)))）" }
            if cmd != "cat" {
                let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
                let picked = cmd == "head" ? Array(lines.prefix(lineCount)) : Array(lines.suffix(lineCount))
                text = picked.joined(separator: "\n")
            }
            append(text.hasSuffix("\n") ? text : text + "\n")

        case "cp", "mv":
            let force = args.contains("-f") || args.contains("-rf") || args.contains("-fr")
            let paths = args.filter { !$0.hasPrefix("-") }
            guard paths.count >= 2,
                  let src = needPath(paths[0]),
                  var dst = needPath(paths[1]) else {
                if paths.count < 2 { append("\(cmd): 用法 \(cmd) <源> <目标>\n") }
                return
            }
            var dstIsDir: ObjCBool = false
            if fm.fileExists(atPath: dst.path, isDirectory: &dstIsDir), dstIsDir.boolValue {
                dst = dst.appendingPathComponent(src.lastPathComponent)
            }
            if fm.fileExists(atPath: dst.path) {
                guard force, cmd == "cp" else {
                    append("\(cmd): 目标已存在：\(displayPath(dst))（cp 加 -f 可覆盖，mv 请先改名/删除）\n")
                    return
                }
                try? fm.removeItem(at: dst)
            }
            do {
                if cmd == "cp" { try fm.copyItem(at: src, to: dst) }
                else { try fm.moveItem(at: src, to: dst) }
                append("\(cmd): \(displayPath(src)) -> \(displayPath(dst))\n")
            } catch {
                append("\(cmd): \(error.localizedDescription)\n")
            }

        case "rm":
            let recursive = args.contains("-r") || args.contains("-rf") || args.contains("-fr")
            let paths = args.filter { !$0.hasPrefix("-") }
            guard !paths.isEmpty else { append("rm: 缺路径\n"); return }
            for path in paths {
                guard let url = needPath(path) else { continue }
                if Self.localRoots.contains(where: { canonical($0.url) == url }) {
                    append("rm: \(displayPath(url)) 是根目录，拒绝删。\n")
                    continue
                }
                if canonical(localCWD).path == url.path
                    || canonical(localCWD).path.hasPrefix(url.path + "/") {
                    append("rm: 不能删当前目录或它的上级，先 cd 走。\n")
                    continue
                }
                var isDir: ObjCBool = false
                guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else {
                    append("rm: 不存在：\(path)\n")
                    continue
                }
                if isDir.boolValue, !recursive {
                    append("rm: \(path) 是目录，加 -r 才删。\n")
                    continue
                }
                do {
                    try fm.removeItem(at: url)
                    append("rm: 已删 \(displayPath(url))\n")
                } catch {
                    append("rm: \(error.localizedDescription)\n")
                }
            }

        case "mkdir":
            let parents = args.contains("-p")
            guard let url = needPath(args.first(where: { !$0.hasPrefix("-") })) else { return }
            do {
                try fm.createDirectory(at: url, withIntermediateDirectories: parents)
                append("mkdir: \(displayPath(url))\n")
            } catch {
                append("mkdir: \(error.localizedDescription)\n")
            }

        case "rmdir":
            guard let url = needPath(args.first) else { return }
            if let names = try? fm.contentsOfDirectory(atPath: url.path), !names.isEmpty {
                append("rmdir: 目录不空（\(names.count) 项），要用 rm -r。\n")
                return
            }
            do { try fm.removeItem(at: url); append("rmdir: 已删 \(displayPath(url))\n") }
            catch { append("rmdir: \(error.localizedDescription)\n") }

        case "touch":
            guard let url = needPath(args.first) else { return }
            if fm.fileExists(atPath: url.path) {
                try? fm.setAttributes([.modificationDate: Date()], ofItemAtPath: url.path)
            } else if !fm.createFile(atPath: url.path, contents: Data()) {
                append("touch: 创建失败（上级目录在吗？）\n")
                return
            }
            append("touch: \(displayPath(url))\n")

        case "echo":
            if let idx = args.firstIndex(where: { $0 == ">" || $0 == ">>" }),
               idx + 1 < args.count {
                let text = args[..<idx].joined(separator: " ") + "\n"
                guard let url = needPath(args[idx + 1]) else { return }
                if args[idx] == ">>", fm.fileExists(atPath: url.path),
                   let handle = try? FileHandle(forWritingTo: url) {
                    handle.seekToEndOfFile()
                    handle.write(Data(text.utf8))
                    try? handle.close()
                } else {
                    do { try Data(text.utf8).write(to: url) }
                    catch { append("echo: \(error.localizedDescription)\n"); return }
                }
                append("echo: 已写 \(displayPath(url))\n")
            } else {
                append(args.joined(separator: " ") + "\n")
            }

        case "du":
            let pathArg = args.first(where: { !$0.hasPrefix("-") })
            guard let url = pathArg.flatMap({ needPath($0) }) ?? (pathArg == nil ? localCWD : nil)
            else { return }
            var total: Int64 = 0
            var files = 0
            if let enumerator = fm.enumerator(at: url,
                                              includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey]) {
                for case let child as URL in enumerator {
                    files += 1
                    if files > 200_000 {
                        append("du: 文件太多（>20 万），只统计了前一部分。\n")
                        break
                    }
                    if let values = try? child.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
                       values.isRegularFile == true {
                        total += Int64(values.fileSize ?? 0)
                    }
                }
            }
            append("du: \(displayPath(url)) 共 \(human(total))（\(files) 项）\n")

        case "df":
            if let values = try? LCPath.docPath.resourceValues(
                forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
                let free = values.volumeAvailableCapacityForImportantUsage ?? 0
                let totalCap = Int64(values.volumeTotalCapacity ?? 0)
                append("df: 设备总容量 \(human(totalCap))，可用约 \(human(free))\n")
            } else {
                append("df: 读不到容量信息。\n")
            }

        case "stat":
            guard let url = needPath(args.first) else { return }
            guard let attrs = try? fm.attributesOfItem(atPath: url.path) else {
                append("stat: 不存在：\(args.first ?? "")\n")
                return
            }
            let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
            let type = (attrs[.type] as? FileAttributeType)?.rawValue ?? "-"
            let modified = (attrs[.modificationDate] as? Date).map { Self.dateText($0) } ?? "-"
            append("stat: \(displayPath(url))\n  类型 \(type)  大小 \(human(size))  修改 \(modified)\n  \(url.path)\n")

        case "find":
            let pathArg = args.first(where: { !$0.hasPrefix("-") && resolveLocal($0) != nil
                && fm.fileExists(atPath: resolveLocal($0)!.path) })
            let keyword = args.first(where: { $0 != pathArg })
            let base = pathArg.flatMap { resolveLocal($0) } ?? localCWD
            var shown = 0
            if let enumerator = fm.enumerator(at: base, includingPropertiesForKeys: nil) {
                for case let child as URL in enumerator {
                    if let keyword, !child.lastPathComponent.localizedCaseInsensitiveContains(keyword) {
                        continue
                    }
                    shown += 1
                    if shown > 500 {
                        append("find: 超过 500 条，截断。加关键词缩小范围。\n")
                        break
                    }
                    append("\(displayPath(child))\n")
                }
            }
            if shown == 0 { append("find: 没找到。\n") }

        case "grep":
            guard args.count >= 2, let url = needPath(args[1]) else {
                append("grep: 用法 grep <词> <文件>\n")
                return
            }
            guard let data = try? Data(contentsOf: url), data.count <= 4 * 1024 * 1024 else {
                append("grep: 读不了或文件太大（>4MB）。\n")
                return
            }
            var hits = 0
            for (index, lineText) in String(decoding: data, as: UTF8.self)
                .split(separator: "\n").enumerated()
            where lineText.contains(args[0]) {
                hits += 1
                if hits <= 200 { append("\(index + 1): \(lineText)\n") }
            }
            append("grep: 共 \(hits) 行命中。\n")

        case "wc":
            guard let url = needPath(args.first),
                  let data = try? Data(contentsOf: url) else {
                append("wc: 读不了。\n")
                return
            }
            let text = String(decoding: data, as: UTF8.self)
            append("wc: \(text.split(separator: "\n").count) 行，\(data.count) 字节  \(displayPath(url))\n")

        case "date":
            append("\(Self.dateText(Date()))\n")

        case "id", "whoami":
            append("uid=501(mobile) 沙盒进程，没有 root，su/sudo 在本地模式不存在"
                   + "（要 root 去 ADB shell 里 su，前提虚拟机有 root）。\n")

        case "su", "sudo":
            append("\(cmd): 本地是 iOS 沙盒，没有 root 可提。虚拟机 root 用 ADB shell 的 su。\n")

        case "env":
            append("HOME=\(LCPath.docPath.path)\nPWD=\(localCWD.path)\n"
                   + "（沙盒环境变量就这些，没有 PATH 可执行程序）\n")

        case "clear":
            clearOutput()

        case "exit", "logout":
            append("本地模式不用 exit，切模式就行。\n")

        default:
            append("\(cmd): 不是内置命令。iOS 沙盒不能 exec 外部程序/脚本，"
                   + "只有内置命令（help 看列表）；安卓命令去 ADB shell，服务器命令等 SSH 内核。\n")
        }
    }

    private static func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}

// MARK: - 端口转发（NWListener -> NWConnection）
//
// 本地监听 listenPort，每来一条连接就拨一条到 targetHost:targetPort
// 并双向泵数据。边界：App 切后台会被系统挂起，转发随之中断（没有
// 后台常驻权限）；监听绑所有网卡，同一局域网的设备也能连进来，
// 转发到虚拟机/内网服务前想清楚。低端口（<1024）iOS 可能不让绑。

struct LCForwardRule: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var listenPort: Int
    var targetHost: String
    var targetPort: Int
    var enabled: Bool = false
    var title: String { ":\(listenPort) -> \(targetHost):\(targetPort)" }
}

final class LCPortForwardManager: ObservableObject {
    @Published private(set) var rules: [LCForwardRule] = []
    @Published private(set) var status: [UUID: String] = [:]
    @Published private(set) var activeConnections: [UUID: Int] = [:]
    var onLog: ((String) -> Void)?

    private var listeners: [UUID: NWListener] = [:]
    private let queue = DispatchQueue(label: "com.kdt.lc.forward")
    private static let defaultsKey = "LCTerminalForwards"
    private var restored = false

    init() {
        if let data = LCUtils.appGroupUserDefault.data(forKey: Self.defaultsKey),
           let decoded = try? JSONDecoder().decode([LCForwardRule].self, from: data) {
            rules = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(rules) {
            LCUtils.appGroupUserDefault.set(data, forKey: Self.defaultsKey)
        }
    }

    /// 进页面时把上次开着的规则重新拉起来（只做一次）。
    func restoreEnabled() {
        guard !restored else { return }
        restored = true
        for rule in rules where rule.enabled {
            start(rule)
        }
    }

    func add(listenPort: Int, targetHost: String, targetPort: Int) {
        let rule = LCForwardRule(listenPort: listenPort,
                                 targetHost: targetHost, targetPort: targetPort)
        rules.append(rule)
        save()
        start(rule)
    }

    func remove(_ rule: LCForwardRule) {
        stop(rule)
        rules.removeAll { $0.id == rule.id }
        save()
    }

    func toggle(_ rule: LCForwardRule) {
        if listeners[rule.id] != nil { stop(rule) } else { start(rule) }
    }

    func start(_ rule: LCForwardRule) {
        guard listeners[rule.id] == nil else { return }
        guard (1...65535).contains(rule.listenPort),
              (1...65535).contains(rule.targetPort),
              !rule.targetHost.isEmpty,
              let port = NWEndpoint.Port(rawValue: UInt16(rule.listenPort)) else {
            status[rule.id] = "端口/地址不对"
            return
        }
        do {
            let listener = try NWListener(using: .tcp, on: port)
            listeners[rule.id] = listener
            listener.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    guard let self else { return }
                    switch state {
                    case .ready:
                        self.status[rule.id] = "监听中（局域网也能连）"
                        self.onLog?("[转发] \(rule.title) 已启动\n")
                    case .failed(let err):
                        self.status[rule.id] = "启动失败：\(err.localizedDescription)"
                            + (rule.listenPort < 1024 ? "（低端口 iOS 可能不让绑，换 1024 以上）" : "")
                        self.onLog?("[转发] \(rule.title) 启动失败：\(err.localizedDescription)\n")
                        self.listeners[rule.id] = nil
                        self.setEnabled(rule.id, false)
                    case .cancelled:
                        self.status[rule.id] = "已停止"
                    default:
                        break
                    }
                }
            }
            listener.newConnectionHandler = { [weak self] inbound in
                DispatchQueue.main.async { self?.accept(inbound, rule: rule) }
            }
            listener.start(queue: queue)
            setEnabled(rule.id, true)
            status[rule.id] = "启动中…"
        } catch {
            status[rule.id] = "启动失败：\(error.localizedDescription)"
        }
    }

    func stop(_ rule: LCForwardRule) {
        listeners[rule.id]?.cancel()
        listeners[rule.id] = nil
        status[rule.id] = "已停止"
        setEnabled(rule.id, false)
        onLog?("[转发] \(rule.title) 已停止（已有连接会随之断开）\n")
    }

    private func setEnabled(_ id: UUID, _ enabled: Bool) {
        if let idx = rules.firstIndex(where: { $0.id == id }) {
            rules[idx].enabled = enabled
            save()
        }
    }

    private func accept(_ inbound: NWConnection, rule: LCForwardRule) {
        guard let targetPort = NWEndpoint.Port(rawValue: UInt16(rule.targetPort)) else {
            inbound.cancel()
            return
        }
        let outbound = NWConnection(host: NWEndpoint.Host(rule.targetHost),
                                    port: targetPort, using: .tcp)
        activeConnections[rule.id, default: 0] += 1
        onLog?("[转发] \(rule.title) 新连接\n")

        func teardown() {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.activeConnections[rule.id] = max(0, (self.activeConnections[rule.id] ?? 1) - 1)
            }
            inbound.cancel()
            outbound.cancel()
        }
        func pump(from: NWConnection, to: NWConnection) {
            from.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, isComplete, error in
                if let data, !data.isEmpty {
                    to.send(content: data, completion: .contentProcessed { sendError in
                        if sendError != nil { teardown() }
                    })
                }
                if isComplete || error != nil {
                    teardown()
                    return
                }
                pump(from: from, to: to)
            }
        }
        outbound.stateUpdateHandler = { state in
            switch state {
            case .ready:
                pump(from: inbound, to: outbound)
                pump(from: outbound, to: inbound)
            case .failed, .cancelled:
                teardown()
            default:
                break
            }
        }
        inbound.start(queue: queue)
        outbound.start(queue: queue)
    }
}

// MARK: - 文件传输（ADB sync push/pull + 原始 TCP 收发）
//
// ADB sync 协议（OPEN "sync:" 之后，在 WRTE 载荷里跑）：
//   请求 = 4 字节 ASCII id + uint32 小端长度 + 数据
//   SEND: "SEND" len "远程路径,权限十进制" -> 之后 DATA 块
//         ("DATA" len 数据)… -> "DONE" mtime(uint32，不是长度)
//         回复 "OKAY" 0 或 "FAIL" len 原因
//   RECV: "RECV" len "远程路径" -> 回复 DATA 块… -> "DONE" 0
//         或 "FAIL" len 原因
//   权限：以 adbd 的 shell 用户身份写，/sdcard 一般可写，
//   系统目录多半 FAIL（除非虚拟机 adbd 以 root 跑）。
// 原始 TCP 收发没有协议头：发就是裸字节流，对端用 nc -l > 文件 收；
// 收就是监听等对方灌字节，对方关连接算结束，没法校验完整性。

final class LCFileTransferManager: ObservableObject {
    @Published private(set) var status: String = "空闲"
    @Published private(set) var busy = false
    var onLog: ((String) -> Void)?

    private let queue = DispatchQueue(label: "com.kdt.lc.transfer")

    // ADB sync 状态（主线程）
    private var syncConn: NWConnection?
    private var adbBuffer = Data()
    private var syncBuffer = Data()
    private var syncLocalID: UInt32 = 7
    private var syncRemoteID: UInt32 = 0
    private var syncPeerMax = 4096
    private var syncStreamOpen = false
    private var syncAwaitingOkay = false
    private var syncSendQueue: [Data] = []
    private var syncProducer: (() -> Data?)?
    private var syncOnReady: (() -> Void)?
    private var syncMode: SyncMode = .idle
    private var transferred: Int64 = 0
    private var readHandle: FileHandle?
    private var writeHandle: FileHandle?
    private var pullDestination: URL?
    private var pushRemotePath = ""

    private enum SyncMode { case idle, pushing, awaitingPushResult, pulling }

    // TCP 一次性收发状态
    private var tcpListener: NWListener?
    private var tcpConnection: NWConnection?

    private func setStatus(_ text: String) {
        status = text
        onLog?("[传输] \(text)\n")
    }

    func cancel() {
        syncConn?.cancel()
        syncConn = nil
        tcpListener?.cancel()
        tcpListener = nil
        tcpConnection?.cancel()
        tcpConnection = nil
        cleanupSyncHandles(deletePartialPull: true)
        busy = false
        setStatus("已取消")
    }

    // MARK: ADB push / pull 入口

    func adbPush(localFile: URL, remotePath: String, host: String, port: Int) {
        guard !busy else { setStatus("已有传输在跑，先等它完或取消"); return }
        let remote = remotePath.trimmingCharacters(in: .whitespaces)
        guard !remote.isEmpty, !remote.contains(","), !remote.contains("\n") else {
            setStatus("远程路径不对（不能为空、不能带逗号——sync 协议用逗号分隔权限）")
            return
        }
        guard let handle = try? FileHandle(forReadingFrom: localFile) else {
            setStatus("本地文件读不了：\(localFile.lastPathComponent)")
            return
        }
        let attrs = (try? FileManager.default.attributesOfItem(atPath: localFile.path)) ?? [:]
        let mode = (attrs[.posixPermissions] as? NSNumber)?.intValue ?? 0o644
        let mtime = UInt32((attrs[.modificationDate] as? Date)?.timeIntervalSince1970 ?? Date().timeIntervalSince1970)
        let total = (attrs[.size] as? NSNumber)?.int64Value ?? 0

        busy = true
        transferred = 0
        readHandle = handle
        pushRemotePath = remote
        setStatus("ADB push \(localFile.lastPathComponent)（\(total) 字节）-> \(remote) …")
        connectSync(host: host, port: port) { [weak self] in
            guard let self else { return }
            self.syncMode = .pushing
            var stage = 0
            self.syncProducer = { [weak self] in
                guard let self else { return nil }
                switch stage {
                case 0:
                    stage = 1
                    return Self.syncRequest("SEND", payload: Data("\(remote),\(mode)".utf8))
                case 1:
                    let chunkSize = max(1024, min(32768, self.syncPeerMax - 8))
                    let chunk = (try? handle.read(upToCount: chunkSize)) ?? nil
                    if let chunk, !chunk.isEmpty {
                        self.transferred += Int64(chunk.count)
                        self.status = "push 中… \(self.transferred)/\(total) 字节"
                        return Self.syncRequest("DATA", payload: chunk)
                    }
                    stage = 2
                    return Self.syncDone(mtime: mtime)
                default:
                    self.syncMode = .awaitingPushResult
                    return nil
                }
            }
            self.pumpSyncSend()
        }
    }

    func adbPull(remotePath: String, toDirectory: URL, host: String, port: Int) {
        guard !busy else { setStatus("已有传输在跑，先等它完或取消"); return }
        let remote = remotePath.trimmingCharacters(in: .whitespaces)
        guard !remote.isEmpty else { setStatus("远程路径不能为空"); return }
        let name = (remote as NSString).lastPathComponent
        guard !name.isEmpty, name != "/" else { setStatus("远程路径取不到文件名"); return }
        let destination = toDirectory.appendingPathComponent(name)
        guard !FileManager.default.fileExists(atPath: destination.path) else {
            setStatus("本地已有 \(name)，先改名或删掉再 pull（不覆盖）")
            return
        }
        guard FileManager.default.createFile(atPath: destination.path, contents: Data()),
              let handle = try? FileHandle(forWritingTo: destination) else {
            setStatus("本地建不了文件：\(destination.path)")
            return
        }
        busy = true
        transferred = 0
        writeHandle = handle
        pullDestination = destination
        setStatus("ADB pull \(remote) -> \(destination.lastPathComponent) …")
        connectSync(host: host, port: port) { [weak self] in
            guard let self else { return }
            self.syncMode = .pulling
            var sent = false
            self.syncProducer = {
                if sent { return nil }
                sent = true
                return Self.syncRequest("RECV", payload: Data(remote.utf8))
            }
            self.pumpSyncSend()
        }
    }

    private static func syncRequest(_ id: String, payload: Data) -> Data {
        var out = Data(id.utf8)
        let length = UInt32(payload.count)
        out.append(UInt8(length & 0xFF))
        out.append(UInt8((length >> 8) & 0xFF))
        out.append(UInt8((length >> 16) & 0xFF))
        out.append(UInt8((length >> 24) & 0xFF))
        out.append(payload)
        return out
    }

    private static func syncDone(mtime: UInt32) -> Data {
        var out = Data("DONE".utf8)
        out.append(UInt8(mtime & 0xFF))
        out.append(UInt8((mtime >> 8) & 0xFF))
        out.append(UInt8((mtime >> 16) & 0xFF))
        out.append(UInt8((mtime >> 24) & 0xFF))
        return out
    }

    // MARK: ADB sync 连接与流控

    private func connectSync(host: String, port: Int, onReady: @escaping () -> Void) {
        guard (1...65535).contains(port),
              let nwPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
            busy = false
            cleanupSyncHandles(deletePartialPull: true)
            setStatus("ADB 地址/端口不对")
            return
        }
        adbBuffer = Data()
        syncBuffer = Data()
        syncLocalID = 7
        syncRemoteID = 0
        syncStreamOpen = false
        syncAwaitingOkay = false
        syncSendQueue = []
        syncOnReady = onReady
        let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        syncConn = conn
        conn.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                guard let self, self.syncConn === conn else { return }
                switch state {
                case .ready:
                    let hello = LCADBWire.encode(command: LCADBWire.cnxn,
                                                 arg0: LCADBWire.version,
                                                 arg1: LCADBWire.maxData,
                                                 payload: Data("host::\0".utf8))
                    conn.send(content: hello, completion: .contentProcessed { _ in })
                    self.syncReceive(on: conn)
                case .waiting(let err), .failed(let err):
                    self.finishSync(success: false,
                                    message: "ADB 连不上 \(host):\(port)：\(err.localizedDescription)"
                                             + "（虚拟机/adbd TCP 5555 开了吗）")
                case .cancelled:
                    break
                default:
                    break
                }
            }
        }
        conn.start(queue: queue)
    }

    private func syncReceive(on conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            DispatchQueue.main.async {
                guard self.syncConn === conn else { return }
                if let data, !data.isEmpty {
                    self.adbBuffer.append(data)
                    guard let messages = LCADBWire.drain(&self.adbBuffer) else {
                        self.finishSync(success: false, message: "ADB 协议校验失败，对方可能不是 adbd")
                        return
                    }
                    for message in messages {
                        self.handleSyncADB(message, on: conn)
                        if self.syncConn !== conn { return }
                    }
                }
                if isComplete || error != nil {
                    if self.busy {
                        self.finishSync(success: false,
                                        message: "连接中途断了（\(error?.localizedDescription ?? "对方关闭")）")
                    }
                    return
                }
                self.syncReceive(on: conn)
            }
        }
    }

    private func handleSyncADB(_ message: LCADBWire.Message, on conn: NWConnection) {
        switch message.command {
        case LCADBWire.cnxn:
            syncPeerMax = max(1024, Int(message.arg1))
            let open = LCADBWire.encode(command: LCADBWire.open,
                                         arg0: syncLocalID, arg1: 0,
                                         payload: Data("sync:\0".utf8))
            conn.send(content: open, completion: .contentProcessed { _ in })

        case LCADBWire.auth:
            finishSync(success: false,
                       message: "虚拟机要求 ADB 授权，本页未实现 RSA 授权；"
                                + "在虚拟机里关掉 ADB 授权验证再试")

        case LCADBWire.okay:
            if !syncStreamOpen, message.arg1 == syncLocalID {
                syncRemoteID = message.arg0
                syncStreamOpen = true
                let ready = syncOnReady
                syncOnReady = nil
                ready?()
            } else if message.arg1 == syncLocalID {
                syncAwaitingOkay = false
                pumpSyncSend()
            }

        case LCADBWire.wrte:
            guard message.arg1 == syncLocalID else { return }
            syncBuffer.append(message.payload)
            let okay = LCADBWire.encode(command: LCADBWire.okay,
                                         arg0: syncLocalID, arg1: syncRemoteID)
            conn.send(content: okay, completion: .contentProcessed { _ in })
            parseSyncBuffer()

        case LCADBWire.clse:
            if busy {
                finishSync(success: false, message: "sync 流被对方关闭（服务不存在或权限不够）")
            }

        default:
            break
        }
    }

    private func pumpSyncSend() {
        guard syncStreamOpen, let conn = syncConn else { return }
        if syncSendQueue.isEmpty, let producer = syncProducer {
            if let next = producer() {
                syncSendQueue.append(next)
            } else {
                syncProducer = nil
            }
        }
        guard !syncAwaitingOkay, !syncSendQueue.isEmpty else { return }
        let chunk = syncSendQueue.removeFirst()
        syncAwaitingOkay = true
        let wrte = LCADBWire.encode(command: LCADBWire.wrte,
                                     arg0: syncLocalID, arg1: syncRemoteID,
                                     payload: chunk)
        conn.send(content: wrte, completion: .contentProcessed { [weak self] err in
            if err != nil {
                DispatchQueue.main.async {
                    self?.finishSync(success: false, message: "发送失败")
                }
            }
        })
    }

    /// 解析 sync 回复流：DATA/DONE/FAIL/OKAY，半包等下一段。
    private func parseSyncBuffer() {
        while syncBuffer.count >= 8 {
            let head = [UInt8](syncBuffer.prefix(8))
            let id = String(decoding: head[0..<4], as: UTF8.self)
            let length = Int(UInt32(head[4]) | UInt32(head[5]) << 8
                             | UInt32(head[6]) << 16 | UInt32(head[7]) << 24)
            switch id {
            case "DATA":
                guard syncMode == .pulling else {
                    finishSync(success: false, message: "收到意外的 DATA")
                    return
                }
                guard syncBuffer.count >= 8 + length else { return }
                let chunk = syncBuffer.subdata(in: 8..<(8 + length))
                syncBuffer.removeSubrange(0..<(8 + length))
                writeHandle?.write(chunk)
                transferred += Int64(chunk.count)
                status = "pull 中… \(transferred) 字节"
            case "DONE":
                syncBuffer.removeSubrange(0..<8)
                if syncMode == .pulling {
                    let name = pullDestination?.lastPathComponent ?? ""
                    finishSync(success: true,
                               message: "pull 完成：\(name)（\(transferred) 字节）")
                    return
                }
            case "OKAY":
                syncBuffer.removeSubrange(0..<8)
                if syncMode == .awaitingPushResult || syncMode == .pushing {
                    finishSync(success: true,
                               message: "push 完成：\(pushRemotePath)（\(transferred) 字节）")
                    return
                }
            case "FAIL":
                guard syncBuffer.count >= 8 + length else { return }
                let reason = String(decoding: syncBuffer.subdata(in: 8..<(8 + length)),
                                    as: UTF8.self)
                syncBuffer.removeSubrange(0..<(8 + length))
                finishSync(success: false,
                           message: "对方拒绝（FAIL）：\(reason)"
                                    + "（多半是路径权限：shell 用户写不了那里，换 /sdcard/ 下试）")
                return
            default:
                finishSync(success: false, message: "sync 回复看不懂（\(id)），断开")
                return
            }
        }
    }

    private func cleanupSyncHandles(deletePartialPull: Bool) {
        try? readHandle?.close()
        readHandle = nil
        try? writeHandle?.close()
        writeHandle = nil
        if deletePartialPull, let destination = pullDestination {
            try? FileManager.default.removeItem(at: destination)
        }
        pullDestination = nil
        syncMode = .idle
        syncProducer = nil
        syncSendQueue = []
        syncStreamOpen = false
    }

    private func finishSync(success: Bool, message: String) {
        if let conn = syncConn, syncStreamOpen {
            // 礼貌收尾：QUIT（等 OKAY 时跳过，免得违反流控）+ CLSE，再断
            if !syncAwaitingOkay {
                let quit = LCADBWire.encode(command: LCADBWire.wrte,
                                             arg0: syncLocalID, arg1: syncRemoteID,
                                             payload: Self.syncRequest("QUIT", payload: Data()))
                conn.send(content: quit, completion: .contentProcessed { _ in })
            }
            let clse = LCADBWire.encode(command: LCADBWire.clse,
                                         arg0: syncLocalID, arg1: syncRemoteID)
            conn.send(content: clse, completion: .contentProcessed { _ in })
        }
        syncConn?.cancel()
        syncConn = nil
        cleanupSyncHandles(deletePartialPull: !success)
        busy = false
        setStatus(message)
    }

    // MARK: 原始 TCP 收发文件（裸字节流，无协议头）

    func tcpSendFile(_ file: URL, host: String, port: Int) {
        guard !busy else { setStatus("已有传输在跑，先等它完或取消"); return }
        guard (1...65535).contains(port),
              let nwPort = NWEndpoint.Port(rawValue: UInt16(port)),
              let handle = try? FileHandle(forReadingFrom: file) else {
            setStatus("地址/端口不对或文件读不了")
            return
        }
        busy = true
        setStatus("TCP 发送 \(file.lastPathComponent) -> \(host):\(port)（裸字节流，对端 nc -l > 文件 收）…")
        let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        tcpConnection = conn
        var sent: Int64 = 0
        func sendNext() {
            let chunk = (try? handle.read(upToCount: 65536)) ?? nil
            guard let chunk, !chunk.isEmpty else {
                try? handle.close()
                conn.cancel()
                DispatchQueue.main.async { [weak self] in
                    self?.tcpConnection = nil
                    self?.busy = false
                    self?.setStatus("TCP 发送完成（\(sent) 字节）。没有校验，对端自己核大小。")
                }
                return
            }
            sent += Int64(chunk.count)
            conn.send(content: chunk, completion: .contentProcessed { err in
                if err != nil {
                    try? handle.close()
                    conn.cancel()
                    DispatchQueue.main.async { [weak self] in
                        self?.tcpConnection = nil
                        self?.busy = false
                        self?.setStatus("TCP 发送中断（已发 \(sent) 字节）")
                    }
                    return
                }
                sendNext()
            })
        }
        conn.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                sendNext()
            case .failed(let err):
                try? handle.close()
                DispatchQueue.main.async {
                    self?.tcpConnection = nil
                    self?.busy = false
                    self?.setStatus("TCP 连不上 \(host):\(port)：\(err.localizedDescription)")
                }
            default:
                break
            }
        }
        conn.start(queue: queue)
    }

    func tcpReceiveFile(listenPort: Int, to destination: URL) {
        guard !busy else { setStatus("已有传输在跑，先等它完或取消"); return }
        guard (1...65535).contains(listenPort),
              let port = NWEndpoint.Port(rawValue: UInt16(listenPort)) else {
            setStatus("监听端口不对")
            return
        }
        guard !FileManager.default.fileExists(atPath: destination.path) else {
            setStatus("本地已有 \(destination.lastPathComponent)，先改名或删掉（不覆盖）")
            return
        }
        do {
            let listener = try NWListener(using: .tcp, on: port)
            tcpListener = listener
            busy = true
            setStatus("TCP 接收监听 :\(listenPort) 中（局域网也能连），等对方发文件到 \(destination.lastPathComponent)…")
            listener.newConnectionHandler = { [weak self] inbound in
                guard let self else { return }
                listener.cancel()
                DispatchQueue.main.async { self.tcpListener = nil }
                guard FileManager.default.createFile(atPath: destination.path, contents: Data()),
                      let handle = try? FileHandle(forWritingTo: destination) else {
                    inbound.cancel()
                    DispatchQueue.main.async {
                        self.busy = false
                        self.setStatus("本地建不了文件：\(destination.path)")
                    }
                    return
                }
                var received: Int64 = 0
                func receiveNext() {
                    inbound.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, isComplete, error in
                        if let data, !data.isEmpty {
                            handle.write(data)
                            received += Int64(data.count)
                        }
                        if isComplete || error != nil {
                            try? handle.close()
                            inbound.cancel()
                            DispatchQueue.main.async {
                                self.tcpConnection = nil
                                self.busy = false
                                self.setStatus("TCP 接收完成：\(destination.lastPathComponent)"
                                               + "（\(received) 字节）。对方关连接算结束，没法校验完整性。")
                            }
                            return
                        }
                        receiveNext()
                    }
                }
                self.tcpConnection = inbound
                inbound.start(queue: self.queue)
                receiveNext()
            }
            listener.stateUpdateHandler = { [weak self] state in
                if case .failed(let err) = state {
                    DispatchQueue.main.async {
                        self?.tcpListener = nil
                        self?.busy = false
                        self?.setStatus("监听失败：\(err.localizedDescription)"
                                        + (listenPort < 1024 ? "（低端口 iOS 可能不让绑）" : ""))
                    }
                }
            }
            listener.start(queue: queue)
        } catch {
            setStatus("监听失败：\(error.localizedDescription)")
        }
    }
}

// MARK: - 服务器列表页

struct LCTerminalView: View {
    @StateObject private var store = LCTerminalServerStore()
    @State private var editing: LCTerminalServer?
    @State private var addingNew = false

    var body: some View {
        List {
            Section {
                if store.servers.isEmpty {
                    Text("还没有服务器。点右上角 + 添加（名称/地址/端口/用户名），配置只存本机 AppGroup，不写死任何服务器。ADB/本地/转发/文件传输不依赖服务器配置，进任意一台的终端页切模式就能用；没服务器时先随便加一台占位。")
                        .font(.footnote)
                        .foregroundColor(.gray)
                }
                ForEach(store.servers) { server in
                    NavigationLink(destination: LCTerminalSessionView(server: server)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(server.displayTitle)
                            Text(server.subtitle)
                                .font(.footnote)
                                .foregroundColor(.gray)
                        }
                    }
                    .contextMenu {
                        Button("编辑") { editing = server }
                    }
                }
                .onDelete { store.delete(at: $0) }
            } header: {
                Text("服务器")
            } footer: {
                Text("左滑删除（连同钥匙串里的密码一起删），长按可编辑。"
                     + "终端页内六种模式：SSH（内核待接入，只能探测横幅）、"
                     + "ADB shell 进本机虚拟机、本地命令行（容器内）、端口转发、"
                     + "文件传输、原始 TCP 明文。沙盒外（iOS 系统/别的 App）进不去，"
                     + "页内每种模式都写了边界。")
            }
        }
        .navigationTitle("终端")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    addingNew = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $addingNew) {
            LCTerminalServerEditView(server: LCTerminalServer()) { store.upsert($0) }
        }
        .sheet(item: $editing) { server in
            LCTerminalServerEditView(server: server) { store.upsert($0) }
        }
    }
}

private struct LCTerminalServerEditView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: LCTerminalServer
    @State private var portText: String
    let onSave: (LCTerminalServer) -> Void

    init(server: LCTerminalServer, onSave: @escaping (LCTerminalServer) -> Void) {
        _draft = State(initialValue: server)
        _portText = State(initialValue: String(server.port))
        self.onSave = onSave
    }

    private var portValue: Int? {
        guard let p = Int(portText), (1...65535).contains(p) else { return nil }
        return p
    }
    private var canSave: Bool {
        !draft.host.trimmingCharacters(in: .whitespaces).isEmpty && portValue != nil
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("名称（可空，空了显示地址）", text: $draft.name)
                    TextField("地址（域名或 IP）", text: $draft.host)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    HStack {
                        Text("端口")
                        Spacer()
                        TextField("22", text: $portText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }
                    TextField("用户名", text: $draft.username)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                } footer: {
                    Text("密码不在这里填：进终端页后会话输入，要存只存系统钥匙串，不落明文。")
                }
            }
            .navigationTitle(draft.name.isEmpty && draft.host.isEmpty ? "添加服务器" : "编辑服务器")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        var server = draft
                        server.host = server.host.trimmingCharacters(in: .whitespaces)
                        server.name = server.name.trimmingCharacters(in: .whitespaces)
                        server.username = server.username.trimmingCharacters(in: .whitespaces)
                        server.port = portValue ?? 22
                        onSave(server)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

// MARK: - 导出文档（文件传输：本地文件导出到「文件」App）

private struct LCExportDocument: FileDocument {
    var data: Data
    static var readableContentTypes: [UTType] { [.data] }
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - 终端会话页

private struct LCTerminalSessionView: View {
    let server: LCTerminalServer
    @StateObject private var session = LCTerminalSession()
    @StateObject private var forwards = LCPortForwardManager()
    @StateObject private var transfers = LCFileTransferManager()

    @State private var mode: LCTerminalMode = .adb
    @State private var input: String = ""
    @State private var password: String = ""
    @State private var savePasswordToKeychain = false
    @State private var passwordNote: String = ""
    @State private var showPlaintextConfirm = false
    @FocusState private var inputFocused: Bool

    // ADB 地址（默认本机虚拟机，可改端口/地址，记在 AppGroup）
    @State private var adbHost: String = "127.0.0.1"
    @State private var adbPortText: String = "5555"

    // 端口转发添加表单
    @State private var forwardListenText = "18080"
    @State private var forwardTargetHost = "127.0.0.1"
    @State private var forwardTargetPortText = "5555"

    // 文件传输
    private struct FileEntry: Identifiable {
        var id: String { url.path }
        let url: URL
        let isDirectory: Bool
        let size: Int64
    }
    @State private var fileEntries: [FileEntry] = []
    @State private var selectedFile: URL?
    @State private var remotePath = "/sdcard/Download/"
    @State private var tcpHost = ""
    @State private var tcpPortText = "9000"
    @State private var tcpListenText = "9001"
    @State private var tcpReceiveName = "received.bin"
    @State private var showImporter = false
    @State private var showExporter = false
    @State private var exportDocument: LCExportDocument?
    @State private var exportName = "export.bin"

    private static let specialKeys: [(label: String, bytes: [UInt8])] = [
        ("Esc", [0x1B]),
        ("Tab", [0x09]),
        ("Ctrl-C", [0x03]),
        ("Ctrl-D", [0x04]),
        ("Ctrl-Z", [0x1A]),
        ("↑", [0x1B, 0x5B, 0x41]),
        ("↓", [0x1B, 0x5B, 0x42]),
        ("→", [0x1B, 0x5B, 0x43]),
        ("←", [0x1B, 0x5B, 0x44]),
    ]

    private var adbPort: Int { Int(adbPortText) ?? 5555 }
    private var inputEnabled: Bool {
        mode == .local || session.phase.isConnected
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            outputView
            if mode == .adb || mode == .rawTCP || mode == .local {
                Divider()
                specialKeyBar
                inputBar
            }
        }
        .navigationTitle(server.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let saved = LCTerminalKeychain.password(for: server.id) {
                password = saved
                savePasswordToKeychain = true
                passwordNote = "已从钥匙串读出"
            }
            let defaults = LCUtils.appGroupUserDefault
            if let host = defaults.string(forKey: "LCTerminalADBHost"), !host.isEmpty {
                adbHost = host
            }
            let savedPort = defaults.integer(forKey: "LCTerminalADBPort")
            if savedPort > 0 { adbPortText = String(savedPort) }
            tcpHost = server.host
            forwards.onLog = { [session] text in session.log(text) }
            transfers.onLog = { [session] text in session.log(text) }
            forwards.restoreEnabled()
            refreshFiles()
            session.log("[终端] 默认 ADB shell 模式（\(adbHost):\(adbPortText)）。"
                        + "上面切模式：SSH/本地/转发/文件/原始 TCP。\n")
        }
        .onDisappear { session.disconnect(silent: true) }
        .onChange(of: mode) { newMode in
            // 切模式先断旧连接，免得输入发错地方；转发规则独立运行不受影响。
            if session.phase.isConnected || session.phase.isBusy {
                session.disconnect(silent: true)
            }
            if newMode == .local {
                session.activateLocal()
            }
            if newMode == .fileTransfer {
                refreshFiles()
            }
        }
        .onChange(of: session.localCWD) { _ in refreshFiles() }
        .alert("原始 TCP 是明文", isPresented: $showPlaintextConfirm) {
            Button("取消", role: .cancel) {}
            Button("我知道，连接", role: .destructive) {
                session.connect(server: server, mode: .rawTCP)
            }
        } message: {
            Text("这不是 SSH：没有加密、没有身份验证，输什么网络上都能看到。"
                 + "只连 telnet/调试端口，绝不要在这里输密码"
                 + (server.port == 22 ? "。你填的是 22 端口，那多半是 SSH 服务，连上也只能看到一行横幅。" : "。"))
        }
        .fileImporter(isPresented: $showImporter,
                      allowedContentTypes: [.item],
                      allowsMultipleSelection: false) { result in
            importPicked(result)
        }
        .fileExporter(isPresented: $showExporter,
                      document: exportDocument,
                      contentType: .data,
                      defaultFilename: exportName) { result in
            switch result {
            case .success(let url):
                session.log("[文件] 已导出到 \(url.lastPathComponent)\n")
            case .failure(let error):
                session.log("[文件] 导出失败：\(error.localizedDescription)\n")
            }
        }
    }

    // MARK: 头部（模式选择 + 各模式面板）

    private var header: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(server.subtitle)
                            .font(.system(.footnote, design: .monospaced))
                        Text(session.phase.text)
                            .font(.footnote)
                            .foregroundColor(session.phase.isConnected ? .green : .gray)
                    }
                    Spacer()
                    connectButton
                }
                Picker("模式", selection: $mode) {
                    ForEach(LCTerminalMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.menu)
                modePanel
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(maxHeight: mode == .fileTransfer || mode == .portForward ? 420 : 300)
    }

    @ViewBuilder
    private var connectButton: some View {
        switch mode {
        case .ssh:
            if session.phase.isBusy {
                Button("断开") { session.disconnect() }.buttonStyle(.bordered)
            } else {
                Button("探测横幅") { session.connect(server: server, mode: .ssh) }
                    .buttonStyle(.borderedProminent)
            }
        case .adb, .rawTCP:
            if session.phase.isConnected || session.phase.isBusy {
                Button("断开") { session.disconnect() }.buttonStyle(.bordered)
            } else {
                Button("连接") { connectTapped() }.buttonStyle(.borderedProminent)
            }
        case .local, .portForward, .fileTransfer:
            EmptyView()
        }
    }

    @ViewBuilder
    private var modePanel: some View {
        switch mode {
        case .ssh: sshPanel
        case .adb: adbPanel
        case .local: localPanel
        case .portForward: forwardPanel
        case .fileTransfer: filePanel
        case .rawTCP: rawTCPPanel
        }
    }

    private func note(_ text: String, color: Color = .orange) -> some View {
        Text(text).font(.footnote).foregroundColor(color)
    }

    private var sshPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            note("SSH 内核还没编进工程（libssh2/NMSSH 待接入，系统也没有 SSH 客户端），"
                 + "真登录做不到——点「探测横幅」只能验通路、看服务器版本行，不发密码。"
                 + "密码先存钥匙串，内核那轮直接用；现在真要登服务器用别的 SSH App。")
            HStack(spacing: 8) {
                SecureField("密码（存钥匙串，SSH 接入后用）", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Toggle("存钥匙串", isOn: $savePasswordToKeychain).labelsHidden()
                Text("存钥匙串").font(.footnote)
                Button("保存") { savePassword() }.buttonStyle(.bordered)
            }
            if !passwordNote.isEmpty {
                Text(passwordNote).font(.footnote).foregroundColor(.gray)
            }
        }
    }

    private var adbPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                TextField("127.0.0.1", text: $adbHost)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    .keyboardType(.URL)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Text(":").foregroundColor(.gray)
                TextField("5555", text: $adbPortText)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    .keyboardType(.numberPad)
                    .frame(width: 80)
            }
            HStack(spacing: 8) {
                Button("su（提 root）") { session.sendSU() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!(mode == .adb && session.phase.isConnected))
                Button("id") { session.sendLine("id") }
                    .buttonStyle(.bordered)
                    .disabled(!session.phase.isConnected)
                Button("ls /sdcard") { session.sendLine("ls /sdcard") }
                    .buttonStyle(.bordered)
                    .disabled(!session.phase.isConnected)
            }
            note("连 Andarium 安卓的 adbd（默认本机 127.0.0.1:5555，端口可改）。"
                 + "前提：虚拟机里已开 ADB TCP 调试；su 成不成看虚拟机有没有 root。"
                 + "若虚拟机要求 ADB 授权（RSA），本页没做密钥授权，会明说并断开——"
                 + "去虚拟机里关授权验证再连。", color: .gray)
        }
    }

    private var localPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("当前目录：\(session.displayPath(session.localCWD))")
                .font(.system(.footnote, design: .monospaced))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button("Documents") { session.jumpLocal(to: LCPath.docPath) }
                    Button("AppGroup") { session.jumpLocal(to: LCPath.lcGroupDocPath) }
                    Button("客体目录") { session.jumpLocal(to: LCPath.dataPath) }
                    Button("共享客体") { session.jumpLocal(to: LCPath.lcGroupDataPath) }
                    Button("Tweaks") { session.jumpLocal(to: LCPath.tweakPath) }
                    Button("tmp") { session.jumpLocal(to: FileManager.default.temporaryDirectory) }
                    Button("help") { session.sendLine("help") }
                }
                .buttonStyle(.bordered)
                .font(.footnote)
            }
            note("内置命令 ls/cd/cat/cp/mv/rm/mkdir/echo/pwd/du 等，只作用于 LC 容器内"
                 + "（Documents/AppGroup/客体目录/tmp）。iOS 沙盒外进不去、没有 root、"
                 + "不能跑外部程序和脚本——这是权限上限，不是没做。", color: .gray)
        }
    }

    private var forwardPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            if forwards.rules.isEmpty {
                Text("还没有转发规则。下面填本地监听端口 -> 目标地址:端口，添加即启动。")
                    .font(.footnote).foregroundColor(.gray)
            }
            ForEach(forwards.rules) { rule in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rule.title).font(.system(.footnote, design: .monospaced))
                        Text("\(forwards.status[rule.id] ?? "未启动") · 活跃连接 \(forwards.activeConnections[rule.id] ?? 0)")
                            .font(.footnote).foregroundColor(.gray)
                    }
                    Spacer()
                    Button(rule.enabled ? "停止" : "启动") { forwards.toggle(rule) }
                        .buttonStyle(.bordered)
                    Button(role: .destructive) { forwards.remove(rule) } label: {
                        Image(systemName: "trash")
                    }
                }
            }
            HStack(spacing: 6) {
                TextField("监听端口", text: $forwardListenText)
                    .textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                    .frame(width: 86)
                Text("->").foregroundColor(.gray)
                TextField("目标地址", text: $forwardTargetHost)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none).disableAutocorrection(true)
                Text(":").foregroundColor(.gray)
                TextField("端口", text: $forwardTargetPortText)
                    .textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                    .frame(width: 70)
                Button("添加") {
                    guard let listen = Int(forwardListenText),
                          let target = Int(forwardTargetPortText),
                          !forwardTargetHost.isEmpty else {
                        session.log("[转发] 端口/地址填不对，没添加。\n")
                        return
                    }
                    forwards.add(listenPort: listen,
                                 targetHost: forwardTargetHost, targetPort: target)
                }
                .buttonStyle(.borderedProminent)
            }
            note("监听绑所有网卡：本机和同一局域网都能连进来，转内网/虚拟机服务前想清楚。"
                 + "App 切后台转发会被系统挂起；低端口（<1024）可能绑不上。", color: .gray)
        }
    }

    private var filePanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(session.displayPath(session.localCWD))
                    .font(.system(.footnote, design: .monospaced))
                    .lineLimit(1)
                Spacer()
                Button("上级") {
                    session.jumpLocal(to: session.localCWD.deletingLastPathComponent())
                }
                .buttonStyle(.bordered).font(.footnote)
                Button("刷新") { refreshFiles() }
                    .buttonStyle(.bordered).font(.footnote)
                Button("导入") { showImporter = true }
                    .buttonStyle(.bordered).font(.footnote)
                Button("导出选中") { exportSelected() }
                    .buttonStyle(.bordered).font(.footnote)
                    .disabled(selectedFile == nil)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if fileEntries.isEmpty {
                        Text("（空目录）").font(.footnote).foregroundColor(.gray)
                    }
                    ForEach(fileEntries) { entry in
                        Button {
                            if entry.isDirectory {
                                session.jumpLocal(to: entry.url)
                                selectedFile = nil
                            } else {
                                selectedFile = entry.url
                                if remotePath.hasSuffix("/") {
                                    // 保持目录式远程路径，push 时拼文件名
                                }
                            }
                        } label: {
                            HStack {
                                Image(systemName: entry.isDirectory ? "folder" : "doc")
                                Text(entry.url.lastPathComponent)
                                    .font(.system(.footnote, design: .monospaced))
                                    .lineLimit(1)
                                Spacer()
                                if !entry.isDirectory {
                                    Text(ByteCountFormatter.string(
                                        fromByteCount: entry.size, countStyle: .file))
                                        .font(.footnote).foregroundColor(.gray)
                                }
                                if selectedFile == entry.url {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 150)

            Text("状态：\(transfers.status)").font(.footnote).foregroundColor(.gray)
            HStack(spacing: 6) {
                TextField("安卓远程路径", text: $remotePath)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.footnote, design: .monospaced))
                    .autocapitalization(.none).disableAutocorrection(true)
                Button("push 选中") { pushSelected() }
                    .buttonStyle(.bordered)
                    .disabled(selectedFile == nil || transfers.busy)
                Button("pull") { pullRemote() }
                    .buttonStyle(.bordered)
                    .disabled(transfers.busy)
            }
            HStack(spacing: 6) {
                TextField("TCP 目标地址", text: $tcpHost)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none).disableAutocorrection(true)
                TextField("端口", text: $tcpPortText)
                    .textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                    .frame(width: 70)
                Button("TCP 发选中") {
                    guard let file = selectedFile, let port = Int(tcpPortText) else { return }
                    transfers.tcpSendFile(file, host: tcpHost, port: port)
                }
                .buttonStyle(.bordered)
                .disabled(selectedFile == nil || transfers.busy)
            }
            HStack(spacing: 6) {
                TextField("监听端口", text: $tcpListenText)
                    .textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                    .frame(width: 86)
                TextField("存为文件名", text: $tcpReceiveName)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none).disableAutocorrection(true)
                Button("TCP 收文件") {
                    guard let port = Int(tcpListenText), !tcpReceiveName.isEmpty else { return }
                    transfers.tcpReceiveFile(
                        listenPort: port,
                        to: session.localCWD.appendingPathComponent(tcpReceiveName))
                }
                .buttonStyle(.bordered)
                .disabled(transfers.busy)
                if transfers.busy {
                    Button("取消传输", role: .destructive) { transfers.cancel() }
                        .buttonStyle(.bordered)
                }
            }
            note("push/pull 走 ADB sync 协议（地址用 ADB 模式里填的 \(adbHost):\(adbPortText)），"
                 + "以 shell 用户权限写安卓，/sdcard 一般行、系统目录多半被拒。"
                 + "TCP 收发是裸字节流无校验，对端 nc 收发。本地只限容器内目录。", color: .gray)
        }
    }

    private var rawTCPPanel: some View {
        note("明文连接 \(server.host):\(server.port)：没有加密、没有身份验证，"
             + "只连 telnet/调试端口，绝不要输密码。")
    }

    // MARK: 输出与输入

    private var outputView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Text(session.output.isEmpty ? "（无输出）" : session.output)
                    .font(.system(.footnote, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding(8)
                    .id("terminal-output-bottom")
            }
            .background(Color.black.opacity(0.85))
            .foregroundColor(.green)
            .onChange(of: session.output) { _ in
                proxy.scrollTo("terminal-output-bottom", anchor: .bottom)
            }
        }
    }

    private var specialKeyBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Self.specialKeys, id: \.label) { key in
                    Button(key.label) {
                        session.sendRaw(Data(key.bytes), label: key.label)
                    }
                    .buttonStyle(.bordered)
                    .font(.system(.footnote, design: .monospaced))
                }
                Button("清屏") { session.clearOutput() }
                    .buttonStyle(.bordered)
                    .font(.footnote)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            TextField(inputEnabled ? "输入一行，回车发送" : "未连接（先点连接）",
                      text: $input)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .focused($inputFocused)
                .onSubmit { submitInput() }
            Button("发送") { submitInput() }
                .buttonStyle(.borderedProminent)
                .disabled(!inputEnabled)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: 动作

    private func connectTapped() {
        switch mode {
        case .adb:
            let defaults = LCUtils.appGroupUserDefault
            defaults.set(adbHost, forKey: "LCTerminalADBHost")
            defaults.set(adbPort, forKey: "LCTerminalADBPort")
            session.connect(server: server, mode: .adb,
                            adbHost: adbHost, adbPort: adbPort)
        case .rawTCP:
            showPlaintextConfirm = true
        default:
            break
        }
    }

    private func submitInput() {
        guard inputEnabled else { return }
        if mode == .local, session.activeMode != .local {
            session.activateLocal()
        }
        session.sendLine(input)
        input = ""
        inputFocused = true
        if mode == .local { refreshFiles() }
    }

    private func savePassword() {
        if savePasswordToKeychain {
            passwordNote = LCTerminalKeychain.setPassword(password, for: server.id)
                ? "已存入系统钥匙串（不落明文）"
                : "钥匙串保存失败"
        } else {
            LCTerminalKeychain.deletePassword(for: server.id)
            passwordNote = "仅本次会话使用，钥匙串里已清除"
        }
    }

    private func refreshFiles() {
        let fm = FileManager.default
        let names = (try? fm.contentsOfDirectory(atPath: session.localCWD.path)) ?? []
        fileEntries = names.sorted().map { name in
            let url = session.localCWD.appendingPathComponent(name)
            var isDir: ObjCBool = false
            fm.fileExists(atPath: url.path, isDirectory: &isDir)
            let size = ((try? fm.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?
                .int64Value ?? 0
            return FileEntry(url: url, isDirectory: isDir.boolValue, size: size)
        }
    }

    private func importPicked(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let source = urls.first else { return }
            let scoped = source.startAccessingSecurityScopedResource()
            defer { if scoped { source.stopAccessingSecurityScopedResource() } }
            let destination = session.localCWD.appendingPathComponent(source.lastPathComponent)
            guard !FileManager.default.fileExists(atPath: destination.path) else {
                session.log("[文件] 当前目录已有 \(source.lastPathComponent)，先改名/删掉再导入（不覆盖）。\n")
                return
            }
            do {
                try FileManager.default.copyItem(at: source, to: destination)
                session.log("[文件] 已导入 \(source.lastPathComponent) 到 \(session.displayPath(session.localCWD))\n")
                refreshFiles()
            } catch {
                session.log("[文件] 导入失败：\(error.localizedDescription)\n")
            }
        case .failure(let error):
            session.log("[文件] 导入取消/失败：\(error.localizedDescription)\n")
        }
    }

    private func exportSelected() {
        guard let file = selectedFile else { return }
        let size = ((try? FileManager.default.attributesOfItem(atPath: file.path))?[.size]
                    as? NSNumber)?.int64Value ?? 0
        guard size <= 64 * 1024 * 1024 else {
            session.log("[文件] \(file.lastPathComponent) 太大（\(size) 字节），"
                        + "导出要整份读进内存，超过 64MB 不走这条；用 TCP 发或 ADB push。\n")
            return
        }
        guard let data = try? Data(contentsOf: file) else {
            session.log("[文件] 读不了 \(file.lastPathComponent)\n")
            return
        }
        exportDocument = LCExportDocument(data: data)
        exportName = file.lastPathComponent
        showExporter = true
    }

    private func pushSelected() {
        guard let file = selectedFile else { return }
        var remote = remotePath.trimmingCharacters(in: .whitespaces)
        if remote.hasSuffix("/") {
            remote += file.lastPathComponent
        }
        transfers.adbPush(localFile: file, remotePath: remote,
                          host: adbHost, port: adbPort)
    }

    private func pullRemote() {
        transfers.adbPull(remotePath: remotePath,
                          toDirectory: session.localCWD,
                          host: adbHost, port: adbPort)
        // pull 完成后列表靠手动刷新/切目录更新；这里延时刷一次兜底小文件
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { refreshFiles() }
    }
}
