//
//  TranslationQueue.swift
//  Rosetta
//
//  Manages translation requests with LRU cache and concurrency limiting
//

import Foundation
import Combine

actor TranslationQueue {
    
    // MARK: - Properties
    
    private let geminiClient: GeminiClient
    private var cache: LRUCache<String, TranslationResult>
    private var inFlightRequests: [String: Task<TranslationResult, Error>] = [:]
    private var pendingRequests: [(String, StableRegion, String, String)] = []
    
    private let maxConcurrentRequests = 2
    private let cacheSize = 256
    private let cacheTTL: TimeInterval = 15 * 60 // 15 minutes
    
    private var currentRequestCount = 0
    
    // MARK: - Initialization
    
    init() throws {
        self.geminiClient = try GeminiClient()
        self.cache = LRUCache(capacity: cacheSize, ttl: cacheTTL)
    }
    
    // MARK: - Public Methods
    
    /// Request translation for a region
    func requestTranslation(
        for region: StableRegion,
        sourceLanguage: String?,
        targetLanguage: String
    ) async throws -> TranslationResult {

        let cacheKey = generateCacheKey(
            text: region.normalizedText,
            source: sourceLanguage ?? "auto",
            target: targetLanguage
        )

        // Check exact cache match first
        if let cached = await cache.get(cacheKey) {
            print("💰 Cache hit (exact): \"\(region.text)\"")
            return cached
        }

        // Check for fuzzy cache match (for OCR errors)
        if let fuzzyMatch = await findFuzzyMatch(
            text: region.normalizedText,
            source: sourceLanguage ?? "auto",
            target: targetLanguage
        ) {
            print("💰 Cache hit (fuzzy): \"\(region.text)\" matched cached text")
            return fuzzyMatch
        }

        // Check if request is already in-flight
        if let existingTask = inFlightRequests[cacheKey] {
            return try await existingTask.value
        }

        // Check concurrency limit
        if currentRequestCount >= maxConcurrentRequests {
            // Queue for later
            return try await queueRequest(
                cacheKey: cacheKey,
                region: region,
                sourceLanguage: sourceLanguage ?? "auto",
                targetLanguage: targetLanguage
            )
        }

        // Execute immediately
        print("🌐 API call for: \"\(region.text)\"")
        return try await executeTranslation(
            cacheKey: cacheKey,
            text: region.text,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )
    }
    
    /// Clear expired cache entries
    func cleanupCache() async {
        await cache.cleanup()
    }
    
    /// Reset all state
    func reset() async {
        inFlightRequests.removeAll()
        pendingRequests.removeAll()
        currentRequestCount = 0
        await cache.clear()
    }
    
    // MARK: - Private Methods
    
    private func executeTranslation(
        cacheKey: String,
        text: String,
        sourceLanguage: String?,
        targetLanguage: String
    ) async throws -> TranslationResult {
        
        currentRequestCount += 1
        
        let task = Task<TranslationResult, Error> {
            do {
                let result = try await geminiClient.translateText(
                    text: text,
                    sourceLanguage: sourceLanguage,
                    targetLanguage: targetLanguage
                )
                return result
            } catch {
                throw error
            }
        }
        
        inFlightRequests[cacheKey] = task
        
        do {
            let result = try await task.value
            
            // Cache the result
            await cache.set(cacheKey, value: result)
            
            // Clean up
            inFlightRequests.removeValue(forKey: cacheKey)
            currentRequestCount -= 1
            
            // Process next pending request
            await processPendingRequests()
            
            return result
            
        } catch {
            // Clean up on error
            inFlightRequests.removeValue(forKey: cacheKey)
            currentRequestCount -= 1
            
            // Process next pending request
            await processPendingRequests()
            
            throw error
        }
    }
    
    private func queueRequest(
        cacheKey: String,
        region: StableRegion,
        sourceLanguage: String,
        targetLanguage: String
    ) async throws -> TranslationResult {
        
        // Add to pending queue
        pendingRequests.append((cacheKey, region, sourceLanguage, targetLanguage))
        
        // Wait for the request to be processed
        return try await withCheckedThrowingContinuation { continuation in
            Task {
                // Poll until our request is processed
                while true {
                    // Check cache
                    if let cached = await cache.get(cacheKey) {
                        continuation.resume(returning: cached)
                        return
                    }
                    
                    // Check if in-flight
                    if let task = inFlightRequests[cacheKey] {
                        do {
                            let result = try await task.value
                            continuation.resume(returning: result)
                        } catch {
                            continuation.resume(throwing: error)
                        }
                        return
                    }
                    
                    // Wait a bit
                    try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
                }
            }
        }
    }
    
    private func processPendingRequests() async {
        guard currentRequestCount < maxConcurrentRequests,
              !pendingRequests.isEmpty else {
            return
        }
        
        // Remove stale requests (regions that disappeared)
        // For now, just process FIFO
        
        if let (cacheKey, region, source, target) = pendingRequests.first {
            pendingRequests.removeFirst()
            
            // Execute the request
            Task {
                _ = try? await executeTranslation(
                    cacheKey: cacheKey,
                    text: region.text,
                    sourceLanguage: source,
                    targetLanguage: target
                )
            }
        }
    }
    
    private func generateCacheKey(text: String, source: String, target: String) -> String {
        return "\(text)|\(source)|\(target)".lowercased()
    }

    /// Find a fuzzy match in the cache using Levenshtein distance and substring matching
    private func findFuzzyMatch(
        text: String,
        source: String,
        target: String
    ) async -> TranslationResult? {
        let allKeys = await cache.getAllKeys()
        let normalizedText = text.lowercased()

        for key in allKeys {
            // Extract the text part from the cache key (before first |)
            guard let separatorIndex = key.firstIndex(of: "|") else { continue }
            let cachedText = String(key[..<separatorIndex])

            // Check if this key is for the same language pair
            let keySuffix = String(key[separatorIndex...])
            let expectedSuffix = "|\(source)|\(target)".lowercased()
            guard keySuffix == expectedSuffix else { continue }

            // Check substring match (either direction)
            if normalizedText.count >= 10 && cachedText.count >= 10 {
                if normalizedText.contains(cachedText) || cachedText.contains(normalizedText) {
                    if let result = await cache.get(key) {
                        return result
                    }
                }
            }

            // Check Levenshtein distance (allow up to 7 character differences)
            let distance = levenshteinDistance(normalizedText, cachedText)
            let maxDistance = 7

            if distance <= maxDistance {
                if let result = await cache.get(key) {
                    return result
                }
            }
        }

        return nil
    }

    /// Calculate Levenshtein distance between two strings
    private func levenshteinDistance(_ s1: String, _ s2: String) -> Int {
        let s1 = Array(s1)
        let s2 = Array(s2)
        let m = s1.count
        let n = s2.count

        if m == 0 { return n }
        if n == 0 { return m }

        var matrix = Array(repeating: Array(repeating: 0, count: n + 1), count: m + 1)

        for i in 0...m {
            matrix[i][0] = i
        }

        for j in 0...n {
            matrix[0][j] = j
        }

        for i in 1...m {
            for j in 1...n {
                let cost = s1[i - 1] == s2[j - 1] ? 0 : 1
                matrix[i][j] = min(
                    matrix[i - 1][j] + 1,      // deletion
                    matrix[i][j - 1] + 1,      // insertion
                    matrix[i - 1][j - 1] + cost // substitution
                )
            }
        }

        return matrix[m][n]
    }
}

// MARK: - LRU Cache

actor LRUCache<Key: Hashable, Value> {
    
    private struct CacheEntry {
        let value: Value
        let timestamp: Date
    }
    
    private var cache: [Key: CacheEntry] = [:]
    private var accessOrder: [Key] = []
    private let capacity: Int
    private let ttl: TimeInterval
    
    init(capacity: Int, ttl: TimeInterval) {
        self.capacity = capacity
        self.ttl = ttl
    }
    
    func get(_ key: Key) -> Value? {
        guard let entry = cache[key] else {
            return nil
        }
        
        // Check TTL
        if Date().timeIntervalSince(entry.timestamp) > ttl {
            cache.removeValue(forKey: key)
            accessOrder.removeAll { $0 == key }
            return nil
        }
        
        // Update access order (move to end)
        accessOrder.removeAll { $0 == key }
        accessOrder.append(key)
        
        return entry.value
    }
    
    func set(_ key: Key, value: Value) {
        // Evict if at capacity
        if cache.count >= capacity, cache[key] == nil {
            evictLRU()
        }
        
        // Add/update entry
        cache[key] = CacheEntry(value: value, timestamp: Date())
        
        // Update access order
        accessOrder.removeAll { $0 == key }
        accessOrder.append(key)
    }
    
    func cleanup() {
        let now = Date()
        let expiredKeys = cache.filter { now.timeIntervalSince($0.value.timestamp) > ttl }.map { $0.key }
        
        for key in expiredKeys {
            cache.removeValue(forKey: key)
            accessOrder.removeAll { $0 == key }
        }
    }
    
    func clear() {
        cache.removeAll()
        accessOrder.removeAll()
    }

    func getAllKeys() -> [Key] {
        return Array(cache.keys)
    }

    private func evictLRU() {
        guard let lruKey = accessOrder.first else { return }
        cache.removeValue(forKey: lruKey)
        accessOrder.removeFirst()
    }
}

