// RootView.swift
// Rhythm Bio-Assistant

import SwiftUI

struct RootView: View {
    @EnvironmentObject var userProfile: UserProfile
    @EnvironmentObject var lm: LocalizationManager

    var body: some View {
        Group {
            if userProfile.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .preferredColorScheme(.dark)
    }
}
