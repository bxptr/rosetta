//
//  Language.swift
//  Rosetta
//
//  Language model with ISO 639-1 codes and flag emojis
//

import Foundation

struct Language: Identifiable, Hashable, Codable {
    let id: String // Same as code
    let code: String // ISO 639-1 code (e.g., "en", "es")
    let name: String // Full name (e.g., "English", "Spanish")
    let flag: String // Flag emoji (e.g., "🇺🇸", "🇪🇸")
    
    init(code: String, name: String, flag: String) {
        self.code = code
        self.name = name
        self.flag = flag
        self.id = code
    }
    
    // Special "auto-detect" language option
    static let autoDetect = Language(code: "auto", name: "Auto-detect", flag: "🌐")
}


