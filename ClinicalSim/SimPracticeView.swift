import SwiftUI

struct SimPracticeView: View {
    @ObservedObject var simVM: ClinicalSimViewModel
    let onComplete: () -> Void

    var body: some View {
        PracticeView(
            activeSection: .constant(.clinicalSim),
            mode: .exam(simVM: simVM),
            onExamComplete: onComplete
        )
    }
}
