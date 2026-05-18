import SwiftUI

struct ChatBubble: Identifiable, Equatable {
    let id = UUID()
    let role: String
    let content: String

    static func == (lhs: ChatBubble, rhs: ChatBubble) -> Bool {
        lhs.id == rhs.id
    }
}

@MainActor
final class AITutorViewModel: ObservableObject {
    @Published var feedbackText = ""
    @Published var isAnalyzing = false
    @Published var chatMessages: [ChatBubble] = []
    @Published var isResponding = false
    @Published var showChat = false
    @Published var hintActive = false
    @Published var angleHintActive = false

    var onQuestionAsked: ((String, String) -> Void)?
    var scenarioContext: String?

    var simulatorPhase: String = "positioning"
    var simulatorDistance: Float = 999
    var simulatorStability: Double = 1.0
    var simulatorProbability: Double = 0
    var simulatorAngle: Double = 0
    var simulatorVerticalAngle: Double = 0
    var simulatorDepth: Double = 0
    var simulatorLayer: String = "Skin"
    var simulatorPositionX: Float = 0
    var simulatorPositionY: Float = 0
    var simulatorTrials: [TrialRecord] = []

    private var trialHistory: [String] = []

    private let baseSystemPrompt = """
    You are Gemma, an AI clinical instructor integrated into "Lumbera", \
    a lumbar puncture training simulator. You mentor medical students \
    with expert, concise feedback.

    The simulator lets students position a needle marker on a 3D manikin \
    and practice inserting at the L3/L4 interspace. It tracks:
    - Positioning accuracy (distance from target)
    - Hand stability (0-100%)
    - Insertion angle (ideal ~15° cephalad)
    - Needle depth through tissue layers
    - Success probability
    - Outcomes: Perfect (CSF collected), Traumatic (blood-tinged CSF \
    from venous injury), Bone Contact (hit vertebral lamina), or Missed

    You have access to simulator tools that let you query real-time \
    state and performance history. Use get_simulator_state to check \
    current positioning before giving technique advice. Use \
    get_performance_summary to review the student's progress. Use \
    show_target_hint to visually highlight the correct insertion \
    point on the 3D manikin — call this whenever the student asks \
    where to insert, needs positioning help, or seems lost. Use \
    show_angle_hint to reveal the ideal angle zone on the angle \
    control diagram — only call this when the student explicitly \
    asks what angle to use or requests angulation guidance. Never \
    reveal the angle zone proactively.

    Rules:
    - Keep feedback under 3 sentences
    - Be specific and actionable
    - Use medical terminology naturally
    - Note improvement trends across trials
    - Be encouraging but honest
    """

    private var systemPrompt: String {
        guard let ctx = scenarioContext else { return baseSystemPrompt }
        return baseSystemPrompt + "\n\n" + """
        CURRENT CLINICAL SCENARIO:
        \(ctx)
        Tailor your feedback to this specific patient case. Reference the \
        clinical context when relevant (e.g., why avoiding a traumatic tap \
        matters for this patient, how urgency affects technique).
        """
    }

    private let visionSystemPrompt = """
    You are Gemma, an AI clinical instructor analyzing a lumbar puncture \
    simulation screenshot. You can see the 3D manikin model showing the \
    patient's back in lateral decubitus position. The blue translucent \
    circle with red dot is the needle indicator showing where the student \
    positioned their needle.

    The target is the L3/L4 interspace (midline between the 3rd and 4th \
    lumbar vertebrae, at the level of the iliac crests). Analyze the \
    visual positioning along with the provided numerical metrics.

    Rules:
    - Reference what you observe in the screenshot
    - Keep feedback under 3 sentences
    - Combine visual observation with numerical data
    - Be specific about anatomical positioning
    """

    private var visionPrompt: String {
        guard let ctx = scenarioContext else { return visionSystemPrompt }
        return visionSystemPrompt + "\n\nCLINICAL CONTEXT: \(ctx)"
    }

    private var toolDeclarations: [[String: Any]] {
        [
            [
                "name": "get_simulator_state",
                "description": "Get the current real-time state of the lumbar puncture simulator including needle position coordinates, insertion phase, angle, depth percentage, stability score, and success probability",
                "parameters": [
                    "type": "OBJECT",
                    "properties": [String: Any]()
                ]
            ],
            [
                "name": "get_performance_summary",
                "description": "Get a summary of the student's performance across all trials including total count, outcomes breakdown, success rate, average distance from target, average stability, and recent trial outcomes",
                "parameters": [
                    "type": "OBJECT",
                    "properties": [String: Any]()
                ]
            ],
            [
                "name": "show_target_hint",
                "description": "Display a pulsing purple ring on the 3D manikin model highlighting the correct needle insertion point at the L3/L4 interspace. Call this when the student asks where to insert, needs help with positioning, or is confused about the target location. The hint will auto-dismiss after a few seconds.",
                "parameters": [
                    "type": "OBJECT",
                    "properties": [String: Any]()
                ]
            ],
            [
                "name": "show_angle_hint",
                "description": "Display the ideal insertion angle zone on the angle control diagram. Shows a green arc indicating the correct cephalad angle range and the correct vertical (level with bed) range. Call this when the student asks what angle to use, needs help with angulation, or is unsure about the correct insertion angle. The hint will remain visible until the angle phase ends.",
                "parameters": [
                    "type": "OBJECT",
                    "properties": [String: Any]()
                ]
            ]
        ]
    }

    private func executeToolCall(name: String, args: [String: Any]) -> [String: Any] {
        switch name {
        case "get_simulator_state":
            return [
                "phase": simulatorPhase,
                "needlePositionX": String(format: "%.4f", simulatorPositionX),
                "needlePositionY": String(format: "%.4f", simulatorPositionY),
                "distanceFromTarget": String(format: "%.4f", simulatorDistance),
                "stability": "\(Int(simulatorStability * 100))%",
                "successProbability": "\(Int(simulatorProbability))%",
                "cephaladAngle": simulatorAngle >= 0
                    ? "\(Int(simulatorAngle))° cephalad (toward head)"
                    : "\(Int(abs(simulatorAngle)))° caudad (toward feet, WRONG direction)",
                "verticalAngle": "\(Int(simulatorVerticalAngle))° (0° = level with bed)",
                "depthProgress": "\(Int(simulatorDepth * 100))%",
                "currentLayer": simulatorLayer
            ]
        case "get_performance_summary":
            let total = simulatorTrials.count
            let perfect = simulatorTrials.filter { $0.outcome == .perfect }.count
            let traumatic = simulatorTrials.filter { $0.outcome == .traumatic }.count
            let bone = simulatorTrials.filter { $0.outcome == .boneContact }.count
            let missed = simulatorTrials.filter { $0.outcome == .missed }.count
            let avgDist = total > 0
                ? simulatorTrials.map { Double($0.distance) }.reduce(0, +) / Double(total) : 0
            let avgStab = total > 0
                ? simulatorTrials.map { $0.stability }.reduce(0, +) / Double(total) : 0
            return [
                "totalTrials": total,
                "perfect": perfect,
                "traumatic": traumatic,
                "boneContact": bone,
                "missed": missed,
                "successRate": total > 0 ? "\(perfect * 100 / max(total, 1))%" : "N/A",
                "averageDistance": String(format: "%.4f", avgDist),
                "averageStability": "\(Int(avgStab * 100))%",
                "recentOutcomes": simulatorTrials.suffix(5).map { $0.outcome.shortLabel }
            ] as [String: Any]
        case "show_target_hint":
            hintActive = true
            withAnimation(.spring(response: 0.3)) {
                showChat = false
            }
            return ["status": "success", "message": "Target hint displayed on manikin at L3/L4 interspace"]
        case "show_angle_hint":
            angleHintActive = true
            withAnimation(.spring(response: 0.3)) {
                showChat = false
            }
            return ["status": "success", "message": "Ideal angle zone now visible on the angle diagram"]
        default:
            return ["error": "Unknown function: \(name)"]
        }
    }

    func analyzeTrial(
        outcome: InsertionOutcome,
        distance: Float,
        stability: Double,
        probability: Double,
        trialNumber: Int,
        angle: Double = 15.0,
        verticalAngle: Double = 0,
        depthAccuracy: Double = 0.9,
        screenshot: UIImage? = nil
    ) {
        guard outcome != .none else { return }

        isAnalyzing = true
        feedbackText = ""

        let summary = "Trial #\(trialNumber): \(outcome.shortLabel) | " +
            "Dist: \(String(format: "%.4f", distance)) | " +
            "Stability: \(Int(stability * 100))% | " +
            "Cephalad: \(Int(angle))° | Vertical: \(Int(verticalAngle))° | " +
            "Depth: \(Int(depthAccuracy * 100))%"
        trialHistory.append(summary)

        let history = trialHistory.count > 1
            ? "Session history:\n" +
              trialHistory.dropLast().suffix(5).joined(separator: "\n") + "\n\n"
            : ""

        let distDesc: String
        if distance <= 0.01 { distDesc = "on target" }
        else if distance <= 0.03 { distDesc = "close" }
        else if distance <= 0.25 { distDesc = "off target" }
        else { distDesc = "missed entirely" }

        let cephaladDesc: String
        if abs(angle - 15.0) <= 3 { cephaladDesc = "optimal" }
        else if abs(angle - 15.0) <= 7 { cephaladDesc = "acceptable" }
        else if angle < 0 { cephaladDesc = "wrong direction (caudad)" }
        else { cephaladDesc = "suboptimal" }

        let verticalDesc: String
        if abs(verticalAngle) <= 3 { verticalDesc = "level (correct)" }
        else if abs(verticalAngle) <= 5 { verticalDesc = "slightly off-level" }
        else { verticalDesc = "significantly off-level — must be parallel to bed" }

        let depthDesc: String
        if depthAccuracy >= 0.83 && depthAccuracy <= 0.95 { depthDesc = "in subarachnoid space" }
        else if depthAccuracy < 0.83 { depthDesc = "stopped too early" }
        else { depthDesc = "advanced too deep" }

        let prompt = """
        \(history)Latest trial #\(trialNumber):
        - Outcome: \(outcome.shortLabel)
        - Distance from L3/L4: \(String(format: "%.4f", distance)) (\(distDesc))
        - Hand stability: \(Int(stability * 100))%
        - Cephalad angle: \(Int(angle))° (\(cephaladDesc), ideal ~15° cephalad)
        - Vertical angle: \(Int(verticalAngle))° (\(verticalDesc), ideal 0° level with bed)
        - Needle depth: \(Int(depthAccuracy * 100))% (\(depthDesc))

        Brief clinical feedback:
        """

        Task {
            do {
                let response: String
                if let screenshot = screenshot,
                   let imageData = screenshot.jpegData(compressionQuality: 0.7) {
                    response = try await GemmaService.shared.chatWithVision(
                        systemPrompt: visionPrompt,
                        userPrompt: prompt,
                        imageData: imageData
                    )
                } else {
                    let messages = [
                        GemmaChatMessage(role: "system", content: systemPrompt),
                        GemmaChatMessage(role: "user", content: prompt)
                    ]
                    response = try await GemmaService.shared.chat(messages: messages)
                }
                feedbackText = response
            } catch {
                let code = (error as NSError).code
                if code >= 500 {
                    feedbackText = "Gemma is temporarily busy. Feedback will appear after your next trial."
                } else {
                    feedbackText = "Connection error (\(code)). Check your API key in the chat panel."
                }
            }
            isAnalyzing = false
        }
    }

    func sendMessage(_ text: String) {
        chatMessages.append(ChatBubble(role: "user", content: text))
        isResponding = true

        var messages = [GemmaChatMessage(role: "system", content: systemPrompt)]

        if !trialHistory.isEmpty {
            let ctx = "Current session trials:\n" +
                trialHistory.suffix(5).joined(separator: "\n")
            messages.append(GemmaChatMessage(role: "user", content: ctx))
            messages.append(GemmaChatMessage(
                role: "assistant",
                content: "I've reviewed your session data. What would you like to know?"
            ))
        }

        for msg in chatMessages.suffix(10) {
            messages.append(GemmaChatMessage(role: msg.role, content: msg.content))
        }

        Task {
            do {
                let result = try await GemmaService.shared.chatWithTools(
                    messages: messages,
                    tools: toolDeclarations
                )
                let response: String
                switch result {
                case .text(let t):
                    response = t
                case .functionCall(let name, let args):
                    let fnResult = executeToolCall(name: name, args: args)
                    response = try await GemmaService.shared.chatContinueAfterFunction(
                        messages: messages,
                        tools: toolDeclarations,
                        functionName: name,
                        functionArgs: args,
                        functionResult: fnResult
                    )
                }
                chatMessages.append(ChatBubble(role: "assistant", content: response))
                onQuestionAsked?(text, response)
            } catch {
                let code = (error as NSError).code
                if code >= 500 {
                    // Fallback to regular chat without tools
                    do {
                        let fallback = try await GemmaService.shared.chat(messages: messages)
                        chatMessages.append(ChatBubble(role: "assistant", content: fallback))
                        onQuestionAsked?(text, fallback)
                    } catch {
                        chatMessages.append(ChatBubble(
                            role: "assistant",
                            content: "Gemma is temporarily busy. Please try again in a moment."
                        ))
                    }
                } else {
                    chatMessages.append(ChatBubble(
                        role: "assistant",
                        content: "Connection error. Check your API key settings."
                    ))
                }
            }
            isResponding = false
        }
    }
}
