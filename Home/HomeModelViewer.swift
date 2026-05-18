//
//  HomeModelViewer.swift
//  LumbarPunctureSimulator
//
//  Created by Jerry Ni on 2/19/26.
//

import SwiftUI
import SceneKit

// MARK: - 主页 3D 模型
struct HomeModelViewer: UIViewRepresentable {
    
    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView(frame: .zero)
        let scene = SCNScene()
        scnView.scene = scene
        scnView.backgroundColor = UIColor.clear
        scnView.autoenablesDefaultLighting = true
        scnView.allowsCameraControl = false
        
        guard let url = Bundle.main.url(forResource: "manikin", withExtension: "usdz"),
              let modelScene = try? SCNScene(url: url, options: nil) else { return scnView }
        
        let rotationNode = SCNNode()
        let offsetNode = SCNNode()
        scene.rootNode.addChildNode(rotationNode)
        rotationNode.addChildNode(offsetNode)
        context.coordinator.containerNode = rotationNode
        
        for child in modelScene.rootNode.childNodes {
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
        
        let rotate = SCNAction.repeatForever(
            SCNAction.rotateBy(x: 0, y: 2 * .pi, z: 0, duration: 12)
        )
        rotationNode.runAction(rotate)
        
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 100
        cameraNode.position = SCNVector3(0, 0, size * 3.0)
        scene.rootNode.addChildNode(cameraNode)
        scnView.pointOfView = cameraNode
        context.coordinator.cameraNode = cameraNode
        context.coordinator.initialCameraZ = size * 3.0
        
        let pan = UIPanGestureRecognizer(target: context.coordinator,
                                         action: #selector(HomeCoordinator.handlePan(_:)))
        scnView.addGestureRecognizer(pan)
        
        let pinch = UIPinchGestureRecognizer(target: context.coordinator,
                                              action: #selector(HomeCoordinator.handlePinch(_:)))
        scnView.addGestureRecognizer(pinch)
        scnView.accessibilityLabel = "Interactive 3D spine model"
        scnView.accessibilityHint = "Drag to rotate, pinch to zoom"
        return scnView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {}
    func makeCoordinator() -> HomeCoordinator { HomeCoordinator() }
    
    @MainActor
    class HomeCoordinator: NSObject {
        var containerNode: SCNNode?
        var cameraNode: SCNNode?
        var currentRotationY: Float = 0
        var initialCameraZ: Float = 1.5
        
        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let node = containerNode else { return }
            
            // 停止自动旋转
            node.removeAllActions()
            
            let translation = gesture.translation(in: gesture.view)
            // 只允许左右旋转，忽略 Y 方向
            currentRotationY += Float(translation.x) * 0.01
            node.eulerAngles = SCNVector3(0, currentRotationY, 0)
            gesture.setTranslation(.zero, in: gesture.view)
            
            // 松手后恢复自动旋转
            if gesture.state == .ended || gesture.state == .cancelled {
                let rotate = SCNAction.repeatForever(
                    SCNAction.rotateBy(x: 0, y: 2 * .pi, z: 0, duration: 12)
                )
                node.runAction(rotate)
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
