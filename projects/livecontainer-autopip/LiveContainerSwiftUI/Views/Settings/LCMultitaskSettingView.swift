//
//  LCMultitaskSettingView.swift
//  LiveContainer
//
//  mac15 设置拆分类：本页只留多任务本身（模式/窗口/Dock 宽度等）；
//  画中画/美颜/音频/虚拟视频/保活/调试/终端拆到 LCFeatureSettingsView
//  的分类列表与各独立页。所有开关 key/绑定与拆分前原样一致。
//

import SwiftUI

struct LCMultitaskSettingView: View {
    @AppStorage("LCMultitaskMode", store: LCUtils.appGroupUserDefault) var multitaskMode: MultitaskMode = .virtualWindow
    @AppStorage("LCLaunchInMultitaskMode") var launchInMultitaskMode = false
    @AppStorage("LCLaunchMultitaskMaximized") var launchMultitaskMaximized = false
    @AppStorage("LCMultitaskBottomWindowBar", store: LCUtils.appGroupUserDefault) var bottomWindowBar = false
    @AppStorage("LCSkipTerminatedScreen", store: LCUtils.appGroupUserDefault) var skipTerminatedScreen = false
    @AppStorage("LCRestartTerminatedApp", store: LCUtils.appGroupUserDefault) var restartTerminatedApp = false
    @AppStorage("LCWindowStateMemory", store: LCUtils.appGroupUserDefault) var windowStateMemory = true
    // mac53 全局自适应:默认开,所有应用画面跟窗口缩放完整显示,点击坐标同步适配
    @AppStorage("LCGlobalAdaptiveScale", store: LCUtils.appGroupUserDefault) var globalAdaptiveScale = true
    // mac28 拖动重启设置去掉，拖窗不重启；记忆窗口位置保留。
    @AppStorage("LCMaxOneAppOnStage", store: LCUtils.appGroupUserDefault) var onlyOneAppOnStage = false
    @AppStorage("LCDockWidth", store: LCUtils.appGroupUserDefault) var dockWidth: Double = 80
    @AppStorage("LCDockAlwaysShow", store: LCUtils.appGroupUserDefault) var dockAlwaysShow = false
    @AppStorage("LCRedirectURLToHost", store: LCUtils.appGroupUserDefault) var redirectURLToHost = false
    @AppStorage("LCHoldingHand", store: LCUtils.appGroupUserDefault) var holdingHand = ""

    var body: some View {
        List {
            Section {
                if(UIApplication.shared.supportsMultipleScenes) {
                    Picker(selection: $multitaskMode) {
                        Text("lc.settings.multitaskMode.virtualWindow".loc).tag(MultitaskMode.virtualWindow)
                        Text("lc.settings.multitaskMode.nativeWindow".loc).tag(MultitaskMode.nativeWindow)
                    } label: {
                        Text("lc.settings.multitaskMode".loc)
                    }
                }
                Toggle(isOn: $launchInMultitaskMode) {
                    Text("lc.settings.autoLaunchInMultitaskMode".loc)
                }
                
                if multitaskMode == .virtualWindow {
                    // mac26 旧窗口设置去掉（最大化启动/单应用/底栏），自适应已够
                    Picker(selection: $holdingHand) {
                        Text("自动感应").tag("")
                        Text("左手持机").tag("left")
                        Text("右手持机").tag("right")
                    } label: { Text("持机手（侧栏/按键靠哪边）") }
                    Toggle(isOn: $redirectURLToHost) {
                        Text("lc.settings.redirectURLToHost".loc)
                    }

                    Toggle(isOn: $globalAdaptiveScale) {
                        Text("自适应缩放（所有应用，画面跟窗口完整显示，点击同步适配）")
                    }
                    Toggle(isOn: $windowStateMemory) {
                        Text("记忆窗口位置（上次关闭位置打开）")
                    }
                    Toggle(isOn: $skipTerminatedScreen) {
                        Text("lc.settings.skipTerminatedScreen".loc)
                    }
                    if skipTerminatedScreen {
                        Toggle(isOn: $restartTerminatedApp) {
                            Text("lc.settings.restartTerminatedApp".loc)
                        }
                    }
                }
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("侧 Dock 栏调整")
                        .foregroundColor(.primary)
                    Spacer()
                    Text("\(Int(dockWidth))px")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
                Slider(value: $dockWidth, in: 32...120) {
                    Text("侧 Dock 栏调整")
                }
                .tint(.accentColor)
            }
            .padding(.vertical, 4)
            Toggle(isOn: $dockAlwaysShow) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("侧 Dock 长显")
                    Text("开启后侧 Dock 不自动收起，一直显示。")
                        .font(.footnote).foregroundColor(.gray)
                }
            }
            } header: {
                Text("多任务与窗口")
            }
        }
        .lcGlassDetailList()
        .navigationTitle("多任务与窗口")
        .navigationBarTitleDisplayMode(.inline)
    }
}
