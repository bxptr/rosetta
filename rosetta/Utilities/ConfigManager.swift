//
//  ConfigManager.swift
//  Rosetta
//
//  Manages configuration from Config.plist
//

import Foundation

enum ConfigError: Error {
    case missingConfigFile
    case missingAPIKey
    case invalidConfigFormat
}

class ConfigManager {

    nonisolated static let shared = ConfigManager()

    private var config: [String: Any]?

    nonisolated private init() {
        loadConfig()
    }
    
    /// Load configuration from Config.plist
    nonisolated private func loadConfig() {
        guard let path = Bundle.main.path(forResource: "Config", ofType: "plist"),
              let data = FileManager.default.contents(atPath: path),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            print("⚠️ Warning: Config.plist not found. Please copy Config.plist.template to Config.plist and add your API key.")
            return
        }
        
        config = plist
    }
    
    /// Get Gemini API key
    nonisolated var geminiAPIKey: String {
        get throws {
            guard let config = config else {
                throw ConfigError.missingConfigFile
            }
            
            guard let apiKey = config["GEMINI_API_KEY"] as? String,
                  !apiKey.isEmpty,
                  apiKey != "YOUR_API_KEY_HERE" else {
                throw ConfigError.missingAPIKey
            }
            
            return apiKey
        }
    }
    
    /// Check if configuration is valid
    var isConfigured: Bool {
        do {
            _ = try geminiAPIKey
            return true
        } catch {
            return false
        }
    }
}

