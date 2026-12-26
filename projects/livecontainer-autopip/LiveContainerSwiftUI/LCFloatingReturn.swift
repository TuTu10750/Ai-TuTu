//
//  LCFloatingReturn.swift
//  LiveContainerSwiftUI
//
//  悬浮返回竖胶囊（mac13 面板 P0）：22x66 贴边 5pt，拖拽吸附左右边，
//  3 秒无操作淡出到半透明（仍可点），点击回主屏（应用页）。
//  只在非主屏页显示，挂在 LCTabView overlay 上，不进客体进程。
//

import SwiftUI

struct LCFloatingReturn: View {
    @EnvironmentObject var sharedModel: SharedModel

    // 贴边侧与纵向位置（0...1 占可用高度比例），拖拽结束后吸附保存。
    @State private var onRightSide = true
    @State private var yFraction: CGFloat = 0.5
    @State private var dragTranslation: CGSize = .zero
    @State private var isFaded = false
    @State private var fadeTask: Task<Void, Never>? = nil

    private let capsuleWidth: CGFloat = 22
    private let capsuleHeight: CGFloat = 66
    private let edgeInset: CGFloat = 5

    @ObservedObject private var dockState = LCDockState.shared

    // REV3 A10: 胶囊避开开关列——设置页开关在右侧，胶囊强制贴左；
    // 副页（二级设置）不显示，不压开关列。桌面/客体页保持原吸附侧。
    private var effectiveOnRightSide: Bool {
        sharedModel.selectedTab == .settings ? false : onRightSide
    }

    var body: some View {
        GeometryReader { geo in
            if sharedModel.selectedTab != .apps && dockState.subpageDepth == 0 {
                capsule
                    .position(x: centerX(in: geo.size.width),
                              y: centerY(in: geo.size.height))
                    .gesture(dragGesture(in: geo.size))
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .onAppear { scheduleFade() }
        .onChange(of: sharedModel.selectedTab) { _ in
            wake()
        }
    }

    private var capsule: some View {
        ZStack {
            Capsule(style: .continuous)
                .fill(Color.black.opacity(0.55))
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.35), lineWidth: 1)
                )
            Image(systemName: effectiveOnRightSide ? "chevron.left" : "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(width: capsuleWidth, height: capsuleHeight)
        .opacity(isFaded ? 0.35 : 1.0)
        .animation(.easeInOut(duration: 0.4), value: isFaded)
        .contentShape(Capsule(style: .continuous))
    }

    private func centerX(in width: CGFloat) -> CGFloat {
        let resting = effectiveOnRightSide
            ? width - edgeInset - capsuleWidth / 2
            : edgeInset + capsuleWidth / 2
        return resting + dragTranslation.width
    }

    private func centerY(in height: CGFloat) -> CGFloat {
        let minY = capsuleHeight / 2 + 60
        let maxY = height - capsuleHeight / 2 - 90
        let resting = minY + (maxY - minY) * yFraction
        return min(max(resting + dragTranslation.height, minY), maxY)
    }

    private func dragGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                wake()
                dragTranslation = value.translation
            }
            .onEnded { value in
                let moved = hypot(value.translation.width, value.translation.height)
                if moved < 8 {
                    // 点击：回主屏。
                    dragTranslation = .zero
                    withAnimation(.easeInOut(duration: 0.25)) {
                        sharedModel.selectedTab = .apps
                    }
                    scheduleFade()
                    return
                }
                // 拖拽结束：吸附到最近的左右边，纵向位置按比例保存。
                let endX = centerX(in: size.width)
                let endY = centerY(in: size.height)
                let minY = capsuleHeight / 2 + 60
                let maxY = size.height - capsuleHeight / 2 - 90
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    onRightSide = endX > size.width / 2
                    yFraction = maxY > minY
                        ? min(max((endY - minY) / (maxY - minY), 0), 1)
                        : 0.5
                    dragTranslation = .zero
                }
                scheduleFade()
            }
    }

    private func wake() {
        isFaded = false
        fadeTask?.cancel()
        fadeTask = nil
    }

    private func scheduleFade() {
        fadeTask?.cancel()
        fadeTask = Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled {
                await MainActor.run { isFaded = true }
            }
        }
    }
}
