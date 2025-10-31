//
//  GeminiClient.swift
//  Rosetta
//
//  Gemini 2.5 Flash API client for translation and chat
//

import Foundation

enum GeminiError: Error {
    case missingAPIKey
    case invalidResponse
    case networkError(Error)
    case apiError(String)
    case decodingError(Error)
}

class GeminiClient {
    
    // MARK: - Properties
    
    private let apiKey: String
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta"
    private let model = "gemini-2.5-flash"
    
    private let session: URLSession
    
    // MARK: - Initialization

    nonisolated init() throws {
        self.apiKey = try ConfigManager.shared.geminiAPIKey

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - Translation
    
    /// Translate text with Gemini
    func translateText(
        text: String,
        sourceLanguage: String?,
        targetLanguage: String
    ) async throws -> TranslationResult {
        
        let source = sourceLanguage ?? "auto"
        let prompt = buildTranslationPrompt(text: text, source: source, target: targetLanguage)
        
        let response: GeminiTranslationResponse = try await generateContent(
            prompt: prompt,
            useStructuredOutput: true
        )
        
        return TranslationResult(
            translation: response.translation,
            summary: response.summary,
            sourceLanguage: source,
            targetLanguage: targetLanguage
        )
    }
    
    /// Chat about a region
    func chat(
        messages: [ChatMessage],
        context: ChatContext? = nil
    ) async throws -> String {
        
        // Build conversation history
        let geminiMessages = messages.map { message -> [String: Any] in
            let role: String
            switch message.role {
            case .user:
                role = "user"
            case .assistant:
                role = "model"
            case .system:
                role = "user" // Gemini uses "user" for system messages
            }
            
            return [
                "role": role,
                "parts": [["text": message.content]]
            ]
        }
        
        let requestBody: [String: Any] = [
            "contents": geminiMessages
        ]
        
        let response = try await makeRequest(body: requestBody)
        
        // Extract text from response
        guard let candidates = response["candidates"] as? [[String: Any]],
              let firstCandidate = candidates.first,
              let content = firstCandidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let text = parts.first?["text"] as? String else {
            throw GeminiError.invalidResponse
        }
        
        return text
    }
    
    // MARK: - Private Methods
    
    private func buildTranslationPrompt(text: String, source: String, target: String) -> String {
        return """
        Translate the following text from \(source) to \(target).
        Provide both a translation and a brief summary (≤20 words) that explains what this text is about.
        
        Text:
        \"\"\"
        \(text)
        \"\"\"
        
        Respond as JSON with these exact keys:
        - "translation": the translated text
        - "summary": a brief explanation of what this text is about (≤20 words)
        """
    }
    
    private func generateContent<T: Decodable>(
        prompt: String,
        useStructuredOutput: Bool = false
    ) async throws -> T {
        
        var requestBody: [String: Any] = [
            "contents": [[
                "role": "user",
                "parts": [["text": prompt]]
            ]]
        ]
        
        if useStructuredOutput {
            requestBody["generationConfig"] = [
                "response_mime_type": "application/json"
            ]
        }
        
        let response = try await makeRequest(body: requestBody)
        
        // Extract the generated text
        guard let candidates = response["candidates"] as? [[String: Any]],
              let firstCandidate = candidates.first,
              let content = firstCandidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let text = parts.first?["text"] as? String else {
            throw GeminiError.invalidResponse
        }
        
        // Decode the JSON response
        guard let data = text.data(using: .utf8) else {
            throw GeminiError.invalidResponse
        }
        
        do {
            let decoded = try JSONDecoder().decode(T.self, from: data)
            return decoded
        } catch {
            print("❌ Decoding error: \(error)")
            print("Response text: \(text)")
            throw GeminiError.decodingError(error)
        }
    }
    
    private func makeRequest(body: [String: Any]) async throws -> [String: Any] {
        let endpoint = "\(baseURL)/models/\(model):generateContent?key=\(apiKey)"
        
        guard let url = URL(string: endpoint) else {
            throw GeminiError.apiError("Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            throw GeminiError.networkError(error)
        }
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw GeminiError.invalidResponse
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                // Try to parse error message
                if let errorDict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = errorDict["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    throw GeminiError.apiError("API Error: \(message)")
                }
                throw GeminiError.apiError("HTTP \(httpResponse.statusCode)")
            }
            
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw GeminiError.invalidResponse
            }
            
            return json
            
        } catch let error as GeminiError {
            throw error
        } catch {
            throw GeminiError.networkError(error)
        }
    }
}

