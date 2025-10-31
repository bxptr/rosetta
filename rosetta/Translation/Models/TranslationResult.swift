//
//  TranslationResult.swift
//  Rosetta
//
//  Translation result from Gemini API
//

import Foundation

struct TranslationResult: Codable, Equatable {
    let translation: String
    let summary: String
    let sourceLanguage: String
    let targetLanguage: String
    let timestamp: Date
    
    init(translation: String,
         summary: String,
         sourceLanguage: String,
         targetLanguage: String,
         timestamp: Date = Date()) {
        self.translation = translation
        self.summary = summary
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.timestamp = timestamp
    }
}

// Response from Gemini API (structured JSON mode)
struct GeminiTranslationResponse: Codable {
    let translation: String
    let summary: String
}

