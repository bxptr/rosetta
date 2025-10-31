//
//  ARViewContainer.swift
//  Rosetta
//
//  UIViewRepresentable wrapper for ARView with plane detection
//

import SwiftUI
import ARKit
import RealityKit

struct ARViewContainer: UIViewRepresentable {
    
    let sessionCoordinator: ARSessionCoordinator
    let anchorManager: TextAnchorManager
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        
        // Configure AR session
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        config.environmentTexturing = .automatic
        
        // Enable people occlusion if available
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.personSegmentationWithDepth) {
            config.frameSemantics.insert(.personSegmentationWithDepth)
        }
        
        // Start session
        arView.session.delegate = sessionCoordinator
        arView.session.run(config)
        
        // Configure anchor manager
        anchorManager.configure(arView: arView)
        
        // Configure rendering
        arView.environment.background = .cameraFeed()
        
        return arView
    }
    
    func updateUIView(_ uiView: ARView, context: Context) {
        // Updates handled by coordinator
    }

    static func dismantleUIView(_ uiView: ARView, coordinator: ()) {
        // Don't pause the session - keep camera running for faster transitions
        // Session is managed by sessionCoordinator.pauseProcessing() instead
    }
}

