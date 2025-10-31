//
//  ChatMessage.swift
//  Rosetta
//
//  Chat message model for contextual conversations
//

import Foundation

struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let role: Role
    let content: String
    let timestamp: Date
    
    enum Role: String, Codable {
        case user
        case assistant
        case system
    }
    
    init(id: UUID = UUID(),
         role: Role,
         content: String,
         timestamp: Date = Date()) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
    }
}

// Chat context for a specific region
struct ChatContext {
    let regionId: UUID
    let originalText: String
    let translatedText: String
    let sourceLanguage: String
    let targetLanguage: String
    let userLocation: String?  // "City, Country" format
    var messages: [ChatMessage]

    init(regionId: UUID,
         originalText: String,
         translatedText: String,
         sourceLanguage: String,
         targetLanguage: String,
         userLocation: String? = nil) {
        self.regionId = regionId
        self.originalText = originalText
        self.translatedText = translatedText
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.userLocation = userLocation

        // Initialize with system message
        var systemPrompt = """
        You are a helpful local guide. The user is looking at translated text in AR. \
        Be concise (≤60 tokens). If it's a sign/label, explain meaning and likely next action. \
        Respond naturally.

        Context:
        - Original text: "\(originalText)"
        - Translation: "\(translatedText)"
        - Source language: \(sourceLanguage)
        - Target language: \(targetLanguage)
        """

        // Add location context if available
        if let location = userLocation {
            systemPrompt += "\n- User's location: \(location)"
        }

        self.messages = [
            ChatMessage(role: .system, content: systemPrompt)
        ]
    }
}

