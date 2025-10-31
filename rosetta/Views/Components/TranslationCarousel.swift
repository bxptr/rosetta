//
//  TranslationCarousel.swift
//  Rosetta
//
//  Horizontal scrolling cards for translations at the bottom of the screen
//

import SwiftUI
import NaturalLanguage
import Combine

struct TranslationCarousel: View {

    let regions: [StableRegion]
    let translations: [UUID: TranslationResult]
    let targetLanguage: String  // Target language code (e.g., "en", "es")
    let onRegionTapped: (StableRegion) -> Void

    @State private var currentIndex: Int = 0
    @State private var displayedRegions: [StableRegion] = []
    @State private var anchoredRegionId: UUID? = nil  // Track the "locked in" top card
    @State private var anchorStartTime: Date? = nil

    private let anchorThreshold: TimeInterval = 1.5  // How long before a card gets anchored
    private let anchorFrameAdvantage: Int = 10  // New card needs 10+ more frames to replace anchored card

    // Sort regions by confidence/stability, and ONLY include regions with translations
    // Implements "anchoring" to prevent constant re-sorting flicker
    private var sortedRegions: [StableRegion] {
        let translatedRegions = regions.filter { region in
            // Only include regions that have translations
            translations[region.id] != nil
        }

        guard !translatedRegions.isEmpty else { return [] }

        // Sort all regions by stability
        let sorted = translatedRegions.sorted { region1, region2 in
            // Prefer regions with higher frame count (more stable)
            if region1.frameCount != region2.frameCount {
                return region1.frameCount > region2.frameCount
            }
            // Then by text length (longer text is likely more important)
            return region1.text.count > region2.text.count
        }

        // Check if we have an anchored region
        if let anchoredId = anchoredRegionId,
           let anchoredRegion = sorted.first(where: { $0.id == anchoredId }),
           let topRegion = sorted.first {

            // Keep anchored region at top unless new region is SIGNIFICANTLY better
            if topRegion.id != anchoredId {
                let frameDifference = topRegion.frameCount - anchoredRegion.frameCount

                // Only replace if new region has significant advantage
                if frameDifference < anchorFrameAdvantage {
                    // Keep anchored region at top
                    var reordered = sorted.filter { $0.id != anchoredId }
                    reordered.insert(anchoredRegion, at: 0)
                    return reordered
                } else {
                    // New region is significantly better, release anchor
                    print("🔓 Released anchor on '\(anchoredRegion.text)' - new region '\(topRegion.text)' is \(frameDifference) frames better")
                }
            }
        }

        return sorted
    }

    var body: some View {
        VStack(spacing: 8) {
            if !displayedRegions.isEmpty {
                TabView(selection: $currentIndex) {
                    ForEach(Array(displayedRegions.enumerated()), id: \.element.id) { index, region in
                        if let translation = translations[region.id] {
                            TranslationCard(
                                region: region,
                                translation: translation,
                                onTap: {
                                    onRegionTapped(region)
                                }
                            )
                            .tag(index)
                        }
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))  // Hide built-in dots
                .frame(height: 140)

                // Custom pagination dots below card (only show if more than one card)
                if displayedRegions.count > 1 {
                    HStack(spacing: 8) {
                        ForEach(0..<displayedRegions.count, id: \.self) { index in
                            Circle()
                                .fill(index == currentIndex ? Color.white : Color.white.opacity(0.4))
                                .frame(width: 6, height: 6)
                                .animation(.easeInOut(duration: 0.2), value: currentIndex)
                        }
                    }
                    .padding(.bottom, 4)
                }
            }
        }
        .onAppear {
            // Initialize with sorted regions
            displayedRegions = sortedRegions
            // Start tracking for anchor if we have a top card
            if let firstRegion = sortedRegions.first {
                anchorStartTime = Date()
            }
        }
        .onChange(of: sortedRegions) { oldValue, newValue in
            // Only update if there's a meaningful change (new regions or text changed)
            let oldIds = Set(displayedRegions.map { $0.id })
            let newIds = Set(newValue.map { $0.id })

            // Check if regions were added/removed or text changed significantly
            if oldIds != newIds {
                // Regions changed - update smoothly
                withAnimation(.easeInOut(duration: 0.3)) {
                    displayedRegions = newValue
                    // Reset index if out of bounds
                    if currentIndex >= newValue.count {
                        currentIndex = max(0, newValue.count - 1)
                    }
                }
            } else {
                // Just update content without animation (for text updates)
                displayedRegions = newValue
            }
        }
        .onChange(of: translations) { oldValue, newValue in
            // Refresh when translations change to update the filtered list
            let newSorted = sortedRegions
            if Set(displayedRegions.map { $0.id }) != Set(newSorted.map { $0.id }) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    displayedRegions = newSorted
                    // Reset index if out of bounds
                    if currentIndex >= newSorted.count {
                        currentIndex = max(0, newSorted.count - 1)
                    }
                }
            }
        }
        .onChange(of: currentIndex) { oldValue, newValue in
            // User swiped away from index 0 - release anchor
            if newValue != 0 {
                if anchoredRegionId != nil {
                    print("🔓 Released anchor - user swiped to card \(newValue)")
                }
                anchoredRegionId = nil
                anchorStartTime = nil
            } else {
                // Back to index 0, start tracking for new anchor
                if let topRegion = displayedRegions.first {
                    anchorStartTime = Date()
                }
            }
        }
        .onReceive(Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()) { _ in
            // Check if we should anchor the current top card
            guard currentIndex == 0,
                  anchoredRegionId == nil,
                  let topRegion = displayedRegions.first,
                  let startTime = anchorStartTime else {
                return
            }

            let elapsed = Date().timeIntervalSince(startTime)
            if elapsed >= anchorThreshold {
                // Anchor this card!
                anchoredRegionId = topRegion.id
                print("🔒 Anchored card '\(topRegion.text)' after \(String(format: "%.1f", elapsed))s")
            }
        }
    }
}

struct TranslationCard: View {

    let region: StableRegion
    let translation: TranslationResult
    let onTap: () -> Void

    @State private var isPressed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Confidence badge (top-right corner)
            HStack {
                Spacer()
                Text("\(min(100, Int(region.frameCount * 20)))%")  // Convert frame count to confidence %, cap at 100%
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.15))
                    )
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            VStack(alignment: .leading, spacing: 8) {
                // Source text (bold)
                Text(region.text)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Translation
                Text(translation.translation)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(.white.opacity(0.9))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Tap hint
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 12))
                        Text("Tap to chat")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.black.opacity(0.85),
                            Color.black.opacity(0.75)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.white.opacity(0.3),
                                    Color.white.opacity(0.1)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
        )
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .contentShape(Rectangle())  // Make entire card tappable
        .onTapGesture {
            onTap()
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.2)
                .onChanged { _ in
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isPressed = false
                    }
                }
        )
        .padding(.horizontal, 20)
    }
}

#Preview {
    let region = StableRegion(
        id: UUID(),
        text: "¿Dónde está el baño?",
        normalizedText: "donde esta el bano",
        smoothedQuad: [],
        boundingBox: .zero,
        sourceLanguage: "es"
    )

    let translation = TranslationResult(
        translation: "Where is the bathroom?",
        summary: "Asking where the bathroom is",
        sourceLanguage: "es",
        targetLanguage: "en"
    )

    ZStack {
        Color.gray.edgesIgnoringSafeArea(.all)

        VStack {
            Spacer()
            TranslationCarousel(
                regions: [region],
                translations: [region.id: translation],
                targetLanguage: "en",
                onRegionTapped: { _ in }
            )
            .padding(.bottom, 40)
        }
    }
}
