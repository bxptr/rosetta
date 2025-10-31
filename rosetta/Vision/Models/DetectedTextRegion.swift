//
//  DetectedTextRegion.swift
//  Rosetta
//
//  Raw text region from Vision observations
//

import Foundation
import Vision
import CoreGraphics

struct DetectedTextRegion: Identifiable {
    let id: UUID
    let text: String
    let confidence: Float
    let boundingBox: CGRect // Normalized coordinates (0-1)
    let quad: [CGPoint] // 4 corner points in normalized coordinates
    let timestamp: Date
    
    init(from observation: VNRecognizedTextObservation) {
        self.id = UUID()
        self.text = observation.topCandidates(1).first?.string ?? ""
        self.confidence = observation.confidence
        self.boundingBox = observation.boundingBox
        
        // Extract quad corners (bottom-left, bottom-right, top-right, top-left)
        let bottomLeft = observation.bottomLeft
        let bottomRight = observation.bottomRight
        let topRight = observation.topRight
        let topLeft = observation.topLeft
        
        self.quad = [bottomLeft, bottomRight, topRight, topLeft]
        self.timestamp = Date()
    }
}

