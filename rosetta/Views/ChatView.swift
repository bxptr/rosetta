//
//  ChatView.swift
//  Rosetta
//
//  Contextual chat interface for asking questions about translated text
//

import SwiftUI

struct ChatView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let context: ChatContext

    @State private var messageText = ""
    @State private var isSending = false
    @FocusState private var isInputFocused: Bool

    // Track if we're dismissing to prevent multiple dismiss calls
    @State private var isDismissing = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Context Header
                ContextHeader(context: context)
                    .padding()
                    .background(Color(.systemGray6))
                
                Divider()
                
                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(context.messages.filter { $0.role != .system }) { message in
                                MessageBubble(message: message)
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

                            // Spacer to ensure scroll goes all the way to bottom
                            Color.clear.frame(height: 20)
                                .id("bottom-spacer")
                        }
                        .padding(.vertical, 16)
                    }
                    .onChange(of: context.messages.count) { _, _ in
                        // Scroll to bottom when new message arrives
                        withAnimation {
                            proxy.scrollTo("bottom-spacer", anchor: .bottom)
                        }
                    }
                    .onChange(of: isSending) { _, newValue in
                        // Scroll when typing indicator appears/disappears
                        if newValue {
                            withAnimation {
                                proxy.scrollTo("typing-indicator", anchor: .bottom)
                            }
                        } else {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                withAnimation {
                                    proxy.scrollTo("bottom-spacer", anchor: .bottom)
                                }
                            }
                        }
                    }
                }
                
                Divider()
                
                // Input Field
                HStack(spacing: 12) {
                    TextField("Ask about this text...", text: $messageText, axis: .vertical)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color(.systemGray6))
                        )
                        .focused($isInputFocused)
                        .lineLimit(1...5)
                    
                    Button(action: sendMessage) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(messageText.isEmpty ? .gray : .blue)
                    }
                    .disabled(messageText.isEmpty || isSending)
                }
                .padding()
            }
            .navigationTitle("Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        guard !isDismissing else { return }
                        isDismissing = true

                        // Unfocus input first
                        isInputFocused = false

                        // Dismiss after a tiny delay to ensure state updates
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            dismiss()
                        }
                    }
                    .disabled(isDismissing)
                }
            }
        }
        .onAppear {
            isDismissing = false
            // Focus input after a short delay to avoid keyboard animation conflicts
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isInputFocused = true
            }
        }
        .onDisappear {
            // Ensure we clean up state
            isInputFocused = false
        }
    }
    
    private func sendMessage() {
        guard !messageText.isEmpty else { return }
        
        let content = messageText
        messageText = ""
        isSending = true
        
        Task {
            await appState.sendChatMessage(content)
            
            await MainActor.run {
                isSending = false
            }
        }
    }
}

struct ContextHeader: View {
    let context: ChatContext

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "text.bubble")
                    .foregroundColor(.blue)

                Text("Context")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary)

                Spacer()

                // Show location if available
                if let location = context.userLocation {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.green)
                        Text(location)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Original:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)

                    Text(context.originalText)
                        .font(.system(size: 14, weight: .regular))
                        .lineLimit(2)
                }

                HStack {
                    Text("Translation:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)

                    Text(context.translatedText)
                        .font(.system(size: 14, weight: .regular))
                        .lineLimit(2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct MessageBubble: View {
    let message: ChatMessage

    var isUser: Bool {
        message.role == .user
    }

    var body: some View {
        HStack {
            if isUser {
                Spacer(minLength: 50)
            }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                MarkdownText(
                    content: message.content,
                    isUser: isUser
                )
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isUser ? Color.blue : Color(.systemGray5))
                )

                Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            if !isUser {
                Spacer(minLength: 50)
            }
        }
        .padding(.horizontal, 16)
    }
}

struct MarkdownText: View {
    let content: String
    let isUser: Bool

    var body: some View {
        Text(processedMarkdown)
            .font(.system(size: 16, weight: .regular))
            .foregroundColor(isUser ? .white : .primary)
            .textSelection(.enabled)
    }

    /// Process markdown text, converting headings to bold and keeping everything else
    private var processedMarkdown: AttributedString {
        // Convert headings (# ## ###) to just bold text
        var processedText = content

        // Replace headings with bold syntax
        // Match lines starting with # (any number of #) followed by space and text
        let headingPattern = #"^(#{1,6})\s+(.+)$"#

        if let regex = try? NSRegularExpression(pattern: headingPattern, options: [.anchorsMatchLines]) {
            let nsString = processedText as NSString
            let matches = regex.matches(in: processedText, range: NSRange(location: 0, length: nsString.length))

            // Process matches in reverse to maintain string indices
            for match in matches.reversed() {
                if match.numberOfRanges >= 3 {
                    let fullRange = match.range(at: 0)
                    let textRange = match.range(at: 2)

                    if let textSwiftRange = Range(textRange, in: processedText) {
                        let headingText = String(processedText[textSwiftRange])
                        let boldText = "**\(headingText)**"

                        if let fullSwiftRange = Range(fullRange, in: processedText) {
                            processedText.replaceSubrange(fullSwiftRange, with: boldText)
                        }
                    }
                }
            }
        }

        // Now parse the processed markdown
        do {
            var attributedString = try AttributedString(markdown: processedText, options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace))

            // Apply consistent font
            attributedString.font = .system(size: 16, weight: .regular)

            return attributedString
        } catch {
            // Fallback to plain text if markdown parsing fails
            return AttributedString(content)
        }
    }
}

#Preview {
    let context = ChatContext(
        regionId: UUID(),
        originalText: "Sortie de secours",
        translatedText: "Emergency exit",
        sourceLanguage: "fr",
        targetLanguage: "en"
    )
    
    ChatView(context: context)
        .environment(AppState())
}

