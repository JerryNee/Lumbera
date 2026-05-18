//
//  OnBoardingOverlay.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit

// MARK: - 引导数据
struct OnboardingStep {
    let title: String
    let description: String
    let highlightRegion: HighlightRegion
    let icon: String
}

enum HighlightRegion {
    case left       // 左侧步骤栏
    case bottomLeft // 摇杆
    case right      // 数据看板
    case center     // 中央模型
}

let onboardingSteps: [OnboardingStep] = [
    OnboardingStep(
        title: "Step-by-Step Protocol",
        description: "Follow the 11 clinical steps adapted from professional surgical protocols. Each step guides you through the real procedure.",
        highlightRegion: .left,
        icon: "list.bullet.clipboard.fill"
    ),
    OnboardingStep(
        title: "Precision Aiming",
        description: "Use the Joystick to align the needle marker. Move slowly — stability matters. The closer to center, the stronger the green glow.",
        highlightRegion: .bottomLeft,
        icon: "scope"
    ),
    OnboardingStep(
        title: "Real-time Analytics",
        description: "Monitor your Precision Tracking, Stability, and Success Probability. Tip: probability increases as you approach the L3/L4 interspace midline.",
        highlightRegion: .right,
        icon: "chart.xyaxis.line"
    ),
    OnboardingStep(
        title: "The Goal",
        description: "Align the marker until you see the Green Glow around the screen — then press Insert Needle to complete the procedure.",
        highlightRegion: .center,
        icon: "target"
    ),
]

// MARK: - OnboardingOverlay
struct OnboardingOverlay: View {
    @Binding var isVisible: Bool
    let totalWidth: CGFloat
    let totalHeight: CGFloat
    let sidebarWidth: CGFloat = 220
    let dashboardWidth: CGFloat = 200

    @State private var currentStep = 0
    @State private var contentOpacity: Double = 0
    @State private var overlayOpacity: Double = 0

    var step: OnboardingStep { onboardingSteps[currentStep] }
    var isLast: Bool { currentStep == onboardingSteps.count - 1 }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                Canvas { context, size in
                    context.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .color(.black.opacity(0.75))
                    )
                    context.blendMode = .destinationOut
                    let highlightRect = highlightFrame(in: size)
                    let path = Path(
                        roundedRect: highlightRect.insetBy(dx: -4, dy: -4),
                        cornerRadius: 16
                    )
                    context.fill(path, with: .color(.white))
                }
                .allowsHitTesting(false)

                // 高亮边框
                let highlightRect = highlightFrame(in: geo.size)
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(hex: "30D158").opacity(0.6), lineWidth: 1.5)
                    .frame(width: highlightRect.width + 8, height: highlightRect.height + 8)
                    .position(x: highlightRect.midX, y: highlightRect.midY)
                    .shadow(color: Color(hex: "30D158").opacity(0.4), radius: 12)
                    .animation(.easeInOut(duration: 0.4), value: currentStep)

                // 卡片位置根据高亮区域决定
                let showOnTop = shouldShowOnTop(in: geo.size)

                VStack {
                    if showOnTop {
                        cardView
                            .padding(.horizontal, 40)
                            .padding(.top, 80)
                        Spacer()
                    } else {
                        Spacer()
                        cardView
                            .padding(.horizontal, 40)
                            .padding(.bottom, 40)
                    }
                }
                .opacity(contentOpacity)
            }
        }
        .compositingGroup()
        .ignoresSafeArea()
        .opacity(overlayOpacity)
        .onAppear {
            withAnimation(.easeIn(duration: 0.3)) {
                overlayOpacity = 1
            }
            withAnimation(.easeIn(duration: 0.3).delay(0.2)) {
                contentOpacity = 1
            }
        }
    }

    var cardView: some View {
        VStack(spacing: 20) {
            // 步骤指示器
            HStack(spacing: 6) {
                ForEach(0..<onboardingSteps.count, id: \.self) { i in
                    Capsule()
                        .fill(i == currentStep ? Color(hex: "007AFF") : Color.white.opacity(0.2))
                        .frame(width: i == currentStep ? 20 : 6, height: 6)
                        .animation(.spring(response: 0.3), value: currentStep)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(currentStep + 1) of \(onboardingSteps.count)")

            // 图标 + 标题
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(hex: "007AFF").opacity(0.2))
                        .frame(width: 44, height: 44)
                    Image(systemName: step.icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(Color(hex: "007AFF"))
                }
                Text(step.title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }

            // 正文
            Text(step.description)
                .font(.system(size: 15))
                .foregroundColor(Color(hex: "8E8E93"))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)

            // 按钮
            HStack {
                if currentStep > 0 {
                    Button(action: prevStep) {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color(hex: "8E8E93"))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(12)
                    }
                    .accessibilityLabel("Go to previous step")
                    .buttonStyle(PlainButtonStyle())
                }
                Spacer()
                Button(action: nextStep) {
                    HStack(spacing: 8) {
                        Text(isLast ? "Get Started" : "Next")
                            .font(.system(size: 15, weight: .semibold))
                        Image(systemName: isLast ? "arrow.right.circle.fill" : "arrow.right")
                            .font(.system(size: 15, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(isLast ? Color(hex: "30D158") : Color(hex: "007AFF"))
                    .cornerRadius(12)
                    .shadow(
                        color: (isLast ? Color(hex: "30D158") : Color(hex: "007AFF")).opacity(0.4),
                        radius: 8
                    )
                }
                .accessibilityLabel(isLast ? "Get started with the simulation" : "Go to next step")
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(hex: "1C1C1E"))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                )
        )
    }

    func shouldShowOnTop(in size: CGSize) -> Bool {
        let frame = highlightFrame(in: size)
        return frame.midY > size.height * 0.5
    }

    func highlightFrame(in size: CGSize) -> CGRect {
        switch step.highlightRegion {
        case .left:
            return CGRect(x: 0, y: 0, width: sidebarWidth, height: size.height)
        case .bottomLeft:
            return CGRect(x: 8, y: size.height - 180, width: sidebarWidth - 16, height: 140)
        case .right:
            return CGRect(x: size.width - dashboardWidth, y: 0, width: dashboardWidth, height: size.height)
        case .center:
            let centerX = sidebarWidth + (size.width - sidebarWidth - dashboardWidth) / 2
            let w: CGFloat = 200
            let h: CGFloat = 200
            return CGRect(x: centerX - w/2, y: size.height/2 - h/2, width: w, height: h)
        }
    }

    func nextStep() {
        if isLast {
            withAnimation(.easeOut(duration: 0.3)) {
                overlayOpacity = 0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isVisible = false
            }
        } else {
            withAnimation(.easeInOut(duration: 0.25)) {
                contentOpacity = 0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                currentStep += 1
                withAnimation(.easeInOut(duration: 0.25)) {
                    contentOpacity = 1
                }
            }
        }
    }

    func prevStep() {
        withAnimation(.easeInOut(duration: 0.25)) {
            contentOpacity = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            currentStep -= 1
            withAnimation(.easeInOut(duration: 0.25)) {
                contentOpacity = 1
            }
        }
    }
}
