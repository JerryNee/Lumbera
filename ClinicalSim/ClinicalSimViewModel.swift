import SwiftUI

@MainActor
final class ClinicalSimViewModel: ObservableObject {
    @Published var session: SimulationSession?
    @Published var isGeneratingScenario = false
    @Published var isGeneratingReport = false
    @Published var reportText = ""
    @Published var scenarioError: String?

    let aiTutor = AITutorViewModel()

    func generateScenario() async {
        isGeneratingScenario = true
        scenarioError = nil

        let messages = [
            GemmaChatMessage(role: "system", content: """
                You are a medical education AI. Generate realistic clinical scenarios \
                for lumbar puncture training exercises. Respond ONLY with valid JSON, \
                no markdown, no explanation.
                """),
            GemmaChatMessage(role: "user", content: """
                Generate a clinical scenario for a lumbar puncture training exercise. \
                Vary between: meningitis workup, subarachnoid hemorrhage rule-out, \
                multiple sclerosis evaluation, intrathecal chemotherapy, and ICP measurement.

                Respond with this exact JSON format:
                {"patientName":"...","age":...,"gender":"...","chiefComplaint":"...","history":"...","vitals":"BP .../..., HR ..., Temp ...°C, SpO2 ...%","indication":"...","difficulty":"routine","fullDescription":"..."}

                difficulty must be one of: routine, moderate, challenging.
                fullDescription should be a 2-3 sentence clinical summary.
                """)
        ]

        do {
            let response = try await GemmaService.shared.chat(messages: messages)
            if let scenario = parseScenario(from: response) {
                session = SimulationSession(
                    scenario: scenario,
                    startTime: Date()
                )
            } else {
                session = SimulationSession(
                    scenario: fallbackScenario(),
                    startTime: Date()
                )
            }
        } catch {
            session = SimulationSession(
                scenario: fallbackScenario(),
                startTime: Date()
            )
        }
        isGeneratingScenario = false
    }

    func recordTrial(_ trial: TrialRecord) {
        session?.trials.append(trial)
    }

    func recordQuestion(question: String, answer: String) {
        let record = QuestionRecord(
            question: question,
            answer: answer,
            timestamp: Date()
        )
        session?.questionsAsked.append(record)
    }

    func endSession() {
        session?.endTime = Date()
    }

    func generateReport() async {
        guard let session = session else { return }
        isGeneratingReport = true

        let trials = session.trials
        let totalTrials = trials.count
        let perfectCount = trials.filter { $0.outcome == .perfect }.count
        let traumaticCount = trials.filter { $0.outcome == .traumatic }.count
        let boneCount = trials.filter { $0.outcome == .boneContact }.count
        let missedCount = trials.filter { $0.outcome == .missed }.count

        let avgDistance = totalTrials > 0
            ? trials.map { Double($0.distance) }.reduce(0, +) / Double(totalTrials) : 0
        let avgStability = totalTrials > 0
            ? trials.map { $0.stability }.reduce(0, +) / Double(totalTrials) : 0
        let avgProbability = totalTrials > 0
            ? trials.map { $0.probability }.reduce(0, +) / Double(totalTrials) : 0
        let avgAngle = totalTrials > 0
            ? trials.map { $0.angle }.reduce(0, +) / Double(totalTrials) : 15
        let avgDepth = totalTrials > 0
            ? trials.map { $0.depthAccuracy }.reduce(0, +) / Double(totalTrials) : 0

        let bestTrial = trials.min(by: { $0.distance < $1.distance })

        let duration: Int
        if let end = session.endTime {
            duration = Int(end.timeIntervalSince(session.startTime) / 60)
        } else {
            duration = Int(Date().timeIntervalSince(session.startTime) / 60)
        }

        let questionsText = session.questionsAsked.isEmpty
            ? "None"
            : session.questionsAsked.enumerated().map { i, q in
                "\(i + 1). \(q.question)"
            }.joined(separator: "\n")

        let messages = [
            GemmaChatMessage(role: "system", content: """
                You are Gemma, an AI clinical instructor generating a training report \
                for a lumbar puncture simulation. Be specific, constructive, and professional.
                """),
            GemmaChatMessage(role: "user", content: """
                Generate a training report for this simulation session:

                SCENARIO: \(session.scenario.fullDescription)
                Patient: \(session.scenario.patientName), \(session.scenario.age)\(session.scenario.gender)
                Indication: \(session.scenario.indication)
                Difficulty: \(session.scenario.difficulty)

                PERFORMANCE DATA:
                - Total trials: \(totalTrials)
                - Perfect: \(perfectCount), Traumatic: \(traumaticCount), Bone Contact: \(boneCount), Missed: \(missedCount)
                - Average distance from target: \(String(format: "%.4f", avgDistance))
                - Average insertion angle: \(Int(avgAngle))° (ideal ~15° cephalad)
                - Average depth accuracy: \(Int(avgDepth * 100))% (ideal: stop in subarachnoid space at ~85-95%)
                - Average stability: \(Int(avgStability * 100))%
                - Average success probability: \(Int(avgProbability))%
                - Best trial: #\(bestTrial?.number ?? 0) (\(bestTrial?.outcome.shortLabel ?? "N/A"), distance \(String(format: "%.4f", bestTrial.map { Double($0.distance) } ?? 0)))
                - Session duration: \(duration) min

                QUESTIONS ASKED DURING PRACTICE: \(session.questionsAsked.count)
                \(questionsText)

                Generate a structured report with these exact sections:
                OVERALL GRADE: (A/B/C/D/F with 1-sentence justification)
                TECHNIQUE ANALYSIS: (2-3 sentences on positioning accuracy and needle handling)
                STRENGTHS: (2-3 bullet points)
                AREAS FOR IMPROVEMENT: (2-3 bullet points)
                CLINICAL READINESS: (1-2 sentences)
                RECOMMENDATIONS: (2-3 specific practice suggestions)
                """)
        ]

        do {
            let response = try await GemmaService.shared.chat(messages: messages)
            reportText = response
        } catch {
            reportText = """
                OVERALL GRADE: N/A

                Unable to generate AI report at this time. \
                Here is your session summary:

                Total Trials: \(totalTrials)
                Perfect: \(perfectCount) | Traumatic: \(traumaticCount) | \
                Bone Contact: \(boneCount) | Missed: \(missedCount)
                Average Stability: \(Int(avgStability * 100))%
                Session Duration: \(duration) min
                """
        }
        isGeneratingReport = false
    }

    private func parseScenario(from text: String) -> ClinicalScenario? {
        var jsonString = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if let start = jsonString.firstIndex(of: "{"),
           let end = jsonString.lastIndex(of: "}") {
            jsonString = String(jsonString[start...end])
        }

        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let name = json["patientName"] as? String,
              let age = json["age"] as? Int,
              let gender = json["gender"] as? String,
              let complaint = json["chiefComplaint"] as? String,
              let history = json["history"] as? String,
              let vitals = json["vitals"] as? String,
              let indication = json["indication"] as? String,
              let fullDesc = json["fullDescription"] as? String else {
            return nil
        }

        let difficulty = json["difficulty"] as? String ?? "routine"

        return ClinicalScenario(
            patientName: name,
            age: age,
            gender: gender,
            chiefComplaint: complaint,
            history: history,
            vitals: vitals,
            indication: indication,
            difficulty: difficulty,
            fullDescription: fullDesc
        )
    }

    private func fallbackScenario() -> ClinicalScenario {
        ClinicalScenario(
            patientName: "Maria Santos",
            age: 34,
            gender: "F",
            chiefComplaint: "Severe headache, fever, and neck stiffness for 2 days",
            history: "Previously healthy. Presented to ED with acute onset severe headache, photophobia, and fever up to 39.2°C. Physical exam reveals nuchal rigidity and positive Kernig's sign.",
            vitals: "BP 138/82, HR 102, Temp 39.2°C, SpO2 98%",
            indication: "Rule out bacterial meningitis",
            difficulty: "routine",
            fullDescription: "A 34-year-old female presents with classic meningeal signs requiring urgent lumbar puncture to rule out bacterial meningitis. CSF analysis is critical for diagnosis and guiding antibiotic therapy."
        )
    }
}
