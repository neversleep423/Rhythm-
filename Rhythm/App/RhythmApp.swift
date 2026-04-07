// RhythmApp.swift
// Rhythm Bio-Assistant — iOS Target
// Bundle ID: com.10m.rhythm

import SwiftUI

@main
struct RhythmApp: App {
    @StateObject private var localizationManager = LocalizationManager.shared
    @StateObject private var cycleStore = CycleStore()
    @StateObject private var userProfile = UserProfile()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(localizationManager)
                .environmentObject(cycleStore)
                .environmentObject(userProfile)
        }
    }
}
