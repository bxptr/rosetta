//
//  TextAnchorManager.swift
//  Rosetta
//
//  Manages AR anchors for translated text with billboarding
//

import ARKit
import RealityKit
import Combine

class TextAnchorManager: ObservableObject {
    
    // MARK: - Properties
    
    private var arView: ARView?
    private var textAnchors: [UUID: AnchorEntity] = [:]
    
    // MARK: - Setup
    
    func configure(arView: ARView) {
        self.arView = arView
    }
    
    // MARK: - Anchor Management
    
    /// Create or update an anchor for a region with translated text
    func updateAnchor(
        for region: StableRegion,
        translation: String,
        targetLanguage: String
    ) {
        guard let arView = arView else { return }
        
        // If already anchored, skip
        if region.isAnchored && textAnchors[region.id] != nil {
            return
        }
        
        // Try to place anchor via raycast
        let centerPoint = region.centerPoint
        
        guard let raycastResult = performRaycast(at: centerPoint, in: arView) else {
            // No surface found yet, will retry later
            return
        }
        
        // Create anchor entity
        let anchor = AnchorEntity(raycastResult: raycastResult)
        
        // Create text entity
        if let textEntity = createTextEntity(text: translation) {
            anchor.addChild(textEntity)
        }
        
        // Add to scene
        arView.scene.addAnchor(anchor)
        textAnchors[region.id] = anchor
    }
    
    /// Remove anchor for a region
    func removeAnchor(for regionId: UUID) {
        guard let anchor = textAnchors[regionId] else { return }
        
        arView?.scene.removeAnchor(anchor)
        textAnchors.removeValue(forKey: regionId)
    }
    
    /// Remove all anchors
    func removeAllAnchors() {
        guard let arView = arView else { return }
        
        for (_, anchor) in textAnchors {
            arView.scene.removeAnchor(anchor)
        }
        
        textAnchors.removeAll()
    }
    
    // MARK: - Private Methods
    
    private func performRaycast(at point: CGPoint, in arView: ARView) -> ARRaycastResult? {
        let results = arView.raycast(
            from: point,
            allowing: .estimatedPlane,
            alignment: .any
        )
        
        return results.first
    }
    
    private func createTextEntity(text: String) -> ModelEntity? {
        // Generate text mesh
        let mesh = MeshResource.generateText(
            text,
            extrusionDepth: 0.0,
            font: .systemFont(ofSize: 0.04), // 4cm high text
            containerFrame: .zero,
            alignment: .center,
            lineBreakMode: .byWordWrapping
        )

        // Create material with white color
        var material = SimpleMaterial()
        material.color = .init(tint: .white, texture: nil)
        material.metallic = .init(floatLiteral: 0.0)
        material.roughness = .init(floatLiteral: 0.5)

        // Create model entity
        let textEntity = ModelEntity(mesh: mesh, materials: [material])

        // Add billboard component so text always faces camera
        textEntity.components.set(BillboardComponent())

        // Position slightly above the surface
        textEntity.position.y = 0.05 // 5cm above surface

        return textEntity
    }
}

// MARK: - Billboard Component

struct BillboardComponent: Component {
    // Empty component, RealityKit handles the billboarding automatically
}

