//
//  VertebraViewer.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

//
//  VertebraViewer.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit

class VertebraViewerCoordinatorHolder: ObservableObject {
    var coordinator: VertebraViewer.VertebraCoordinator?
}

// MARK: - 椎骨 3D 视图
struct VertebraViewer: UIViewRepresentable {
    var holder: VertebraViewerCoordinatorHolder
    @Binding var showSkin: Bool

    func makeUIView(context: Context) -> SCNView {
        holder.coordinator = context.coordinator

        let scnView = SCNView(frame: .zero)
        let scene = SCNScene()
        scnView.scene = scene
        scnView.autoenablesDefaultLighting = false  // 关闭自动灯光，手动控制
        scnView.allowsCameraControl = false

        // MARK: 背景：深蓝径向渐变
        scene.background.contents = UIImage.unifiedSceneBackground()

        guard let vertebraURL = Bundle.main.url(forResource: "vertebra", withExtension: "usdz"),
              let vertebraScene = try? SCNScene(url: vertebraURL, options: nil) else {
            print("❌ 无法加载 vertebra.usdz")
            return scnView
        }

        let rotationNode = SCNNode()
        scene.rootNode.addChildNode(rotationNode)
        context.coordinator.containerNode = rotationNode
        context.coordinator.scnView = scnView

        // 标注节点
        let labelsNode = SCNNode()
        labelsNode.scale = SCNVector3(1.5, 1.5, 1.5)
        rotationNode.addChildNode(labelsNode)
        context.coordinator.labelsNode = labelsNode

        let l3Dot = makeLabelDot(color: UIColor(red: 0.18, green: 0.82, blue: 0.34, alpha: 1))
        l3Dot.position = SCNVector3(0.04, 0.035, 0.015)
        labelsNode.addChildNode(l3Dot)

        let l4Dot = makeLabelDot(color: UIColor(red: 0, green: 0.48, blue: 1, alpha: 1))
        l4Dot.position = SCNVector3(0.05, 0, 0.02)
        labelsNode.addChildNode(l4Dot)

        let gapDot = makeLabelDot(color: UIColor(red: 1, green: 0.8, blue: 0, alpha: 1))
        gapDot.position = SCNVector3(0.02, 0.01, 0.005)
        labelsNode.addChildNode(gapDot)

        let modelNode = SCNNode()
        for child in vertebraScene.rootNode.childNodes {
            modelNode.addChildNode(child)
        }
        rotationNode.addChildNode(modelNode)
        context.coordinator.modelNode = modelNode

        // MARK: 象牙色哑光材质
        modelNode.enumerateChildNodes { node, _ in
            guard let geometry = node.geometry else { return }
            for i in 0..<geometry.materials.count {
                let mat = SCNMaterial()
                // 象牙色：米白偏暖
                mat.diffuse.contents = UIColor(red: 0.92, green: 0.88, blue: 0.78, alpha: 1)
                // 轻微金属感
                mat.metalness.contents = NSNumber(value: 0.05)
                // 哑光：粗糙度高
                mat.roughness.contents = NSNumber(value: 0.75)
                mat.lightingModel = .physicallyBased
                mat.isDoubleSided = false
                geometry.replaceMaterial(at: i, with: mat)
            }
        }

        let knownCenterX: Float = 0.0
        let knownCenterY: Float = 0.0676
        let knownCenterZ: Float = 0.0
        let knownSize: Float = 0.135

        modelNode.pivot = SCNMatrix4MakeTranslation(knownCenterX, knownCenterY, knownCenterZ)

        let scaleRatio: Float = 1.5
        modelNode.scale = SCNVector3(scaleRatio, scaleRatio, scaleRatio)
        let displaySize = knownSize * scaleRatio

        let initRotY = simd_quatf(angle: Float.pi, axis: SIMD3<Float>(0, 1, 0))
        let initRotZ = simd_quatf(angle: Float.pi, axis: SIMD3<Float>(0, 0, 1))
        let initRot = initRotZ * initRotY
        rotationNode.simdOrientation = initRot
        context.coordinator.accumulatedRotation = initRot

        // MARK: 底部阴影平面
        let shadowPlane = SCNFloor()
        shadowPlane.reflectivity = 0
        let shadowMat = SCNMaterial()
        shadowMat.diffuse.contents = UIColor.clear
        shadowMat.writesToDepthBuffer = false
        shadowPlane.materials = [shadowMat]
        let shadowNode = SCNNode(geometry: shadowPlane)
        shadowNode.position = SCNVector3(0, -displaySize * 0.7, 0)
        shadowNode.castsShadow = false
        scene.rootNode.addChildNode(shadowNode)

        // MARK: 灯光设置

        // 1. 主光：正面偏上，暖白色
        let mainLight = SCNLight()
        mainLight.type = .directional
        mainLight.color = UIColor(white: 1.0, alpha: 1)
        mainLight.intensity = 800
        mainLight.castsShadow = true
        mainLight.shadowMode = .deferred
        mainLight.shadowColor = UIColor.black.withAlphaComponent(0.4)
        mainLight.shadowRadius = 8
        let mainLightNode = SCNNode()
        mainLightNode.light = mainLight
        mainLightNode.eulerAngles = SCNVector3(-Float.pi / 5, Float.pi / 8, 0)
        scene.rootNode.addChildNode(mainLightNode)

        // 2. 边缘光（Rim Light）：侧后方，冷蓝色
        let rimLight = SCNLight()
        rimLight.type = .directional
        rimLight.color = UIColor(red: 0.4, green: 0.6, blue: 1.0, alpha: 1)
        rimLight.intensity = 600
        rimLight.castsShadow = false
        let rimLightNode = SCNNode()
        rimLightNode.light = rimLight
        rimLightNode.eulerAngles = SCNVector3(Float.pi / 6, -Float.pi * 0.75, 0)
        scene.rootNode.addChildNode(rimLightNode)

        // 3. 补光：底部反射，极弱暖色
        let fillLight = SCNLight()
        fillLight.type = .directional
        fillLight.color = UIColor(red: 0.8, green: 0.75, blue: 0.6, alpha: 1)
        fillLight.intensity = 200
        fillLight.castsShadow = false
        let fillLightNode = SCNNode()
        fillLightNode.light = fillLight
        fillLightNode.eulerAngles = SCNVector3(Float.pi / 3, 0, 0)
        scene.rootNode.addChildNode(fillLightNode)

        // 4. 环境光：极弱，保证暗面不全黑
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.color = UIColor(red: 0.08, green: 0.1, blue: 0.18, alpha: 1)
        ambientLight.intensity = 300
        let ambientNode = SCNNode()
        ambientNode.light = ambientLight
        scene.rootNode.addChildNode(ambientNode)

        // MARK: manikin
        if let manikinURL = Bundle.main.url(forResource: "manikin", withExtension: "usdz"),
           let manikinScene = try? SCNScene(url: manikinURL, options: nil) {

            let skinOffsetNode = SCNNode()
            let skinNode = SCNNode()
            skinNode.addChildNode(skinOffsetNode)

            for child in manikinScene.rootNode.childNodes {
                skinOffsetNode.addChildNode(child)
            }

            let (mMin, mMax) = skinOffsetNode.boundingBox
            let mCenter = SCNVector3(
                (mMin.x + mMax.x) / 2,
                (mMin.y + mMax.y) / 2,
                (mMin.z + mMax.z) / 2
            )
            let mSize = max(mMax.x - mMin.x, max(mMax.y - mMin.y, mMax.z - mMin.z))

            skinOffsetNode.position = SCNVector3(-mCenter.x, -mCenter.y, -mCenter.z)

            let manikinScale = displaySize / mSize
            skinNode.scale = SCNVector3(manikinScale, manikinScale, manikinScale)
            skinNode.eulerAngles = SCNVector3(
                -Float.pi/2 - Float.pi/8,
                Float.pi - Float.pi/20,
                -Float.pi/4 - Float.pi/8 - Float.pi/16
            )

            skinOffsetNode.enumerateChildNodes { node, _ in
                guard let geometry = node.geometry else { return }
                for i in 0..<geometry.materials.count {
                    let mat = SCNMaterial()
                    mat.diffuse.contents = UIColor(white: 0.8, alpha: 0.7)
                    mat.transparency = 0.25
                    mat.blendMode = .alpha
                    mat.isDoubleSided = true
                    mat.writesToDepthBuffer = false
                    mat.readsFromDepthBuffer = true
                    mat.lightingModel = .phong
                    geometry.replaceMaterial(at: i, with: mat)
                }
            }

            skinNode.isHidden = true
            skinNode.opacity = 0
            rotationNode.addChildNode(skinNode)
            context.coordinator.skinNode = skinNode
        }

        // MARK: 摄像机
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.01
        cameraNode.camera?.zFar = 100
        cameraNode.position = SCNVector3(0, 0, displaySize * 3.0)
        scene.rootNode.addChildNode(cameraNode)
        scnView.pointOfView = cameraNode
        context.coordinator.cameraNode = cameraNode
        context.coordinator.initialCameraZ = displaySize * 3.0

        // 手势
        let pan1 = UIPanGestureRecognizer(target: context.coordinator,
                                          action: #selector(VertebraCoordinator.handleSinglePan(_:)))
        pan1.minimumNumberOfTouches = 1
        pan1.maximumNumberOfTouches = 1
        pan1.delegate = context.coordinator as! any UIGestureRecognizerDelegate  // 加这行
        scnView.addGestureRecognizer(pan1)

        let rotation = UIRotationGestureRecognizer(target: context.coordinator,
                                                   action: #selector(VertebraCoordinator.handleRotation(_:)))
        rotation.delegate = context.coordinator as! any UIGestureRecognizerDelegate
        scnView.addGestureRecognizer(rotation)

        let pinch = UIPinchGestureRecognizer(target: context.coordinator,
                                              action: #selector(VertebraCoordinator.handlePinch(_:)))
        pinch.delegate = context.coordinator as! any UIGestureRecognizerDelegate
        scnView.addGestureRecognizer(pinch)

        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
    func makeCoordinator() -> VertebraCoordinator { VertebraCoordinator() }

    func makeLabelDot(color: UIColor) -> SCNNode {
        let sphere = SCNSphere(radius: 0.006)
        sphere.firstMaterial?.diffuse.contents = color
        sphere.firstMaterial?.emission.contents = color
        sphere.firstMaterial?.writesToDepthBuffer = true
        sphere.firstMaterial?.readsFromDepthBuffer = true
        let node = SCNNode(geometry: sphere)
        return node
    }

    @MainActor
    class VertebraCoordinator: NSObject, UIGestureRecognizerDelegate {
        var containerNode: SCNNode?
        var modelNode: SCNNode?
        var cameraNode: SCNNode?
        var skinNode: SCNNode?
        weak var scnView: SCNView?
        var initialCameraZ: Float = 1.5
        let normalScale: Float = 1.5
        let shrunkScale: Float = 0.6
        var labelsNode: SCNNode?
        var accumulatedRotation = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0))
        
        // 允许多个手势同时识别
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            return true
        }
        
        func triggerSkinTransition(_ show: Bool) {
            guard let model = modelNode, let skin = skinNode else { return }

            if show {
                let currentScale = model.scale.x
                let targetScale = max(currentScale * 0.5, shrunkScale)
                if currentScale > 0.8 {
                    SCNTransaction.begin()
                    SCNTransaction.animationDuration = 0.8
                    SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                    model.scale = SCNVector3(targetScale, targetScale, targetScale)
                    labelsNode?.scale = SCNVector3(targetScale, targetScale, targetScale)
                    SCNTransaction.commit()
                }
                let delay = currentScale > 0.8 ? 0.8 : 0.0
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    skin.isHidden = false
                    SCNTransaction.begin()
                    SCNTransaction.animationDuration = 1.2
                    SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeIn)
                    skin.opacity = 1
                    SCNTransaction.commit()
                }
            } else {
                SCNTransaction.begin()
                SCNTransaction.animationDuration = 0.5
                SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
                skin.opacity = 0
                SCNTransaction.commit()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    skin.isHidden = true
                    SCNTransaction.begin()
                    SCNTransaction.animationDuration = 0.6
                    SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                    model.scale = SCNVector3(self.normalScale, self.normalScale, self.normalScale)
                    self.labelsNode?.scale = SCNVector3(self.normalScale, self.normalScale, self.normalScale)
                    SCNTransaction.commit()
                }
            }
        }

        @objc func handleSinglePan(_ gesture: UIPanGestureRecognizer) {
            guard let node = containerNode else { return }
            let translation = gesture.translation(in: gesture.view)
            let sensitivity: Float = 0.01
            let deltaX = Float(translation.x) * sensitivity
            let deltaY = Float(translation.y) * sensitivity
            let rotY = simd_quatf(angle: deltaX, axis: SIMD3<Float>(0, 1, 0))
            let rotX = simd_quatf(angle: deltaY, axis: SIMD3<Float>(1, 0, 0))
            accumulatedRotation = rotY * accumulatedRotation
            accumulatedRotation = rotX * accumulatedRotation
            accumulatedRotation = accumulatedRotation.normalized
            node.simdOrientation = accumulatedRotation
            gesture.setTranslation(.zero, in: gesture.view)
        }

        @objc func handleRotation(_ gesture: UIRotationGestureRecognizer) {
            guard let node = containerNode else { return }
            let rotZ = simd_quatf(angle: -Float(gesture.rotation), axis: SIMD3<Float>(0, 0, 1))
            accumulatedRotation = rotZ * accumulatedRotation
            accumulatedRotation = accumulatedRotation.normalized
            node.simdOrientation = accumulatedRotation
            gesture.rotation = 0
        }

        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let camera = cameraNode else { return }
            if gesture.state == .changed {
                let scale = Float(gesture.scale)
                let newZ = camera.position.z / scale
                let clamped = max(initialCameraZ * 0.3, min(initialCameraZ * 3.0, newZ))
                camera.position.z = clamped
                gesture.scale = 1.0
            }
        }
    }
}

// MARK: - 背景图生成
extension UIImage {
    static func vertebraBackground() -> UIImage {
        let size = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cgCtx = ctx.cgContext
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            // 底色：纯黑
            cgCtx.setFillColor(UIColor.black.cgColor)
            cgCtx.fill(CGRect(origin: .zero, size: size))

            // 中心径向渐变：深蓝 (#1A2B48) → 黑
            let cx = size.width * 0.5
            let cy = size.height * 0.48
            let radialColors = [
                UIColor(red: 0.10, green: 0.17, blue: 0.28, alpha: 1).cgColor,
                UIColor(red: 0.02, green: 0.02, blue: 0.05, alpha: 1).cgColor,
            ] as CFArray
            if let gradient = CGGradient(colorsSpace: colorSpace, colors: radialColors, locations: [0, 1]) {
                cgCtx.drawRadialGradient(
                    gradient,
                    startCenter: CGPoint(x: cx, y: cy),
                    startRadius: 0,
                    endCenter: CGPoint(x: cx, y: cy),
                    endRadius: size.width * 0.65,
                    options: []
                )
            }

            // 聚光：更亮的蓝色小光圈，模拟展厅聚光灯
            let spotColors = [
                UIColor(red: 0.18, green: 0.32, blue: 0.58, alpha: 0.35).cgColor,
                UIColor.clear.cgColor,
            ] as CFArray
            if let spotGradient = CGGradient(colorsSpace: colorSpace, colors: spotColors, locations: [0, 1]) {
                cgCtx.drawRadialGradient(
                    spotGradient,
                    startCenter: CGPoint(x: cx, y: cy),
                    startRadius: 0,
                    endCenter: CGPoint(x: cx, y: cy),
                    endRadius: size.width * 0.3,
                    options: []
                )
            }
        }
    }
}
