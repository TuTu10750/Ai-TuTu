//
//  LCMultitaskSettingView.swift
//  LiveContainer
//
//  Created by s s on 2026/3/21.
//

import SwiftUI

struct LCMultitaskSettingView: View {
    @AppStorage("LCMultitaskMode", store: LCUtils.appGroupUserDefault) var multitaskMode: MultitaskMode = .virtualWindow
    @AppStorage("LCLaunchInMultitaskMode") var launchInMultitaskMode = false
    @AppStorage("LCLaunchMultitaskMaximized") var launchMultitaskMaximized = false
    @AppStorage("LCMultitaskBottomWindowBar", store: LCUtils.appGroupUserDefault) var bottomWindowBar = false
    @AppStorage("LCAutoEndPiP", store: LCUtils.appGroupUserDefault) var autoEndPiP = false
    @AppStorage("LCSkipTerminatedScreen", store: LCUtils.appGroupUserDefault) var skipTerminatedScreen = false
    @AppStorage("LCRestartTerminatedApp", store: LCUtils.appGroupUserDefault) var restartTerminatedApp = false
    @AppStorage("LCPiPSquareExperiment", store: LCUtils.appGroupUserDefault) var pipLarge34Experiment = false
    @AppStorage("LCWindowStateMemory", store: LCUtils.appGroupUserDefault) var windowStateMemory = true
    @AppStorage("LCMaxOneAppOnStage", store: LCUtils.appGroupUserDefault) var onlyOneAppOnStage = false
    @AppStorage("LCDockWidth", store: LCUtils.appGroupUserDefault) var dockWidth: Double = 80
    @AppStorage("LCHideCollapsedDock", store: LCUtils.appGroupUserDefault) var hideCollapsedDock: Bool = false
    @AppStorage("LCRedirectURLToHost", store: LCUtils.appGroupUserDefault) var redirectURLToHost = false
    @State private var pipDiagnostics = ""
    @State private var showPiPDiagnostics = false
    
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
                    VStack(alignment: .leading, spacing: 4) {
                        Text("容器画中画完整显示")
                        Text("只能点 dock 图标手动开，切后台不会自动起。默认小窗口，捏大后内容完整不裁、跟着窗口适应；回前台不结束。")
                            .font(.footnote)
                            .foregroundColor(.gray)
                    }
                    Toggle(isOn: $pipLarge34Experiment) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("容器画中画大画面 3:4 拉伸（实验）")
                            Text("默认关闭。开后窗口变成 3:4、最大约 313×418，内容拉伸填满、不裁切、无黑边，画面会变宽；关掉恢复竖屏完整小窗。下次手动开画中画时生效。")
                                .font(.footnote)
                                .foregroundColor(.gray)
                        }
                    }
                    Toggle(isOn: $autoEndPiP) {
                        Text("lc.settings.autoEndPiP".loc)
                    }
                    Toggle(isOn: $windowStateMemory) {
                        Text("lc.settings.windowStateMemory".loc)
                    }
                    Button {
                        if #available(iOS 16.0, *) {
                            PiPManager.shared.startAutoPiP()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                                if !PiPManager.shared.isAutoPiPActive {
                                    pipDiagnostics = "文档/LC-AutoPiP.log 有完整日志。\n\n" + (PiPManager.shared.autoPiPDiagnostics() ?? "")
                                    showPiPDiagnostics = true
                                }
                            }
                        }
                    } label: {
                        Text("lc.settings.testAutoPiP".loc)
                    }
                    Toggle(isOn: $skipTerminatedScreen) {
                        Text("lc.settings.skipTerminatedScreen".loc)
                    }
                    if skipTerminatedScreen {
                        Toggle(isOn: $restartTerminatedApp) {
                            Text("lc.settings.restartTerminatedApp".loc)
                        }
                    }
                    Toggle(isOn: $bottomWindowBar) {
                        Text("lc.settings.bottomWindowBar".loc)
                    }
                    Toggle(isOn: $redirectURLToHost) {
                        Text("lc.settings.redirectURLToHost".loc)
                    }

                }
            }
            
            Section {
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
            }
        }
        .navigationTitle("lc.appBanner.multitask".loc)
        .navigationBarTitleDisplayMode(.inline)
        .alert("PiP 诊断", isPresented: $showPiPDiagnostics) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(pipDiagnostics)
        }
    }
}
