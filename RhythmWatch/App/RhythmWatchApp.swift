// RhythmWatchApp.swift
// Rhythm Bio-Assistant — watchOS Target
// Bundle ID: com.10m.rhythm.watchkitapp
// Updated: injects WatchLiveState (real data from iPhone) and WatchSessionManager (WCSession).

import SwiftUI

@main
struct RhythmWatchApp: App {
    @StateObject private var lm         = LocalizationManager.shared
    @StateObject private var liveState  = WatchLiveState.shared
    @StateObject private var sessionMgr = WatchSessionManager.shared

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environmentObject(lm)
                .environmentObject(liveState)
                .environmentObject(sessionMgr)
        }
    }
}
