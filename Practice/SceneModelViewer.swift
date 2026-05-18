//
//  SceneModelViewer.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit
import AudioToolbox

@MainActor
class SceneSnapshotProvider: ObservableObject {
    weak var scnView: SCNView?

    func takeSnapshot() -> UIImage? {
        scnView?.snapshot()
    }
}

// MARK: - 练习场景
struct SceneModelViewer: UIViewRepresentable {
    @Binding var hasInserted: Bool
    @Binding var indicatorOpacity: Double
    @Binding var joystickOffset: CGSize
    @Binding var glowIntensity: Double
    @Binding var sideViewActive: Bool
    @Binding var showTargetHint: Bool
    var isMuted: Bool = false
    var snapshotProvider: SceneSnapshotProvider? = nil
    var onInsertResult: (Bool) -> Void
    var onPositionUpdate: ((Float, Float, Float, Double) -> Void)?

    let targetCenter = SCNVector3(0.0011311738, 0.009614958, 0.05)
    let targetRadius: Float = 0.05
    let joystickSpeed: Float = 0.0008

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView(frame: .zero)
        let scene = SCNScene()
        scnView.scene = scene
        scnView.autoenablesDefaultLighting = true
        scnView.allowsCameraControl = false
        snapshotProvider?.scnView = scnView

        scene.background.contents = UIImage.unifiedSceneBackground()

        guard let manikinURL = Bundle.main.url(forResource: "manikin", withExtension: "usdz"),
              let manikinScene = try? SCNScene(url: manikinURL, options: nil) else {
            return scnView
        }

        let rotationNode = SCNNode()
        let offsetNode = SCNNode()
        scene.rootNode.addChildNode(rotationNode)
        rotationNode.addChildNode(offsetNode)
        context.coordinator.containerNode = rotationNode
        context.coordinator.scnView = scnView
        context.coordinator.onInsertResult = onInsertResult
        context.coordinator.onPositionUpdate = onPositionUpdate
        context.coordinator.targetCenter = targetCenter
        context.coordinator.targetRadius = targetRadius

        for child in manikinScene.rootNode.childNodes {
            offsetNode.addChildNode(child)
        }

        let (minVec, maxVec) = offsetNode.boundingBox
        let center = SCNVector3(
            (minVec.x + maxVec.x) / 2,
            (minVec.y + maxVec.y) / 2,
            (minVec.z + maxVec.z) / 2
        )
        let size = max(maxVec.x - minVec.x, max(maxVec.y - minVec.y, maxVec.z - minVec.z))
        offsetNode.position = SCNVector3(-center.x, -center.y, -center.z)

        rotationNode.eulerAngles = SCNVector3(0, Float.pi * 2, 0)
        context.coordinator.currentRotationY = Float.pi * 2

        let indicatorNode = createIndicator()
        let initialPosition = SCNVector3(maxVec.x - center.x + 0.05, maxVec.y - center.y - 0.05, 0.05)
        indicatorNode.position = initialPosition
        indicatorNode.opacity = 0
        scene.rootNode.addChildNode(indicatorNode)
        context.coordinator.indicatorNode = indicatorNode
        context.coordinator.initialIndicatorPosition = initialPosition

        if let needleURL = Bundle.main.url(forResource: "SpinalNeedle", withExtension: "usdz"),
           let needleScene = try? SCNScene(url: needleURL, options: nil) {
            let needleNode = SCNNode()
            for child in needleScene.rootNode.childNodes {
                needleNode.addChildNode(child)
            }
            needleNode.enumerateChildNodes { node, _ in
                node.geometry?.materials.forEach { material in
                    material.diffuse.contents = UIColor(white: 0.85, alpha: 1.0)
                    material.metalness.contents = NSNumber(value: 0.8)
                    material.roughness.contents = NSNumber(value: 0.2)
                    material.lightingModel = .physicallyBased
                }
            }
            needleNode.scale = SCNVector3(2, 2, 2)
            needleNode.isHidden = true
            scene.rootNode.addChildNode(needleNode)
            context.coordinator.needleNode = needleNode
        }

        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 100
        cameraNode.position = SCNVector3(0, 0, size * 3.0)
        scene.rootNode.addChildNode(cameraNode)
        scnView.pointOfView = cameraNode
        context.coordinator.cameraNode = cameraNode
        context.coordinator.initialCameraZ = size * 3.0

        let hintNode = createHintNode()
        hintNode.position = SCNVector3(targetCenter.x, targetCenter.y, targetCenter.z)
        hintNode.isHidden = true
        scene.rootNode.addChildNode(hintNode)
        context.coordinator.hintNode = hintNode

        let displayLink = CADisplayLink(target: context.coordinator,
                                        selector: #selector(Coordinator.updateJoystick))
        displayLink.add(to: .main, forMode: .common)
        context.coordinator.displayLink = displayLink

        let pinch = UIPinchGestureRecognizer(target: context.coordinator,
                                              action: #selector(Coordinator.handlePinch(_:)))
        scnView.addGestureRecognizer(pinch)

        return scnView
    }

    func createIndicator() -> SCNNode {
        let parent = SCNNode()
        let bigCircle = SCNSphere(radius: 0.04)
        bigCircle.firstMaterial?.diffuse.contents = UIColor.systemBlue.withAlphaComponent(0.3)
        bigCircle.firstMaterial?.isDoubleSided = true
        bigCircle.firstMaterial?.transparency = 0.5
        bigCircle.firstMaterial?.writesToDepthBuffer = false
        bigCircle.firstMaterial?.readsFromDepthBuffer = false
        let bigNode = SCNNode(geometry: bigCircle)
        bigNode.renderingOrder = 100
        parent.addChildNode(bigNode)

        let dot = SCNSphere(radius: 0.008)
        dot.firstMaterial?.diffuse.contents = UIColor.systemRed
        dot.firstMaterial?.writesToDepthBuffer = false
        dot.firstMaterial?.readsFromDepthBuffer = false
        let dotNode = SCNNode(geometry: dot)
        dotNode.renderingOrder = 101
        parent.addChildNode(dotNode)

        return parent
    }

    func createHintNode() -> SCNNode {
        let parent = SCNNode()

        let torus = SCNTorus(ringRadius: 0.035, pipeRadius: 0.004)
        torus.firstMaterial?.diffuse.contents = UIColor(red: 0.65, green: 0.55, blue: 1.0, alpha: 0.9)
        torus.firstMaterial?.emission.contents = UIColor(red: 0.65, green: 0.55, blue: 1.0, alpha: 1.0)
        torus.firstMaterial?.writesToDepthBuffer = false
        torus.firstMaterial?.readsFromDepthBuffer = false
        let ringNode = SCNNode(geometry: torus)
        ringNode.renderingOrder = 200
        parent.addChildNode(ringNode)

        let dot = SCNSphere(radius: 0.006)
        dot.firstMaterial?.diffuse.contents = UIColor.white
        dot.firstMaterial?.emission.contents = UIColor(red: 0.65, green: 0.55, blue: 1.0, alpha: 1.0)
        dot.firstMaterial?.writesToDepthBuffer = false
        dot.firstMaterial?.readsFromDepthBuffer = false
        let dotNode = SCNNode(geometry: dot)
        dotNode.renderingOrder = 201
        parent.addChildNode(dotNode)

        return parent
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        snapshotProvider?.scnView = uiView
        context.coordinator.viewBounds = CGRect(origin: .zero, size: uiView.bounds.size)
        context.coordinator.indicatorNode?.opacity = CGFloat(indicatorOpacity)
        context.coordinator.joystickOffset = joystickOffset
        context.coordinator.joystickSpeed = joystickSpeed
        context.coordinator.isMuted = isMuted
        context.coordinator.onPositionUpdate = onPositionUpdate
        context.coordinator.onGlowUpdate = { intensity in
            DispatchQueue.main.async { glowIntensity = intensity }
        }

        // 只在插入已触发且 indicator 不可见时 pause
        if context.coordinator.hasTriggeredInsert && indicatorOpacity == 0 {
            context.coordinator.pause()
        } else {
            context.coordinator.resume()
        }

        if hasInserted && !context.coordinator.hasTriggeredInsert {
            context.coordinator.hasTriggeredInsert = true
            context.coordinator.triggerInsert()
        }

        if !hasInserted && context.coordinator.hasTriggeredInsert {
            context.coordinator.hasTriggeredInsert = false
            context.coordinator.indicatorNode?.isHidden = false
            context.coordinator.indicatorNode?.opacity = CGFloat(indicatorOpacity)
            context.coordinator.indicatorNode?.position = context.coordinator.initialIndicatorPosition
            context.coordinator.needleNode?.isHidden = true
        }

        if sideViewActive && !context.coordinator.isSideView {
            context.coordinator.isSideView = true
            context.coordinator.rotateCameraToSide()
        } else if !sideViewActive && context.coordinator.isSideView {
            context.coordinator.isSideView = false
            context.coordinator.rotateCameraToFront()
        }

        if showTargetHint && !context.coordinator.isShowingHint {
            context.coordinator.showHint()
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                showTargetHint = false
            }
        } else if !showTargetHint && context.coordinator.isShowingHint {
            context.coordinator.hideHint()
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    @MainActor
    class Coordinator: NSObject {
        var containerNode: SCNNode?
        var needleNode: SCNNode?
        var indicatorNode: SCNNode?
        var cameraNode: SCNNode?
        weak var scnView: SCNView?
        var currentRotationY: Float = Float.pi * 2
        var initialCameraZ: Float = 1.5
        var hasTriggeredInsert = false
        var onInsertResult: ((Bool) -> Void)?
        var onGlowUpdate: ((Double) -> Void)?
        var onPositionUpdate: ((Float, Float, Float, Double) -> Void)?
        var targetCenter = SCNVector3(0, 0, 0)
        var targetRadius: Float = 0.05
        var displayLink: CADisplayLink?
        var joystickOffset: CGSize = .zero
        var joystickSpeed: Float = 0.0008
        var isActive: Bool = true
        var initialIndicatorPosition: SCNVector3 = SCNVector3(0.1, 0.05, 0.05)
        var isMuted: Bool = false

        var lastIndicatorPosition: SCNVector3? = nil
        var lastFrameTime: TimeInterval = 0
        var smoothedStability: Double = 1.0
        var lastSoundTime: TimeInterval = 0
        var viewBounds: CGRect = .zero
        var isSideView = false
        var hintNode: SCNNode?
        var isShowingHint = false

        func showHint() {
            guard let hint = hintNode else { return }
            isShowingHint = true
            hint.opacity = 0
            hint.isHidden = false
            hint.removeAllActions()

            hint.scale = SCNVector3(0.5, 0.5, 0.5)
            let fadeIn = SCNAction.fadeIn(duration: 0.3)
            let scaleUp = SCNAction.scale(to: 1.0, duration: 0.3)
            scaleUp.timingMode = .easeOut
            let appear = SCNAction.group([fadeIn, scaleUp])

            let pulseUp = SCNAction.scale(to: 1.15, duration: 0.6)
            pulseUp.timingMode = .easeInEaseOut
            let pulseDown = SCNAction.scale(to: 1.0, duration: 0.6)
            pulseDown.timingMode = .easeInEaseOut
            let pulse = SCNAction.repeatForever(SCNAction.sequence([pulseUp, pulseDown]))

            hint.runAction(SCNAction.sequence([appear, pulse]))
        }

        func hideHint() {
            guard let hint = hintNode else { return }
            isShowingHint = false
            let fadeOut = SCNAction.fadeOut(duration: 0.4)
            hint.runAction(fadeOut) {
                hint.isHidden = true
                hint.removeAllActions()
                hint.scale = SCNVector3(1, 1, 1)
            }
        }

        func pause() {
            isActive = false
            displayLink?.isPaused = true
        }

        func resume() {
            isActive = true
            displayLink?.isPaused = false
        }

        func rotateCameraToSide() {
            guard let camera = cameraNode else { return }
            let z = initialCameraZ
            let targetPos = SCNVector3(-z * 0.65, -0.02, z * 0.75)
            let targetEuler = SCNVector3(Float.pi * 0.02, -Float.pi * 0.22, 0)

            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.8
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            camera.position = targetPos
            camera.eulerAngles = targetEuler
            SCNTransaction.commit()
        }

        func rotateCameraToFront() {
            guard let camera = cameraNode else { return }
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.6
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            camera.position = SCNVector3(0, 0, initialCameraZ)
            camera.eulerAngles = SCNVector3(0, 0, 0)
            SCNTransaction.commit()
        }

        func triggerInsert() {
            guard let indicator = indicatorNode else { return }
            onGlowUpdate?(0)
            let position = indicator.position
            indicator.isHidden = true
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()

            let dx = position.x - targetCenter.x
            let dy = position.y - targetCenter.y
            let distance = sqrt(dx*dx + dy*dy)
            let correct = distance < targetRadius

            DispatchQueue.main.async { [weak self] in
                self?.onInsertResult?(correct)
            }
        }

        @objc func updateJoystick() {
            guard isActive,
                  let indicator = indicatorNode,
                  let view = scnView else { return }

            if hasTriggeredInsert {
                onGlowUpdate?(0)
                return
            }

            let now = CACurrentMediaTime()
            let dt = lastFrameTime > 0 ? now - lastFrameTime : 0.016
            lastFrameTime = now

            let dx = Float(joystickOffset.width)
            let dy = Float(joystickOffset.height)

            if abs(dx) > 0.1 || abs(dy) > 0.1 {
                let projected = view.projectPoint(indicator.position)
                let newScreenX = projected.x + dx * joystickSpeed * 100
                let newScreenY = projected.y + dy * joystickSpeed * 100

                let margin: Float = 20
                let clampedX = max(margin, min(Float(viewBounds.width) - margin, newScreenX))
                let clampedY = max(margin, min(Float(viewBounds.height) - margin, newScreenY))

                let oldPosition = indicator.position
                let newPos = view.unprojectPoint(SCNVector3(clampedX, clampedY, projected.z))
                indicator.position = newPos

                if !isMuted {
                    let actualDx = newPos.x - oldPosition.x
                    let actualDy = newPos.y - oldPosition.y
                    let actualSpeed = sqrt(actualDx*actualDx + actualDy*actualDy)

                    if actualSpeed > 0.0001 {
                        let maxActualSpeed: Float = 0.002
                        let ratio = min(actualSpeed / maxActualSpeed, 1.0)
                        let interval = Double(0.18 - ratio * 0.14)
                        if now - lastSoundTime > interval {
                            AudioServicesPlaySystemSound(1104)
                            lastSoundTime = now
                        }
                    }
                }
            }

            if let last = lastIndicatorPosition, dt > 0 {
                let moveDx = indicator.position.x - last.x
                let moveDy = indicator.position.y - last.y
                let speed = sqrt(moveDx*moveDx + moveDy*moveDy) / Float(dt)
                let maxSpeed: Float = 0.15
                let instantStability = Double(max(0, 1.0 - (speed / maxSpeed)))
                let alpha = instantStability < smoothedStability ? 0.4 : 0.02
                smoothedStability = smoothedStability * (1 - alpha) + instantStability * alpha
                smoothedStability = max(0, min(1, smoothedStability))
            }
            lastIndicatorPosition = indicator.position

            let ddx = indicator.position.x - targetCenter.x
            let ddy = indicator.position.y - targetCenter.y
            let distance = sqrt(ddx*ddx + ddy*ddy)

            if distance >= targetRadius {
                onGlowUpdate?(0)
            } else {
                let ratio = Double(distance / targetRadius)
                let intensity = pow(1.0 - ratio, 1.5)
                onGlowUpdate?(intensity)
            }

            let stability = smoothedStability
            DispatchQueue.main.async { [weak self] in
                self?.onPositionUpdate?(indicator.position.x, indicator.position.y, distance, stability)
            }
        }

        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let camera = cameraNode else { return }
            if gesture.state == .changed {
                let scale = Float(gesture.scale)
                let newZ = camera.position.z / scale
                let clamped = max(initialCameraZ * 0.6, min(initialCameraZ * 3.0, newZ))
                camera.position.z = clamped
                gesture.scale = 1.0
            }
        }
    }
}
