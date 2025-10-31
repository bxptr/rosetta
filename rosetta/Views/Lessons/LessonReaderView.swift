//
//  LessonReaderView.swift
//  Rosetta
//
//  Article-style reader for lesson content with integrated chat
//

import SwiftUI

struct LessonReaderView: View {

    let lesson: Lesson
    let language: LessonLanguage

    @Environment(AppState.self) private var appState
    @State private var showingChat = false
    @State private var buttonOpacity: Double = 1.0
    @State private var scrollOffset: CGFloat = 0
    @State private var contentHeight: CGFloat = 0
    @State private var scrollViewHeight: CGFloat = 0

    private let backgroundColor = Color(red: 0.02, green: 0.02, blue: 0.05)
    private let surfaceColor = Color.white.opacity(0.08)

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 24)

                    Divider()
                        .background(Color.white.opacity(0.12))
                        .padding(.horizontal, 20)
                        .padding(.bottom, 24)

                    MarkdownContentView(markdown: lesson.content)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 28)

                    CompletionStatusView(
                        isCompleted: appState.isLessonCompleted(lesson.id),
                        action: toggleLessonCompletion
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
                .background(
                    GeometryReader { geometry in
                        Color.clear
                            .preference(
                                key: ScrollOffsetPreferenceKey.self,
                                value: geometry.frame(in: .named("lessonScroll")).minY
                            )
                            .preference(
                                key: ContentHeightPreferenceKey.self,
                                value: geometry.size.height
                            )
                    }
                )
            }
            .coordinateSpace(name: "lessonScroll")
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(key: ScrollViewHeightPreferenceKey.self, value: proxy.size.height)
                }
            )
            .onPreferenceChange(ScrollOffsetPreferenceKey.self) { value in
                let offset = max(0, -value)
                scrollOffset = offset
                updateFloatingButtonVisibility()
            }
            .onPreferenceChange(ContentHeightPreferenceKey.self) { value in
                contentHeight = value
                updateFloatingButtonVisibility()
            }
            .onPreferenceChange(ScrollViewHeightPreferenceKey.self) { value in
                scrollViewHeight = value
                updateFloatingButtonVisibility()
            }
            .background(backgroundColor)

            FloatingChatButton(
                opacity: buttonOpacity,
                action: { showingChat = true }
            )
            .padding(.trailing, 20)
            .padding(.bottom, 20)
        }
        .background(backgroundColor.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingChat) {
            LessonChatView(lesson: lesson, language: language)
                .environment(appState)
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Text(language.flag)
                    .font(.system(size: 20))
                Text(language.name)
                    .font(.inter(.medium, size: 14))
                    .foregroundColor(.white.opacity(0.7))
            }

            Text(lesson.title)
                .font(.inter(.semibold, size: 28))
                .foregroundColor(.white)
                .multilineTextAlignment(.leading)

            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text(lesson.difficulty.rawValue)
                        .font(.inter(.medium, size: 12))
                }
                .foregroundColor(difficultyColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(difficultyColor.opacity(0.25))
                )

            Label("\(lesson.estimatedMinutes) min read", systemImage: "clock")
                    .font(.inter(.regular, size: 13))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }

    private var difficultyColor: Color {
        switch lesson.difficulty {
        case .beginner: return .green
        case .intermediate: return .orange
        case .advanced: return .red
        }
    }

    private func toggleLessonCompletion() {
        let newValue = !appState.isLessonCompleted(lesson.id)
        appState.setLesson(lesson.id, completed: newValue)
    }

    private func updateFloatingButtonVisibility() {
        guard contentHeight > 0, scrollViewHeight > 0 else { return }

        let visibleBottom = scrollOffset + scrollViewHeight
        let remaining = contentHeight - visibleBottom

        // Fade zone: 150 points from the bottom
        let fadeZone: CGFloat = 150

        // Calculate opacity: 1.0 when far from bottom, 0.0 when at bottom
        let newOpacity: Double
        if remaining >= fadeZone {
            newOpacity = 1.0
        } else if remaining <= 0 {
            newOpacity = 0.0
        } else {
            // Gradually fade as we approach the bottom
            newOpacity = Double(remaining / fadeZone)
        }

        withAnimation(.easeInOut(duration: 0.2)) {
            buttonOpacity = newOpacity
        }
    }
}

struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct ContentHeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct ScrollViewHeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct CompletionStatusView: View {
    let isCompleted: Bool
    let action: () -> Void

    private let surfaceColor = Color.white.opacity(0.08)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : "bookmark.fill")
                    .font(.system(size: 20))
                    .foregroundColor(isCompleted ? .green : .blue)
                Text(isCompleted ? "Marked as complete" : "Keep track of your progress")
                    .font(.inter(.medium, size: 15))
                    .foregroundColor(.white.opacity(0.8))
            }

            Button(action: action) {
                HStack {
                    Image(systemName: isCompleted ? "arrow.uturn.backward.circle" : "checkmark.seal.fill")
                        .font(.system(size: 18, weight: .semibold))
                    Text(isCompleted ? "Mark as Incomplete" : "Mark Lesson as Complete")
                        .font(.inter(.medium, size: 16))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isCompleted ? Color.blue.opacity(0.7) : Color.green.opacity(0.7))
                )
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(surfaceColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
        )
    }
}

struct MarkdownContentView: View {

    let markdown: String

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(blocks) { block in
                switch block.kind {
                case let .heading(level, text):
                    inlineText(for: text)
                        .font(.inter(.semibold, size: fontSize(for: level)))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case let .paragraph(text):
                    inlineText(for: text)
                        .font(.inter(.regular, size: 17))
                        .foregroundColor(.white.opacity(0.9))
                        .lineSpacing(6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case let .list(items):
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .top, spacing: 12) {
                                Circle()
                                    .fill(Color.white.opacity(0.35))
                                    .frame(width: 6, height: 6)
                                    .padding(.top, 7)
                                inlineText(for: item)
                                    .font(.inter(.regular, size: 17))
                                    .foregroundColor(.white.opacity(0.9))
                                    .lineSpacing(4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .padding(.leading, 2)
                }
            }
        }
        .textSelection(.enabled)
    }

    private var blocks: [MarkdownBlock] {
        MarkdownParser.parse(markdown)
    }

    private func inlineText(for string: String) -> Text {
        if let attributed = try? AttributedString(
            markdown: string,
            options: .init(
                interpretedSyntax: .inlineOnlyPreservingWhitespace,
                failurePolicy: .returnPartiallyParsedIfPossible
            )
        ) {
            return Text(attributed)
        }
        return Text(string)
    }

    private func fontSize(for level: Int) -> CGFloat {
        switch level {
        case 1: return 30
        case 2: return 24
        case 3: return 20
        default: return 18
        }
    }

    private struct MarkdownBlock: Identifiable {
        enum Kind {
            case heading(level: Int, text: String)
            case paragraph(String)
            case list([String])
        }

        let id = UUID()
        let kind: Kind
    }

    private struct MarkdownParser {
        static func parse(_ markdown: String) -> [MarkdownBlock] {
            var blocks: [MarkdownBlock] = []
            var paragraphBuffer: [String] = []
            var listBuffer: [String] = []

            func flushParagraph() {
                guard !paragraphBuffer.isEmpty else { return }
                let paragraph = paragraphBuffer.joined(separator: " ")
                blocks.append(MarkdownBlock(kind: .paragraph(paragraph)))
                paragraphBuffer.removeAll()
            }

            func flushList() {
                guard !listBuffer.isEmpty else { return }
                blocks.append(MarkdownBlock(kind: .list(listBuffer)))
                listBuffer.removeAll()
            }

            let lines = markdown.split(omittingEmptySubsequences: false, whereSeparator: { $0.isNewline })

            for rawLine in lines {
                let line = String(rawLine)
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)

                if trimmed.isEmpty {
                    flushParagraph()
                    flushList()
                    continue
                }

                if trimmed.hasPrefix("#") {
                    flushParagraph()
                    flushList()
                    let level = trimmed.prefix { $0 == "#" }.count
                    let text = trimmed.drop(while: { $0 == "#" }).trimmingCharacters(in: .whitespacesAndNewlines)
                    blocks.append(MarkdownBlock(kind: .heading(level: level, text: text)))
                    continue
                }

                if trimmed.hasPrefix("- ") {
                    flushParagraph()
                    let item = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
                    listBuffer.append(item)
                    continue
                }

                paragraphBuffer.append(trimmed)
            }

            flushParagraph()
            flushList()

            return blocks
        }
    }
}

struct FloatingChatButton: View {

    let opacity: Double
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 18, weight: .semibold))
                Text("Ask a Question")
                    .font(.inter(.medium, size: 16))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.blue.opacity(0.85))
                    .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 6)
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .buttonStyle(.plain)
        .opacity(opacity)
        .scaleEffect(opacity > 0.5 ? 1.0 : 0.85)
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: opacity)
        .allowsHitTesting(opacity > 0.1)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                        isPressed = false
                    }
                }
        )
    }
}

struct LessonChatView: View {

    let lesson: Lesson
    let language: LessonLanguage

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var messageText = ""
    @State private var isSending = false
    @State private var messages: [ChatMessage] = []
    @FocusState private var isInputFocused: Bool
    @State private var isDismissing = false

    private let backgroundColor = Color(red: 0.02, green: 0.02, blue: 0.05)
    private let surfaceColor = Color.white.opacity(0.08)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "book.fill")
                            .foregroundColor(.blue.opacity(0.8))
                        Text("Lesson: \(lesson.title)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                        Spacer()
                        Text(language.flag)
                            .font(.system(size: 20))
                    }

                    Text("Ask questions about this lesson")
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
                    TextField("Ask about this lesson...", text: $messageText, axis: .vertical)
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
            .navigationTitle("Chat")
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
        .onAppear(perform: prepareChat)
        .onDisappear { isInputFocused = false }
    }

    private func prepareChat() {
        isDismissing = false
        let userLanguage = appState.sourceLanguage.name
        let targetLanguage = language.name
        let systemPrompt = """
        You are a patient language teacher. The student is a beginner who is studying \(targetLanguage), but their primary language is \(userLanguage).

        Goals:
        - Respond to every question **in \(userLanguage)** so the student understands.
        - When you share \(targetLanguage) words or phrases, immediately follow them with a short explanation or translation in \(userLanguage).
        - Give clear, encouraging answers that reference the lesson content when relevant.

        Lesson title: "\(lesson.title)"

        Lesson content:
        \(lesson.content)
        """

        messages = [ChatMessage(role: .system, content: systemPrompt)]

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            isInputFocused = true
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
        Group {
            if let language = LessonLanguage.allLanguages.first,
               let lesson = language.lessons.first {
                LessonReaderView(lesson: lesson, language: language)
            } else {
                Text("No lessons available")
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
            }
        }
    }
    .environment(AppState())
}
