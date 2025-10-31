//
//  Lesson.swift
//  Rosetta
//
//  Models for the lessons feature
//

import Foundation

enum LessonDifficulty: String, Codable {
    case beginner = "Beginner"
    case intermediate = "Intermediate"
    case advanced = "Advanced"

    var color: String {
        switch self {
        case .beginner: return "green"
        case .intermediate: return "orange"
        case .advanced: return "red"
        }
    }
}

struct LessonLanguage: Identifiable, Codable {
    let id: String // Language code like "es", "hi"
    let name: String
    let nativeName: String
    let flag: String
    let gradientColors: [String] // Hex colors for gradient
    var lessons: [Lesson]

    static let allLanguages: [LessonLanguage] = LessonLibraryLoader.shared.languages
}

struct Lesson: Identifiable, Codable {
    let id: String
    let title: String
    let description: String
    let difficulty: LessonDifficulty
    let estimatedMinutes: Int
    let contentFilename: String

    var content: String {
        LessonContentProvider.shared.content(for: contentFilename)
    }

}

// MARK: - Lesson Library Loader

final class LessonLibraryLoader {
    static let shared = LessonLibraryLoader()

    private let bundle: Bundle
    private var cachedLanguages: [LessonLanguage]?

    private init() {
        #if SWIFT_PACKAGE
        bundle = Bundle.module
        #else
        bundle = Bundle.main
        #endif
    }

    var languages: [LessonLanguage] {
        if let cached = cachedLanguages {
            return cached
        }

        if let languages = loadFromBundle() {
            cachedLanguages = languages
            return languages
        }

        if let languages = loadFromEmbeddedJSON() {
            cachedLanguages = languages
            return languages
        }

        cachedLanguages = []
        return []
    }

    private func loadFromBundle() -> [LessonLanguage]? {
        guard let url = bundle.url(
            forResource: "lessons-index",
            withExtension: "json",
            subdirectory: "Lessons"
        ) else {
            debugPrint("LessonLibraryLoader: lessons-index.json not found in bundle; falling back to embedded data")
            return nil
        }

        do {
            let data = try Data(contentsOf: url)
            return try decodeLanguages(from: data)
        } catch {
            debugPrint("LessonLibraryLoader: Failed to decode bundled lessons-index.json - \(error)")
            return nil
        }
    }

    private func loadFromEmbeddedJSON() -> [LessonLanguage]? {
        guard let data = LessonLibraryData.embeddedJSON.data(using: .utf8) else {
            debugPrint("LessonLibraryLoader: Embedded JSON data is unavailable")
            return nil
        }

        do {
            return try decodeLanguages(from: data)
        } catch {
            debugPrint("LessonLibraryLoader: Failed to decode embedded JSON - \(error)")
            return nil
        }
    }

    private func decodeLanguages(from data: Data) throws -> [LessonLanguage] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .useDefaultKeys
        return try decoder.decode([LessonLanguage].self, from: data)
    }
}
