//
//  LanguageLessonsView.swift
//  Rosetta
//
//  Shows all lessons for a specific language
//

import SwiftUI

struct LanguageLessonsView: View {

    let language: LessonLanguage

    @Environment(AppState.self) private var appState
    @State private var searchText = ""
    @State private var showingConversation = false
    var filteredLessons: [Lesson] {
        if searchText.isEmpty {
            return language.lessons
        }
        return language.lessons.filter { lesson in
            lesson.title.localizedCaseInsensitiveContains(searchText) ||
            lesson.description.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.09)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header with language info
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Text(language.flag)
                            .font(.system(size: 42))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(language.name)
                                .font(.inter(.semibold, size: 24))
                                .foregroundStyle(Color.white)

                            Text(language.nativeName)
                                .font(.inter(.medium, size: 16))
                                .foregroundStyle(Color.white.opacity(0.7))
                        }

                        Spacer()

                        Button(action: { showingConversation = true }) {
                            HStack(spacing: 6) {
                                Image(systemName: "text.bubble.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("Conversate")
                                    .font(.inter(.medium, size: 15))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(Color.blue.opacity(0.7))
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    // Progress bar
                    let completedCount = appState.completedLessonCount(for: language)
                    let totalCount = language.lessons.count
                    let progress = totalCount > 0 ? Double(completedCount) / Double(totalCount) : 0

                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(completedCount) of \(totalCount) lessons completed")
                            .font(.inter(.medium, size: 13))
                            .foregroundStyle(Color.white.opacity(0.7))

                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.white.opacity(0.12))
                                    .frame(height: 8)

                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.blue.opacity(0.8))
                                    .frame(width: geometry.size.width * progress, height: 8)
                                    .animation(.spring(), value: progress)
                            }
                        }
                        .frame(height: 8)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 16)

                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.white.opacity(0.6))

                    TextField("Search lessons", text: $searchText)
                        .textFieldStyle(.plain)
                        .foregroundColor(.white)
                        .tint(.white.opacity(0.8))
                        .font(.inter(.regular, size: 16))

                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.white.opacity(0.6))
                        }
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.white.opacity(0.15), lineWidth: 1)
                        )
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

                // Lessons list
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(filteredLessons) { lesson in
                            NavigationLink(destination: LessonReaderView(lesson: lesson, language: language)) {
                                LessonCard(
                                    lesson: lesson,
                                    isCompleted: appState.isLessonCompleted(lesson.id)
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
        }
        .navigationTitle(language.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingConversation) {
            ConversationChatView(language: language)
                .environment(appState)
        }
    }
}

struct LessonCard: View {

    let lesson: Lesson
    let isCompleted: Bool

    @State private var isPressed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(lesson.title)
                        .font(.inter(.semibold, size: 18))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.leading)

                    Text(lesson.description)
                        .font(.inter(.regular, size: 14))
                        .foregroundStyle(Color.white.opacity(0.7))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                if isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.green.opacity(0.8))
                }
            }

            Divider()

            // Metadata
            HStack(spacing: 16) {
                // Difficulty badge
                HStack(spacing: 4) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 12))
                    Text(lesson.difficulty.rawValue)
                        .font(.inter(.medium, size: 12))
                }
                .foregroundColor(difficultyColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(difficultyColor.opacity(0.2))
                )

                // Reading time
                Label("\(lesson.estimatedMinutes) min", systemImage: "clock.fill")
                    .font(.inter(.regular, size: 12))
                    .foregroundColor(.white.opacity(0.7))

                Spacer()

                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.blue.opacity(0.8))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isPressed)
        .onLongPressGesture(minimumDuration: .infinity, maximumDistance: .infinity, pressing: { pressing in
            isPressed = pressing
        }, perform: {})
    }

    private var difficultyColor: Color {
        switch lesson.difficulty {
        case .beginner:
            return .green
        case .intermediate:
            return .orange
        case .advanced:
            return .red
        }
    }
}

struct ConversationChatView: View {

    let language: LessonLanguage

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var messageText = ""
    @State private var isSending = false
    @State private var messages: [ChatMessage] = []
    @FocusState private var isInputFocused: Bool
    @State private var isDismissing = false
    @State private var hasInitialized = false

    private let backgroundColor = Color(red: 0.02, green: 0.02, blue: 0.05)
    private let surfaceColor = Color.white.opacity(0.08)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "text.bubble.fill")
                            .foregroundColor(.blue.opacity(0.8))
                        Text("Practice \(language.name)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                        Spacer()
                        Text(language.flag)
                            .font(.system(size: 20))
                    }

                    Text("Practice your conversation skills")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding()
                .background(surfaceColor)

                Divider()
                    .background(Color.white.opacity(0.1))

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(messages.filter { $0.role != .system }) { message in
                                LessonMessageBubble(message: message)
                                    .id(message.id)
                            }

                            if isSending {
                                HStack {
                                    LoadingIndicator()
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .id("typing-indicator")
                            }

                            Color.clear.frame(height: 20)
                                .id("bottom-spacer")
                        }
                        .padding(.vertical, 18)
                    }
                    .background(backgroundColor)
                    .onChange(of: messages.count) { _, _ in
                        withAnimation {
                            proxy.scrollTo("bottom-spacer", anchor: .bottom)
                        }
                    }
                    .onChange(of: isSending) { _, newValue in
                        if newValue {
                            withAnimation {
                                proxy.scrollTo("typing-indicator", anchor: .bottom)
                            }
                        } else {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                withAnimation {
                                    proxy.scrollTo("bottom-spacer", anchor: .bottom)
                                }
                            }
                        }
                    }
                }

                Divider()
                    .background(Color.white.opacity(0.1))

                HStack(spacing: 12) {
                    TextField("Type your response...", text: $messageText, axis: .vertical)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(surfaceColor)
                        )
                        .foregroundColor(.white)
                        .tint(.white)
                        .focused($isInputFocused)
                        .lineLimit(1...5)

                    Button(action: sendMessage) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.gray : Color.blue)
                    }
                    .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                }
                .padding()
                .background(backgroundColor)
            }
            .background(backgroundColor.ignoresSafeArea())
            .navigationTitle("Conversation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        guard !isDismissing else { return }
                        isDismissing = true
                        isInputFocused = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            dismiss()
                        }
                    }
                    .disabled(isDismissing)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: initializeConversation)
        .onDisappear { isInputFocused = false }
    }

    private func initializeConversation() {
        guard !hasInitialized else { return }
        hasInitialized = true
        isDismissing = false

        let userLanguage = appState.sourceLanguage.name
        let targetLanguage = language.name
        let systemPrompt = """
        You are a friendly language conversation partner helping someone practice \(targetLanguage).

        Critical rules:
        - Respond ONLY in \(targetLanguage), using simple beginner-level vocabulary and grammar
        - Keep sentences short (5-10 words maximum)
        - Use common everyday topics: greetings, weather, food, hobbies, family
        - Be encouraging and patient
        - If the user responds in \(userLanguage), gently encourage them to try in \(targetLanguage) but still respond in \(targetLanguage)
        - Start the conversation with a warm, simple greeting

        The user's primary language is \(userLanguage), but you should still speak only \(targetLanguage) to help them practice.
        """

        messages = [ChatMessage(role: .system, content: systemPrompt)]

        // Send initial greeting from assistant
        Task {
            isSending = true
            do {
                let response = try await appState.geminiClient.chat(messages: messages)
                await MainActor.run {
                    let assistantMessage = ChatMessage(role: .assistant, content: response)
                    messages.append(assistantMessage)
                    isSending = false

                    // Focus input after initial message
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        isInputFocused = true
                    }
                }
            } catch {
                await MainActor.run {
                    let errorMessage = ChatMessage(
                        role: .assistant,
                        content: "Sorry, I couldn't start the conversation. Please try again."
                    )
                    messages.append(errorMessage)
                    isSending = false
                }
            }
        }
    }

    private func sendMessage() {
        let trimmed = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let userMessage = ChatMessage(role: .user, content: trimmed)
        messages.append(userMessage)

        messageText = ""
        isSending = true

        Task {
            do {
                let response = try await appState.geminiClient.chat(messages: messages)
                await MainActor.run {
                    let assistantMessage = ChatMessage(role: .assistant, content: response)
                    messages.append(assistantMessage)
                    isSending = false
                }
            } catch {
                await MainActor.run {
                    let errorMessage = ChatMessage(
                        role: .assistant,
                        content: "Sorry, I ran into an issue. Please try again in a moment."
                    )
                    messages.append(errorMessage)
                    isSending = false
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        if let language = LessonLanguage.allLanguages.first {
            LanguageLessonsView(language: language)
        } else {
            Text("No languages available")
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
        }
    }
    .environment(AppState())
}
