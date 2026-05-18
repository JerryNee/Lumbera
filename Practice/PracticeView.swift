//
//  PracticeView.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit
import AudioToolbox

enum PracticeMode {
    case free
    case exam(simVM: ClinicalSimViewModel)
}

enum InsertionPhase: Equatable {
    case positioning
    case angle
    case depth
    case result
}

// MARK: - 练习界面
struct PracticeView: View {
    @Binding var activeSection: AppSection
    var mode: PracticeMode = .free
    var onExamComplete: (() -> Void)? = nil
    @StateObject private var aiTutor = AITutorViewModel()
    @State private var hasInserted = false
    @State private var indicatorOpacity: Double = 0
    @State private var insertButtonOpacity: Double = 0
    @State private var isCorrectPosition: Bool? = nil
    @State private var feedbackOpacity: Double = 0
    @State private var feedbackScale: Double = 0.3
    @State private var rotateDegree: Double = 180
    @State private var joystickOffset: CGSize = .zero
    @State private var isDraggingJoystick = false
    @State private var showHint = true
    @State private var glowIntensity: Double = 0
    @State private var currentOffset: CGFloat = 0
    @State private var currentX: Float = 0
    @State private var currentY: Float = 0
    @State private var stabilityScore: Double = 1.0
    @State private var successProbability: Double = 0
    @State private var waveformData: [Double] = Array(repeating: 0, count: 30)
    @State private var dashboardActive = false
    @State private var showOnboarding = true

    @State private var needleProgress: CGFloat = 0
    @State private var needleLayerIndex: Int = 0
    @State private var needleComplete: Bool = false
    @State private var showDepthGauge: Bool = false

    @State private var insertionOutcome: InsertionOutcome = .none
    @State private var shakeOffset: CGFloat = 0
    @State private var edgeGlowColor: Color = Color(hex: "30D158")
    @State private var lastKnownDistance: Float = 999

    @State private var insertingRotation: Double = 0
    @State private var insertingOpacity: Double = 0

    @State private var arrowOpacities: [Double] = [0.3, 0.3, 0.3]

    @State private var trialRecords: [TrialRecord] = []
    @State private var trialCount: Int = 0

    @State private var isMuted = false
    @State private var glowColorLocked = false

    @State private var insertionPhase: InsertionPhase = .positioning
    @State private var needleAngle: Double = 0
    @State private var verticalAngle: Double = 0
    @State private var depthDragProgress: CGFloat = 0
    @State private var isDepthDragging = false
    @State private var depthStopped = false
    @State private var sideViewActive = false
    @StateObject private var snapshotProvider = SceneSnapshotProvider()
    @State private var lastScreenshot: UIImage? = nil
    @State private var showScenarioDetail = false
    @State private var showTargetHint = false
    @State private var showAngleHint = false

    let joystickRadius: CGFloat = 50
    let knobRadius: CGFloat = 22
    let targetCenter = SCNVector3(0.0011311738, 0.009614958, 0.05)
    let targetRadius: Float = 0.01

    private var difficulty: String {
        if case .exam(let simVM) = mode {
            return simVM.session?.scenario.difficulty ?? "routine"
        }
        return "routine"
    }

    private var perfectThreshold: Double {
        switch difficulty {
        case "challenging": return 0.007
        case "moderate": return 0.009
        default: return 0.01
        }
    }

    private var traumaticThreshold: Double {
        switch difficulty {
        case "challenging": return 0.02
        case "moderate": return 0.025
        default: return 0.03
        }
    }

    private var zeroThreshold: Double {
        switch difficulty {
        case "challenging": return 0.04
        case "moderate": return 0.05
        default: return 0.06
        }
    }

    private var idealAngle: Double {
        switch difficulty {
        case "challenging": return 12.0
        case "moderate": return 15.0
        default: return 15.0
        }
    }

    private var angleTolerance: Double {
        switch difficulty {
        case "challenging": return 3.0
        case "moderate": return 5.0
        default: return 7.0
        }
    }

    private var verticalTolerance: Double {
        switch difficulty {
        case "challenging": return 3.0
        case "moderate": return 4.0
        default: return 5.0
        }
    }

    private var idealDepth: CGFloat {
        switch difficulty {
        case "challenging": return 0.88
        case "moderate": return 0.90
        default: return 0.92
        }
    }

    private var depthColor: Color {
        if needleProgress >= 0.83 && needleProgress <= 0.95 { return Color(hex: "64D2FF") }
        if needleProgress > 0.95 { return Color(hex: "FF453A") }
        if needleProgress > 0.65 { return Color(hex: "FFD60A") }
        return DS.textSecondary
    }

    private var currentLayerName: String {
        let idx = layerIndex(for: needleProgress)
        return needleLayers[idx].name
    }

    // 关键：非插入状态永远返回绿色，不依赖 edgeGlowColor 的时序
    var activeGlowColor: Color {
        if !glowColorLocked { return Color(hex: "30D158") }
        return edgeGlowColor
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if showOnboarding {
                    OnboardingOverlay(
                        isVisible: $showOnboarding,
                        totalWidth: geo.size.width,
                        totalHeight: geo.size.height
                    )
                    .zIndex(1000)
                    .transition(.opacity)
                }

                ZStack {
                    LinearGradient(
                        colors: [Color(hex: "0A0F1E"), Color(hex: "060608")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [Color(hex: "1A3A6E").opacity(0.18), Color.clear],
                        center: UnitPoint(x: 0.5, y: 0.45),
                        startRadius: 0,
                        endRadius: 420
                    )
                }
                .ignoresSafeArea()

                HStack(spacing: 0) {
                    // 左侧边栏
                    ZStack {
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .environment(\.colorScheme, .dark)
                        DS.sidebar.opacity(0.7)

                        VStack(alignment: .leading, spacing: 0) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Lumbar Puncture")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(DS.textPrimary)
                                Text("Core Simulation")
                                    .font(.caption)
                                    .foregroundColor(DS.textSecondary)
                            }
                            .padding(.top, 56)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)

                            Rectangle()
                                .fill(DS.border)
                                .frame(height: 0.5)

                            ScrollView(showsIndicators: false) {
                                VStack(alignment: .leading, spacing: 10) {
                                    StepCard(
                                        number: "01",
                                        title: "Position Needle",
                                        description: "Use the joystick to position the marker at the L3/L4 interspace.",
                                        isActive: insertionPhase == .positioning
                                    )
                                    StepCard(
                                        number: "02",
                                        title: "Set Angle",
                                        description: "Adjust the insertion angle. Aim ~15° cephalad toward the umbilicus.",
                                        isActive: insertionPhase == .angle
                                    )
                                    StepCard(
                                        number: "03",
                                        title: "Control Depth",
                                        description: "Advance the needle through tissue layers. Stop when you reach the subarachnoid space.",
                                        isActive: insertionPhase == .depth
                                    )
                                }
                                .padding(14)
                            }

                            Spacer()

                            // 摇杆
                            if insertionPhase == .positioning {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("JOYSTICK")
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundColor(DS.textSecondary)
                                        .padding(.leading, 2)

                                    ZStack {
                                        Circle()
                                            .fill(Color.white.opacity(0.08))
                                            .frame(width: joystickRadius * 2, height: joystickRadius * 2)
                                            .overlay(Circle().stroke(DS.border, lineWidth: 1))
                                        Circle()
                                            .fill(isDraggingJoystick ? DS.accent : Color.white.opacity(0.4))
                                            .frame(width: knobRadius * 2, height: knobRadius * 2)
                                            .offset(joystickOffset)
                                            .shadow(color: DS.accent.opacity(isDraggingJoystick ? 0.5 : 0), radius: 8)
                                            .animation(.easeOut(duration: 0.1), value: isDraggingJoystick)
                                    }
                                    .accessibilityLabel("Joystick")
                                    .accessibilityHint("Drag to move the needle marker")
                                    .accessibilityAddTraits(.allowsDirectInteraction)
                                    .opacity(Double(indicatorOpacity))
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { value in
                                                isDraggingJoystick = true
                                                let maxOffset = joystickRadius - knobRadius
                                                let dx = value.translation.width
                                                let dy = value.translation.height
                                                let distance = sqrt(dx*dx + dy*dy)
                                                if distance <= maxOffset {
                                                    joystickOffset = CGSize(width: dx, height: dy)
                                                } else {
                                                    let angle = atan2(dy, dx)
                                                    joystickOffset = CGSize(
                                                        width: cos(angle) * maxOffset,
                                                        height: sin(angle) * maxOffset
                                                    )
                                                }
                                            }
                                            .onEnded { _ in
                                                isDraggingJoystick = false
                                                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                                    joystickOffset = .zero
                                                }
                                            }
                                    )
                                }
                                .padding(.horizontal, 16)
                                .padding(.bottom, 36)
                            }
                        }
                    }
                    .frame(width: 220)

                    // 中央 3D 场景
                    ZStack {
                        LinearGradient(
                            colors: [Color(hex: "0A0F1E"), Color(hex: "060608")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .ignoresSafeArea()

                        RadialGradient(
                            colors: [Color(hex: "1A3A6E").opacity(0.25), Color.clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 350
                        )
                        .ignoresSafeArea()

                        SceneModelViewer(
                            hasInserted: $hasInserted,
                            indicatorOpacity: $indicatorOpacity,
                            joystickOffset: $joystickOffset,
                            glowIntensity: $glowIntensity,
                            sideViewActive: $sideViewActive,
                            showTargetHint: $showTargetHint,
                            isMuted: isMuted,
                            snapshotProvider: snapshotProvider,
                            onInsertResult: { correct in
                                isCorrectPosition = correct
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                    feedbackOpacity = 1
                                    feedbackScale = 1
                                }
                                if correct {
                                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                                    rotateDegree = 180
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                        withAnimation(.interpolatingSpring(stiffness: 150, damping: 12)) {
                                            rotateDegree = 0
                                        }
                                    }
                                } else {
                                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                    withAnimation(.easeOut(duration: 0.4)) {
                                        feedbackOpacity = 0
                                        feedbackScale = 0.3
                                    }
                                }
                            },
                            onPositionUpdate: { x, y, offset, stability in
                                lastKnownDistance = offset
                                updateDashboard(x: x, y: y, offset: offset, stability: stability)
                            }
                        )
                        .offset(x: shakeOffset)

                        // 屏幕边缘光 — 使用 activeGlowColor 而非 edgeGlowColor
                        if glowIntensity > 0 {
                            RoundedRectangle(cornerRadius: 0)
                                .stroke(activeGlowColor.opacity(glowIntensity * 0.9), lineWidth: 28 * glowIntensity)
                                .blur(radius: 12)
                                .allowsHitTesting(false)
                                .animation(.easeInOut(duration: 0.15), value: glowIntensity)
                        }

                        // 角度控制 overlay
                        if insertionPhase == .angle {
                            AngleControlOverlay(
                                cephaladAngle: $needleAngle,
                                verticalAngle: $verticalAngle,
                                idealCephaladAngle: idealAngle,
                                cephaladTolerance: angleTolerance,
                                verticalTolerance: verticalTolerance,
                                showIdealZone: showAngleHint,
                                onConfirm: { confirmAngle() }
                            )
                            .transition(.opacity)
                        }

                        // 深度控制 — 全区域拖拽
                        if insertionPhase == .depth {
                            Color.clear
                                .contentShape(Rectangle())
                                .gesture(
                                    depthStopped ? nil :
                                    DragGesture(minimumDistance: 5)
                                        .onChanged { value in
                                            handleDepthDrag(value.translation.height)
                                        }
                                        .onEnded { _ in
                                            stopDepthInsertion()
                                        }
                                )

                            VStack {
                                // 顶部提示
                                HStack {
                                    VStack(spacing: 6) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "arrow.down")
                                                .font(.system(size: 12, weight: .bold))
                                            Text(depthStopped ? "Needle Stopped" : "Drag Down to Advance")
                                                .font(.system(size: 14, weight: .semibold))
                                        }
                                        .foregroundColor(depthStopped ? Color(hex: "FFD60A") : .white)
                                        if !depthStopped {
                                            Text("Release to stop. Aim for the subarachnoid space.")
                                                .font(.system(size: 11))
                                                .foregroundColor(DS.textSecondary)
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(.ultraThinMaterial)
                                    .environment(\.colorScheme, .dark)
                                    .cornerRadius(12)
                                    Spacer()
                                }
                                .padding(.top, 60)
                                .padding(.leading, 16)

                                Spacer()

                                // 深度信息 — 左下角
                                HStack {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("\(Int(needleProgress * 100))%")
                                            .font(.system(size: 36, weight: .bold, design: .monospaced))
                                            .foregroundColor(depthColor)
                                        Text(currentLayerName)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(DS.textSecondary)

                                        if depthStopped {
                                            HStack(spacing: 10) {
                                                Button(action: { depthStopped = false }) {
                                                    Text("Resume")
                                                        .font(.system(size: 13, weight: .medium))
                                                        .foregroundColor(Color(hex: "007AFF"))
                                                        .padding(.horizontal, 14)
                                                        .padding(.vertical, 8)
                                                        .background(Color(hex: "007AFF").opacity(0.15))
                                                        .cornerRadius(10)
                                                }
                                                .buttonStyle(PlainButtonStyle())

                                                Button(action: { finalizeDepth() }) {
                                                    HStack(spacing: 6) {
                                                        Image(systemName: "checkmark.circle.fill")
                                                        Text("Confirm Depth")
                                                    }
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundColor(.white)
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 8)
                                                    .background(Color(hex: "007AFF"))
                                                    .cornerRadius(10)
                                                }
                                                .buttonStyle(PlainButtonStyle())
                                            }
                                            .padding(.top, 4)
                                        }
                                    }
                                    .padding(16)
                                    .background(.ultraThinMaterial)
                                    .environment(\.colorScheme, .dark)
                                    .cornerRadius(14)
                                    Spacer()
                                }
                                .padding(.leading, 16)
                                .padding(.bottom, 24)
                            }
                            .allowsHitTesting(depthStopped)
                        }

                        // 结果阶段 — 插入中提示
                        if insertionPhase == .result {
                            VStack {
                                Spacer()
                                VStack(spacing: 16) {
                                    ZStack {
                                        Circle()
                                            .stroke(Color.white.opacity(0.08), lineWidth: 2)
                                            .frame(width: 72, height: 72)
                                        Circle()
                                            .trim(from: 0, to: 0.7)
                                            .stroke(Color(hex: "007AFF"),
                                                    style: StrokeStyle(lineWidth: 2, lineCap: .round))
                                            .frame(width: 72, height: 72)
                                            .rotationEffect(.degrees(insertingRotation))
                                        Image(systemName: "syringe")
                                            .font(.system(size: 26, weight: .medium))
                                            .foregroundColor(.white)
                                    }
                                    Text("Analyzing...")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.white)
                                }
                                .padding(.bottom, 80)
                            }
                            .opacity(insertingOpacity)
                        }

                        // 定位阶段按钮
                        if insertionPhase == .positioning {
                            VStack {
                                Spacer()
                                Button(action: { confirmPosition() }) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "scope")
                                        Text("Confirm Position")
                                    }
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 32)
                                    .padding(.vertical, 16)
                                    .background(Color(hex: "007AFF"))
                                    .cornerRadius(14)
                                    .shadow(color: Color(hex: "007AFF").opacity(0.4), radius: 12)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .opacity(insertButtonOpacity)
                                .padding(.bottom, 48)
                                .accessibilityLabel("Confirm needle position")
                            }
                        }

                        // 返回 / 静音 / AI / 问号按钮
                        VStack {
                            HStack {
                                Button(action: {
                                    withAnimation(.easeOut(duration: 0.2)) { glowIntensity = 0 }
                                    activeSection = .home
                                }) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "chevron.left")
                                        Text("Home")
                                    }
                                    .font(.headline)
                                    .foregroundColor(DS.textPrimary)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(.ultraThinMaterial)
                                    .environment(\.colorScheme, .dark)
                                    .cornerRadius(20)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .accessibilityLabel("Go back to Home")

                                if case .exam(let simVM) = mode,
                                   let scenario = simVM.session?.scenario {
                                    Button(action: {
                                        withAnimation(.spring(response: 0.3)) {
                                            showScenarioDetail.toggle()
                                        }
                                    }) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "person.text.rectangle")
                                                .font(.system(size: 11))
                                                .foregroundColor(Color(hex: "A78BFA"))
                                            Text("\(scenario.patientName), \(scenario.age)\(scenario.gender)")
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundColor(.white)
                                            Text("•")
                                                .foregroundColor(DS.textSecondary)
                                            Text(scenario.indication)
                                                .font(.system(size: 11))
                                                .foregroundColor(DS.textSecondary)
                                                .lineLimit(1)
                                            Image(systemName: showScenarioDetail ? "chevron.up" : "chevron.down")
                                                .font(.system(size: 9))
                                                .foregroundColor(DS.textSecondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(.ultraThinMaterial)
                                        .environment(\.colorScheme, .dark)
                                        .cornerRadius(16)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(Color(hex: "A78BFA").opacity(0.3), lineWidth: 0.5)
                                        )
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }

                                Spacer()

                                Button(action: { isMuted.toggle() }) {
                                    Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(isMuted ? Color(hex: "FF453A") : Color(hex: "8E8E93"))
                                        .padding(10)
                                        .background(.ultraThinMaterial)
                                        .environment(\.colorScheme, .dark)
                                        .cornerRadius(20)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .padding(.trailing, 4)
                                .accessibilityLabel(isMuted ? "Unmute sound effects" : "Mute sound effects")

                                Button(action: {
                                    withAnimation(.spring(response: 0.3)) {
                                        aiTutor.showChat.toggle()
                                    }
                                }) {
                                    Image(systemName: "brain.head.profile")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(Color(hex: "A78BFA"))
                                        .padding(10)
                                        .background(.ultraThinMaterial)
                                        .environment(\.colorScheme, .dark)
                                        .cornerRadius(20)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .padding(.trailing, 4)
                                .accessibilityLabel("Open AI Clinical Tutor")

                                if case .free = mode {
                                    Button(action: { showOnboarding = true }) {
                                        Image(systemName: "questionmark.circle")
                                            .font(.system(size: 18, weight: .medium))
                                            .foregroundColor(Color(hex: "8E8E93"))
                                            .padding(10)
                                            .background(.ultraThinMaterial)
                                            .environment(\.colorScheme, .dark)
                                            .cornerRadius(20)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .padding(10)
                                    .accessibilityLabel("Show onboarding tutorial")
                                }

                                if case .exam = mode {
                                    Button(action: { onExamComplete?() }) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "flag.checkered")
                                            Text("End Session")
                                        }
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .background(Color(hex: "A78BFA"))
                                        .cornerRadius(20)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .padding(10)
                                    .accessibilityLabel("End simulation session")
                                }
                            }
                            .padding(.top, 10)
                            .padding(.leading, 20)

                            if showScenarioDetail,
                               case .exam(let simVM) = mode,
                               let scenario = simVM.session?.scenario {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(scenario.chiefComplaint)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.white)
                                    Text(scenario.history)
                                        .font(.system(size: 11))
                                        .foregroundColor(DS.textSecondary)
                                        .lineSpacing(2)
                                    HStack {
                                        Text(scenario.vitals)
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundColor(DS.textSecondary)
                                        Spacer()
                                        Text(scenario.difficulty.uppercased())
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(scenario.difficulty == "challenging" ? Color(hex: "FF9F0A") : Color(hex: "30D158"))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Color.white.opacity(0.08))
                                            .cornerRadius(6)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: 400)
                                .background(.ultraThinMaterial)
                                .environment(\.colorScheme, .dark)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color(hex: "A78BFA").opacity(0.2), lineWidth: 0.5)
                                )
                                .padding(.leading, 20)
                                .padding(.top, 4)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }

                            Spacer()
                        }
                        .zIndex(999)

                        // AI Chat Panel overlay
                        if aiTutor.showChat {
                            Color.black.opacity(0.4)
                                .ignoresSafeArea()
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.3)) {
                                        aiTutor.showChat = false
                                    }
                                }
                                .zIndex(1001)

                            AIChatPanel(viewModel: aiTutor)
                                .frame(maxWidth: 400, maxHeight: 520)
                                .shadow(color: Color(hex: "A78BFA").opacity(0.15), radius: 20)
                                .transition(.opacity.combined(with: .scale(scale: 0.9)))
                                .zIndex(1002)
                        }
                    }

                    // 右侧数据看板
                    ZStack {
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .environment(\.colorScheme, .dark)
                        DS.sidebar.opacity(0.7)

                        VStack(spacing: 0) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Live Data")
                                    .font(.headline).fontWeight(.bold)
                                    .foregroundColor(DS.textPrimary)
                                Text("Real-time monitoring")
                                    .font(.caption)
                                    .foregroundColor(DS.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 56)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)

                            Rectangle()
                                .fill(DS.border)
                                .frame(height: 0.5)

                            ScrollView(showsIndicators: false) {
                                VStack(spacing: 12) {
                                    if showDepthGauge {
                                        DepthGaugeView(
                                            progress: needleProgress,
                                            currentLayerIndex: needleLayerIndex,
                                            outcome: insertionOutcome,
                                            isComplete: needleComplete,
                                            stopProgress: insertionPhase == .result && insertionOutcome == .boneContact ? needleProgress : 0.45
                                        )
                                        .transition(.opacity.combined(with: .move(edge: .top)))
                                    }

                                    DashboardCard(title: "Precision Tracking", icon: "waveform.path.ecg") {
                                        WaveformChart(data: waveformData)
                                            .frame(height: 80)
                                            .cornerRadius(8)
                                    }

                                    DashboardCard(title: "Coordinates", icon: "scope") {
                                        VStack(spacing: 6) {
                                            CoordinateRow(label: "Target", x: targetCenter.x, y: targetCenter.y, color: DS.safe)
                                            CoordinateRow(label: "Current", x: currentX, y: currentY, color: DS.textPrimary)
                                            Rectangle().fill(DS.border).frame(height: 0.5)
                                            HStack {
                                                Text("Offset")
                                                    .font(.caption2)
                                                    .foregroundColor(DS.textSecondary)
                                                Spacer()
                                                let ddx = currentX - targetCenter.x
                                                let ddy = currentY - targetCenter.y
                                                Text("Δ(\(String(format: "%.3f", ddx)), \(String(format: "%.3f", ddy)))")
                                                    .font(.system(.caption2, design: .monospaced))
                                                    .foregroundColor(offsetColor)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.7)
                                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                            }
                                        }
                                    }

                                    DashboardCard(title: "Stability", icon: "hand.raised.fingers.spread") {
                                        VStack(spacing: 6) {
                                            GeometryReader { g in
                                                ZStack(alignment: .leading) {
                                                    RoundedRectangle(cornerRadius: 4)
                                                        .fill(Color.white.opacity(0.08))
                                                    RoundedRectangle(cornerRadius: 4)
                                                        .fill(stabilityColor)
                                                        .frame(width: g.size.width * stabilityScore)
                                                        .animation(.easeInOut(duration: 0.15), value: stabilityScore)
                                                }
                                            }
                                            .frame(height: 8)
                                            HStack {
                                                Text("Unstable")
                                                    .font(.caption2).foregroundColor(DS.textSecondary)
                                                Spacer()
                                                Text("\(Int(stabilityScore * 100))%")
                                                    .accessibilityLabel("Hand stability \(Int(stabilityScore * 100)) percent")
                                                    .font(.system(.caption, design: .monospaced))
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(stabilityColor)
                                                Spacer()
                                                Text("Stable")
                                                    .font(.caption2).foregroundColor(DS.textSecondary)
                                            }
                                        }
                                    }

                                    DashboardCard(title: "Success Probability", icon: "chart.bar.fill") {
                                        ZStack {
                                            Circle()
                                                .stroke(Color.white.opacity(0.08), lineWidth: 8)
                                            Circle()
                                                .trim(from: 0, to: successProbability / 100)
                                                .stroke(probabilityColor,
                                                        style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                                .rotationEffect(.degrees(-90))
                                                .animation(.easeInOut(duration: 0.2), value: successProbability)
                                            VStack(spacing: 2) {
                                                Text("\(Int(successProbability))%")
                                                    .accessibilityLabel("Success probability \(Int(successProbability)) percent")
                                                    .font(.system(.title3, design: .monospaced))
                                                    .fontWeight(.bold)
                                                    .foregroundColor(probabilityColor)
                                                Text("chance")
                                                    .font(.caption2)
                                                    .foregroundColor(DS.textSecondary)
                                            }
                                        }
                                        .frame(height: 90)
                                        .padding(.horizontal, 24)
                                    }

                                    RecentTrialsView(trials: trialRecords)

                                    AIFeedbackCard(
                                        feedbackText: aiTutor.feedbackText,
                                        isAnalyzing: aiTutor.isAnalyzing,
                                        onOpenChat: {
                                            withAnimation(.spring(response: 0.3)) {
                                                aiTutor.showChat = true
                                            }
                                        }
                                    )
                                }
                                .padding(12)
                            }
                        }
                    }
                    .frame(width: 200)
                }
                .ignoresSafeArea()
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if case .exam(let simVM) = mode {
                showOnboarding = false
                aiTutor.onQuestionAsked = { q, a in
                    simVM.recordQuestion(question: q, answer: a)
                }
                if let scenario = simVM.session?.scenario {
                    aiTutor.scenarioContext = """
                    Patient: \(scenario.patientName), \(scenario.age)\(scenario.gender)
                    Chief Complaint: \(scenario.chiefComplaint)
                    Indication: \(scenario.indication)
                    Difficulty: \(scenario.difficulty)
                    \(scenario.fullDescription)
                    """
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                withAnimation(.easeIn(duration: 0.5)) {
                    indicatorOpacity = 1
                    insertButtonOpacity = 1
                    dashboardActive = true
                }
            }
        }
        .onDisappear {
            glowIntensity = 0
            joystickOffset = .zero
            dashboardActive = false
        }
        .onChange(of: aiTutor.hintActive) { active in
            if active {
                showTargetHint = true
                aiTutor.hintActive = false
            }
        }
        .onChange(of: aiTutor.angleHintActive) { active in
            if active {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showAngleHint = true
                }
                aiTutor.angleHintActive = false
            }
        }
    }

    var offsetColor: Color {
        if currentOffset < 5 { return DS.safe }
        if currentOffset < 15 { return .yellow }
        return .red
    }

    var stabilityColor: Color {
        if stabilityScore > 0.7 { return DS.safe }
        if stabilityScore > 0.4 { return .yellow }
        return .red
    }

    var probabilityColor: Color {
        if successProbability > 70 { return DS.safe }
        if successProbability > 40 { return .yellow }
        return .red
    }

    func updateDashboard(x: Float, y: Float, offset: Float, stability: Double) {
        guard dashboardActive else { return }
        currentX = x
        currentY = y
        currentOffset = CGFloat(offset * 1000)
        stabilityScore = stability

        let normalizedOffset = min(Double(offset * 1000), 30.0) / 30.0
        waveformData.removeFirst()
        waveformData.append(normalizedOffset)

        let dist = Double(offset)

        if dist <= perfectThreshold {
            successProbability = 100
        } else if dist >= zeroThreshold {
            successProbability = 0
        } else {
            let ratio = (dist - perfectThreshold) / (zeroThreshold - perfectThreshold)
            successProbability = max(0, 100 * pow(1 - ratio, 2))
        }
        syncAITutorState()
    }

    func syncAITutorState() {
        aiTutor.simulatorPhase = "\(insertionPhase)"
        aiTutor.simulatorDistance = lastKnownDistance
        aiTutor.simulatorStability = stabilityScore
        aiTutor.simulatorProbability = successProbability
        aiTutor.simulatorAngle = needleAngle
        aiTutor.simulatorVerticalAngle = verticalAngle
        aiTutor.simulatorDepth = Double(needleProgress)
        aiTutor.simulatorLayer = currentLayerName
        aiTutor.simulatorPositionX = currentX
        aiTutor.simulatorPositionY = currentY
        aiTutor.simulatorTrials = trialRecords
    }

    // MARK: - Phase transitions

    func confirmPosition() {
        hasInserted = true
        withAnimation(.easeOut(duration: 0.2)) {
            insertButtonOpacity = 0
            indicatorOpacity = 0
        }
        glowIntensity = 0
        glowColorLocked = true

        withAnimation(.easeInOut(duration: 0.5)) {
            sideViewActive = true
            insertionPhase = .angle
        }
        needleAngle = 0
        verticalAngle = 0
    }

    func confirmAngle() {
        withAnimation(.easeInOut(duration: 0.3)) {
            insertionPhase = .depth
            showDepthGauge = true
        }
        depthDragProgress = 0
        needleProgress = 0
        needleLayerIndex = 0
        depthStopped = false
        startArrowAnimation()
    }

    func handleDepthDrag(_ translationY: CGFloat) {
        guard !depthStopped else { return }

        let sensitivity: CGFloat = 0.004
        let drag = max(0, translationY) * sensitivity

        let resistance = layerResistance(at: needleProgress)
        let newProgress = min(1.0, needleProgress + drag * resistance)

        needleProgress = newProgress

        let newLayer = layerIndex(for: newProgress)
        if newLayer != needleLayerIndex {
            let layer = needleLayers[newLayer]
            if let style = layer.hapticStyle {
                UIImpactFeedbackGenerator(style: style).impactOccurred()
            }
            if layer.isPop && !isMuted {
                AudioServicesPlaySystemSound(1011)
            }
            needleLayerIndex = newLayer
        }
    }

    func layerResistance(at progress: CGFloat) -> CGFloat {
        var accumulated: CGFloat = 0
        for layer in needleLayers {
            accumulated += layer.proportion
            if progress < accumulated {
                if layer.hapticStyle == .heavy { return 0.6 }
                if layer.hapticStyle == .medium { return 0.75 }
                if layer.hapticStyle == .light { return 0.85 }
                return 1.0
            }
        }
        return 1.0
    }

    func layerIndex(for progress: CGFloat) -> Int {
        var accumulated: CGFloat = 0
        for (i, layer) in needleLayers.enumerated() {
            accumulated += layer.proportion
            if progress < accumulated { return i }
        }
        return needleLayers.count - 1
    }

    func stopDepthInsertion() {
        guard !depthStopped else { return }
        depthStopped = true
        arrowOpacities = [0.3, 0.3, 0.3]
    }

    func finalizeDepth() {
        withAnimation(.easeInOut(duration: 0.3)) {
            insertionPhase = .result
        }

        insertingRotation = 0
        withAnimation(.easeIn(duration: 0.2)) { insertingOpacity = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                insertingRotation = 360
            }
        }

        determineOutcome()
    }

    func determineOutcome() {
        lastScreenshot = snapshotProvider.takeSnapshot()

        let distance = Double(lastKnownDistance)
        let cephaladDev = abs(needleAngle - idealAngle)
        let verticalDev = abs(verticalAngle)
        let depth = needleProgress

        let outcome: InsertionOutcome
        if distance > 0.25 {
            outcome = .missed
        } else if cephaladDev > 15 || verticalDev > 10 || distance > zeroThreshold {
            outcome = .boneContact
        } else if depth >= 0.83 && depth <= 0.95
                    && distance <= perfectThreshold
                    && cephaladDev <= angleTolerance
                    && verticalDev <= verticalTolerance {
            outcome = .perfect
        } else if depth >= 0.83 && depth <= 0.95 {
            outcome = .traumatic
        } else if depth < 0.83 {
            outcome = .boneContact
        } else {
            outcome = .traumatic
        }

        insertionOutcome = outcome

        switch outcome {
        case .perfect:     edgeGlowColor = Color(hex: "007AFF")
        case .traumatic:   edgeGlowColor = Color(hex: "FF6B6B")
        case .boneContact: edgeGlowColor = Color.red
        case .missed:      edgeGlowColor = Color(hex: "8E8E93")
        case .none:        break
        }

        switch outcome {
        case .perfect:     animatePerfectResult()
        case .traumatic:   animateTraumaticResult()
        case .boneContact: animateBoneContactResult()
        case .missed:      animateMissedResult()
        case .none:        break
        }
    }

    func animatePerfectResult() {
        withAnimation(.spring(response: 0.4)) { needleComplete = true }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if !isMuted { AudioServicesPlaySystemSound(1407) }
        edgeGlowColor = Color(hex: "64D2FF")
        withAnimation(.easeIn(duration: 0.2)) { glowIntensity = 0.6 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeOut(duration: 1.0)) { glowIntensity = 0 }
        }
        resetAfterDelay(4.0)
    }

    func animateTraumaticResult() {
        withAnimation(.spring(response: 0.4)) { needleComplete = true }
        if !isMuted { AudioServicesPlaySystemSound(1053) }
        withAnimation(.easeIn(duration: 0.2)) { glowIntensity = 0.5 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation(.easeOut(duration: 0.8)) { glowIntensity = 0 }
        }
        resetAfterDelay(4.0)
    }

    func animateBoneContactResult() {
        if !isMuted { AudioServicesPlaySystemSound(1053) }
        for i in 0..<6 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.06) {
                withAnimation(.easeInOut(duration: 0.05)) {
                    shakeOffset = i % 2 == 0 ? 8 : -8
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            withAnimation(.spring(response: 0.3)) { shakeOffset = 0 }
        }
        for delay in [0.1, 0.5] as [Double] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.easeIn(duration: 0.1)) { glowIntensity = 0.7 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    withAnimation(.easeOut(duration: 0.2)) { glowIntensity = 0 }
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.spring(response: 0.4)) { needleComplete = true }
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        resetAfterDelay(4.0)
    }

    func animateMissedResult() {
        withAnimation(.easeIn(duration: 0.1)) { glowIntensity = 0.4 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 0.3)) { glowIntensity = 0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.4)) { needleComplete = true }
        }
        resetAfterDelay(4.0)
    }

    func animateNeedleInsertion() {
        let distance = Double(lastKnownDistance)
        let outcome: InsertionOutcome
        if distance > 0.25 {
            outcome = .missed
        } else if distance <= perfectThreshold {
            outcome = .perfect
        } else if distance <= traumaticThreshold {
            outcome = .traumatic
        } else {
            outcome = .boneContact
        }
        insertionOutcome = outcome

        switch outcome {
        case .perfect:     edgeGlowColor = Color(hex: "007AFF")
        case .traumatic:   edgeGlowColor = Color(hex: "FF6B6B")
        case .boneContact: edgeGlowColor = Color.red
        case .missed:      edgeGlowColor = Color(hex: "8E8E93")
        case .none:        break
        }

        switch outcome {
        case .perfect:     animatePerfect()
        case .traumatic:   animateTraumatic()
        case .boneContact: animateBoneContact()
        case .missed:      animateMissed()
        case .none:        break
        }
    }

    func startArrowAnimation() {
        for i in 0..<3 {
            withAnimation(
                .easeInOut(duration: 0.4)
                .repeatForever(autoreverses: true)
                .delay(Double(i) * 0.15)
            ) {
                arrowOpacities[i] = 1.0
            }
        }
    }

    func animatePerfect() {
        let total = 3.0
        let timings: [Double] = [0.3, 0.6, 1.0, 1.5, 2.0, 2.4, 2.8]
        withAnimation(.easeInOut(duration: total)) { needleProgress = 1.0 }

        for (i, t) in timings.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                withAnimation(.easeInOut(duration: 0.15)) { needleLayerIndex = i }
                if let style = needleLayers[i].hapticStyle {
                    UIImpactFeedbackGenerator(style: style).impactOccurred()
                }
                if needleLayers[i].isPop {
                    if !isMuted { AudioServicesPlaySystemSound(1011) }
                    withAnimation(.easeIn(duration: 0.1)) { glowIntensity = 0.5 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        withAnimation(.easeOut(duration: 0.5)) { glowIntensity = 0 }
                    }
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + total) {
            withAnimation(.spring(response: 0.4)) { needleComplete = true }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            if !isMuted { AudioServicesPlaySystemSound(1407) }
            edgeGlowColor = Color(hex: "64D2FF")
            withAnimation(.easeIn(duration: 0.2)) { glowIntensity = 0.6 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                withAnimation(.easeOut(duration: 1.0)) { glowIntensity = 0 }
            }
        }
        resetAfterDelay(total + 4.0)
    }

    func animateTraumatic() {
        let total = 3.0
        let timings: [Double] = [0.3, 0.6, 1.0, 1.5, 2.0, 2.4, 2.8]
        withAnimation(.easeInOut(duration: total)) { needleProgress = 1.0 }

        for (i, t) in timings.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                withAnimation(.easeInOut(duration: 0.15)) { needleLayerIndex = i }
                if let style = needleLayers[i].hapticStyle {
                    UIImpactFeedbackGenerator(style: style).impactOccurred()
                }
                if needleLayers[i].isPop {
                    if !isMuted { AudioServicesPlaySystemSound(1011) }
                    withAnimation(.easeIn(duration: 0.1)) { glowIntensity = 0.5 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        withAnimation(.easeOut(duration: 0.4)) { glowIntensity = 0 }
                    }
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + total) {
            withAnimation(.spring(response: 0.4)) { needleComplete = true }
            if !isMuted { AudioServicesPlaySystemSound(1053) }
            withAnimation(.easeIn(duration: 0.2)) { glowIntensity = 0.5 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                withAnimation(.easeOut(duration: 0.8)) { glowIntensity = 0 }
            }
            withAnimation(.easeInOut(duration: 1.0)) {
                successProbability = min(successProbability, 60)
            }
        }
        resetAfterDelay(total + 4.0)
    }

    func animateBoneContact() {
        if !isMuted { AudioServicesPlaySystemSound(1053) }

        withAnimation(.easeOut(duration: 0.6)) {
            needleProgress = 0.45
            needleLayerIndex = 2
        }

        for i in 0..<6 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.06) {
                withAnimation(.easeInOut(duration: 0.05)) {
                    shakeOffset = i % 2 == 0 ? 8 : -8
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            withAnimation(.spring(response: 0.3)) { shakeOffset = 0 }
        }

        for delay in [0.1, 0.5] as [Double] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.easeIn(duration: 0.1)) { glowIntensity = 0.7 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    withAnimation(.easeOut(duration: 0.2)) { glowIntensity = 0 }
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.spring(response: 0.4)) { needleComplete = true }
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        resetAfterDelay(4.5)
    }

    func animateMissed() {
        withAnimation(.easeOut(duration: 0.4)) {
            needleProgress = 0.15
            needleLayerIndex = 0
        }
        withAnimation(.easeIn(duration: 0.1)) { glowIntensity = 0.4 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 0.3)) { glowIntensity = 0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.4)) { needleComplete = true }
        }
        resetAfterDelay(5.0)
    }

    func resetAfterDelay(_ delay: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if insertionOutcome != .none {
                trialCount += 1
                let record = TrialRecord(
                    number: trialCount,
                    outcome: insertionOutcome,
                    distance: lastKnownDistance,
                    stability: stabilityScore,
                    probability: successProbability,
                    timestamp: Date(),
                    angle: needleAngle,
                    depthAccuracy: Double(needleProgress)
                )
                withAnimation(.spring(response: 0.4)) {
                    trialRecords.append(record)
                    if trialRecords.count > 10 { trialRecords.removeFirst() }
                }

                if case .exam(let simVM) = mode {
                    simVM.recordTrial(record)
                }

                let screenshot = lastScreenshot
                lastScreenshot = nil
                aiTutor.simulatorTrials = trialRecords

                aiTutor.analyzeTrial(
                    outcome: insertionOutcome,
                    distance: lastKnownDistance,
                    stability: stabilityScore,
                    probability: successProbability,
                    trialNumber: trialCount,
                    angle: needleAngle,
                    verticalAngle: verticalAngle,
                    depthAccuracy: Double(needleProgress),
                    screenshot: screenshot
                )
            }

            withAnimation(.easeOut(duration: 0.3)) { showDepthGauge = false }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                needleProgress = 0
                needleLayerIndex = 0
                needleComplete = false
                // insertionOutcome 在这里变 .none，activeGlowColor 自动变绿
                // 和 indicatorOpacity = 1 同一帧，完全同步
                glowColorLocked = false
                insertionOutcome = .none
                edgeGlowColor = Color(hex: "30D158")
                hasInserted = false
                showAngleHint = false
                withAnimation(.easeInOut(duration: 0.4)) {
                    insertionPhase = .positioning
                    sideViewActive = false
                }
                withAnimation(.easeIn(duration: 0.3)) {
                    indicatorOpacity = 1
                    insertButtonOpacity = 1
                }
                insertingRotation = 0
                insertingOpacity = 0
                arrowOpacities = [0.3, 0.3, 0.3]
                needleAngle = 0
                verticalAngle = 0
                depthDragProgress = 0
                depthStopped = false
            }
        }
    }
}
