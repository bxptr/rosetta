//
//  LanguagePickerView.swift
//  Rosetta
//
//  Searchable language picker with flags and codes
//

import SwiftUI

struct LanguagePickerView: View {
    
    @Binding var selectedLanguage: Language
    @Binding var isPresented: Bool
    let isSourcePicker: Bool // Whether selecting source or target
    
    @State private var searchText = ""
    @Environment(\.dismiss) private var dismiss
    
    var filteredLanguages: [Language] {
        if searchText.isEmpty {
            return LanguageDatabase.allLanguages
        } else {
            return LanguageDatabase.search(searchText)
        }
    }
    
    var body: some View {
        NavigationView {
            List {
                // Popular languages section (only show when not searching)
                if searchText.isEmpty {
                    Section {
                        ForEach(LanguageDatabase.popularLanguages) { language in
                            LanguageRow(language: language) {
                                selectLanguage(language)
                            }
                        }
                    } header: {
                        Text("Popular")
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
                
                // All languages
                Section {
                    ForEach(filteredLanguages) { language in
                        LanguageRow(language: language) {
                            selectLanguage(language)
                        }
                    }
                } header: {
                    if !searchText.isEmpty {
                        Text("Search Results")
                            .font(.system(size: 14, weight: .semibold))
                    } else {
                        Text("All Languages")
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
            }
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search languages..."
            )
            .navigationTitle(isSourcePicker ? "Source Language" : "Target Language")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func selectLanguage(_ language: Language) {
        withAnimation {
            selectedLanguage = language
        }
        
        // Dismiss after a short delay for visual feedback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            dismiss()
        }
    }
}

struct LanguageRow: View {
    
    let language: Language
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Flag
                Text(language.flag)
                    .font(.system(size: 32))
                    .frame(width: 40)
                
                // Language name
                Text(language.name)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundColor(.primary)
                
                Spacer()
                
                // Language code
                Text(language.code.uppercased())
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.secondary.opacity(0.1))
                    )
            }
            .padding(.vertical, 4)
        }
    }
}

#Preview {
    LanguagePickerView(
        selectedLanguage: .constant(LanguageDatabase.language(forCode: "en")!),
        isPresented: .constant(true),
        isSourcePicker: true
    )
}

