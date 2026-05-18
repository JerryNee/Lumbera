import SwiftUI

struct SimReportView: View {
    @ObservedObject var simVM: ClinicalSimViewModel
    let onDismiss: () -> Void
    let onRetry: () -> Void

    private var session: SimulationSession? { simVM.session }

    private var trials: [TrialRecord] { session?.trials ?? [] }
    private var perfectRate: Int {
        guard !trials.isEmpty else { return 0 }
        return Int(Double(trials.filter { $0.outcome == .perfect }.count) / Double(trials.count) * 100)
    }
    private var avgStability: Int {
        guard !trials.isEmpty else { return 0 }
        return Int(trials.map { $0.stability }.reduce(0, +) / Double(trials.count) * 100)
    }
    private var avgProbability: Int {
        guard !trials.isEmpty else { return 0 }
        return Int(trials.map { $0.probability }.reduce(0, +) / Double(trials.count))
    }

    private var gradeInfo: (letter: String, color: Color) {
        let cleaned = simVM.reportText
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "#", with: "")
            .uppercased()
        if let range = cleaned.range(of: "GRADE"),
           let afterGrade = cleaned[range.upperBound...].firstIndex(where: { "ABCDF".contains($0) }) {
            let letter = String(cleaned[afterGrade])
            let modifier = cleaned.index(after: afterGrade) < cleaned.endIndex
                && "+-".contains(cleaned[cleaned.index(after: afterGrade)])
                ? String(cleaned[cleaned.index(after: afterGrade)]) : ""
            let display = letter + modifier
            switch letter {
            case "A": return (display, Color(hex: "30D158"))
            case "B": return (display, Color(hex: "64D2FF"))
            case "C": return (display, Color(hex: "FFD60A"))
            case "D": return (display, Color(hex: "FF9F0A"))
            case "F": return (display, Color(hex: "FF453A"))
            default: break
            }
        }
        return ("—", DS.textSecondary)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Training Report")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                    if let s = session {
                        Text(s.startTime, style: .date)
                            .font(.system(size: 12))
                            .foregroundColor(DS.textSecondary)
                    }
                }
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 9))
                    Text("GEMMA")
                        .font(.system(size: 8, weight: .black))
                }
                .foregroundColor(Color(hex: "4285F4"))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(hex: "4285F4").opacity(0.15))
                .cornerRadius(6)
            }
            .padding(.horizontal, 40)
            .padding(.top, 52)
            .padding(.bottom, 16)

            Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.5)

            if simVM.isGeneratingReport {
                Spacer()
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(Color(hex: "A78BFA"))
                    Text("Generating your training report...")
                        .font(.system(size: 14))
                        .foregroundColor(DS.textSecondary)
                }
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        // Scenario recap
                        if let scenario = session?.scenario {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("SCENARIO")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(DS.textSecondary)
                                        .tracking(1)
                                    Text("\(scenario.patientName), \(scenario.age)\(scenario.gender)")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text(scenario.indication)
                                        .font(.system(size: 12))
                                        .foregroundColor(Color(hex: "A78BFA"))
                                }
                                Spacer()
                            }
                            .padding(16)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                        }

                        // Grade
                        VStack(spacing: 8) {
                            Text(gradeInfo.letter)
                                .font(.system(size: 64, weight: .black))
                                .foregroundColor(gradeInfo.color)
                            Text("OVERALL GRADE")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(DS.textSecondary)
                                .tracking(1.5)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                        .background(gradeInfo.color.opacity(0.08))
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(gradeInfo.color.opacity(0.2), lineWidth: 0.5)
                        )

                        // Metrics
                        HStack(spacing: 12) {
                            MetricCard(label: "Trials", value: "\(trials.count)", color: Color(hex: "007AFF"))
                            MetricCard(label: "Perfect", value: "\(perfectRate)%", color: Color(hex: "30D158"))
                            MetricCard(label: "Stability", value: "\(avgStability)%", color: Color(hex: "64D2FF"))
                            MetricCard(label: "Probability", value: "\(avgProbability)%", color: Color(hex: "FFD60A"))
                        }

                        // Trial timeline
                        if !trials.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("TRIAL TIMELINE")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(DS.textSecondary)
                                    .tracking(1)
                                HStack(spacing: 6) {
                                    ForEach(trials) { trial in
                                        VStack(spacing: 4) {
                                            Circle()
                                                .fill(trial.outcome.labelColor)
                                                .frame(width: 14, height: 14)
                                                .shadow(color: trial.outcome.labelColor.opacity(0.5), radius: 4)
                                            Text("#\(trial.number)")
                                                .font(.system(size: 8, design: .monospaced))
                                                .foregroundColor(DS.textSecondary)
                                        }
                                    }
                                    Spacer()
                                }
                            }
                            .padding(16)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                        }

                        // AI Analysis
                        if !simVM.reportText.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("AI ANALYSIS")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(DS.textSecondary)
                                        .tracking(1)
                                    Spacer()
                                    HStack(spacing: 4) {
                                        Image(systemName: "brain.head.profile")
                                            .font(.system(size: 9))
                                        Text("Gemma 4")
                                            .font(.system(size: 9, weight: .medium))
                                    }
                                    .foregroundColor(Color(hex: "A78BFA"))
                                }
                                Text(simVM.reportText)
                                    .font(.system(size: 13))
                                    .foregroundColor(DS.textPrimary.opacity(0.9))
                                    .lineSpacing(4)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(16)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color(hex: "A78BFA").opacity(0.15), lineWidth: 0.5)
                            )
                        }

                        // Questions asked
                        if let questions = session?.questionsAsked, !questions.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("QUESTIONS ASKED (\(questions.count))")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(DS.textSecondary)
                                    .tracking(1)
                                ForEach(questions) { q in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(q.question)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.white)
                                        Text(q.timestamp, style: .time)
                                            .font(.system(size: 10))
                                            .foregroundColor(DS.textSecondary)
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color.white.opacity(0.04))
                                    .cornerRadius(8)
                                }
                            }
                            .padding(16)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                        }

                        // Action buttons
                        HStack(spacing: 16) {
                            Button(action: onRetry) {
                                HStack(spacing: 8) {
                                    Image(systemName: "arrow.counterclockwise")
                                    Text("New Scenario")
                                }
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Color(hex: "A78BFA"))
                                .padding(.horizontal, 28)
                                .padding(.vertical, 14)
                                .background(Color(hex: "A78BFA").opacity(0.15))
                                .cornerRadius(14)
                            }
                            .buttonStyle(PlainButtonStyle())

                            Button(action: onDismiss) {
                                HStack(spacing: 8) {
                                    Image(systemName: "house.fill")
                                    Text("Return to Home")
                                }
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 28)
                                .padding(.vertical, 14)
                                .background(Color(hex: "A78BFA"))
                                .cornerRadius(14)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.top, 8)
                        .padding(.bottom, 40)
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 20)
                }
            }
        }
    }
}

struct MetricCard: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            Text(label.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(DS.textSecondary)
                .tracking(0.5)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(color.opacity(0.08))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.15), lineWidth: 0.5)
        )
    }
}
