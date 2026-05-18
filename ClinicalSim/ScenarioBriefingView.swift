import SwiftUI

struct ScenarioBriefingView: View {
    let scenario: ClinicalScenario
    let onStart: () -> Void
    let onBack: () -> Void

    @State private var pulseAnimation = false

    var difficultyColor: Color {
        switch scenario.difficulty {
        case "routine": return Color(hex: "30D158")
        case "moderate": return Color(hex: "FFD60A")
        case "challenging": return Color(hex: "FF9F0A")
        default: return Color(hex: "30D158")
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Button(action: onBack) {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("Home")
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .cornerRadius(20)
                }
                .buttonStyle(PlainButtonStyle())

                Spacer()

                Text("Clinical Simulation")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)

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
            .padding(.horizontal, 32)
            .padding(.top, 52)
            .padding(.bottom, 20)

            Spacer()

            // Patient chart card
            VStack(alignment: .leading, spacing: 0) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("PATIENT CHART")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(DS.textSecondary)
                            .tracking(1.5)
                        Text(scenario.patientName)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.white)
                        Text("\(scenario.age) y/o \(scenario.gender)")
                            .font(.system(size: 14))
                            .foregroundColor(DS.textSecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 6) {
                        Text(scenario.difficulty.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(difficultyColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(difficultyColor.opacity(0.15))
                            .cornerRadius(6)
                    }
                }
                .padding(20)

                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)

                // Chief Complaint
                VStack(alignment: .leading, spacing: 6) {
                    Text("CHIEF COMPLAINT")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(DS.textSecondary)
                        .tracking(1)
                    Text(scenario.chiefComplaint)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineSpacing(3)
                }
                .padding(20)

                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)

                // History
                VStack(alignment: .leading, spacing: 6) {
                    Text("HISTORY")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(DS.textSecondary)
                        .tracking(1)
                    Text(scenario.history)
                        .font(.system(size: 13))
                        .foregroundColor(DS.textPrimary.opacity(0.85))
                        .lineSpacing(3)
                }
                .padding(20)

                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)

                // Vitals + Indication
                HStack(alignment: .top, spacing: 0) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("VITALS")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(DS.textSecondary)
                            .tracking(1)
                        Text(scenario.vitals)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(DS.textPrimary.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)

                    Rectangle().fill(Color.white.opacity(0.08)).frame(width: 0.5)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("INDICATION")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(DS.textSecondary)
                            .tracking(1)
                        Text(scenario.indication)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(hex: "A78BFA"))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                }
            }
            .background(Color.white.opacity(0.06))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
            )
            .frame(maxWidth: 640)
            .padding(.horizontal, 40)

            Spacer()

            // Begin button
            Button(action: onStart) {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 16))
                    Text("Begin Procedure")
                        .font(.system(size: 17, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 40)
                .padding(.vertical, 16)
                .background(Color(hex: "A78BFA"))
                .cornerRadius(16)
                .shadow(color: Color(hex: "A78BFA").opacity(pulseAnimation ? 0.5 : 0.2), radius: pulseAnimation ? 20 : 10)
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Begin lumbar puncture procedure")
            .padding(.bottom, 48)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    pulseAnimation = true
                }
            }
        }
    }
}
