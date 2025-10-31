//
//  AppState.swift
//  Rosetta
//
//  Central state management for the app
//

import Foundation
import SwiftUI
import Observation

@Observable
class AppState {
    
    // MARK: - Language Selection
    
    var sourceLanguage: Language = LanguageDatabase.defaultSource
    var targetLanguage: Language = LanguageDatabase.defaultTarget
    
    // MARK: - Text Regions
    
    var stableRegions: [StableRegion] = []
    var translations: [UUID: TranslationResult] = [:]
    
    // MARK: - Chat
    
    var activeChatContext: ChatContext?
    var showingChat = false
    
    // MARK: - UI State

    var showingSourcePicker = false
    var showingTargetPicker = false
    var showingLessons = false {
        didSet {
            updateProcessingState()
        }
    }
    var isProcessing = false
    var errorMessage: String?
    var isAppActive = true
    var viewSize: CGSize = .zero // Will be set by the view

    // MARK: - Lessons Progress

    private let completedLessonsKey = "completedLessons"
    var completedLessonIDs: Set<String> = [] {
        didSet {
            saveCompletedLessons()
        }
    }
    
    // MARK: - Coordinators & Managers

    let sessionCoordinator: ARSessionCoordinator
    let anchorManager: TextAnchorManager
    let locationManager: LocationManager
    let geminiClient: GeminiClient
    private var translationQueue: TranslationQueue?
    
    // MARK: - Initialization
    
    init() {
        self.sessionCoordinator = ARSessionCoordinator()
        self.anchorManager = TextAnchorManager()
        self.locationManager = LocationManager()

        // Initialize Gemini client
        do {
            self.geminiClient = try GeminiClient()
        } catch {
            fatalError("Failed to initialize Gemini client: \(error)")
        }

        // Initialize translation queue
        do {
            self.translationQueue = try TranslationQueue()
        } catch {
            print("❌ Failed to initialize translation queue: \(error)")
            self.errorMessage = "Failed to initialize translation service. Please check your API key."
        }

        setupCallbacks()

        // Set initial target language blacklist
        sessionCoordinator.setTargetLanguage(targetLanguage.code)

        // Request location permission and start location updates
        locationManager.requestPermission()

        loadCompletedLessons()
    }
    
    // MARK: - Setup
    
    private func setupCallbacks() {
        // Handle stable regions from AR session
        sessionCoordinator.onStableRegionsUpdate = { [weak self] regions in
            guard let self = self else { return }
            
            Task { @MainActor in
                await self.handleStableRegions(regions)
            }
        }
    }
    
    // MARK: - Region Processing
    
    @MainActor
    private func handleStableRegions(_ regions: [StableRegion]) async {
        // Skip processing if chat/pickers are open
        guard !showingChat && !showingSourcePicker && !showingTargetPicker && !showingLessons else {
            return
        }

        self.stableRegions = regions

        // Request translations for new regions (limit to 5 to avoid initial lag)
        let regionsToTranslate = regions.prefix(5)
        for region in regionsToTranslate {
            // Skip if already translated
            if translations[region.id] != nil {
                continue
            }

            // Request translation
            await requestTranslation(for: region)
        }

        // Clean up old translations
        let regionIds = Set(regions.map { $0.id })
        translations = translations.filter { regionIds.contains($0.key) }
    }
    
    @MainActor
    private func requestTranslation(for region: StableRegion) async {
        guard let queue = translationQueue else { return }
        
        do {
            let result = try await queue.requestTranslation(
                for: region,
                sourceLanguage: sourceLanguage.code == "auto" ? nil : sourceLanguage.code,
                targetLanguage: targetLanguage.code
            )
            
            translations[region.id] = result

            // Note: 3D AR anchors disabled - using 2D overlay instead
            // anchorManager.updateAnchor(
            //     for: region,
            //     translation: result.translation,
            //     targetLanguage: targetLanguage.code
            // )
            
        } catch {
            print("❌ Translation failed: \(error)")
        }
    }
    
    // MARK: - Chat
    
    func openChat(for region: StableRegion) {
        // Pause processing immediately
        sessionCoordinator.pauseProcessing()

        // Find and merge nearby regions to get complete text
        let nearbyRegions = findNearbyRegions(for: region)

        // Combine all text
        let combinedText = nearbyRegions.map { $0.text }.joined(separator: " ")

        // Get or combine translations
        let combinedTranslation: String
        if nearbyRegions.count == 1, let trans = translations[region.id] {
            combinedTranslation = trans.translation
        } else {
            // If we have multiple regions, get all translations
            let allTranslations = nearbyRegions.compactMap { translations[$0.id]?.translation }
            combinedTranslation = allTranslations.isEmpty ? "..." : allTranslations.joined(separator: " ")
        }

        // Use the first translation result for language info
        guard let firstTranslation = translations[region.id] else { return }

        // Get current location (async, but create context immediately with whatever we have)
        let currentLocation = locationManager.getFormattedLocation()
        Task {
            // Try to get location if we don't have it yet
            if currentLocation == nil {
                _ = await locationManager.getCurrentCity()
            }
        }

        let context = ChatContext(
            regionId: region.id,
            originalText: combinedText,
            translatedText: combinedTranslation,
            sourceLanguage: firstTranslation.sourceLanguage,
            targetLanguage: firstTranslation.targetLanguage,
            userLocation: currentLocation
        )

        activeChatContext = context
        showingChat = true
    }

    /// Find regions that are nearby and should be grouped together
    private func findNearbyRegions(for region: StableRegion) -> [StableRegion] {
        var nearby = [region]

        for otherRegion in stableRegions {
            if otherRegion.id == region.id { continue }

            // Check if regions are vertically close
            let verticalDistance = abs(region.boundingBox.midY - otherRegion.boundingBox.midY)
            let avgHeight = (region.boundingBox.height + otherRegion.boundingBox.height) / 2

            if verticalDistance < avgHeight * 1.5 {
                // Also check horizontal proximity
                let horizontalDistance = abs(region.boundingBox.midX - otherRegion.boundingBox.midX)
                let maxWidth = max(region.boundingBox.width, otherRegion.boundingBox.width)

                if horizontalDistance < maxWidth * 2 {
                    nearby.append(otherRegion)
                }
            }
        }

        // Sort by vertical position (top to bottom)
        return nearby.sorted { $0.boundingBox.minY < $1.boundingBox.minY }
    }
    
    func sendChatMessage(_ content: String) async {
        guard var context = activeChatContext else { return }
        guard translationQueue != nil else { return }
        
        // Add user message
        let userMessage = ChatMessage(role: .user, content: content)
        context.messages.append(userMessage)
        activeChatContext = context
        
        // Get response from Gemini
        do {
            let response = try await geminiClient.chat(messages: context.messages)
            
            // Add assistant message
            let assistantMessage = ChatMessage(role: .assistant, content: response)
            context.messages.append(assistantMessage)
            
            await MainActor.run {
                activeChatContext = context
            }
            
        } catch {
            print("❌ Chat error: \(error)")
            let errorMsg = ChatMessage(role: .assistant, content: "Sorry, I encountered an error. Please try again.")
            context.messages.append(errorMsg)
            
            await MainActor.run {
                activeChatContext = context
            }
        }
    }
    
    // MARK: - Language Changes
    
    func updateSourceLanguage(_ language: Language) {
        sourceLanguage = language

        // Update session coordinator
        let code = language.code == "auto" ? nil : language.code
        sessionCoordinator.setSourceLanguage(code)

        // Clear existing translations to retranslate with new source
        Task { @MainActor in
            translations.removeAll()
            anchorManager.removeAllAnchors()
        }

        // Resume processing if pickers are closed
        if !showingSourcePicker && !showingTargetPicker && !showingChat {
            sessionCoordinator.resumeProcessing()
        }
    }

    func updateTargetLanguage(_ language: Language) {
        targetLanguage = language

        // Update target language blacklist (don't detect text in target language)
        sessionCoordinator.setTargetLanguage(language.code)

        // Clear existing translations to retranslate to new target
        Task { @MainActor in
            translations.removeAll()
            anchorManager.removeAllAnchors()
        }

        // Resume processing if pickers are closed
        if !showingSourcePicker && !showingTargetPicker && !showingChat {
            sessionCoordinator.resumeProcessing()
        }
    }
    
    // MARK: - Lifecycle Management
    
    func onAppBecomeActive() {
        isAppActive = true
    }
    
    func onAppResignActive() {
        isAppActive = false
        // Pause processing when app goes to background
    }
    
    func onAppEnterBackground() {
        // Clean up resources
        Task {
            if let queue = translationQueue {
                await queue.cleanupCache()
            }
        }
    }
    
    // MARK: - Cleanup
    
    func reset() {
        stableRegions.removeAll()
        translations.removeAll()
        anchorManager.removeAllAnchors()
        sessionCoordinator.reset()
    }

    // MARK: - Lessons Progress

    func isLessonCompleted(_ lessonID: String) -> Bool {
        completedLessonIDs.contains(lessonID)
    }

    func setLesson(_ lessonID: String, completed: Bool) {
        if completed {
            if completedLessonIDs.insert(lessonID).inserted {
                // property observer handles persistence
            }
        } else {
            if completedLessonIDs.remove(lessonID) != nil {
                // property observer handles persistence
            }
        }
    }

    func completedLessonCount(for language: LessonLanguage) -> Int {
        language.lessons.filter { completedLessonIDs.contains($0.id) }.count
    }

    private func loadCompletedLessons() {
        if let stored = UserDefaults.standard.array(forKey: completedLessonsKey) as? [String] {
            completedLessonIDs = Set(stored)
        }
    }

    private func saveCompletedLessons() {
        UserDefaults.standard.set(Array(completedLessonIDs), forKey: completedLessonsKey)
    }

    private func updateProcessingState() {
        if showingLessons || showingChat || showingSourcePicker || showingTargetPicker {
            sessionCoordinator.pauseProcessing()
        } else {
            sessionCoordinator.resumeProcessing()
        }
    }
}
