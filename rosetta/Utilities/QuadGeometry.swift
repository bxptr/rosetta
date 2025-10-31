//
//  QuadGeometry.swift
//  Rosetta
//
//  Geometric utilities for quad manipulation, IoU, smoothing
//

import Foundation
import CoreGraphics
import Vision

struct QuadGeometry {
    
    // MARK: - Coordinate Conversion
    
    /// Convert normalized Vision coordinates to view coordinates
    /// Note: Vision uses bottom-left origin (0,0), need to flip Y
    static func convertToViewCoordinates(
        normalizedRect: CGRect,
        viewSize: CGSize
    ) -> CGRect {
        let x = normalizedRect.origin.x * viewSize.width
        let y = (1 - normalizedRect.origin.y - normalizedRect.height) * viewSize.height
        let width = normalizedRect.width * viewSize.width
        let height = normalizedRect.height * viewSize.height
        
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Convert normalized quad points to view coordinates
    /// Vision quad order: [bottomLeft, bottomRight, topRight, topLeft] (bottom-left origin)
    /// After Y-flip: points need reordering to maintain proper winding
    static func convertQuadToViewCoordinates(
        normalizedQuad: [CGPoint],
        viewSize: CGSize
    ) -> [CGPoint] {
        // Convert each point
        let converted = normalizedQuad.map { point in
            CGPoint(
                x: point.x * viewSize.width,
                y: (1 - point.y) * viewSize.height // Flip Y axis
            )
        }

        // Reorder from Vision's [bottomLeft, bottomRight, topRight, topLeft]
        // to view's [topLeft, topRight, bottomRight, bottomLeft] to maintain proper quad shape
        // After Y-flip: bottomLeft becomes topLeft, topLeft becomes bottomLeft
        guard converted.count == 4 else { return converted }

        return [
            converted[3],  // Vision topLeft -> View topLeft
            converted[2],  // Vision topRight -> View topRight
            converted[1],  // Vision bottomRight -> View bottomRight
            converted[0]   // Vision bottomLeft -> View bottomLeft
        ]
    }
    
    /// Convert view coordinates to normalized coordinates
    static func convertToNormalizedCoordinates(
        viewPoint: CGPoint,
        viewSize: CGSize
    ) -> CGPoint {
        return CGPoint(
            x: viewPoint.x / viewSize.width,
            y: 1 - (viewPoint.y / viewSize.height) // Flip Y axis
        )
    }
    
    // MARK: - Intersection over Union (IoU)
    
    /// Calculate IoU between two rectangles
    static func iou(rect1: CGRect, rect2: CGRect) -> CGFloat {
        let intersection = rect1.intersection(rect2)
        
        guard !intersection.isNull else { return 0 }
        
        let intersectionArea = intersection.width * intersection.height
        let union = rect1.width * rect1.height + rect2.width * rect2.height - intersectionArea
        
        guard union > 0 else { return 0 }
        
        return intersectionArea / union
    }
    
    /// Calculate IoU between two quads (using their bounding boxes as approximation)
    static func iouQuad(quad1: [CGPoint], quad2: [CGPoint]) -> CGFloat {
        let rect1 = boundingBox(for: quad1)
        let rect2 = boundingBox(for: quad2)
        return iou(rect1: rect1, rect2: rect2)
    }
    
    // MARK: - Exponential Moving Average (EMA)
    
    /// Smooth quad points using EMA
    /// - Parameters:
    ///   - current: Current quad points
    ///   - previous: Previous quad points
    ///   - alpha: Smoothing factor (0-1), higher = more weight to current
    /// - Returns: Smoothed quad points
    static func smoothQuad(
        current: [CGPoint],
        previous: [CGPoint],
        alpha: CGFloat = 0.4
    ) -> [CGPoint] {
        guard current.count == 4, previous.count == 4 else {
            return current
        }
        
        return zip(current, previous).map { curr, prev in
            CGPoint(
                x: alpha * curr.x + (1 - alpha) * prev.x,
                y: alpha * curr.y + (1 - alpha) * prev.y
            )
        }
    }
    
    /// Smooth a single point using EMA
    static func smoothPoint(
        current: CGPoint,
        previous: CGPoint,
        alpha: CGFloat = 0.4
    ) -> CGPoint {
        return CGPoint(
            x: alpha * current.x + (1 - alpha) * previous.x,
            y: alpha * current.y + (1 - alpha) * previous.y
        )
    }
    
    // MARK: - Geometry Helpers
    
    /// Get bounding box from quad points
    static func boundingBox(for quad: [CGPoint]) -> CGRect {
        guard !quad.isEmpty else { return .zero }
        
        let minX = quad.map { $0.x }.min() ?? 0
        let maxX = quad.map { $0.x }.max() ?? 0
        let minY = quad.map { $0.y }.min() ?? 0
        let maxY = quad.map { $0.y }.max() ?? 0
        
        return CGRect(
            x: minX,
            y: minY,
            width: maxX - minX,
            height: maxY - minY
        )
    }
    
    /// Get center point of a quad
    static func center(of quad: [CGPoint]) -> CGPoint {
        let sumX = quad.reduce(0) { $0 + $1.x }
        let sumY = quad.reduce(0) { $0 + $1.y }
        return CGPoint(x: sumX / CGFloat(quad.count), y: sumY / CGFloat(quad.count))
    }
    
    /// Check if two quads overlap significantly
    static func overlaps(quad1: [CGPoint], quad2: [CGPoint], threshold: CGFloat = 0.5) -> Bool {
        return iouQuad(quad1: quad1, quad2: quad2) >= threshold
    }
    
    // MARK: - Line Grouping Helpers
    
    /// Check if two lines should be grouped together
    /// Lines are grouped if their vertical centers are close and they overlap horizontally
    static func shouldGroupLines(
        line1: [CGPoint],
        line2: [CGPoint],
        verticalThreshold: CGFloat = 1.25,
        horizontalOverlapThreshold: CGFloat = 0.5
    ) -> Bool {
        let box1 = boundingBox(for: line1)
        let box2 = boundingBox(for: line2)
        
        // Check vertical proximity (centers should be close)
        let avgHeight = (box1.height + box2.height) / 2
        let verticalDistance = abs(box1.midY - box2.midY)
        
        guard verticalDistance < verticalThreshold * avgHeight else {
            return false
        }
        
        // Check horizontal overlap
        let horizontalOverlap = horizontalOverlapRatio(box1, box2)
        return horizontalOverlap >= horizontalOverlapThreshold
    }
    
    /// Calculate horizontal overlap ratio between two rectangles
    private static func horizontalOverlapRatio(_ rect1: CGRect, _ rect2: CGRect) -> CGFloat {
        let left = max(rect1.minX, rect2.minX)
        let right = min(rect1.maxX, rect2.maxX)
        
        guard right > left else { return 0 }
        
        let overlap = right - left
        let minWidth = min(rect1.width, rect2.width)
        
        return overlap / minWidth
    }
    
    // MARK: - Levenshtein Distance
    
    /// Calculate Levenshtein distance between two strings (for text similarity)
    static func levenshteinDistance(_ s1: String, _ s2: String) -> Int {
        let s1 = Array(s1)
        let s2 = Array(s2)
        
        var dist = [[Int]](repeating: [Int](repeating: 0, count: s2.count + 1), count: s1.count + 1)
        
        for i in 0...s1.count {
            dist[i][0] = i
        }
        
        for j in 0...s2.count {
            dist[0][j] = j
        }
        
        for i in 1...s1.count {
            for j in 1...s2.count {
                if s1[i-1] == s2[j-1] {
                    dist[i][j] = dist[i-1][j-1]
                } else {
                    dist[i][j] = 1 + min(
                        dist[i-1][j],      // deletion
                        dist[i][j-1],      // insertion
                        dist[i-1][j-1]     // substitution
                    )
                }
            }
        }
        
        return dist[s1.count][s2.count]
    }
}

