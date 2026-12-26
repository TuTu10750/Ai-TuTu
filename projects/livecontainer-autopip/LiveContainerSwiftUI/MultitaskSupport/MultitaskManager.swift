//
//  MultitaskManager.swift
//  LiveContainer
//
//  Created by s s on 2026/3/20.
//

enum MultitaskMode : Int {
    case virtualWindow = 0
    case nativeWindow = 1
}

@objc class MultitaskManager : NSObject {
    static private var usingMultitaskContainers : [String] = []
    
    @objc class func registerMultitaskContainer(container: String) {
        usingMultitaskContainers.append(container)
    }
    
    @objc class func unregisterMultitaskContainer(container: String) {
        usingMultitaskContainers.removeAll(where: { c in
            return c == container
        })
    }
    
    @objc class func isUsing(container: String) -> Bool {
        return usingMultitaskContainers.contains { c in
            return c == container
        }
    }
    
    @objc class func isMultitasking() -> Bool {
        return usingMultitaskContainers.count > 0
    }

    // mac13 面板 P0：客体注册顺序（右边缘滑循环切换的次序来源）。
    @objc class func orderedContainers() -> [String] {
        return usingMultitaskContainers
    }

    // 当前客体的下一个（循环）；current 不在列表或为空时给第一个，无客体给 nil。
    @objc class func nextContainer(after current: String?) -> String? {
        guard !usingMultitaskContainers.isEmpty else { return nil }
        guard let current,
              let idx = usingMultitaskContainers.firstIndex(of: current) else {
            return usingMultitaskContainers.first
        }
        return usingMultitaskContainers[(idx + 1) % usingMultitaskContainers.count]
    }
}
