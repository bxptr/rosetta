//
//  TextDetector.swift
//  Rosetta
//
//  Vision-based text detection pipeline
//

import Vision
import ARKit
import CoreImage

class TextDetector {

    // MARK: - Properties

    var sourceLanguageCode: String? {
        didSet {
            updateRecognitionLanguages()
        }
    }

    private var textRequest: VNRecognizeTextRequest?
    private var mlKitDetector: MLKitTextDetector?
    private var useMLKit = true  // Use ML Kit by default for better script support

    // Callback for detection results
    var onDetections: (([TextObservation]) -> Void)?
    
    // MARK: - Initialization
    
    init() {
        setupTextRecognition()
        setupMLKit()
    }
    
    // MARK: - Setup
    
    private func setupTextRecognition() {
        let request = VNRecognizeTextRequest { [weak self] request, error in
            guard let self = self else { return }

            if let error = error {
                print("❌ Text recognition error: \(error.localizedDescription)")
                return
            }

            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                return
            }

            // Filter by confidence threshold
            let filteredObservations = observations.filter { observation in
                observation.confidence >= 0.5 // Lower threshold for better detection
            }

            // Convert to unified TextObservation format
            let textObservations = filteredObservations.map { TextObservation(from: $0) }

            // Debug logging - show all detections including filtered out ones
            if !observations.isEmpty {
                print("🔍 Vision detected \(observations.count) total text regions (\(filteredObservations.count) above threshold)")
                for obs in textObservations.prefix(5) {
                    print("   ✓ \"\(obs.text)\" (confidence: \(String(format: "%.2f", obs.confidence)))")
                }
            }

            // Notify callback
            self.onDetections?(textObservations)
        }

        // Configure for better accuracy
        request.recognitionLevel = .accurate // Use accurate mode for better detection
        request.usesLanguageCorrection = false // Disable for multi-script detection
        request.minimumTextHeight = 0.005 // Normalized height (0.5% of image) - lower to catch smaller text

        // CRITICAL: Enable automatic language detection for all scripts
        request.automaticallyDetectsLanguage = true

        // Use latest revision for best multi-script support
        if #available(iOS 16.0, *) {
            request.revision = VNRecognizeTextRequestRevision3
        }

        // Set recognition languages if specified
        updateRecognitionLanguages()

        self.textRequest = request
    }
    
    private func updateRecognitionLanguages() {
        guard let request = textRequest else { return }

        // Debug: Check what languages Vision actually supports
        if let supported = try? request.supportedRecognitionLanguages() {
            print("📝 Vision supported languages (\(supported.count)): \(supported.joined(separator: ", "))")
        }

        if let languageCode = sourceLanguageCode, languageCode != "auto" {
            // Set specific language for better accuracy
            request.recognitionLanguages = [languageCode]
            // Disable automatic detection when user specifies a language
            request.automaticallyDetectsLanguage = false
            print("📝 Text recognition language set to: \(languageCode)")
        } else {
            // For auto-detect mode: Use ALL supported languages explicitly
            if let supported = try? request.supportedRecognitionLanguages(), !supported.isEmpty {
                request.recognitionLanguages = supported
                request.automaticallyDetectsLanguage = true
                print("📝 Text recognition enabled for ALL \(supported.count) supported languages")
            } else {
                // Fallback
                request.recognitionLanguages = []
                request.automaticallyDetectsLanguage = true
                print("📝 Text recognition in automatic detection mode")
            }
        }
    }
    
    // MARK: - Detection

    private func setupMLKit() {
        // Initialize ML Kit with Devanagari support by default
        mlKitDetector = MLKitTextDetector(script: .devanagari)

        // Set up callback to convert ML Kit results to unified TextObservation format
        mlKitDetector?.onDetections = { [weak self] detections in
            guard let self = self else { return }

            // Filter by confidence threshold
            let filteredDetections = detections.filter { $0.confidence >= 0.5 }

            // Convert to unified TextObservation format
            let textObservations = filteredDetections.map { TextObservation(from: $0) }

            print("🔍 ML Kit detected \(detections.count) total text regions (\(filteredDetections.count) above threshold)")
            for obs in textObservations.prefix(5) {
                print("   ✓ \"\(obs.text)\" (confidence: \(String(format: "%.2f", obs.confidence)))")
            }

            // Notify callback
            self.onDetections?(textObservations)
        }
    }

    /// Detect text in a pixel buffer
    func detectText(pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation) {
        if useMLKit, let mlKit = mlKitDetector {
            // Use ML Kit for better multi-script support (including Hindi/Devanagari)
            mlKit.detectText(pixelBuffer: pixelBuffer, orientation: orientation)
        } else {
            // Fallback to Vision framework
            guard let request = textRequest else { return }

            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: orientation, options: [:])

            do {
                try handler.perform([request])
            } catch {
                print("❌ Failed to perform text detection: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - ML Kit to Vision Adapter
// Since we can't create real VNRecognizedTextObservation objects,
// we need to modify the pipeline to work with MLKitDetection directly
// This will be handled in the next step by updating RegionStabilizer

