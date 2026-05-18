import SwiftUI

struct AIFeedbackCard: View {
    let feedbackText: String
    let isAnalyzing: Bool
    let onOpenChat: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 10))
                    Text("AI TUTOR")
                        .font(.system(size: 9, weight: .semibold))
                }
                .foregroundColor(Color(hex: "A78BFA"))

                Spacer()

                Text("GEMMA")
                    .font(.system(size: 7, weight: .black))
                    .foregroundColor(Color(hex: "4285F4"))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color(hex: "4285F4").opacity(0.15))
                    .cornerRadius(3)
            }

            if !GemmaService.shared.isConfigured {
                Text("Tap \"Ask Gemma\" to set up your API key.")
                    .font(.system(size: 10))
                    .foregroundColor(DS.textSecondary)
                    .lineSpacing(2)
            } else if isAnalyzing {
                HStack(spacing: 8) {
                    ProgressView()
                        .scaleEffect(0.6)
                        .tint(Color(hex: "A78BFA"))
                    Text("Analyzing technique...")
                        .font(.system(size: 10))
                        .foregroundColor(DS.textSecondary)
                }
                .padding(.vertical, 6)
            } else if !feedbackText.isEmpty {
                Text(feedbackText)
                    .font(.system(size: 10))
                    .foregroundColor(DS.textPrimary.opacity(0.9))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: onOpenChat) {
                HStack(spacing: 4) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 9))
                    Text("Ask Gemma")
                        .font(.system(size: 9, weight: .medium))
                }
                .foregroundColor(Color(hex: "A78BFA"))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(hex: "A78BFA").opacity(0.12))
                .cornerRadius(6)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(10)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(hex: "A78BFA").opacity(0.2), lineWidth: 0.5)
        )
    }
}
