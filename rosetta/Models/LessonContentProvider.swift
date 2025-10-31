import Foundation

/// Loads lesson markdown content from bundled resources and caches it in-memory for reuse.
final class LessonContentProvider {
    static let shared = LessonContentProvider()

    private let bundle: Bundle
    private var cache: [String: String] = [:]
    private let queue = DispatchQueue(label: "com.lingolens.lessoncontent", attributes: .concurrent)

    private init() {
        #if SWIFT_PACKAGE
        bundle = Bundle.module
        #else
        bundle = Bundle.main
        #endif
    }

    func content(for resource: String) -> String {
        if let cached = cachedContent(for: resource) {
            return cached
        }

        let fallback = "Lesson content unavailable."

        guard let url = resolveURL(for: resource) else {
            store(fallback, for: resource)
            return fallback
        }

        do {
            let data = try Data(contentsOf: url)
            let string = String(decoding: data, as: UTF8.self)
            store(string, for: resource)
            return string
        } catch {
            store(fallback, for: resource)
            return fallback
        }
    }

    private func cachedContent(for resource: String) -> String? {
        var result: String?
        queue.sync {
            result = cache[resource]
        }
        return result
    }

    private func store(_ content: String, for resource: String) {
        queue.async(flags: .barrier) {
            self.cache[resource] = content
        }
    }

    private func resolveURL(for resource: String) -> URL? {
        let components = resource.split(separator: "/")
        let fileName = components.last.map(String.init) ?? resource
        let nestedDirectory = components.dropLast().joined(separator: "/")

        var lookupPaths: [(String, String?)] = []

        if !nestedDirectory.isEmpty {
            lookupPaths.append((fileName, "Lessons/\(nestedDirectory)"))
        }

        lookupPaths.append((fileName, "Lessons"))
        lookupPaths.append((fileName, nil))

        if resource != fileName {
            lookupPaths.append((resource.replacingOccurrences(of: "/", with: "-"), "Lessons"))
        }

        for (name, directory) in lookupPaths {
            if let url = bundle.url(forResource: name, withExtension: "md", subdirectory: directory) {
                return url
            }
        }

        return nil
    }
}
