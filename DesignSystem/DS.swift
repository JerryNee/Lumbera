//
//  DS.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit

// MARK: - 设计系统常量
public enum DS {
    public static let bg = Color(hex: "0A0A0A")
    public static let sidebar = Color(hex: "1C1C1E")
    public static let accent = Color(hex: "007AFF")
    public static let safe = Color(hex: "30D158")
    public static let textPrimary = Color.white
    public static let textSecondary = Color(hex: "8E8E93")
    public static let cardBg = Color.white.opacity(0.06)
    public static let border = Color.white.opacity(0.1)
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8) & 0xFF) / 255
        let b = Double(int & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
