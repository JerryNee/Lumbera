//
//  WaveFormChart.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit


// MARK: - 波形图
struct WaveformChart: View {
    let data: [Double]
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.3)
                    .cornerRadius(8)
                
                // 安全区（绿）
                VStack {
                    Spacer()
                    Rectangle()
                        .fill(Color(hex: "30D158").opacity(0.12))
                        .frame(height: geo.size.height * (5.0/30.0))
                }
                
                // 危险区（红）
                VStack {
                    Rectangle()
                        .fill(Color.red.opacity(0.1))
                        .frame(height: geo.size.height * (15.0/30.0))
                    Spacer()
                }
                
                // 波形
                Path { path in
                    guard data.count > 1 else { return }
                    let stepX = geo.size.width / CGFloat(data.count - 1)
                    for (i, value) in data.enumerated() {
                        let x = CGFloat(i) * stepX
                        let y = geo.size.height * (1 - CGFloat(value))
                        if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                        else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(
                    Color(hex: "007AFF"),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                )
                
                // 标签
                VStack {
                    HStack {
                        Text("DANGER")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.red.opacity(0.5))
                        Spacer()
                    }
                    Spacer()
                    HStack {
                        Text("SAFE")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(Color(hex: "30D158").opacity(0.5))
                        Spacer()
                    }
                }
                .padding(5)
            }
        }
        .accessibilityHidden(true)
    }
}
