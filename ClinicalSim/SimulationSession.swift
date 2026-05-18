import Foundation

struct ClinicalScenario: Identifiable {
    let id = UUID()
    let patientName: String
    let age: Int
    let gender: String
    let chiefComplaint: String
    let history: String
    let vitals: String
    let indication: String
    let difficulty: String
    let fullDescription: String
}

struct QuestionRecord: Identifiable {
    let id = UUID()
    let question: String
    let answer: String
    let timestamp: Date
}

struct SimulationSession: Identifiable {
    let id = UUID()
    let scenario: ClinicalScenario
    var trials: [TrialRecord] = []
    var questionsAsked: [QuestionRecord] = []
    let startTime: Date
    var endTime: Date?

    var isComplete: Bool { endTime != nil }
}
