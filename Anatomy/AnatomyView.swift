import SwiftUI
import SceneKit

import SwiftUI
import SceneKit

// MARK: - AnatomyView
struct AnatomyView: View {
    @Binding var activeSection: AppSection
    @StateObject private var viewerRef = VertebraViewerCoordinatorHolder()
    @State private var showSkin = false

    var body: some View {
        ZStack {
            AppBackgroundView(overlayOpacity: 0)

            VertebraViewer(holder: viewerRef, showSkin: $showSkin)
                .ignoresSafeArea()

            VStack {
                // 顶部导航栏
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
                    .accessibilityLabel("Go back to Home")
                    .buttonStyle(PlainButtonStyle())

                    Spacer()

                    VStack(spacing: 2) {
                        Text("Spinal Anatomy")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                        Text("L3 / L4 Vertebrae")
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "8E8E93"))
                    }

                    Spacer()

                    Button(action: {
                        showSkin.toggle()
                        viewerRef.coordinator?.triggerSkinTransition(showSkin)
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: showSkin ? "eye.slash.fill" : "eye.fill")
                                .font(.system(size: 13))
                            Text(showSkin ? "Hide Skin" : "Show Skin")
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(showSkin ? Color(hex: "8E8E93") : .white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            showSkin
                                ? Color.white.opacity(0.08)
                                : Color(hex: "007AFF").opacity(0.85)
                        )
                        .cornerRadius(20)
                    }
                    .accessibilityLabel(showSkin ? "Hide skin layer" : "Show skin layer")
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.top, 52)
                .padding(.horizontal, 24)

                Spacer()

                // 底部信息栏
                HStack(spacing: 12) {
                    HStack(spacing: 20) {
                        AnatomyHintBadge(icon: "hand.point.up.fill", text: "Rotate")
                        AnatomyHintBadge(icon: "arrow.up.and.down.and.arrow.left.and.right", text: "Two-finger spin")
                        AnatomyHintBadge(icon: "magnifyingglass", text: "Pinch to zoom")
                    }
                    .accessibilityHidden(true)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .cornerRadius(16)

                    Spacer()

                    HStack(spacing: 16) {
                        AnatomyLegendItem(
                            color: Color(red: 0, green: 0.48, blue: 1),
                            label: "L3"
                        )
                        AnatomyLegendItem(
                            color: Color(red: 0.18, green: 0.82, blue: 0.34),
                            label: "L4"
                        )
                        AnatomyLegendItem(
                            color: Color(red: 1, green: 0.8, blue: 0),
                            label: "L3/L4 Entry Point"
                        )
                    }
                    .accessibilityHidden(true)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .cornerRadius(16)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 36)
                .animation(.easeInOut(duration: 0.3), value: showSkin)
            }
            .zIndex(999)
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - 操作提示徽章
struct AnatomyHintBadge: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "8E8E93"))
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "8E8E93"))
        }
    }
}

// MARK: - 图例
struct AnatomyLegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
                .shadow(color: color.opacity(0.6), radius: 4)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.85))
        }
    }
}
