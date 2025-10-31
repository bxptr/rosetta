//
//  TranslationOverlay.swift
//  Rosetta
//
//  2D overlay boxes for instant translation feedback
//

import SwiftUI

struct TranslationOverlay: View {

    let regions: [StableRegion]
    let translations: [UUID: TranslationResult]
    let onRegionTapped: (StableRegion) -> Void

    var body: some View {
        GeometryReader { geometry in
            let viewBounds = CGRect(origin: .zero, size: geometry.size)

            ForEach(regions) { region in
                // Only render if region is visible in viewport
                if isRegionVisible(region: region, viewBounds: viewBounds),
                   let translation = translations[region.id] {
                    TranslationBox(
                        region: region,
                        translation: translation,
                        viewSize: geometry.size,
                        onTap: {
                            onRegionTapped(region)
                        }
                    )
                }
            }
        }
        .allowsHitTesting(true)
    }

    /// Check if a region is visible within the viewport
    private func isRegionVisible(region: StableRegion, viewBounds: CGRect) -> Bool {
        // Add some margin to catch regions near edges
        let margin: CGFloat = 50
        let expandedBounds = viewBounds.insetBy(dx: -margin, dy: -margin)

        // Check if region's bounding box intersects with view bounds
        return expandedBounds.intersects(region.boundingBox)
    }
}

struct TranslationBox: View {

    let region: StableRegion
    let translation: TranslationResult
    let viewSize: CGSize
    let onTap: () -> Void

    @State private var opacity: Double = 0

    var body: some View {
        // Use the actual quad for precise positioning
        let quad = region.smoothedQuad

        let path = createQuadPath(quad)

        // Calculate bounds from the quad
        let minX = quad.map { $0.x }.min() ?? 0
        let maxX = quad.map { $0.x }.max() ?? 0
        let minY = quad.map { $0.y }.min() ?? 0
        let maxY = quad.map { $0.y }.max() ?? 0

        let quadWidth = maxX - minX
        let quadHeight = maxY - minY
        let centerX = (minX + maxX) / 2
        let centerY = (minY + maxY) / 2

        // Add some padding
        let paddingFactor: CGFloat = 1.15
        let displayWidth = quadWidth * paddingFactor
        let displayHeight = quadHeight * paddingFactor

        ZStack(alignment: .topTrailing) {
            // Use the quad shape for the background
            path
                .fill(Color.black.opacity(0.85))
                .overlay(
                    path
                        .stroke(Color.cyan.opacity(0.6), lineWidth: 2)
                )

            // Translation text overlay - much wider now
            VStack(alignment: .leading, spacing: 2) {
                Text(translation.translation)
                    .font(.system(size: max(16, displayHeight * 0.35), weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(5)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(width: (maxX - minX) + 50, alignment: .leading)  // Use actual width with padding
            .position(x: centerX, y: centerY)

            // Chat icon button
            Button(action: onTap) {
                Image(systemName: "bubble.left.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
                    .padding(8)
                    .background(
                        Circle()
                            .fill(Color.blue)
                            .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 2)
                    )
            }
            .position(x: maxX + 10, y: minY - 10)
        }
        .opacity(opacity)
        .onAppear {
            withAnimation(.easeIn(duration: 0.3)) {
                opacity = 1.0
            }
        }
    }

    /// Create a path from quad points
    private func createQuadPath(_ quad: [CGPoint]) -> Path {
        var path = Path()
        guard quad.count == 4 else { return path }

        // Get bounding box and expand it generously for better coverage
        let minX = quad.map { $0.x }.min() ?? 0
        let maxX = quad.map { $0.x }.max() ?? 0
        let minY = quad.map { $0.y }.min() ?? 0
        let maxY = quad.map { $0.y }.max() ?? 0

        // Add MUCH more padding - especially horizontal for text
        let horizontalPadding: CGFloat = 30  // Very generous horizontal padding
        let verticalPadding: CGFloat = 15    // Good vertical padding

        // Create expanded rectangle
        let expandedQuad = [
            CGPoint(x: minX - horizontalPadding, y: maxY + verticalPadding),  // Top-left
            CGPoint(x: maxX + horizontalPadding, y: maxY + verticalPadding),  // Top-right
            CGPoint(x: maxX + horizontalPadding, y: minY - verticalPadding),  // Bottom-right
            CGPoint(x: minX - horizontalPadding, y: minY - verticalPadding)   // Bottom-left
        ]

        // Create path
        path.move(to: expandedQuad[0])
        for i in 1..<expandedQuad.count {
            path.addLine(to: expandedQuad[i])
        }
        path.closeSubpath()

        return path
    }
}

