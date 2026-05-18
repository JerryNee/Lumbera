//
//  AppBackground.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/20/26.
//

import SwiftUI
import UIKit

// MARK: - 统一背景图（用于 SceneKit scene.background.contents）
extension UIImage {
    static func unifiedSceneBackground() -> UIImage {
        let size = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cgCtx = ctx.cgContext
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            // 底色纯黑
            cgCtx.setFillColor(UIColor.black.cgColor)
            cgCtx.fill(CGRect(origin: .zero, size: size))

            // 中心径向渐变：#1A2B48 → 黑
            let cx = size.width * 0.5
            let cy = size.height * 0.48
            let colors = [
                UIColor(red: 0.10, green: 0.17, blue: 0.28, alpha: 1).cgColor, // #1A2B48
                UIColor.black.cgColor,
            ] as CFArray
            if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0, 1]) {
                cgCtx.drawRadialGradient(
                    gradient,
                    startCenter: CGPoint(x: cx, y: cy),
                    startRadius: 0,
                    endCenter: CGPoint(x: cx, y: cy),
                    endRadius: size.width * 0.6,
                    options: []
                )
            }
        }
    }
}

// MARK: - 统一背景 SwiftUI View（用于 Home 等纯 SwiftUI 页面）
struct AppBackgroundView: View {
    var overlayOpacity: Double = 0  // Home 传 0.3，其他传 0

    var body: some View {
        ZStack {
            Color.black

            RadialGradient(
                colors: [
                    Color(hex: "1A2B48"),
                    Color.black
                ],
                center: .center,
                startRadius: 0,
                endRadius: 420
            )

            if overlayOpacity > 0 {
                Color.black.opacity(overlayOpacity)
            }
        }
        .ignoresSafeArea()
    }
}
