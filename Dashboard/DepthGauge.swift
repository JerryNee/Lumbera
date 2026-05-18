//
//  DepthGauge.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI

struct NeedleLayer {
    let name: String
    let shortName: String
    let color: Color
    let proportion: CGFloat
    let hapticStyle: UIImpactFeedbackGenerator.FeedbackStyle?
    let isPop: Bool
}

let needleLayers: [NeedleLayer] = [
    NeedleLayer(name: "Skin & Fat",           shortName: "Skin",     color: Color(hex: "D4A57A"), proportion: 0.12, hapticStyle: nil,     isPop: false),
    NeedleLayer(name: "Supraspinous Lig.",    shortName: "Sup.Lig.", color: Color(hex: "8E6B4A"), proportion: 0.15, hapticStyle: .light,  isPop: false),
    NeedleLayer(name: "Interspinous Lig.",    shortName: "Int.Lig.", color: Color(hex: "7A5C3A"), proportion: 0.18, hapticStyle: .medium, isPop: false),
    NeedleLayer(name: "Ligamentum Flavum",    shortName: "L.Flavum", color: Color(hex: "C8B400"), proportion: 0.20, hapticStyle: .heavy,  isPop: false),
    NeedleLayer(name: "Epidural Space",       shortName: "Epidural", color: Color.white.opacity(0.3), proportion: 0.10, hapticStyle: nil, isPop: false),
    NeedleLayer(name: "Dura Mater — \"Pop\"", shortName: "Dura",     color: Color(hex: "FF6B35"), proportion: 0.08, hapticStyle: .heavy,  isPop: true),
    NeedleLayer(name: "Subarachnoid / CSF",   shortName: "CSF",      color: Color(hex: "64D2FF"), proportion: 0.17, hapticStyle: nil,     isPop: false),
]

enum InsertionOutcome {
    case none
    case perfect
    case traumatic
    case boneContact
    case missed
}

struct DepthGaugeView: View {
    let progress: CGFloat
    let currentLayerIndex: Int
    let outcome: InsertionOutcome
    let isComplete: Bool
    let stopProgress: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Insertion Depth", systemImage: "arrow.down.to.line")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(Color(hex: "8E8E93"))
                Spacer()
                if isComplete { statusBadge }
            }

            if outcome == .missed {
                // missed 时不显示深度条，直接显示提示
                VStack(spacing: 8) {
                    Image(systemName: "scope")
                        .font(.system(size: 28))
                        .foregroundColor(Color(hex: "8E8E93").opacity(0.4))
                    Text("Marker not positioned\nover target anatomy")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "8E8E93").opacity(0.6))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 160)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    // 深度条
                    GeometryReader { geo in
                        ZStack(alignment: .top) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.white.opacity(0.06))
                                .frame(width: 16)

                            VStack(spacing: 1) {
                                ForEach(Array(needleLayers.enumerated()), id: \.offset) { i, layer in
                                    let layerHeight = geo.size.height * layer.proportion
                                    let effectiveProgress = outcome == .boneContact ? stopProgress : progress
                                    let filled = filledRatio(layerIndex: i, totalProgress: effectiveProgress)
                                    let layerColor = outcome == .boneContact
                                        ? Color.red
                                        : outcome == .traumatic && i == 6
                                            ? Color(hex: "FF6B6B")
                                            : layer.color

                                    ZStack(alignment: .top) {
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(layer.color.opacity(0.15))
                                            .frame(width: 16, height: layerHeight - 1)
                                        if filled > 0 {
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(layerColor.opacity(layer.isPop ? 0.9 : 0.75))
                                                .frame(width: 16, height: (layerHeight - 1) * filled)
                                        }
                                    }
                                }
                            }

                            // 针尖
                            let effectiveProgress = outcome == .boneContact ? stopProgress : progress
                            if effectiveProgress > 0 && effectiveProgress < 1 {
                                HStack {
                                    Spacer()
                                    Circle()
                                        .fill(outcome == .boneContact ? Color.red : Color.white)
                                        .frame(width: 8, height: 8)
                                        .shadow(color: (outcome == .boneContact ? Color.red : Color.white).opacity(0.8), radius: 4)
                                    Spacer()
                                }
                                .offset(y: geo.size.height * effectiveProgress - 4)
                            }

                            if isComplete && outcome == .perfect {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.clear, Color(hex: "64D2FF").opacity(0.4)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 16)
                            }
                        }
                    }
                    .frame(width: 16)

                    // 层次标注
                    GeometryReader { geo in
                        VStack(spacing: 0) {
                            ForEach(Array(needleLayers.enumerated()), id: \.offset) { i, layer in
                                let layerHeight = geo.size.height * layer.proportion
                                let isActive = i == currentLayerIndex && progress > 0
                                let isPassed = i < currentLayerIndex

                                HStack(spacing: 4) {
                                    Rectangle()
                                        .fill(layer.color.opacity(isPassed || isActive ? 0.6 : 0.2))
                                        .frame(width: 8, height: 1)

                                    Text(layer.shortName)
                                        .font(.system(size: 7.5,
                                                      weight: isActive ? .bold : .regular,
                                                      design: .monospaced))
                                        .foregroundColor(
                                            isActive ? (outcome == .boneContact ? .red : layer.color) :
                                            isPassed ? layer.color.opacity(0.5) :
                                            Color(hex: "8E8E93").opacity(0.4)
                                        )
                                        .lineLimit(1)

                                    if layer.isPop && isActive && outcome != .boneContact {
                                        Text("POP")
                                            .font(.system(size: 6, weight: .black))
                                            .foregroundColor(Color(hex: "FF6B35"))
                                            .padding(.horizontal, 3)
                                            .padding(.vertical, 1)
                                            .background(Color(hex: "FF6B35").opacity(0.2))
                                            .cornerRadius(2)
                                    }

                                    if outcome == .boneContact && isActive {
                                        Text("BLOCKED")
                                            .font(.system(size: 6, weight: .black))
                                            .foregroundColor(.red)
                                            .padding(.horizontal, 3)
                                            .padding(.vertical, 1)
                                            .background(Color.red.opacity(0.2))
                                            .cornerRadius(2)
                                    }
                                }
                                .frame(height: layerHeight, alignment: .center)
                            }
                        }
                    }
                }
                .frame(height: 160)
            }

            if isComplete { resultMessage }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(borderColor, lineWidth: 0.5)
        )
        .animation(.easeInOut(duration: 0.2), value: currentLayerIndex)
        .animation(.easeInOut(duration: 0.3), value: isComplete)
    }
    
    var accessibilityDescription: String {
        guard isComplete else {
            return "Needle at \(needleLayers[currentLayerIndex].name)"
        }
        switch outcome {
        case .perfect:     return "CSF collected. Perfect insertion."
        case .traumatic:   return "Traumatic tap. Blood-tinged fluid detected."
        case .boneContact: return "Bone contact. Reposition required."
        case .missed:      return "Missed target. Realign marker before inserting."
        case .none:        return ""
        }
    }
    
    var borderColor: Color {
        guard isComplete else { return Color.white.opacity(0.08) }
        switch outcome {
        case .perfect:     return Color(hex: "64D2FF").opacity(0.5)
        case .traumatic:   return Color(hex: "FF9F0A").opacity(0.5)
        case .boneContact: return Color.red.opacity(0.5)
        case .missed:      return Color(hex: "8E8E93").opacity(0.3)
        case .none:        return Color.white.opacity(0.08)
        }
    }

    @ViewBuilder
    var statusBadge: some View {
        switch outcome {
        case .perfect:
            Text("CSF COLLECTED")
                .font(.system(size: 8, weight: .black))
                .foregroundColor(Color(hex: "64D2FF"))
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(Color(hex: "64D2FF").opacity(0.15))
                .cornerRadius(4)
        case .traumatic:
            Text("TRAUMATIC TAP")
                .font(.system(size: 8, weight: .black))
                .foregroundColor(Color(hex: "FF9F0A"))
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(Color(hex: "FF9F0A").opacity(0.15))
                .cornerRadius(4)
        case .boneContact:
            Text("BONE CONTACT")
                .font(.system(size: 8, weight: .black))
                .foregroundColor(.red)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(Color.red.opacity(0.15))
                .cornerRadius(4)
        case .missed:
            Text("MISSED TARGET")
                .font(.system(size: 8, weight: .black))
                .foregroundColor(Color(hex: "8E8E93"))
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(Color(hex: "8E8E93").opacity(0.15))
                .cornerRadius(4)
        case .none:
            EmptyView()
        }
    }

    @ViewBuilder
    var resultMessage: some View {
        let (msg, color): (String, Color) = {
            switch outcome {
            case .perfect:
                return ("Perfect insertion. Subarachnoid space accessed successfully.", Color(hex: "64D2FF"))
            case .traumatic:
                return ("Traumatic tap detected. Blood-tinged fluid suggests venous plexus injury.", Color(hex: "FF9F0A"))
            case .boneContact:
                return ("Contact with Vertebral Lamina. Reposition needle for safe entry.", Color.red)
            case .missed:
                return ("Needle missed the target zone entirely. Align the marker with the L3/L4 interspace before inserting.", Color(hex: "8E8E93"))
            case .none:
                return ("", .white)
            }
        }()

        if !msg.isEmpty {
            Text(msg)
                .font(.system(size: 10))
                .foregroundColor(color.opacity(0.85))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
    }

    func filledRatio(layerIndex: Int, totalProgress: CGFloat) -> CGFloat {
        var accumulated: CGFloat = 0
        for i in 0..<layerIndex { accumulated += needleLayers[i].proportion }
        let layerStart = accumulated
        let layerEnd = accumulated + needleLayers[layerIndex].proportion
        if totalProgress <= layerStart { return 0 }
        if totalProgress >= layerEnd { return 1 }
        return (totalProgress - layerStart) / needleLayers[layerIndex].proportion
    }
}
