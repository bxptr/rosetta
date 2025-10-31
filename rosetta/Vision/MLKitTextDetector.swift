//
//  MLKitTextDetector.swift
//  Rosetta
//
//  Google ML Kit text detection for non-Latin scripts (Hindi, Arabic, etc.)
//

import Foundation
import UIKit
import CoreImage
import MLKitTextRecognition
import MLKitTextRecognitionDevanagari
import MLKitTextRecognitionChinese
import MLKitTextRecognitionJapanese
import MLKitTextRecognitionKorean
import MLKitVision

// Custom result type to match our needs
struct MLKitDetection {
    let text: String
    let confidence: Float
    let boundingBox: CGRect  // Normalized coordinates (0-1)
    let cornerPoints: [CGPoint]  // Normalized quad points
}

class MLKitTextDetector {

    private var currentRecognizer: TextRecognizer
    private var currentScript: Script = .devanagari

    // Callback for detection results
    var onDetections: (([MLKitDetection]) -> Void)?

    enum Script {
        case latin
        case devanagari  // Hindi
        case chinese
        case japanese
        case korean

        var recognizer: TextRecognizer {
            switch self {
            case .latin:
                let options = TextRecognizerOptions()
                return TextRecognizer.textRecognizer(options: options)
            case .devanagari:
                let options = DevanagariTextRecognizerOptions()
                return TextRecognizer.textRecognizer(options: options)
            case .chinese:
                let options = ChineseTextRecognizerOptions()
                return TextRecognizer.textRecognizer(options: options)
            case .japanese:
                let options = JapaneseTextRecognizerOptions()
                return TextRecognizer.textRecognizer(options: options)
            case .korean:
                let options = KoreanTextRecognizerOptions()
                return TextRecognizer.textRecognizer(options: options)
            }
        }
    }

    init(script: Script = .devanagari) {
        self.currentScript = script
        self.currentRecognizer = script.recognizer
        print("📱 ML Kit initialized with \(script) script support")
    }

    /// Switch to a different script recognizer
    func setScript(_ script: Script) {
        guard script != currentScript else { return }
        currentScript = script
        currentRecognizer = script.recognizer
        print("📱 ML Kit switched to \(script) script")
    }

    /// Detect text in a pixel buffer
    func detectText(pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation = .up) {
        // Convert pixel buffer to UIImage
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext(options: [.useSoftwareRenderer: false])

        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            print("❌ Failed to create CGImage from pixel buffer")
            return
        }

        let uiImage = UIImage(cgImage: cgImage, scale: 1.0, orientation: .up)
        let visionImage = VisionImage(image: uiImage)
        visionImage.orientation = imageOrientation(from: orientation)

        // Get image dimensions for normalization
        let imageWidth = CGFloat(CVPixelBufferGetWidth(pixelBuffer))
        let imageHeight = CGFloat(CVPixelBufferGetHeight(pixelBuffer))

        // Process asynchronously
        currentRecognizer.process(visionImage) { [weak self] result, error in
            guard let self = self else { return }

            if let error = error {
                print("❌ ML Kit text recognition error: \(error.localizedDescription)")
                return
            }

            guard let result = result else { return }

            // Convert ML Kit results to our format
            var detections: [MLKitDetection] = []

            for block in result.blocks {
                // Normalize bounding box to 0-1 range
                let normalizedBox = CGRect(
                    x: block.frame.origin.x / imageWidth,
                    y: block.frame.origin.y / imageHeight,
                    width: block.frame.width / imageWidth,
                    height: block.frame.height / imageHeight
                )

                // Normalize corner points
                var normalizedCorners: [CGPoint] = []
                let corners = block.cornerPoints
                normalizedCorners = corners.map { nsValue in
                    let point = nsValue.cgPointValue
                    return CGPoint(
                        x: point.x / imageWidth,
                        y: point.y / imageHeight
                    )
                }

                // Use frame corners if cornerPoints not available
                if normalizedCorners.isEmpty {
                    let frame = block.frame
                    normalizedCorners = [
                        CGPoint(x: frame.minX / imageWidth, y: frame.minY / imageHeight),
                        CGPoint(x: frame.maxX / imageWidth, y: frame.minY / imageHeight),
                        CGPoint(x: frame.maxX / imageWidth, y: frame.maxY / imageHeight),
                        CGPoint(x: frame.minX / imageWidth, y: frame.maxY / imageHeight)
                    ]
                }

                let detection = MLKitDetection(
                    text: block.text,
                    confidence: 1.0, // ML Kit TextBlock does not expose confidence; assume high confidence
                    boundingBox: normalizedBox,
                    cornerPoints: normalizedCorners
                )

                detections.append(detection)
            }

            if !detections.isEmpty {
                print("🔍 ML Kit detected \(detections.count) text blocks")
                for detection in detections.prefix(5) {
                    print("   ✓ \"\(detection.text)\" (confidence: \(String(format: "%.2f", detection.confidence)))")
                }
            }

            // Notify callback
            self.onDetections?(detections)
        }
    }

    private func imageOrientation(from cgOrientation: CGImagePropertyOrientation) -> UIImage.Orientation {
        switch cgOrientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        }
    }
}
