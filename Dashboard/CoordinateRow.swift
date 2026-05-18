//
//  CoordinateRow.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit

// MARK: - 坐标行
struct CoordinateRow: View {
    let label: String
    let x: Float
    let y: Float
    let color: Color

    var body: some View {
        HStack {
            Text(label)
                .font(.caption2)
                .foregroundColor(Color(hex: "8E8E93"))
                .frame(width: 44, alignment: .leading)
            Spacer()
            Text("(\(String(format: "%.3f", x)), \(String(format: "%.3f", y)))")
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label) coordinates: \(String(format: "%.3f", x)), \(String(format: "%.3f", y))")
    }
}
