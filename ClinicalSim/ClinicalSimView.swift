import SwiftUI

enum SimPhase {
    case generating
    case briefing
    case practicing
    case reporting
}

struct ClinicalSimView: View {
    @Binding var activeSection: AppSection
    @StateObject private var simVM = ClinicalSimViewModel()
    @State private var phase: SimPhase = .generating

    var body: some View {
        ZStack {
            AppBackgroundView(overlayOpacity: 0)

            switch phase {
            case .generating:
                ScenarioLoadingView(hasError: simVM.scenarioError != nil) {
                    Task { await simVM.generateScenario() }
                }
            case .briefing:
                if let session = simVM.session {
                    ScenarioBriefingView(
                        scenario: session.scenario,
                        onStart: {
                            withAnimation(.easeInOut(duration: 0.4)) {
                                phase = .practicing
                            }
                        },
                        onBack: { activeSection = .home }
                    )
                    .transition(.opacity)
                }
            case .practicing:
                SimPracticeView(
                    simVM: simVM,
                    onComplete: {
                        simVM.endSession()
                        withAnimation(.easeInOut(duration: 0.4)) {
                            phase = .reporting
                        }
                        Task { await simVM.generateReport() }
                    }
                )
                .transition(.opacity)
            case .reporting:
                SimReportView(
                    simVM: simVM,
                    onDismiss: { activeSection = .home },
                    onRetry: {
                        phase = .generating
                        Task { await simVM.generateScenario() }
                    }
                )
                .transition(.opacity)
            }
        }
        .task {
            await simVM.generateScenario()
            withAnimation(.easeInOut(duration: 0.4)) {
                phase = .briefing
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct ScenarioLoadingView: View {
    let hasError: Bool
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(Color(hex: "A78BFA"))

            Text("Generating Clinical Scenario...")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(DS.textPrimary)

            Text("Powered by Gemma 4")
                .font(.system(size: 12))
                .foregroundColor(DS.textSecondary)

            if hasError {
                Button(action: onRetry) {
                    Text("Retry")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(Color(hex: "A78BFA"))
                        .cornerRadius(12)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
}
