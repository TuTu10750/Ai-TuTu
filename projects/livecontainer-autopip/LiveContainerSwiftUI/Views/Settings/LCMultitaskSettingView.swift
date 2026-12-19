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
    @State private var pipZoom: Double = LCUtils.appGroupUserDefault.object(forKey: "LCPiPContentZoom") == nil ? 1.0 : LCUtils.appGroupUserDefault.double(forKey: "LCPiPContentZoom")
    @AppStorage("LCMultitaskBottomWindowBar", store: LCUtils.appGroupUserDefault) var bottomWindowBar = false
    @AppStorage("LCAutoEndPiP", store: LCUtils.appGroupUserDefault) var autoEndPiP = false
    @AppStorage("LCSkipTerminatedScreen", store: LCUtils.appGroupUserDefault) var skipTerminatedScreen = false
    @AppStorage("LCRestartTerminatedApp", store: LCUtils.appGroupUserDefault) var restartTerminatedApp = false
    @AppStorage("LCAutoPiPOnBackground", store: LCUtils.appGroupUserDefault) var autoPiPOnBackground = false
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
                    Toggle(isOn: Binding(
                        get: { LCUtils.appGroupUserDefault.bool(forKey: "LCPiPFullContent") },
                        set: { LCUtils.appGroupUserDefault.set($0, forKey: "LCPiPFullContent") }
                    )) {
                        Text("画中画完整显示内容（取消则用大窗口，会裁切）")
                    }
                    HStack {
                        Text("画中画放大 \(String(format: "%.2f", pipZoom))×")
                        Slider(value: Binding(
                            get: { LCUtils.appGroupUserDefault.object(forKey: "LCPiPContentZoom") == nil ? 1.0 : LCUtils.appGroupUserDefault.double(forKey: "LCPiPContentZoom") },
                            set: { LCUtils.appGroupUserDefault.set($0, forKey: "LCPiPContentZoom"); pipZoom = $0 }
                        ), in: 1.0...1.4, step: 0.05)
                    }
                    Text("1.0 = 铺满且尽量少裁；越大画面越大、边缘裁得越多")
                        .font(.caption).foregroundColor(.secondary)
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
        .onChange(of: autoPiPOnBackground) { enabled in
            if enabled, #available(iOS 16.0, *) {
                // Warm the controller right away so the next background transition
                // only has to call startPictureInPicture().
                PiPManager.shared.prepareAutoPiP()
            }
        }
    }
}
