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
    @AppStorage("LCPiPSquareExperiment", store: LCUtils.appGroupUserDefault) var pipLargeWindow = true
    @AppStorage("LCPiPAspectTier", store: LCUtils.appGroupUserDefault) var pipAspectTier = 7
    @AppStorage("LCPiPZoom", store: LCUtils.appGroupUserDefault) var pipZoom: Double = 1.0
    @AppStorage("LCPiPZoomX", store: LCUtils.appGroupUserDefault) var pipZoomX: Double = 1.0
    @AppStorage("LCPiPZoomY", store: LCUtils.appGroupUserDefault) var pipZoomY: Double = 1.0
    @AppStorage("LCPiPZoomAuto", store: LCUtils.appGroupUserDefault) var pipZoomAuto = true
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
                        Text("只能点 dock 图标手动开，切后台不会自动起。内容完整不裁、等比跟着窗口适应；回前台不结束。")
                            .font(.footnote)
                            .foregroundColor(.gray)
                    }
                    Toggle(isOn: $pipLargeWindow) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("容器画中画跟随方向大窗口")
                            Text("默认开启。画中画跟着 App 当前方向走：竖屏竖窗、横屏播视频自动横宽大窗，内容完整不变形、不裁切，并尽量保持系统支持的最大尺寸；关掉恢复小窗。不强迫 App 转向。")
                                .font(.footnote)
                                .foregroundColor(.gray)
                        }
                    }
                    Picker(selection: $pipAspectTier) {
                        Text("高版 原比例").tag(0)
                        Text("高版 2:3").tag(8)
                        Text("高版 3:4").tag(3)
                        Text("高版 4:5").tag(6)
                        Text("高版 5:6").tag(4)
                        Text("高版 6:7").tag(7)
                        Text("1:1 方窗").tag(5)
                        Text("宽版 7:6").tag(9)
                        Text("宽版 6:5").tag(10)
                        Text("宽版 5:4").tag(11)
                        Text("宽版 4:3").tag(12)
                        Text("宽版 3:2").tag(13)
                        Text("宽版 16:9").tag(14)
                        Text("稍宽（旧）").tag(1)
                        Text("宽（旧）").tag(2)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("容器画中画比例档位")
                            Text("竖屏时放宽申请比例让窗口更大，默认 6:7；高版原比例到 1:1、宽版 7:6 到 16:9 全档可选。横屏仍跟随方向。黑框由下面摇杆自动铺满。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    Toggle(isOn: $pipZoomAuto) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("画中画摇杆自动铺满")
                            Text("默认开启，只在画中画时启用，平时容器内 App 不受影响。横向自动拉到铺满窗口宽、纵向不拉，消两侧黑框不裁切；关掉后下面宽高两滑杆独立调。")
                                .font(.footnote).foregroundColor(.gray)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("画中画摇杆横向拉伸")
                            Spacer()
                            Text(pipZoomAuto ? "自动铺满" : String(format: "×%.2f", min(max(pipZoomX, 1.0), 1.8)))
                                .foregroundColor(.secondary).font(.caption)
                        }
                        Slider(value: Binding(
                            get: { min(max(pipZoomX, 1.0), 1.8) },
                            set: { pipZoomX = min(max($0, 1.0), 1.8) }
                        ), in: 1.0...1.8, step: 0.05)
                        .disabled(pipZoomAuto)
                        HStack {
                            Text("画中画摇杆纵向拉伸")
                            Spacer()
                            Text(pipZoomAuto ? "×1.00" : String(format: "×%.2f", min(max(pipZoomY, 1.0), 1.4)))
                                .foregroundColor(.secondary).font(.caption)
                        }
                        Slider(value: Binding(
                            get: { min(max(pipZoomY, 1.0), 1.4) },
                            set: { pipZoomY = min(max($0, 1.0), 1.4) }
                        ), in: 1.0...1.4, step: 0.05)
                        .disabled(pipZoomAuto)
                        Text("关掉自动后宽高分开调：横向 ×1.00–×1.80、纵向 ×1.00–×1.40，×1.00 完整不裁；只在画中画时生效，不会把内容缩到比完整显示更小。")
                            .font(.footnote).foregroundColor(.gray)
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
        .onAppear {
            // 旧存值迁移（2026-12-20 摇杆语义修复）：旧 zoom<1（0/0.05/0.30）会被当字面
            // 倍数把内容缩没，迁为自动铺满；滑杆位置钳回 x1.00-x1.40。
            // 比例档位扩全高版/宽版，默认改 6:7，旧存值一次性迁移，之后用户改档不再覆盖。
            let defaults = LCUtils.appGroupUserDefault
            if defaults.object(forKey: "LCPiPZoomAuto") == nil {
                pipZoomAuto = pipZoom < 1.0
            }
            if pipZoom < 1.0 { pipZoom = 1.0 }
            if pipZoom > 1.4 { pipZoom = 1.4 }
            // 宽高分开调整：旧单滑杆存值迁移到横纵同值（只迁一次）。
            if defaults.object(forKey: "LCPiPZoomX") == nil { pipZoomX = pipZoom }
            if defaults.object(forKey: "LCPiPZoomY") == nil { pipZoomY = pipZoom }
            if pipZoomX < 1.0 { pipZoomX = 1.0 }
            if pipZoomX > 1.8 { pipZoomX = 1.8 }
            if pipZoomY < 1.0 { pipZoomY = 1.0 }
            if pipZoomY > 1.4 { pipZoomY = 1.4 }
            if defaults.object(forKey: "LCPiPTier67Migrated") == nil {
                pipAspectTier = 7
                defaults.set(true, forKey: "LCPiPTier67Migrated")
                defaults.set(true, forKey: "LCPiPTier56Migrated")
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
