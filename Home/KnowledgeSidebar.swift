//
//  KnowledgeSidebar.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/22/26.
//

import SwiftUI

// MARK: - 知识卡片数据
struct ProcedureCard: Identifiable {
    let id = UUID()
    let icon: String
    let iconColor: Color
    let tag: String
    let title: String
    let body: String
    let detail: String
}

let procedureCards: [ProcedureCard] = [
    ProcedureCard(
        icon: "cross.circle.fill",
        iconColor: Color(hex: "007AFF"),
        tag: "THE WHY",
        title: "The Vital Diagnostic Window",
        body: "LP accesses the subarachnoid space to collect CSF — the \"liquid soul\" of the central nervous system.",
        detail: """
Lumbar Puncture (LP) is a critical procedure used to access the subarachnoid space to collect Cerebrospinal Fluid (CSF). Often described as the "liquid soul" of the central nervous system, CSF provides an immediate diagnostic window into the brain's health.

KEY INDICATIONS

- Infection Screening
Essential for diagnosing life-threatening Meningitis or Encephalitis, where delays in diagnosis can be fatal.

- Pressure Management
Measuring Intracranial Pressure (ICP) to diagnose conditions like idiopathic intracranial hypertension, guiding therapeutic drainage.

- Oncology & Immunology
Detecting malignant cells or biomarkers for Multiple Sclerosis (MS) and other neurological disorders.

CLINICAL IMPACT

A precise puncture ensures high-quality samples, reducing the risk of "traumatic taps" that contaminate CSF with blood — leading to false-positive lab results and unnecessary treatment.
"""
    ),
    ProcedureCard(
        icon: "mappin.circle.fill",
        iconColor: Color(hex: "30D158"),
        tag: "THE WHERE",
        title: "Navigating the Cauda Equina",
        body: "The spinal cord ends at L1/L2. Below this, nerve roots float freely — making L3–L5 the safe zone.",
        detail: """
Safety is determined by the termination of the spinal cord. In most adults, the solid spinal cord ends at the L1 or L2 vertebral level. Below this point, the nerve roots continue as the Cauda Equina (Latin: "horse's tail"), which float freely in CSF.

THE GOLDEN RULE

Punctures are performed exclusively in the L3–L4 or L4–L5 interspaces. This ensures the needle enters a zone where permanent spinal cord injury is highly unlikely — the floating nerve roots simply deflect upon needle contact.

ANATOMICAL LANDMARK

Practitioners use Tuffier's Line — an imaginary line connecting the highest points of both iliac crests. This line typically crosses the L4 spinous process, serving as the primary surface landmark for needle entry.

This is why this simulator focuses exclusively on the L3/L4 region: it is both the safest and most clinically standardized entry point.
"""
    ),
    ProcedureCard(
        icon: "arrow.down.circle.fill",
        iconColor: Color(hex: "FF9F0A"),
        tag: "THE HOW",
        title: "The Symphony of Resistance",
        body: "Successful insertion is a calculated passage through layers, each with a unique tactile signature.",
        detail: """
Successful needle insertion is not a single movement but a calculated passage through distinct anatomical layers, each offering a unique tactile signature that experienced clinicians learn to recognize.

THE PATH OF THE NEEDLE

1. Skin & Subcutaneous Tissue
   Minimal resistance. The needle advances easily through fat and connective tissue.

2. Supraspinous & Interspinous Ligaments
   Increasing density and firm resistance. The needle must be directed slightly cephalad (toward the navel).

3. Ligamentum Flavum (Yellow Ligament)
   The toughest barrier. Passing through this feels like "pushing through a thick rubber band." Significant force is required.

4. The "Pop" — Dura Mater Penetration
   A sudden, unmistakable loss of resistance. This definitive tactile signal confirms entry into the subarachnoid space. CSF will begin to flow.

CLINICAL NOTE

Recognizing the "pop" of the ligamentum flavum is considered a milestone skill in medical training. This simulator's green-glow feedback system is designed to approximate this moment of confirmation.
"""
    ),
    ProcedureCard(
        icon: "drop.circle.fill",
        iconColor: Color(hex: "64D2FF"),
        tag: "THE GOAL",
        title: "Decoding the Liquid Blueprint",
        body: "CSF appearance gives immediate diagnostic clues. In this simulator, alignment accuracy predicts clinical success.",
        detail: """
The final goal of the procedure is the visual and laboratory assessment of the collected fluid. In this simulator, we analyze your alignment accuracy to predict the clinical success rate of the tap.

WHAT THE FLUID TELLS US

- Crystal Clear
Normal, healthy CSF. Protein and glucose levels within range.

- Cloudy / Turbid
Suggests elevated white blood cell count — strongly indicative of bacterial or viral infection (Meningitis).

- Xanthochromic (Yellowish)
Indicates older bleeding within the subarachnoid space — a hallmark of subarachnoid hemorrhage occurring hours to days prior.

- Bloody (Non-Clearing)
Fresh subarachnoid hemorrhage, distinguished from a traumatic tap by centrifugation.

STATISTICAL PRECISION

Leveraging real-time spatial data, this simulator calculates your Success Probability based on distance from the L3/L4 midline target. By maintaining a Stability Score above 95%, you minimize patient trauma and maximize the integrity of the collected sample for biochemical analysis.
"""
    ),
]


// MARK: - 右侧知识卡片栏
struct KnowledgeSidebar: View {
    @State private var readCards: Set<UUID> = []

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Clinical Background")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                // 完成进度
                HStack(spacing: 4) {
                    Text("\(readCards.count)/4")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(readCards.count == 4 ? Color(hex: "30D158") : Color(hex: "8E8E93"))
                    if readCards.count == 4 {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "30D158"))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 0.5)

            GeometryReader { geo in
                VStack(spacing: 0) {
                    ForEach(Array(procedureCards.enumerated()), id: \.element.id) { index, card in
                        ProcedureCardView(
                            card: card,
                            isRead: readCards.contains(card.id),
                            onRead: { readCards.insert(card.id) }
                        )
                        .frame(height: geo.size.height / 4)

                        if index < procedureCards.count - 1 {
                            Rectangle()
                                .fill(Color.white.opacity(0.07))
                                .frame(height: 0.5)
                        }
                    }
                }
            }
        }
        .background(Color.white.opacity(0.03))
    }
}

// MARK: - 单张卡片
struct ProcedureCardView: View {
    let card: ProcedureCard
    let isRead: Bool
    let onRead: () -> Void
    @State private var showDetail = false

    var body: some View {
        Button(action: {
            onRead()
            showDetail = true
        }) {
            VStack(alignment: .leading, spacing: 0) {
                // 顶部图标行
                HStack(spacing: 12) {
                    // 图标 + 进度圆环
                    ZStack {
                        // 进度圆环背景
                        Circle()
                            .stroke(Color.white.opacity(0.08), lineWidth: 2)
                            .frame(width: 44, height: 44)

                        // 进度圆环前景
                        Circle()
                            .trim(from: 0, to: isRead ? 1 : 0)
                            .stroke(card.iconColor.opacity(0.7),
                                    style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: 44, height: 44)
                            .rotationEffect(.degrees(-90))
                            .animation(.easeInOut(duration: 0.5), value: isRead)

                        // 图标背景
                        RoundedRectangle(cornerRadius: 10)
                            .fill(card.iconColor.opacity(isRead ? 0.25 : 0.15))
                            .frame(width: 34, height: 34)

                        // 图标或勾
                        if isRead {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(card.iconColor)
                                .transition(.scale.combined(with: .opacity))
                        } else {
                            Image(systemName: card.icon)
                                .font(.system(size: 14))
                                .foregroundColor(card.iconColor)
                        }
                    }
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isRead)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.tag)
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(card.iconColor)
                            .tracking(1.2)
                        Text(isRead ? "Completed" : "Tap to expand")
                            .font(.system(size: 9))
                            .foregroundColor(isRead ? card.iconColor.opacity(0.7) : Color(hex: "8E8E93").opacity(0.5))
                    }

                    Spacer()

                    Image(systemName: isRead ? "checkmark.circle.fill" : "arrow.up.right.circle")
                        .font(.system(size: 13))
                        .foregroundColor(isRead ? card.iconColor.opacity(0.6) : Color(hex: "8E8E93").opacity(0.3))
                }
                .padding(.bottom, 10)

                // 标题（白色加粗）
                Text(card.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 5)

                // 摘要（暗灰）
                Text(card.body)
                    .font(.system(size: 11))
                    .foregroundColor(Color(hex: "8E8E93"))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer()

                // 底部色条
                Rectangle()
                    .fill(card.iconColor.opacity(isRead ? 0.5 : 0.2))
                    .frame(height: 1)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            // 卡片悬浮感边框
            .background(
                RoundedRectangle(cornerRadius: 0)
                    .fill(Color.white.opacity(isRead ? 0.04 : 0.0))
            )
            .overlay(
                Rectangle()
                    .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
            )
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(card.tag): \(card.title). \(isRead ? "Completed" : "Tap to expand")")
        .buttonStyle(PlainButtonStyle())
        .fullScreenCover(isPresented: $showDetail) {
            CardDetailView(card: card, isPresented: $showDetail)
        }
    }
}

// MARK: - 卡片详情全屏
struct CardDetailView: View {
    let card: ProcedureCard
    @Binding var isPresented: Bool

    @State private var textOffset: CGFloat = 20
    @State private var textOpacity: Double = 0
    @State private var illustrationOffset: CGFloat = 30
    @State private var illustrationOpacity: Double = 0

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [Color(hex: "0D1B2A"), Color(hex: "0A0A0A")],
                center: .center,
                startRadius: 0,
                endRadius: 500
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶部导航栏
                HStack {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(card.iconColor.opacity(0.2))
                                .frame(width: 36, height: 36)
                            Image(systemName: card.icon)
                                .font(.system(size: 16))
                                .foregroundColor(card.iconColor)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(card.tag)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(card.iconColor)
                                .tracking(1.5)
                            Text(card.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                        }
                    }
                    Spacer()
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(Color(hex: "8E8E93"))
                    }
                    .accessibilityLabel("Close")
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 16)

                Rectangle()
                    .fill(Color.white.opacity(0.07))
                    .frame(height: 0.5)

                // 主体内容
                GeometryReader { geo in
                    ScrollView(showsIndicators: false) {
                        HStack(alignment: .top, spacing: 20) {

                            // 左侧 60% 文字 — 从左滑入
                            VStack(alignment: .leading, spacing: 24) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(card.tag)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(card.iconColor)
                                        .tracking(2)
                                    Text(card.title)
                                        .font(.system(size: 30, weight: .bold))
                                        .foregroundColor(.white)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                // 引言卡片
                                HStack(spacing: 12) {
                                    Rectangle()
                                        .fill(card.iconColor)
                                        .frame(width: 3)
                                        .cornerRadius(2)
                                    Text(card.body)
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.white.opacity(0.9))
                                        .lineSpacing(6)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(16)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(card.iconColor.opacity(0.08))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(card.iconColor.opacity(0.2), lineWidth: 0.5)
                                        )
                                )

                                DetailBodyView(text: card.detail, accentColor: card.iconColor)
                            }
                            .frame(width: geo.size.width * 0.57)
                            .offset(x: -textOffset)
                            .opacity(textOpacity)

                            // 右侧 40% 插图 — 从下滑入
                            VStack(spacing: 12) {
                                HStack {
                                    Image(systemName: "photo.artframe")
                                        .font(.system(size: 11))
                                        .foregroundColor(Color(hex: "8E8E93"))
                                    Text("Anatomical Guide")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(Color(hex: "8E8E93"))
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.top, 14)

                                Rectangle()
                                    .fill(Color.white.opacity(0.07))
                                    .frame(height: 0.5)
                                    .padding(.horizontal, 16)

                                illustrationView
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 240)
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 16)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.white.opacity(0.04))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(card.iconColor.opacity(0.12), lineWidth: 0.5)
                                    )
                            )
                            .frame(width: geo.size.width * 0.36)
                            .offset(y: illustrationOffset)
                            .opacity(illustrationOpacity)

                            Spacer()
                        }
                        .padding(32)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            // 左侧文字：延迟 0.1s 从左滑入
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
                textOffset = 0
                textOpacity = 1
            }
            // 右侧插图：延迟 0.25s 从下滑入
            withAnimation(.spring(response: 0.6, dampingFraction: 0.75).delay(0.25)) {
                illustrationOffset = 0
                illustrationOpacity = 1
            }
        }
        .onDisappear {
            // 重置，下次打开时重新触发动画
            textOffset = 20
            textOpacity = 0
            illustrationOffset = 30
            illustrationOpacity = 0
        }
    }

    @ViewBuilder
    var illustrationView: some View {
        switch card.tag {
        case "THE WHY":
            WhyIllustration()
                .accessibilityHidden(true)
        case "THE WHERE":
            WhereIllustration()
                .accessibilityHidden(true)
        case "THE HOW":
            HowIllustration()
                .accessibilityHidden(true)
        case "THE GOAL":
            GoalIllustration()
                .accessibilityHidden(true)
        default:          EmptyView()
        }
    }
}

// MARK: - 正文渲染
struct DetailBodyView: View {
    let text: String
    let accentColor: Color

    var lines: [String] { text.components(separatedBy: "\n") }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                let trimmed = line.trimmingCharacters(in: .whitespaces)

                if trimmed.isEmpty {
                    Spacer().frame(height: 6)

                } else if isSectionHeader(trimmed) {
                    HStack(spacing: 8) {
                        Rectangle()
                            .fill(accentColor)
                            .frame(width: 3, height: 14)
                            .cornerRadius(2)
                        Text(trimmed)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(accentColor)
                            .tracking(2.5)  // 拉开字间距
                    }
                    .padding(.top, 16)

                } else if trimmed.hasPrefix("•") {
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(accentColor.opacity(0.6))
                            .frame(width: 4, height: 4)
                            .padding(.top, 8)
                        Text(String(trimmed.dropFirst(2)))
                            .font(.system(size: 14))
                            .foregroundColor(Color(hex: "8E8E93"))
                            .lineSpacing(7)  // 更透气
                            .fixedSize(horizontal: false, vertical: true)
                    }

                } else if startsWithNumber(trimmed) {
                    HStack(alignment: .top, spacing: 10) {
                        Text(String(trimmed.prefix(1)) + ".")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(accentColor)
                            .frame(width: 18, alignment: .trailing)
                        Text(String(trimmed.dropFirst(3)))
                            .font(.system(size: 14))
                            .foregroundColor(Color(hex: "8E8E93"))
                            .lineSpacing(7)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                } else {
                    Text(trimmed)
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "8E8E93"))
                        .lineSpacing(8)  // 正文最透气
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    func isSectionHeader(_ line: String) -> Bool {
        guard line.count > 2 else { return false }
        return line == line.uppercased()
            && !line.hasPrefix("•")
            && !startsWithNumber(line)
            && !line.hasPrefix("(")
    }

    func startsWithNumber(_ line: String) -> Bool {
        line.first?.isNumber == true && line.dropFirst().first == "."
    }
}
