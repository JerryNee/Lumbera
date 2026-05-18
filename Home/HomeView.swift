//
//  HomeView.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit

// MARK: - HomeView
struct HomeView: View {
    @Binding var activeSection: AppSection

    var body: some View {
        VStack(spacing: 0) {
            // 第一层：全宽顶部栏
            TopMenuBar()

            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 0.5)

            // 第二层：左右分栏
            HStack(spacing: 0) {
                // 左侧列
                VStack(spacing: 0) {
                    // 3D 模型区
                    ZStack {
                        AnatomicalGrid()
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)

                        HomeModelViewer()

                        VStack {
                            Spacer()
                            HStack(spacing: 6) {
                                Image(systemName: "hand.point.up")
                                    .font(.system(size: 11))
                                    .foregroundColor(Color(hex: "8E8E93").opacity(0.5))
                                Text("Drag to inspect")
                                    .font(.system(size: 11))
                                    .foregroundColor(Color(hex: "8E8E93").opacity(0.5))
                            }
                            .padding(.bottom, 16)
                        }
                        .allowsHitTesting(false)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Rectangle()
                        .fill(Color.white.opacity(0.07))
                        .frame(height: 0.5)

                    // 底部三按钮（仅限左列宽度）
                    HStack(spacing: 0) {
                        HomeActionButton(
                            icon: "book.fill",
                            label: "Learn",
                            subtitle: "3D anatomy & knowledge",
                            color: Color(hex: "5E5CE6"),
                            action: { activeSection = .learn }
                        )
                        Rectangle()
                            .fill(Color.white.opacity(0.07))
                            .frame(width: 0.5)
                        HomeActionButton(
                            icon: "list.number",
                            label: "Procedure",
                            subtitle: "Step-by-step guide",
                            color: Color(hex: "30D158"),
                            action: { activeSection = .procedure }
                        )
                        Rectangle()
                            .fill(Color.white.opacity(0.07))
                            .frame(width: 0.5)
                        HomeActionButton(
                            icon: "stethoscope",
                            label: "Clinical Sim",
                            subtitle: "AI-powered assessment",
                            color: Color(hex: "A78BFA"),
                            action: { activeSection = .clinicalSim }
                        )
                    }
                    .frame(height: 90)
                    .background(
                        ZStack {
                            RadialGradient(
                                colors: [Color(hex: "1A2B48"), Color.black],
                                center: .center,
                                startRadius: 0,
                                endRadius: 420
                            )
                            // 压低亮度，防止背景抢过文字和卡片
                            Color.black.opacity(0.3)
                        }
                        .ignoresSafeArea()
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 分割线
                Rectangle()
                    .fill(Color.white.opacity(0.07))
                    .frame(width: 0.5)

                // 右侧知识卡片栏
                KnowledgeSidebar()
                    .frame(width: 280)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(
            RadialGradient(
                colors: [Color(hex: "0D1B2A"), Color(hex: "0A0A0A")],
                center: .center,
                startRadius: 0,
                endRadius: 600
            )
            .ignoresSafeArea()
        )
        .preferredColorScheme(.dark)
    }
}

// MARK: - 顶部菜单栏
struct TopMenuBar: View {
    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Lumbar Puncture")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
                Text("Simulator")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(Color(hex: "007AFF"))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("MEDICAL TRAINING")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(Color(hex: "8E8E93"))
                    .tracking(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.07))
                    .cornerRadius(6)
                Text("Gemma 4 Good Hackathon")
                    .font(.system(size: 9))
                    .foregroundColor(Color(hex: "8E8E93").opacity(0.5))
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 52)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity)
    }
}


// MARK: - 解剖参考系背景
struct AnatomicalGrid: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let cx = w / 2
            let cy = h / 2

            Canvas { context, size in
                // 中轴线
                var centerLine = Path()
                centerLine.move(to: CGPoint(x: cx, y: 0))
                centerLine.addLine(to: CGPoint(x: cx, y: h))
                context.stroke(centerLine,
                    with: .color(Color(hex: "007AFF").opacity(0.12)),
                    style: StrokeStyle(lineWidth: 1, dash: [6, 8]))

                // 水平线
                var hLine = Path()
                hLine.move(to: CGPoint(x: 0, y: cy))
                hLine.addLine(to: CGPoint(x: w, y: cy))
                context.stroke(hLine,
                    with: .color(.white.opacity(0.05)),
                    style: StrokeStyle(lineWidth: 1, dash: [4, 10]))

                // 同心椭圆
                for i in 1...3 {
                    let rx = w * 0.18 * CGFloat(i)
                    let ry = h * 0.18 * CGFloat(i)
                    let ellipse = Path(ellipseIn: CGRect(
                        x: cx - rx, y: cy - ry,
                        width: rx * 2, height: ry * 2
                    ))
                    context.stroke(ellipse,
                        with: .color(.white.opacity(0.025 / Double(i))),
                        lineWidth: 1)
                }

                // 四角刻度
                let tickLen: CGFloat = 16
                let tickPad: CGFloat = 40
                let corners: [(CGPoint, CGPoint)] = [
                    (CGPoint(x: tickPad, y: tickPad), CGPoint(x: tickPad + tickLen, y: tickPad)),
                    (CGPoint(x: tickPad, y: tickPad), CGPoint(x: tickPad, y: tickPad + tickLen)),
                    (CGPoint(x: w - tickPad, y: tickPad), CGPoint(x: w - tickPad - tickLen, y: tickPad)),
                    (CGPoint(x: w - tickPad, y: tickPad), CGPoint(x: w - tickPad, y: tickPad + tickLen)),
                    (CGPoint(x: tickPad, y: h - tickPad), CGPoint(x: tickPad + tickLen, y: h - tickPad)),
                    (CGPoint(x: tickPad, y: h - tickPad), CGPoint(x: tickPad, y: h - tickPad - tickLen)),
                    (CGPoint(x: w - tickPad, y: h - tickPad), CGPoint(x: w - tickPad - tickLen, y: h - tickPad)),
                    (CGPoint(x: w - tickPad, y: h - tickPad), CGPoint(x: w - tickPad, y: h - tickPad - tickLen)),
                ]
                for (start, end) in corners {
                    var tick = Path()
                    tick.move(to: start)
                    tick.addLine(to: end)
                    context.stroke(tick,
                        with: .color(.white.opacity(0.15)),
                        lineWidth: 1)
                }

                context.draw(
                    Text("MIDLINE")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(Color(hex: "007AFF").opacity(0.25)),
                    at: CGPoint(x: cx + 24, y: 20),
                    anchor: .leading
                )
            }
        }
    }
}

// MARK: - HomeActionButton
struct HomeActionButton: View {
    let icon: String
    let label: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(color.opacity(0.18))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "8E8E93"))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(hex: "8E8E93").opacity(0.4))
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(isPressed ? Color.white.opacity(0.04) : Color.clear)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(label), \(subtitle)")
        .buttonStyle(PlainButtonStyle())
        ._onButtonGesture(pressing: { isPressed = $0 }, perform: {})
    }
}
