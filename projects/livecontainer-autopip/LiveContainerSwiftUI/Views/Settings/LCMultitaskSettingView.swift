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
    @AppStorage("LCMaxOneAppOnStage", store: LCUtils.appGroupUserDefault) var onlyOneAppOnStage = false
    @AppStorage("LCDockWidth", store: LCUtils.appGroupUserDefault) var dockWidth: Double = 80
    @AppStorage("LCHideCollapsedDock", store: LCUtils.appGroupUserDefault) var hideCollapsedDock: Bool = false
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
                    Toggle(isOn: $launchMultitaskMaximized) {
                        Text("lc.settings.launchMultitaskMaximized".loc)
                    }
                    if launchMultitaskMaximized {
                        Toggle(isOn: $onlyOneAppOnStage) {
                            Text("lc.settings.onlyOneAppOnStage".loc)
                        }
                    }
                    Picker(selection: $holdingHand) {
                        Text("自动感应").tag("")
                        Text("左手持机").tag("left")
                        Text("右手持机").tag("right")
                    } label: { Text("持机手（侧栏/按键靠哪边）") }
                    Toggle(isOn: $bottomWindowBar) {
                        Text("lc.settings.bottomWindowBar".loc)
                    }
                    Toggle(isOn: $redirectURLToHost) {
                        Text("lc.settings.redirectURLToHost".loc)
                    }

                    Toggle(isOn: $windowStateMemory) {
                        Text("lc.settings.windowStateMemory".loc)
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
                    Text("lc.settings.dockWidth".loc)
                        .foregroundColor(.primary)
                    Spacer()
                    Text("\(Int(dockWidth))px")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
                Slider(value: $dockWidth, in: 20...120) {
                    Text("lc.settings.dockWidth".loc)
                }
                .tint(.accentColor)
            }
            .padding(.vertical, 4)
            Toggle(isOn: $hideCollapsedDock) {
                Text("lc.settings.hideCollapsedDock".loc)
            }
            } header: {
                Text("多任务与窗口")
            }
        }
        .navigationTitle("多任务与窗口")
        .navigationBarTitleDisplayMode(.inline)
    }
}
