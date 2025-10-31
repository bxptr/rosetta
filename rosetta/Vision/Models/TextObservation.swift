//
//  TextObservation.swift
//  Rosetta
//
//  Unified text observation type that works with both Vision and ML Kit
//

import Foundation
import CoreGraphics
import Vision

// Unified text observation that can be created from either Vision or ML Kit results
struct TextObservation {
    let text: String
    let confidence: Float
    let bottomLeft: CGPoint  // Normalized coordinates (0-1)
    let bottomRight: CGPoint
    let topRight: CGPoint
    let topLeft: CGPoint

    // Create from Vision framework result
    init(from visionObservation: VNRecognizedTextObservation) {
        self.text = visionObservation.topCandidates(1).first?.string ?? ""
        self.confidence = visionObservation.confidence
        self.bottomLeft = visionObservation.bottomLeft
        self.bottomRight = visionObservation.bottomRight
        self.topRight = visionObservation.topRight
        self.topLeft = visionObservation.topLeft
    }

    // Create from ML Kit result
    init(from mlKitDetection: MLKitDetection) {
        self.text = mlKitDetection.text
        self.confidence = mlKitDetection.confidence

        // ML Kit gives us corner points in a different order potentially
        // We need to map them to Vision's format: [bottomLeft, bottomRight, topRight, topLeft]
        let corners = mlKitDetection.cornerPoints

        if corners.count >= 4 {
            // ML Kit typically gives: [topLeft, topRight, bottomRight, bottomLeft] or similar
            // We need to figure out which is which based on Y coordinates
            // For now, assume they're already in the right order and convert
            self.bottomLeft = corners.count > 3 ? corners[3] : CGPoint.zero
            self.bottomRight = corners.count > 2 ? corners[2] : CGPoint.zero
            self.topRight = corners.count > 1 ? corners[1] : CGPoint.zero
            self.topLeft = corners.count > 0 ? corners[0] : CGPoint.zero
        } else {
            // Fallback to bounding box corners
            let box = mlKitDetection.boundingBox
            self.bottomLeft = CGPoint(x: box.minX, y: box.maxY)
            self.bottomRight = CGPoint(x: box.maxX, y: box.maxY)
            self.topRight = CGPoint(x: box.maxX, y: box.minY)
            self.topLeft = CGPoint(x: box.minX, y: box.minY)
        }
    }
}
