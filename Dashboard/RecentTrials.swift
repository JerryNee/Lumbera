//
//  RecentTrials.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI

struct TrialRecord: Identifiable {
    let id = UUID()
    let number: Int
    let outcome: InsertionOutcome
    let distance: Float
    let stability: Double
    let probability: Double
    let timestamp: Date
    let angle: Double
    let depthAccuracy: Double
}

struct RecentTrialsView: View {
    let trials: [TrialRecord]

    var successCount: Int {
        trials.filter { $0.outcome == .perfect }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 标题 + 成功率
            HStack {
                Label("Recent Trials", systemImage: "list.bullet.clipboard")
                    .font(.caption).fontWeight(.semibold)
                    .foregroundColor(Color(hex: "8E8E93"))
                Spacer()
                if !trials.isEmpty {
                    Text("\(successCount)/\(trials.count)")
                        .accessibilityLabel("\(successCount) successful out of \(trials.count) trials")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(successCount > trials.count / 2
                                         ? Color(hex: "30D158") : Color(hex: "FF9F0A"))
                }
            }

            if trials.isEmpty {
                Text("No trials yet")
                    .font(.system(size: 11))
                    .foregroundColor(Color(hex: "8E8E93").opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 4) {
                    ForEach(trials.reversed()) { trial in
                        HStack(spacing: 8) {
                            // 编号
                            Text("#\(trial.number)")
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundColor(Color(hex: "8E8E93"))
                                .frame(width: 24, alignment: .leading)

                            // 结果标签
                            Text(trial.outcome.shortLabel)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(trial.outcome.labelColor)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)

                            Spacer()

                            // 距离
                            Text("Δ\(String(format: "%.2f", trial.distance))")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(Color(hex: "8E8E93").opacity(0.6))
                                .lineLimit(1)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Trial \(trial.number): \(trial.outcome.shortLabel), offset \(String(format: "%.2f", trial.distance))")
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(trial.outcome.rowBackground)
                        .cornerRadius(6)
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .opacity
                        ))
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12)
            .stroke(Color.white.opacity(0.08), lineWidth: 0.5))
    }
}

// MARK: - InsertionOutcome 扩展
extension InsertionOutcome {
    var shortLabel: String {
        switch self {
        case .perfect:     return "Perfect"
        case .traumatic:   return "Traumatic"
        case .boneContact: return "Hit Bone"
        case .missed:      return "Missed"
        case .none:        return ""
        }
    }

    var labelColor: Color {
        switch self {
        case .perfect:     return Color(hex: "64D2FF")
        case .traumatic:   return Color(hex: "FF9F0A")
        case .boneContact: return Color.red
        case .missed:      return Color(hex: "8E8E93")
        case .none:        return .clear
        }
    }

    var rowBackground: Color {
        switch self {
        case .perfect:     return Color(hex: "64D2FF").opacity(0.06)
        case .traumatic:   return Color(hex: "FF9F0A").opacity(0.06)
        case .boneContact: return Color.red.opacity(0.06)
        case .missed:      return Color.white.opacity(0.03)
        case .none:        return .clear
        }
    }
}
