//
//  RegionStabilizer.swift
//  Rosetta
//
//  Multi-frame confirmation and quad smoothing for text regions
//

import Foundation
import CoreGraphics
import NaturalLanguage

class RegionStabilizer {
    
    // MARK: - Properties
    
    private var candidateRegions: [UUID: CandidateRegion] = [:]
    private var stableRegions: [UUID: StableRegion] = [:]
    private var previousObservations: [TextObservation] = []
    
    private let confidenceThreshold: Float = 0.5
    private let iouThreshold: CGFloat = 0.4 // Moderate threshold for good matching
    private let requiredFrameCount = 5 // Must appear in 5 frames for stability (increased from 3)
    private let minTextLength = 4 // Minimum text length to avoid single letters/keyboard keys
    private let emaAlpha: CGFloat = 0.4
    private let maxRegionAge: TimeInterval = 1.5 // Remove regions not seen for 1.5s
    
    // Natural Language recognizer for source language detection
    private let languageRecognizer = NLLanguageRecognizer()
    
    // View size for coordinate conversion (set by external coordinator)
    var viewSize: CGSize = CGSize(width: 1920, height: 1080)

    // Source language filter (set by external coordinator)
    var sourceLanguageFilter: String? = nil

    // Target language to blacklist (don't detect text in target language)
    var targetLanguageBlacklist: String? = nil
    
    // MARK: - Models
    
    private struct CandidateRegion {
        var id: UUID
        var text: String
        var normalizedText: String
        var quad: [CGPoint] // View coordinates
        var boundingBox: CGRect // View coordinates
        var seenCount: Int
        var lastSeenAt: Date
        var sourceLanguage: String?
    }
    
    // MARK: - Processing
    
    /// Process new observations and return stable regions
    func process(_ observations: [TextObservation]) -> [StableRegion] {
        let now = Date()
        
        // Convert observations to view coordinates
        let detectedRegions = observations.compactMap { observation -> CandidateRegion? in
            let text = observation.text
            guard !text.isEmpty,
                  text.count >= minTextLength, // Filter out short text (keyboard keys, etc.)
                  observation.confidence >= confidenceThreshold else {
                return nil
            }

            // Convert quad to view coordinates (already in normalized format from TextObservation)
            let normalizedQuad = [
                observation.bottomLeft,
                observation.bottomRight,
                observation.topRight,
                observation.topLeft
            ]

            let viewQuad = QuadGeometry.convertQuadToViewCoordinates(
                normalizedQuad: normalizedQuad,
                viewSize: viewSize
            )

            let boundingBox = QuadGeometry.boundingBox(for: viewQuad)
            let normalizedText = normalizeText(text)

            // Detect language
            let detectedLang = detectLanguage(text)

            // Blacklist target language (don't show text in target language)
            if let blacklist = targetLanguageBlacklist, let detected = detectedLang {
                let detectedBase = String(detected.prefix(2))
                let blacklistBase = String(blacklist.prefix(2))

                if detectedBase == blacklistBase {
                    // Skip text that's already in the target language
                    return nil
                }
            }

            // Filter by source language if specified
            if let filter = sourceLanguageFilter, filter != "auto" {
                // If we have a language filter, only show text matching the filter
                if let detected = detectedLang {
                    // Compare language codes (e.g., "es" vs "es-ES")
                    let detectedBase = String(detected.prefix(2))
                    let filterBase = String(filter.prefix(2))

                    if detectedBase != filterBase {
                        return nil // Skip this text
                    }
                } else {
                    // If detection failed but filter is set, be conservative and skip
                    return nil
                }
            }

            return CandidateRegion(
                id: UUID(),
                text: text,
                normalizedText: normalizedText,
                quad: viewQuad,
                boundingBox: boundingBox,
                seenCount: 1,
                lastSeenAt: now,
                sourceLanguage: detectedLang
            )
        }

        // Match detected regions with existing candidates
        var matchedCandidateIDs = Set<UUID>()
        var matchedDetectedIndices = Set<Int>()
        
        for (index, detected) in detectedRegions.enumerated() {
            // Find best matching candidate
            var bestMatch: (id: UUID, iou: CGFloat)?

            for (candidateID, candidate) in candidateRegions {
                let iou = QuadGeometry.iouQuad(quad1: detected.quad, quad2: candidate.quad)

                if iou >= iouThreshold {
                    // Also check text similarity
                    let distance = QuadGeometry.levenshteinDistance(
                        detected.normalizedText,
                        candidate.normalizedText
                    )

                    if distance <= 2 { // Allow small text variations
                        if bestMatch == nil || iou > bestMatch!.iou {
                            bestMatch = (candidateID, iou)
                        }
                    }
                }
            }

            if let match = bestMatch {
                // Update existing candidate
                var candidate = candidateRegions[match.id]!
                
                // Smooth the quad
                let smoothedQuad = QuadGeometry.smoothQuad(
                    current: detected.quad,
                    previous: candidate.quad,
                    alpha: emaAlpha
                )
                
                candidate.quad = smoothedQuad
                candidate.boundingBox = QuadGeometry.boundingBox(for: smoothedQuad)
                candidate.text = detected.text // Update to latest text
                candidate.normalizedText = detected.normalizedText
                candidate.seenCount += 1
                candidate.lastSeenAt = now
                
                if detected.sourceLanguage != nil {
                    candidate.sourceLanguage = detected.sourceLanguage
                }
                
                candidateRegions[match.id] = candidate
                matchedCandidateIDs.insert(match.id)
                matchedDetectedIndices.insert(index)

                // Promote to stable if seen enough times
                if candidate.seenCount >= requiredFrameCount {
                    promoteToStable(candidate)
                }
            }
        }
        
        // Add new candidates for unmatched detections
        for (index, detected) in detectedRegions.enumerated() {
            if !matchedDetectedIndices.contains(index) {
                candidateRegions[detected.id] = detected
            }
        }
        
        // Update stable regions that were matched
        for (id, stableRegion) in stableRegions {
            if let candidate = candidateRegions[id] {
                var updated = stableRegion
                updated.text = candidate.text
                updated.normalizedText = candidate.normalizedText
                updated.smoothedQuad = candidate.quad
                updated.boundingBox = candidate.boundingBox
                updated.lastSeenAt = candidate.lastSeenAt
                updated.frameCount = candidate.seenCount
                updated.sourceLanguage = candidate.sourceLanguage
                stableRegions[id] = updated
            }
        }
        
        // Remove old candidates and stable regions
        cleanupOldRegions(now)

        // Group nearby lines into blocks
        let groupedRegions = groupLines(Array(stableRegions.values))

        // Remove duplicates - if regions overlap significantly, keep only one
        let deduplicated = deduplicateRegions(groupedRegions)

        // FINAL FILTER: Remove any regions in target language (in case they slipped through)
        let filtered = deduplicated.filter { region in
            if let blacklist = targetLanguageBlacklist, let detected = region.sourceLanguage {
                let detectedBase = String(detected.prefix(2))
                let blacklistBase = String(blacklist.prefix(2))

                if detectedBase == blacklistBase {
                    print("🚫 RegionStabilizer: Filtering out '\(region.text)' - matches target language (\(blacklist))")
                    return false
                }
            }
            return true
        }

        // Update stable regions with filtered versions
        stableRegions.removeAll()
        for region in filtered {
            stableRegions[region.id] = region
        }

        return filtered
    }

    /// Remove duplicate/overlapping regions
    private func deduplicateRegions(_ regions: [StableRegion]) -> [StableRegion] {
        var result: [StableRegion] = []
        var processed = Set<UUID>()

        for region in regions {
            if processed.contains(region.id) { continue }

            // Check if this region significantly overlaps with any existing result
            var isDuplicate = false
            for existing in result {
                let overlap = QuadGeometry.iouQuad(quad1: region.smoothedQuad, quad2: existing.smoothedQuad)
                if overlap > 0.7 { // High overlap threshold
                    isDuplicate = true
                    break
                }
            }

            if !isDuplicate {
                result.append(region)
            }
            processed.insert(region.id)
        }

        return result
    }
    
    // MARK: - Helpers
    
    private func promoteToStable(_ candidate: CandidateRegion) {
        guard stableRegions[candidate.id] == nil else { return }
        
        let stable = StableRegion(
            id: candidate.id,
            text: candidate.text,
            normalizedText: candidate.normalizedText,
            smoothedQuad: candidate.quad,
            boundingBox: candidate.boundingBox,
            sourceLanguage: candidate.sourceLanguage,
            lastSeenAt: candidate.lastSeenAt,
            frameCount: candidate.seenCount,
            isAnchored: false
        )
        
        stableRegions[candidate.id] = stable
    }
    
    private func cleanupOldRegions(_ now: Date) {
        // Remove old candidates
        candidateRegions = candidateRegions.filter { _, candidate in
            now.timeIntervalSince(candidate.lastSeenAt) < maxRegionAge
        }
        
        // Remove old stable regions
        stableRegions = stableRegions.filter { _, region in
            now.timeIntervalSince(region.lastSeenAt) < maxRegionAge
        }
    }
    
    private func normalizeText(_ text: String) -> String {
        // Lowercase and collapse whitespace for comparison
        return text.lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
    
    private func detectLanguage(_ text: String) -> String? {
        // Need minimum text length for reliable detection
        guard text.count >= 4 else {
            return nil
        }

        languageRecognizer.reset()
        languageRecognizer.processString(text)

        guard let language = languageRecognizer.dominantLanguage else {
            return nil
        }

        return language.rawValue
    }
    
    private func groupLines(_ regions: [StableRegion]) -> [StableRegion] {
        guard !regions.isEmpty else { return [] }

        var grouped: [StableRegion] = []
        var processed = Set<UUID>()

        for region in regions {
            if processed.contains(region.id) { continue }

            var currentGroup = [region]
            processed.insert(region.id)

            // Find all regions that should be grouped with this one
            for otherRegion in regions {
                if processed.contains(otherRegion.id) { continue }

                // Check if regions should be grouped (nearby lines)
                if QuadGeometry.shouldGroupLines(
                    line1: region.smoothedQuad,
                    line2: otherRegion.smoothedQuad,
                    verticalThreshold: 2.0, // Very lenient vertical spacing for multi-line text
                    horizontalOverlapThreshold: 0.2 // Very relaxed horizontal overlap
                ) {
                    currentGroup.append(otherRegion)
                    processed.insert(otherRegion.id)
                }

                // Also check if they're just vertically close, regardless of horizontal alignment
                let verticalDistance = abs(region.boundingBox.midY - otherRegion.boundingBox.midY)
                let avgHeight = (region.boundingBox.height + otherRegion.boundingBox.height) / 2
                if verticalDistance < avgHeight * 2.5 {
                    // Check if horizontally close at all
                    let horizontalDistance = abs(region.boundingBox.midX - otherRegion.boundingBox.midX)
                    let maxWidth = max(region.boundingBox.width, otherRegion.boundingBox.width)
                    if horizontalDistance < maxWidth * 1.5 {
                        if !currentGroup.contains(where: { $0.id == otherRegion.id }) {
                            currentGroup.append(otherRegion)
                            processed.insert(otherRegion.id)
                        }
                    }
                }
            }

            // If we have multiple regions, merge them
            if currentGroup.count > 1 {
                let merged = mergeRegions(currentGroup)
                grouped.append(merged)
            } else {
                grouped.append(region)
            }
        }

        return grouped
    }

    /// Merge multiple regions into one
    private func mergeRegions(_ regions: [StableRegion]) -> StableRegion {
        // Sort by vertical position (top to bottom)
        let sorted = regions.sorted { $0.boundingBox.minY < $1.boundingBox.minY }

        // Combine text with newlines
        let combinedText = sorted.map { $0.text }.joined(separator: " ")
        let combinedNormalizedText = normalizeText(combinedText)

        // Merge bounding boxes
        let allQuads = sorted.flatMap { $0.smoothedQuad }
        let mergedBoundingBox = QuadGeometry.boundingBox(for: allQuads)

        // Use the first region's quad expanded to cover all
        let mergedQuad = [
            CGPoint(x: mergedBoundingBox.minX, y: mergedBoundingBox.maxY),
            CGPoint(x: mergedBoundingBox.maxX, y: mergedBoundingBox.maxY),
            CGPoint(x: mergedBoundingBox.maxX, y: mergedBoundingBox.minY),
            CGPoint(x: mergedBoundingBox.minX, y: mergedBoundingBox.minY)
        ]

        return StableRegion(
            id: sorted[0].id, // Keep first region's ID
            text: combinedText,
            normalizedText: combinedNormalizedText,
            smoothedQuad: mergedQuad,
            boundingBox: mergedBoundingBox,
            sourceLanguage: sorted[0].sourceLanguage,
            lastSeenAt: Date(),
            frameCount: sorted.map { $0.frameCount }.max() ?? 1,
            isAnchored: false
        )
    }
    
    /// Reset all state
    func reset() {
        candidateRegions.removeAll()
        stableRegions.removeAll()
        previousObservations.removeAll()
    }
}

