//
//  LanguageDatabase.swift
//  Rosetta
//
//  Comprehensive database of 100+ languages with metadata
//

import Foundation

struct LanguageDatabase {
    
    // MARK: - All Supported Languages
    
    static let allLanguages: [Language] = [
        // Auto-detect option
        Language.autoDetect,
        
        // Major World Languages (A-Z by English name)
        Language(code: "af", name: "Afrikaans", flag: "🇿🇦"),
        Language(code: "sq", name: "Albanian", flag: "🇦🇱"),
        Language(code: "am", name: "Amharic", flag: "🇪🇹"),
        Language(code: "ar", name: "Arabic", flag: "🇸🇦"),
        Language(code: "hy", name: "Armenian", flag: "🇦🇲"),
        Language(code: "az", name: "Azerbaijani", flag: "🇦🇿"),
        Language(code: "eu", name: "Basque", flag: "🏴"),
        Language(code: "be", name: "Belarusian", flag: "🇧🇾"),
        Language(code: "bn", name: "Bengali", flag: "🇧🇩"),
        Language(code: "bs", name: "Bosnian", flag: "🇧🇦"),
        Language(code: "bg", name: "Bulgarian", flag: "🇧🇬"),
        Language(code: "ca", name: "Catalan", flag: "🇪🇸"),
        Language(code: "ceb", name: "Cebuano", flag: "🇵🇭"),
        Language(code: "ny", name: "Chichewa", flag: "🇲🇼"),
        Language(code: "zh", name: "Chinese (Simplified)", flag: "🇨🇳"),
        Language(code: "zh-TW", name: "Chinese (Traditional)", flag: "🇹🇼"),
        Language(code: "co", name: "Corsican", flag: "🇫🇷"),
        Language(code: "hr", name: "Croatian", flag: "🇭🇷"),
        Language(code: "cs", name: "Czech", flag: "🇨🇿"),
        Language(code: "da", name: "Danish", flag: "🇩🇰"),
        Language(code: "nl", name: "Dutch", flag: "🇳🇱"),
        Language(code: "en", name: "English", flag: "🇺🇸"),
        Language(code: "eo", name: "Esperanto", flag: "🌍"),
        Language(code: "et", name: "Estonian", flag: "🇪🇪"),
        Language(code: "tl", name: "Filipino", flag: "🇵🇭"),
        Language(code: "fi", name: "Finnish", flag: "🇫🇮"),
        Language(code: "fr", name: "French", flag: "🇫🇷"),
        Language(code: "fy", name: "Frisian", flag: "🇳🇱"),
        Language(code: "gl", name: "Galician", flag: "🇪🇸"),
        Language(code: "ka", name: "Georgian", flag: "🇬🇪"),
        Language(code: "de", name: "German", flag: "🇩🇪"),
        Language(code: "el", name: "Greek", flag: "🇬🇷"),
        Language(code: "gu", name: "Gujarati", flag: "🇮🇳"),
        Language(code: "ht", name: "Haitian Creole", flag: "🇭🇹"),
        Language(code: "ha", name: "Hausa", flag: "🇳🇬"),
        Language(code: "haw", name: "Hawaiian", flag: "🇺🇸"),
        Language(code: "he", name: "Hebrew", flag: "🇮🇱"),
        Language(code: "hi", name: "Hindi", flag: "🇮🇳"),
        Language(code: "hmn", name: "Hmong", flag: "🇨🇳"),
        Language(code: "hu", name: "Hungarian", flag: "🇭🇺"),
        Language(code: "is", name: "Icelandic", flag: "🇮🇸"),
        Language(code: "ig", name: "Igbo", flag: "🇳🇬"),
        Language(code: "id", name: "Indonesian", flag: "🇮🇩"),
        Language(code: "ga", name: "Irish", flag: "🇮🇪"),
        Language(code: "it", name: "Italian", flag: "🇮🇹"),
        Language(code: "ja", name: "Japanese", flag: "🇯🇵"),
        Language(code: "jw", name: "Javanese", flag: "🇮🇩"),
        Language(code: "kn", name: "Kannada", flag: "🇮🇳"),
        Language(code: "kk", name: "Kazakh", flag: "🇰🇿"),
        Language(code: "km", name: "Khmer", flag: "🇰🇭"),
        Language(code: "rw", name: "Kinyarwanda", flag: "🇷🇼"),
        Language(code: "ko", name: "Korean", flag: "🇰🇷"),
        Language(code: "ku", name: "Kurdish", flag: "🇮🇶"),
        Language(code: "ky", name: "Kyrgyz", flag: "🇰🇬"),
        Language(code: "lo", name: "Lao", flag: "🇱🇦"),
        Language(code: "la", name: "Latin", flag: "🇻🇦"),
        Language(code: "lv", name: "Latvian", flag: "🇱🇻"),
        Language(code: "lt", name: "Lithuanian", flag: "🇱🇹"),
        Language(code: "lb", name: "Luxembourgish", flag: "🇱🇺"),
        Language(code: "mk", name: "Macedonian", flag: "🇲🇰"),
        Language(code: "mg", name: "Malagasy", flag: "🇲🇬"),
        Language(code: "ms", name: "Malay", flag: "🇲🇾"),
        Language(code: "ml", name: "Malayalam", flag: "🇮🇳"),
        Language(code: "mt", name: "Maltese", flag: "🇲🇹"),
        Language(code: "mi", name: "Maori", flag: "🇳🇿"),
        Language(code: "mr", name: "Marathi", flag: "🇮🇳"),
        Language(code: "mn", name: "Mongolian", flag: "🇲🇳"),
        Language(code: "my", name: "Myanmar (Burmese)", flag: "🇲🇲"),
        Language(code: "ne", name: "Nepali", flag: "🇳🇵"),
        Language(code: "no", name: "Norwegian", flag: "🇳🇴"),
        Language(code: "or", name: "Odia (Oriya)", flag: "🇮🇳"),
        Language(code: "ps", name: "Pashto", flag: "🇦🇫"),
        Language(code: "fa", name: "Persian", flag: "🇮🇷"),
        Language(code: "pl", name: "Polish", flag: "🇵🇱"),
        Language(code: "pt", name: "Portuguese", flag: "🇵🇹"),
        Language(code: "pa", name: "Punjabi", flag: "🇮🇳"),
        Language(code: "ro", name: "Romanian", flag: "🇷🇴"),
        Language(code: "ru", name: "Russian", flag: "🇷🇺"),
        Language(code: "sm", name: "Samoan", flag: "🇼🇸"),
        Language(code: "gd", name: "Scots Gaelic", flag: "🏴󐁧󐁢󐁳󐁣󐁴󐁿"),
        Language(code: "sr", name: "Serbian", flag: "🇷🇸"),
        Language(code: "st", name: "Sesotho", flag: "🇱🇸"),
        Language(code: "sn", name: "Shona", flag: "🇿🇼"),
        Language(code: "sd", name: "Sindhi", flag: "🇵🇰"),
        Language(code: "si", name: "Sinhala", flag: "🇱🇰"),
        Language(code: "sk", name: "Slovak", flag: "🇸🇰"),
        Language(code: "sl", name: "Slovenian", flag: "🇸🇮"),
        Language(code: "so", name: "Somali", flag: "🇸🇴"),
        Language(code: "es", name: "Spanish", flag: "🇪🇸"),
        Language(code: "su", name: "Sundanese", flag: "🇮🇩"),
        Language(code: "sw", name: "Swahili", flag: "🇰🇪"),
        Language(code: "sv", name: "Swedish", flag: "🇸🇪"),
        Language(code: "tg", name: "Tajik", flag: "🇹🇯"),
        Language(code: "ta", name: "Tamil", flag: "🇮🇳"),
        Language(code: "tt", name: "Tatar", flag: "🇷🇺"),
        Language(code: "te", name: "Telugu", flag: "🇮🇳"),
        Language(code: "th", name: "Thai", flag: "🇹🇭"),
        Language(code: "tr", name: "Turkish", flag: "🇹🇷"),
        Language(code: "tk", name: "Turkmen", flag: "🇹🇲"),
        Language(code: "uk", name: "Ukrainian", flag: "🇺🇦"),
        Language(code: "ur", name: "Urdu", flag: "🇵🇰"),
        Language(code: "ug", name: "Uyghur", flag: "🇨🇳"),
        Language(code: "uz", name: "Uzbek", flag: "🇺🇿"),
        Language(code: "vi", name: "Vietnamese", flag: "🇻🇳"),
        Language(code: "cy", name: "Welsh", flag: "🏴󐁧󐁢󐁷󐁬󐁳󐁿"),
        Language(code: "xh", name: "Xhosa", flag: "🇿🇦"),
        Language(code: "yi", name: "Yiddish", flag: "🇮🇱"),
        Language(code: "yo", name: "Yoruba", flag: "🇳🇬"),
        Language(code: "zu", name: "Zulu", flag: "🇿🇦"),
    ]
    
    // MARK: - Helper Methods
    
    /// Get language by code
    static func language(forCode code: String) -> Language? {
        allLanguages.first { $0.code.lowercased() == code.lowercased() }
    }
    
    /// Get default source language (auto-detect)
    static var defaultSource: Language {
        Language.autoDetect
    }
    
    /// Get default target language based on device locale
    static var defaultTarget: Language {
        let preferredLanguage = Locale.current.language.languageCode?.identifier ?? "en"
        return language(forCode: preferredLanguage) ?? language(forCode: "en")!
    }
    
    /// Search languages by name or code
    static func search(_ query: String) -> [Language] {
        guard !query.isEmpty else { return allLanguages }
        
        let lowercasedQuery = query.lowercased()
        return allLanguages.filter {
            $0.name.lowercased().contains(lowercasedQuery) ||
            $0.code.lowercased().contains(lowercasedQuery)
        }
    }
    
    /// Popular languages for quick access
    static let popularLanguages: [Language] = [
        language(forCode: "en")!,
        language(forCode: "es")!,
        language(forCode: "fr")!,
        language(forCode: "de")!,
        language(forCode: "it")!,
        language(forCode: "pt")!,
        language(forCode: "ru")!,
        language(forCode: "ja")!,
        language(forCode: "ko")!,
        language(forCode: "zh")!,
        language(forCode: "ar")!,
        language(forCode: "hi")!,
    ]
}

