//
//  StepCard.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit

// MARK: - 步骤卡片
struct StepCard: View {
    let number: String
    let title: String
    let description: String
    let isActive: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(number)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(Color(hex: "007AFF"))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color(hex: "007AFF").opacity(0.15))
                    .cornerRadius(4)
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
            }
            Text(description)
                .font(.caption2)
                .foregroundColor(Color(hex: "8E8E93"))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(number): \(title). \(description)")
        .padding(10)
        .background(Color.white.opacity(isActive ? 0.06 : 0.02))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(
                    isActive ? Color(hex: "007AFF").opacity(0.3) : Color.white.opacity(0.06),
                    lineWidth: 0.5
                )
        )
    }
}
