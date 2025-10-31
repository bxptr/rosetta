//
//  StableRegion.swift
//  Rosetta
//
//  Confirmed, smoothed text region after multi-frame stabilization
//

import Foundation
import CoreGraphics

struct StableRegion: Identifiable {
    let id: UUID
    var text: String
    var normalizedText: String // For cache key generation
    var smoothedQuad: [CGPoint] // 4 corner points in view coordinates
    var boundingBox: CGRect // In view coordinates
    var sourceLanguage: String? // Detected via NLLanguageRecognizer
    var lastSeenAt: Date
    var frameCount: Int // How many frames this region has been seen
    var isAnchored: Bool // Whether we've successfully created an AR anchor
    
    init(id: UUID = UUID(),
         text: String,
         normalizedText: String,
         smoothedQuad: [CGPoint],
         boundingBox: CGRect,
         sourceLanguage: String? = nil,
         lastSeenAt: Date = Date(),
         frameCount: Int = 1,
         isAnchored: Bool = false) {
        self.id = id
        self.text = text
        self.normalizedText = normalizedText
        self.smoothedQuad = smoothedQuad
        self.boundingBox = boundingBox
        self.sourceLanguage = sourceLanguage
        self.lastSeenAt = lastSeenAt
        self.frameCount = frameCount
        self.isAnchored = isAnchored
    }
    
    /// Get center point of the region
    var centerPoint: CGPoint {
        let sumX = smoothedQuad.reduce(0) { $0 + $1.x }
        let sumY = smoothedQuad.reduce(0) { $0 + $1.y }
        return CGPoint(x: sumX / 4, y: sumY / 4)
    }
    
    /// Update last seen timestamp
    mutating func markSeen() {
        lastSeenAt = Date()
        frameCount += 1
    }
}

extension StableRegion: Equatable {
    static func == (lhs: StableRegion, rhs: StableRegion) -> Bool {
        lhs.id == rhs.id
    }
}

extension StableRegion: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

