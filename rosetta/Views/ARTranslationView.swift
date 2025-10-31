//
//  ARTranslationView.swift
//  Rosetta
//
//  Main AR view integrating all components
//

import SwiftUI
import ARKit

struct ARTranslationView: View {
    
    @Environment(AppState.self) private var appState
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // AR Camera View (full screen)
                ARViewContainer(
                    sessionCoordinator: appState.sessionCoordinator,
                    anchorManager: appState.anchorManager
                )
                .edgesIgnoringSafeArea(.all)
                .onAppear {
                    appState.viewSize = geometry.size
                    appState.sessionCoordinator.regionStabilizer.viewSize = geometry.size
                }
                .onChange(of: geometry.size) { oldValue, newValue in
                    appState.viewSize = newValue
                    appState.sessionCoordinator.regionStabilizer.viewSize = newValue
                }


                // Black overlay when in UI mode (pickers only, not chat)
                if appState.showingSourcePicker || appState.showingTargetPicker {
                    Color.black.opacity(0.9)
                        .edgesIgnoringSafeArea(.all)
                        .onAppear {
                            appState.sessionCoordinator.pauseProcessing()
                        }
                        .onDisappear {
                            appState.sessionCoordinator.resumeProcessing()
                        }
                }
            
            // UI Overlays
            VStack(spacing: 0) {
                // Top bar: Language Selector + Lessons button
                HStack(alignment: .center) {
                    FloatingLanguageSelector(
                        sourceLanguage: Binding(
                            get: { appState.sourceLanguage },
                            set: { appState.updateSourceLanguage($0) }
                        ),
                        targetLanguage: Binding(
                            get: { appState.targetLanguage },
                            set: { appState.updateTargetLanguage($0) }
                        ),
                        showingSourcePicker: Binding(
                            get: { appState.showingSourcePicker },
                            set: { appState.showingSourcePicker = $0 }
                        ),
                        showingTargetPicker: Binding(
                            get: { appState.showingTargetPicker },
                            set: { appState.showingTargetPicker = $0 }
                        )
                    )
                    .frame(height: 48)

                    Spacer()

                    // Lessons button
                    Button(action: {
                        appState.showingLessons = true
                    }) {
                        Image(systemName: "book.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .frame(width: 48, height: 48)
                            .foregroundColor(.white)
                            .background(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            gradient: Gradient(colors: [
                                                Color.blue.opacity(0.9),
                                                Color.blue.opacity(0.7)
                                            ]),
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .accessibilityLabel("Lessons")
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.top, 50)
                .padding(.horizontal, 20)
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: appState.showingSourcePicker)

                // Error banner (below language selector, only when we have cards)
                if let errorMessage = appState.errorMessage, !appState.stableRegions.isEmpty {
                    ErrorBanner(message: errorMessage)
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: appState.errorMessage)
                }

                Spacer()

                // Bottom: Translation Cards + Status
                VStack(spacing: 12) {
                    // Tracking state indicator
                    if let trackingState = appState.sessionCoordinator.trackingState {
                        TrackingStateIndicator(trackingState: trackingState)
                            .transition(.opacity.combined(with: .scale))
                    }

                    // Translation Cards (only show when not in UI mode)
                    if !appState.showingSourcePicker && !appState.showingTargetPicker && !appState.showingChat {
                        TranslationCarousel(
                            regions: appState.stableRegions,
                            translations: appState.translations,
                            targetLanguage: appState.targetLanguage.code,
                            onRegionTapped: { region in
                                appState.openChat(for: region)
                            }
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.bottom, 30)
                }
            }
        }
        .sheet(isPresented: Binding(
            get: { appState.showingSourcePicker },
            set: { appState.showingSourcePicker = $0 }
        )) {
            LanguagePickerView(
                selectedLanguage: Binding(
                    get: { appState.sourceLanguage },
                    set: { appState.updateSourceLanguage($0) }
                ),
                isPresented: Binding(
                    get: { appState.showingSourcePicker },
                    set: { appState.showingSourcePicker = $0 }
                ),
                isSourcePicker: true
            )
        }
        .sheet(isPresented: Binding(
            get: { appState.showingTargetPicker },
            set: { appState.showingTargetPicker = $0 }
        )) {
            LanguagePickerView(
                selectedLanguage: Binding(
                    get: { appState.targetLanguage },
                    set: { appState.updateTargetLanguage($0) }
                ),
                isPresented: Binding(
                    get: { appState.showingTargetPicker },
                    set: { appState.showingTargetPicker = $0 }
                ),
                isSourcePicker: false
            )
        }
        .sheet(isPresented: Binding(
            get: { appState.showingChat },
            set: { newValue in
                appState.showingChat = newValue
                // If closing chat, clean up and resume processing
                if !newValue {
                    appState.activeChatContext = nil
                    appState.sessionCoordinator.resumeProcessing()
                }
            }
        )) {
            if let context = appState.activeChatContext {
                ChatView(context: context)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { appState.showingLessons },
            set: { appState.showingLessons = $0 }
        )) {
            LessonsView()
        }
    }
}

struct ErrorBanner: View {
    let message: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.yellow)
            
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.red.opacity(0.8))
        )
        .padding(.horizontal, 20)
    }
}

struct TrackingStateIndicator: View {
    let trackingState: ARCamera.TrackingState
    
    var body: some View {
        Group {
            switch trackingState {
            case .notAvailable:
                StatusPill(
                    icon: "exclamationmark.triangle",
                    text: "AR Not Available",
                    color: .red
                )
            case .limited(.initializing):
                StatusPill(
                    icon: "arrow.triangle.2.circlepath",
                    text: "Initializing...",
                    color: .orange,
                    isAnimating: true
                )
            case .limited(.excessiveMotion):
                StatusPill(
                    icon: "hand.raised",
                    text: "Move Slower",
                    color: .orange
                )
            case .limited(.insufficientFeatures):
                StatusPill(
                    icon: "eye.slash",
                    text: "Point at Textured Surface",
                    color: .orange
                )
            case .limited(.relocalizing):
                StatusPill(
                    icon: "arrow.triangle.2.circlepath",
                    text: "Relocalizing...",
                    color: .orange,
                    isAnimating: true
                )
            case .normal:
                EmptyView()
            @unknown default:
                EmptyView()
            }
        }
    }
}

struct StatusPill: View {
    let icon: String
    let text: String
    let color: Color
    var isAnimating: Bool = false
    
    @State private var rotation: Double = 0
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(color)
                .rotationEffect(.degrees(isAnimating ? rotation : 0))
                .onAppear {
                    if isAnimating {
                        withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                            rotation = 360
                        }
                    }
                }
            
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.7))
                .overlay(
                    Capsule()
                        .strokeBorder(color.opacity(0.5), lineWidth: 1)
                )
        )
    }
}

#Preview {
    ARTranslationView()
        .environment(AppState())
}
