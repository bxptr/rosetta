//
//  RosettaApp.swift
//  Rosetta
//
//  Created by Rosetta Team.
//

import SwiftUI

@main
struct RosettaApp: App {
    @State private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase
    
    init() {
        FontLoader.registerInterFonts()
    }
    
    var body: some Scene {
        WindowGroup {
            ARTranslationView()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
        .onChange(of: scenePhase) { oldPhase, newPhase in
            switch newPhase {
            case .active:
                appState.onAppBecomeActive()
            case .inactive:
                appState.onAppResignActive()
            case .background:
                appState.onAppEnterBackground()
            @unknown default:
                break
            }
        }
    }
}
