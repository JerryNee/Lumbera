import SwiftUI

struct ScenarioReminderPill: View {
    let scenario: ClinicalScenario
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: {
                withAnimation(.spring(response: 0.3)) {
                    isExpanded.toggle()
                }
            }) {
                HStack(spacing: 8) {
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
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9))
                        .foregroundColor(DS.textSecondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .buttonStyle(PlainButtonStyle())

            if isExpanded {
                Rectangle().fill(Color.white.opacity(0.1)).frame(height: 0.5)
                VStack(alignment: .leading, spacing: 8) {
                    Text(scenario.chiefComplaint)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                    Text(scenario.vitals)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(DS.textSecondary)
                }
                .padding(12)
            }
        }
        .background(.ultraThinMaterial)
        .environment(\.colorScheme, .dark)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(hex: "A78BFA").opacity(0.3), lineWidth: 0.5)
        )
    }
}
