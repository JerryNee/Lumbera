import SwiftUI

struct ProcedureView: View {
    @Binding var activeSection: AppSection
    @State private var expandedStep: UUID?

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Button(action: { activeSection = .home }) {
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

                VStack(spacing: 2) {
                    Text("Lumbar Puncture Procedure")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                    Text("Step-by-Step Guide")
                        .font(.system(size: 12))
                        .foregroundColor(DS.textSecondary)
                }

                Spacer()

                Button(action: { activeSection = .clinicalSim }) {
                    HStack(spacing: 6) {
                        Image(systemName: "stethoscope")
                        Text("Start Simulation")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color(hex: "A78BFA"))
                    .cornerRadius(20)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 32)
            .padding(.top, 52)
            .padding(.bottom, 20)

            Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.5)

            // Steps
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(procedureSteps) { step in
                        ProcedureStepCard(
                            step: step,
                            isExpanded: expandedStep == step.id,
                            onTap: {
                                withAnimation(.spring(response: 0.3)) {
                                    expandedStep = expandedStep == step.id ? nil : step.id
                                }
                            }
                        )
                    }

                    // Bottom CTA
                    Button(action: { activeSection = .clinicalSim }) {
                        HStack(spacing: 10) {
                            Image(systemName: "stethoscope")
                                .font(.system(size: 16))
                            Text("Ready? Start Clinical Simulation")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color(hex: "A78BFA"))
                        .cornerRadius(14)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
                .padding(.horizontal, 40)
                .padding(.top, 20)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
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

struct ProcedureStepCard: View {
    let step: ProcedureStep
    let isExpanded: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onTap) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(step.color.opacity(0.15))
                            .frame(width: 40, height: 40)
                        Text("\(step.number)")
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .foregroundColor(step.color)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(step.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                        Text(step.description)
                            .font(.system(size: 12))
                            .foregroundColor(DS.textSecondary)
                            .lineLimit(isExpanded ? nil : 1)
                    }

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(DS.textSecondary)
                }
                .padding(16)
            }
            .buttonStyle(PlainButtonStyle())

            if isExpanded {
                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: step.icon)
                            .font(.system(size: 12))
                            .foregroundColor(step.color)
                        Text("DETAILED GUIDE")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(DS.textSecondary)
                            .tracking(1)
                    }

                    Text(step.detail)
                        .font(.system(size: 13))
                        .foregroundColor(DS.textPrimary.opacity(0.85))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    isExpanded ? step.color.opacity(0.2) : Color.white.opacity(0.08),
                    lineWidth: 0.5
                )
        )
    }
}
