import SwiftUI
import SceneKit

enum AppSection {
    case home
    case learn
    case procedure
    case clinicalSim
    case freePractice
}

// MARK: - 入口
struct ContentView: View {
    @State private var activeSection: AppSection = .home

    var body: some View {
        ZStack {
            switch activeSection {
            case .home:
                HomeView(activeSection: $activeSection)
                    .transition(.opacity)
            case .learn:
                AnatomyView(activeSection: $activeSection)
                    .transition(.opacity)
            case .procedure:
                ProcedureView(activeSection: $activeSection)
                    .transition(.opacity)
            case .clinicalSim:
                ClinicalSimView(activeSection: $activeSection)
                    .transition(.opacity)
            case .freePractice:
                PracticeView(activeSection: $activeSection)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: activeSection)
    }
}


