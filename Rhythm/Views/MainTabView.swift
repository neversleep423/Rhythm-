// MainTabView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var lm: LocalizationManager
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label(lm.string("nav.today"), systemImage: "house.fill")
                }
                .tag(0)

            CycleView()
                .tabItem {
                    Label(lm.string("nav.cycle"), systemImage: "circle.dotted")
                }
                .tag(1)

            CalendarView()
                .tabItem {
                    Label(lm.string("nav.calendar"), systemImage: "calendar")
                }
                .tag(2)

            QuietModeView()
                .tabItem {
                    Label(lm.string("nav.quiet"), systemImage: "moon.fill")
                }
                .tag(3)

            MoreView()
                .tabItem {
                    Label(lm.string("nav.more"), systemImage: "ellipsis.circle.fill")
                }
                .tag(4)
        }
        .accentColor(.white)
        .preferredColorScheme(.dark)
    }
}
