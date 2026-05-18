//
//  Illustrations.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/22/26.
//

import SwiftUI

// MARK: - THE WHY 插图：CSF诊断窗口
struct WhyIllustration: View {
    @State private var pulse = false
    
    var body: some View {
        ZStack {
            // 同心圆脉冲
            ForEach(0..<3) { i in
                Circle()
                    .stroke(Color(hex: "007AFF").opacity(0.15 - Double(i) * 0.04), lineWidth: 1)
                    .frame(width: CGFloat(80 + i * 40), height: CGFloat(80 + i * 40))
                    .scaleEffect(pulse ? 1.1 : 1.0)
                    .animation(
                        .easeInOut(duration: 2).repeatForever().delay(Double(i) * 0.3),
                        value: pulse
                    )
            }
            
            // 中心液滴
            ZStack {
                Circle()
                    .fill(Color(hex: "007AFF").opacity(0.2))
                    .frame(width: 64, height: 64)
                Circle()
                    .fill(Color(hex: "007AFF").opacity(0.3))
                    .frame(width: 44, height: 44)
                Image(systemName: "drop.fill")
                    .font(.system(size: 22))
                    .foregroundColor(Color(hex: "007AFF"))
            }
            
            // 环绕图标
            let icons = [
                ("waveform.path.ecg", 0.0),
                ("brain.head.profile", 72.0),
                ("cross.fill", 144.0),
                ("chart.line.uptrend.xyaxis", 216.0),
                ("pills.fill", 288.0),
            ]
            ForEach(icons, id: \.0) { icon, angle in
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 28, height: 28)
                    Image(systemName: icon)
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "007AFF").opacity(0.7))
                }
                .offset(
                    x: cos((angle - 90) * .pi / 180) * 58,
                    y: sin((angle - 90) * .pi / 180) * 58
                )
            }
        }
        .onAppear { pulse = true }
    }
}

// MARK: - THE WHERE 插图：脊柱安全区
struct WhereIllustration: View {
    @State private var highlight = false

    // (名称, 是否是椎骨, 是否高亮椎骨, 是否是目标间隙)
    let spine: [(String, Bool, Bool, Bool)] = [
        ("T12", true, false, false),
        ("",    false, false, false), // T12-L1 间隙
        ("L1",  true, false, false),
        ("",    false, false, false), // L1-L2 间隙
        ("L2",  true, false, false),
        ("",    false, false, false), // L2-L3 间隙（脊髓终止处）
        ("L3",  true, false, false),
        ("",    false, false, true),  // L3-L4 间隙 ← 目标
        ("L4",  true, false, false),
        ("",    false, false, true),  // L4-L5 间隙 ← 目标
        ("L5",  true, false, false),
        ("",    false, false, false), // L5-S1 间隙
        ("S1",  true, false, false),
    ]

    var body: some View {
        HStack(spacing: 10) {
            // 脊柱图
            VStack(spacing: 0) {
                ForEach(Array(spine.enumerated()), id: \.offset) { i, item in
                    let (label, isVertebra, _, isTargetGap) = item

                    if isVertebra {
                        // 椎骨块
                        let isLumbar = label.hasPrefix("L")
                        ZStack {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white.opacity(isLumbar ? 0.14 : 0.08))
                                .frame(width: isLumbar ? 44 : 36, height: 14)
                            RoundedRectangle(cornerRadius: 3)
                                .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                                .frame(width: isLumbar ? 44 : 36, height: 14)
                        }
                    } else {
                        // 间隙
                        ZStack {
                            Rectangle()
                                .fill(isTargetGap
                                    ? Color(hex: "30D158").opacity(highlight ? 0.35 : 0.2)
                                    : Color.clear)
                                .frame(width: 44, height: 6)
                            if isTargetGap {
                                Rectangle()
                                    .stroke(Color(hex: "30D158").opacity(0.5), lineWidth: 0.5)
                                    .frame(width: 44, height: 6)
                            }
                        }
                    }
                }
            }

            // 标注
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(spine.enumerated()), id: \.offset) { i, item in
                    let (label, isVertebra, _, isTargetGap) = item

                    if isVertebra {
                        Text(label)
                            .font(.system(size: label.hasPrefix("L") ? 9 : 8,
                                          weight: .medium, design: .monospaced))
                            .foregroundColor(Color.white.opacity(label.hasPrefix("L") ? 0.6 : 0.3))
                            .frame(height: 14, alignment: .center)
                    } else {
                        // 间隙标注
                        HStack(spacing: 4) {
                            if isTargetGap {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundColor(Color(hex: "30D158"))
                                Text("safe zone")
                                    .font(.system(size: 7, weight: .semibold))
                                    .foregroundColor(Color(hex: "30D158"))
                            } else if i == 5 {
                                // L2-L3 间隙，脊髓终止
                                HStack(spacing: 3) {
                                    Rectangle()
                                        .fill(Color.red.opacity(0.6))
                                        .frame(width: 12, height: 1)
                                    Text("cord ends")
                                        .font(.system(size: 7))
                                        .foregroundColor(.red.opacity(0.7))
                                }
                            }
                        }
                        .frame(height: 6, alignment: .center)
                    }
                }
            }
            .padding(.leading, 4)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever()) {
                highlight = true
            }
        }
    }
}

struct LevelLabel: View {
    let text: String
    let color: Color
    let size: CGFloat
    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .medium, design: .monospaced))
            .foregroundColor(color)
    }
}

// MARK: - THE HOW 插图：针穿层次
struct HowIllustration: View {
    @State private var needleProgress: CGFloat = 0
    
    let layers: [(String, Color, CGFloat)] = [
        ("Skin", Color(hex: "D4A57A"), 12),
        ("Fat", Color(hex: "F0C87A").opacity(0.6), 10),
        ("Supraspinous Lig.", Color(hex: "8E6B4A"), 10),
        ("Interspinous Lig.", Color(hex: "7A5C3A"), 10),
        ("Ligamentum Flavum", Color(hex: "C8B400"), 14),
        ("Epidural Space", Color.white.opacity(0.06), 8),
        ("Dura Mater", Color(hex: "9A7A6A"), 8),
        ("Subarachnoid", Color(hex: "64D2FF").opacity(0.3), 16),
    ]
    
    var body: some View {
        HStack(spacing: 10) {
            // 层次图
            ZStack(alignment: .top) {
                VStack(spacing: 1) {
                    ForEach(Array(layers.enumerated()), id: \.offset) { i, layer in
                        ZStack {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(layer.1)
                                .frame(width: 70, height: layer.2)
                            
                            // Ligamentum Flavum 特殊标记
                            if i == 4 {
                                RoundedRectangle(cornerRadius: 2)
                                    .stroke(Color(hex: "C8B400"), lineWidth: 1)
                                    .frame(width: 70, height: layer.2)
                            }
                            // CSF 层闪烁
                            if i == 7 {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color(hex: "64D2FF").opacity(0.2))
                                    .frame(width: 70, height: layer.2)
                            }
                        }
                    }
                }
                
                // 针
                let totalHeight = layers.reduce(0) { $0 + $1.2 } + CGFloat(layers.count - 1)
                Rectangle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 2, height: totalHeight * needleProgress)
                    .offset(x: 10)
                    .animation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true), value: needleProgress)
                
                // 针尖
                Triangle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 6, height: 5)
                    .offset(x: 10, y: totalHeight * needleProgress - 2)
                    .animation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true), value: needleProgress)
            }
            
            // 标注
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(layers.enumerated()), id: \.offset) { i, layer in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(layer.1)
                            .frame(width: 5, height: 5)
                        Text(layer.0)
                            .font(.system(size: 7))
                            .foregroundColor(i == 4
                                ? Color(hex: "C8B400")
                                : i == 7
                                    ? Color(hex: "64D2FF")
                                    : Color.white.opacity(0.5))
                    }
                    .frame(height: layer.2 + 1)
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                needleProgress = 1.0
            }
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - THE GOAL 插图：CSF试管
struct GoalIllustration: View {
    @State private var drip = false
    
    let tubes: [(String, Color, String)] = [
        ("Normal", Color(hex: "64D2FF").opacity(0.3), "Crystal clear"),
        ("Infected", Color.white.opacity(0.5), "Cloudy/Turbid"),
        ("Hemorrhage", Color(hex: "FFD60A").opacity(0.7), "Xanthochromic"),
        ("Acute Bleed", Color.red.opacity(0.6), "Bloody"),
    ]
    
    var body: some View {
        HStack(spacing: 10) {
            ForEach(tubes, id: \.0) { tube in
                VStack(spacing: 6) {
                    // 试管
                    ZStack(alignment: .bottom) {
                        // 试管外形
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                            .frame(width: 22, height: 70)
                        
                        // 液体
                        RoundedRectangle(cornerRadius: 3)
                            .fill(tube.1)
                            .frame(width: 18, height: 52)
                        
                        // 液面高光
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white.opacity(0.15))
                            .frame(width: 6, height: 40)
                            .offset(x: -5, y: -6)
                        
                        // 试管顶部封口
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white.opacity(0.15))
                            .frame(width: 22, height: 6)
                            .offset(y: 38)
                    }
                    .frame(width: 22, height: 70)
                    
                    // 标注
                    Text(tube.0)
                        .font(.system(size: 7, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                    Text(tube.2)
                        .font(.system(size: 6))
                        .foregroundColor(Color(hex: "8E8E93"))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: 40)
                }
            }
        }
    }
}
