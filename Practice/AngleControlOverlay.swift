import SwiftUI
import Foundation

struct AngleControlOverlay: View {
    @Binding var cephaladAngle: Double    // -30...+30
    @Binding var verticalAngle: Double    // -15...+15
    let idealCephaladAngle: Double
    let cephaladTolerance: Double
    let verticalTolerance: Double
    var showIdealZone: Bool = false
    let onConfirm: () -> Void

    private var cephaladDev: Double { abs(cephaladAngle - idealCephaladAngle) }
    private var verticalDev: Double { abs(verticalAngle) }
    private var cephaladColor: Color {
        guard showIdealZone else { return .white }
        if cephaladDev <= cephaladTolerance { return Color(hex: "30D158") }
        if cephaladDev <= cephaladTolerance * 2 { return Color(hex: "FFD60A") }
        return Color(hex: "FF453A")
    }
    private var verticalColor: Color {
        guard showIdealZone else { return .white }
        if verticalDev <= verticalTolerance { return Color(hex: "30D158") }
        if verticalDev <= verticalTolerance * 2 { return Color(hex: "FFD60A") }
        return Color(hex: "FF453A")
    }

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "angle")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "007AFF"))
                    Text("SET INSERTION ANGLE")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(DS.textSecondary)
                        .tracking(1.5)
                }

                HStack(alignment: .top, spacing: 16) {
                    // ==========================================
                    // LEFT: Cephalad Angle — Lateral Decubitus
                    // ==========================================
                    // Spine is HORIZONTAL (patient lying on side).
                    // ← Feet on left, Head → on right.
                    // Skin/back at TOP, needle extends downward into body.
                    // 0° = straight down (perpendicular to spine).
                    // +15° = tip tilts RIGHT toward Head.
                    VStack(spacing: 6) {
                        Text("CEPHALAD ANGLE")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(DS.textSecondary)
                            .tracking(1)

                        ZStack {
                            // Body interior (below skin)
                            VStack(spacing: 0) {
                                Color.clear.frame(height: 22)
                                Rectangle()
                                    .fill(Color(hex: "D4A57A").opacity(0.05))
                            }

                            // Skin/back surface (horizontal line at top)
                            VStack {
                                Rectangle()
                                    .fill(Color(hex: "D4A57A").opacity(0.4))
                                    .frame(height: 2)
                                    .padding(.top, 18)
                                Spacer()
                            }

                            // ← Feet / Head → labels
                            HStack {
                                Text("← Feet")
                                    .font(.system(size: 7, weight: .semibold))
                                    .foregroundColor(DS.textSecondary.opacity(0.5))
                                Spacer()
                                Text("Head →")
                                    .font(.system(size: 7, weight: .semibold))
                                    .foregroundColor(DS.textSecondary.opacity(0.5))
                            }
                            .padding(.horizontal, 4)

                            // Reference line (0° = straight down = perpendicular)
                            CephaladNeedleLine(angle: 0)
                                .stroke(Color.white.opacity(0.1),
                                        style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                .frame(width: 160, height: 90)

                            // Ideal arc (green zone, only shown when AI reveals it)
                            if showIdealZone {
                                CephaladArc(
                                    startAngle: idealCephaladAngle - cephaladTolerance,
                                    endAngle: idealCephaladAngle + cephaladTolerance
                                )
                                .stroke(Color(hex: "30D158").opacity(0.35), lineWidth: 10)
                                .frame(width: 160, height: 90)
                                .transition(.opacity)
                            }

                            // Needle
                            CephaladNeedleLine(angle: cephaladAngle)
                                .stroke(cephaladColor, lineWidth: 2.5)
                                .frame(width: 160, height: 90)
                                .shadow(color: cephaladColor.opacity(0.4), radius: 3)

                            // Entry dot (at top — skin/back surface)
                            VStack {
                                Circle()
                                    .fill(cephaladColor)
                                    .frame(width: 6, height: 6)
                                    .padding(.top, 16)
                                Spacer()
                            }
                        }
                        .frame(width: 170, height: 100)
                        .clipShape(RoundedRectangle(cornerRadius: 6))

                        // Readout
                        HStack(spacing: 4) {
                            Text("\(Int(abs(cephaladAngle)))°")
                                .font(.system(size: 20, weight: .bold, design: .monospaced))
                                .foregroundColor(cephaladColor)
                            Text(cephaladAngle > 0.5 ? "cephalad" :
                                 cephaladAngle < -0.5 ? "caudad" : "perp.")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(cephaladColor.opacity(0.8))
                        }

                        Slider(value: $cephaladAngle, in: -30...30, step: 1)
                            .tint(cephaladColor)
                            .frame(width: 160)

                        HStack {
                            Text("← feet")
                            Spacer()
                            Text("head →")
                        }
                        .font(.system(size: 7, design: .monospaced))
                        .foregroundColor(DS.textSecondary)
                        .frame(width: 160)
                    }

                    // ==========================================
                    // RIGHT: Vertical Angle — Level with Bed
                    // ==========================================
                    // Skin on LEFT, needle extends rightward into body.
                    // 0° = horizontal (level with bed).
                    // Positive = tip tilts UP toward ceiling.
                    // Negative = tip tilts DOWN toward floor.
                    VStack(spacing: 6) {
                        Text("LEVEL WITH BED")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(DS.textSecondary)
                            .tracking(1)

                        ZStack {
                            // Body interior (right side)
                            HStack(spacing: 0) {
                                Color.clear.frame(width: 22)
                                Rectangle()
                                    .fill(Color(hex: "D4A57A").opacity(0.05))
                            }

                            // Skin surface (vertical line on left)
                            HStack {
                                Rectangle()
                                    .fill(Color(hex: "D4A57A").opacity(0.4))
                                    .frame(width: 2)
                                    .padding(.leading, 18)
                                Spacer()
                            }

                            // Ceiling ↑ / Floor ↓ labels
                            VStack {
                                Text("Ceiling ↑")
                                    .font(.system(size: 7, weight: .semibold))
                                    .foregroundColor(DS.textSecondary.opacity(0.5))
                                Spacer()
                                Text("Floor ↓")
                                    .font(.system(size: 7, weight: .semibold))
                                    .foregroundColor(DS.textSecondary.opacity(0.5))
                            }
                            .padding(.vertical, 4)

                            // Reference (0° = horizontal = level with bed)
                            VerticalNeedleLine(angle: 0)
                                .stroke(Color.white.opacity(0.1),
                                        style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                .frame(width: 110, height: 100)

                            // Ideal arc (centered at 0°, only shown when AI reveals it)
                            if showIdealZone {
                                VerticalArc(
                                    startAngle: -verticalTolerance,
                                    endAngle: verticalTolerance
                                )
                                .stroke(Color(hex: "30D158").opacity(0.35), lineWidth: 10)
                                .frame(width: 110, height: 100)
                                .transition(.opacity)
                            }

                            // Needle
                            VerticalNeedleLine(angle: verticalAngle)
                                .stroke(verticalColor, lineWidth: 2.5)
                                .frame(width: 110, height: 100)
                                .shadow(color: verticalColor.opacity(0.4), radius: 3)

                            // Entry dot (left — skin surface)
                            HStack {
                                Circle()
                                    .fill(verticalColor)
                                    .frame(width: 6, height: 6)
                                    .padding(.leading, 16)
                                Spacer()
                            }
                        }
                        .frame(width: 120, height: 110)
                        .clipShape(RoundedRectangle(cornerRadius: 6))

                        // Readout
                        HStack(spacing: 4) {
                            Text("\(Int(abs(verticalAngle)))°")
                                .font(.system(size: 20, weight: .bold, design: .monospaced))
                                .foregroundColor(verticalColor)
                            Text(verticalAngle > 0.5 ? "↑" :
                                 verticalAngle < -0.5 ? "↓" : "✓")
                                .font(.system(size: 12))
                                .foregroundColor(verticalColor)
                        }

                        Slider(value: $verticalAngle, in: -15...15, step: 1)
                            .tint(verticalColor)
                            .frame(width: 120)

                        HStack {
                            Text("floor")
                            Spacer()
                            Text("ceiling")
                        }
                        .font(.system(size: 7, design: .monospaced))
                        .foregroundColor(DS.textSecondary)
                        .frame(width: 120)
                    }
                }

                Button(action: onConfirm) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Confirm Angle")
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Color(hex: "007AFF"))
                    .cornerRadius(14)
                    .shadow(color: Color(hex: "007AFF").opacity(0.4), radius: 12)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
            )
            .padding(.horizontal, 40)
            .padding(.bottom, 30)
        }
    }
}

// MARK: - Cephalad Needle (lateral decubitus, skin on top)
//
// Pivot at TOP CENTER (skin/back surface). Needle extends downward into body.
//   0° = straight down (perpendicular to horizontal spine)
//  +15° = tip tilts RIGHT toward Head
//
//  Visual at +15°:
//  ← Feet    Head →
//    ══════•══════  ← skin/back (top)
//          |\
//          | \
//          |  \  ← +15° cephalad
//
struct CephaladNeedleLine: Shape {
    let angle: Double
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let pivot = CGPoint(x: rect.midX, y: rect.minY + 2)
        let length = rect.height * 0.8
        let rad = CGFloat(angle * .pi / 180.0)
        path.move(to: pivot)
        path.addLine(to: CGPoint(
            x: pivot.x + length * CoreGraphics.sin(rad),
            y: pivot.y + length * CoreGraphics.cos(rad)
        ))
        return path
    }
}

struct CephaladArc: Shape {
    let startAngle: Double
    let endAngle: Double
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let pivot = CGPoint(x: rect.midX, y: rect.minY + 2)
        let radius: CGFloat = 30
        // 0° medical = straight down = 90° screen
        // +α medical = tip tilts right = 90° - α screen
        let start = Angle(degrees: 90 - startAngle)
        let end = Angle(degrees: 90 - endAngle)
        path.addArc(center: pivot, radius: radius,
                     startAngle: start, endAngle: end,
                     clockwise: startAngle < endAngle)
        return path
    }
}

// MARK: - Vertical Needle (skin on left, vertical orientation)
//
// Pivot at LEFT CENTER (skin surface). Needle extends rightward into body.
//   0° = horizontal (level with bed)
//  +angle = tip tilts UP toward Ceiling
//  -angle = tip tilts DOWN toward Floor
//
struct VerticalNeedleLine: Shape {
    let angle: Double
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let pivot = CGPoint(x: rect.minX + 2, y: rect.midY)
        let length = rect.width * 0.75
        let rad = CGFloat(angle * .pi / 180.0)
        path.move(to: pivot)
        path.addLine(to: CGPoint(
            x: pivot.x + length * CoreGraphics.cos(rad),
            y: pivot.y - length * CoreGraphics.sin(rad)
        ))
        return path
    }
}

struct VerticalArc: Shape {
    let startAngle: Double
    let endAngle: Double
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let pivot = CGPoint(x: rect.minX + 2, y: rect.midY)
        let radius: CGFloat = 25
        // 0° medical = horizontal right = 0° screen
        // +α medical = tip goes up = -α screen
        let start = Angle(degrees: -startAngle)
        let end = Angle(degrees: -endAngle)
        path.addArc(center: pivot, radius: radius,
                     startAngle: start, endAngle: end,
                     clockwise: startAngle < endAngle)
        return path
    }
}
