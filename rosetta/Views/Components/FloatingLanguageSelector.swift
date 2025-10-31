//
//  FloatingLanguageSelector.swift
//  Rosetta
//
//  Floating button to select source and target languages
//

import SwiftUI

struct FloatingLanguageSelector: View {
    
    @Binding var sourceLanguage: Language
    @Binding var targetLanguage: Language
    @Binding var showingSourcePicker: Bool
    @Binding var showingTargetPicker: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Source language button
            LanguageButton(
                language: sourceLanguage,
                isSource: true
            ) {
                showingSourcePicker = true
            }
            
            // Arrow
            Image(systemName: "arrow.right")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
            
            // Target language button
            LanguageButton(
                language: targetLanguage,
                isSource: false
            ) {
                showingTargetPicker = true
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.7))
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 4)
    }
}

struct LanguageButton: View {
    
    let language: Language
    let isSource: Bool
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressed = true
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation {
                    isPressed = false
                }
                action()
            }
        }) {
            HStack(spacing: 8) {
                // Flag emoji
                Text(language.flag)
                    .font(.system(size: 24))
                
                // Language code
                Text(language.code.uppercased())
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
            }
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
    }
}

#Preview {
    ZStack {
        Color.gray.edgesIgnoringSafeArea(.all)
        
        FloatingLanguageSelector(
            sourceLanguage: .constant(LanguageDatabase.language(forCode: "en")!),
            targetLanguage: .constant(LanguageDatabase.language(forCode: "es")!),
            showingSourcePicker: .constant(false),
            showingTargetPicker: .constant(false)
        )
    }
}

