//
//  ARSessionCoordinator.swift
//  Rosetta
//
//  Coordinates ARKit session and frame processing
//

import ARKit
import Combine

class ARSessionCoordinator: NSObject, ARSessionDelegate, ObservableObject {
    
    // MARK: - Properties
    
    @Published var isSessionRunning = false
    @Published var trackingState: ARCamera.TrackingState?

    private let textDetector: TextDetector
    let regionStabilizer: RegionStabilizer // Public for view size updates
    
    private var frameCount: UInt64 = 0
    private let frameThrottle: UInt64 = 10 // Process every 10th frame (~3Hz at 30fps) - balance accuracy and performance
    
    // Background queue for frame processing
    private let processingQueue = DispatchQueue(label: "com.lingolens.frameprocessing", qos: .userInitiated)
    
    // Callback for stable regions
    var onStableRegionsUpdate: (([StableRegion]) -> Void)?

    // Processing control
    private var shouldProcessFrames = true
    private var isProcessingFrame = false  // Track if we're currently processing a frame

    // MARK: - Initialization
    
    override init() {
        self.textDetector = TextDetector()
        self.regionStabilizer = RegionStabilizer()
        super.init()
        
        setupTextDetector()
    }
    
    // MARK: - Setup
    
    private func setupTextDetector() {
        textDetector.onDetections = { [weak self] observations in
            guard let self = self else { return }

            // Process observations through stabilizer
            let stableRegions = self.regionStabilizer.process(observations)

            // Notify on main thread
            DispatchQueue.main.async {
                self.onStableRegionsUpdate?(stableRegions)
            }
        }
    }
    
    // MARK: - ARSessionDelegate

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        frameCount += 1

        // Note: viewSize is now set by the SwiftUI view for proper coordinate conversion

        // Throttle frame processing to avoid overwhelming the system
        // Note: We can experiment with removing throttling if performance is good
        guard frameCount % frameThrottle == 0 else { return }

        // Update tracking state
        DispatchQueue.main.async { [weak self] in
            self?.trackingState = frame.camera.trackingState
        }

        // Skip processing if paused (during UI interactions)
        guard shouldProcessFrames else { return }

        // Skip if we're already processing a frame to prevent ARFrame retention
        guard !isProcessingFrame else { return }

        // Mark as processing
        isProcessingFrame = true

        // Extract just the pixel buffer and orientation - don't retain the entire frame
        let pixelBuffer = frame.capturedImage
        let orientation = CGImagePropertyOrientation.up

        // Process on background queue without retaining the frame
        processingQueue.async { [weak self] in
            guard let self = self else { return }

            // Pass only the pixel buffer to avoid retaining frames
            self.textDetector.detectText(pixelBuffer: pixelBuffer, orientation: orientation)

            // Mark as done processing
            self.isProcessingFrame = false
        }
    }
    
    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        // Handle new anchors if needed
    }
    
    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        // Handle anchor updates if needed
    }
    
    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        // Handle removed anchors if needed
    }
    
    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        DispatchQueue.main.async { [weak self] in
            self?.trackingState = camera.trackingState
            
            switch camera.trackingState {
            case .normal:
                print("✅ AR tracking: Normal")
            case .notAvailable:
                print("⚠️ AR tracking: Not available")
            case .limited(let reason):
                print("⚠️ AR tracking limited: \(reason)")
            }
        }
    }
    
    func sessionWasInterrupted(_ session: ARSession) {
        DispatchQueue.main.async { [weak self] in
            self?.isSessionRunning = false
        }
    }
    
    func sessionInterruptionEnded(_ session: ARSession) {
        DispatchQueue.main.async { [weak self] in
            self?.isSessionRunning = true
        }
    }
    
    func session(_ session: ARSession, didFailWithError error: Error) {
        print("❌ AR Session error: \(error.localizedDescription)")
    }
    
    // MARK: - Public Methods

    /// Set source language for text recognition
    func setSourceLanguage(_ languageCode: String?) {
        textDetector.sourceLanguageCode = languageCode
        regionStabilizer.sourceLanguageFilter = languageCode
    }

    /// Set target language to blacklist (skip detecting text in target language)
    func setTargetLanguage(_ languageCode: String) {
        regionStabilizer.targetLanguageBlacklist = languageCode
    }

    /// Pause frame processing (for UI interactions)
    func pauseProcessing() {
        shouldProcessFrames = false
        print("⏸️ Processing paused")
    }

    /// Resume frame processing
    func resumeProcessing() {
        shouldProcessFrames = true
        print("▶️ Processing resumed")
    }

    /// Reset stabilizer state
    func reset() {
        regionStabilizer.reset()
        frameCount = 0
    }
}

