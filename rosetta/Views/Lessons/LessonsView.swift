//
//  LessonsView.swift
//  Rosetta
//
//  Main view showing all available language lessons
//

import SwiftUI

struct LessonsView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    var filteredLanguages: [LessonLanguage] {
        if searchText.isEmpty {
            return LessonLanguage.allLanguages
        }
        return LessonLanguage.allLanguages.filter { language in
            language.name.localizedCaseInsensitiveContains(searchText) ||
            language.nativeName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.06, green: 0.07, blue: 0.12)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Language Lessons")
                            .font(.inter(.semibold, size: 30))
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text("Choose a language to start learning")
                            .font(.inter(.regular, size: 16))
                            .foregroundStyle(Color.white.opacity(0.7))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 16)

                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Color.white.opacity(0.6))

                        TextField("Search languages", text: $searchText)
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
                    .padding(.bottom, 20)

                    // Language cards
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(filteredLanguages) { language in
                                NavigationLink(destination: LanguageLessonsView(language: language)) {
                                    LanguageCard(
                                        language: language,
                                        completedCount: appState.completedLessonCount(for: language),
                                        totalCount: language.lessons.count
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
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                    .font(.inter(.medium, size: 16))
                    .tint(.white)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct LanguageCard: View {

    let language: LessonLanguage
    let completedCount: Int
    let totalCount: Int

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Text(language.flag)
                    .font(.system(size: 48))

                VStack(alignment: .leading, spacing: 6) {
                    Text(language.name)
                        .font(.inter(.semibold, size: 20))
                        .foregroundColor(.white)

                    Text(language.nativeName)
                        .font(.inter(.medium, size: 16))
                        .foregroundColor(.white.opacity(0.8))

                    HStack(spacing: 12) {
                        Label("\(totalCount) lessons", systemImage: "book.fill")
                            .font(.inter(.regular, size: 13))
                            .foregroundColor(.white.opacity(0.7))

                        if completedCount > 0 {
                            Label("\(completedCount) completed", systemImage: "checkmark.circle.fill")
                                .font(.inter(.regular, size: 13))
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.vertical, 18)

            Divider()
                .background(Color.white.opacity(0.1))
        }
        .contentShape(Rectangle())
    }
}

#Preview {
    LessonsView()
}
