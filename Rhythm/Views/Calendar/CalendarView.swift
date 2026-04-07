// CalendarView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore
    @State private var selectedTab = 0
    @State private var selectedMonth = Calendar.current.component(.month, from: Date()) - 1
    @State private var selectedYear = Calendar.current.component(.year, from: Date())

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Tab picker
                Picker("", selection: $selectedTab) {
                    Text(lm.string("calendar.tab.calendar")).tag(0)
                    Text(lm.string("calendar.tab.windows")).tag(1)
                    Text(lm.string("calendar.tab.history")).tag(2)
                }
                .pickerStyle(.segmented)
                .padding()

                if selectedTab == 0 {
                    MonthCalendarView(year: selectedYear, month: selectedMonth, events: cycleStore.events)
                } else if selectedTab == 1 {
                    BestWindowsView(year: selectedYear, month: selectedMonth)
                } else {
                    HistoryView(history: cycleStore.history)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(lm.string("calendar.title"))
            .navigationBarTitleDisplayMode(.large)
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Month Calendar

struct MonthCalendarView: View {
    @EnvironmentObject var lm: LocalizationManager
    let year: Int
    let month: Int
    let events: [CycleEvent]

    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let weekdays = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Weekday headers
                HStack {
                    ForEach(weekdays, id: \.self) { d in
                        Text(d)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal)

                // Days grid
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(daysInMonth(), id: \.self) { day in
                        if day == 0 {
                            Color.clear.frame(height: 44)
                        } else {
                            DayCell(day: day, phase: phaseForDay(day), isToday: isToday(day))
                        }
                    }
                }
                .padding(.horizontal)

                Spacer(minLength: 40)
            }
            .padding(.top, 8)
        }
    }

    private func daysInMonth() -> [Int] {
        let calendar = Calendar.current
        guard let date = calendar.date(from: DateComponents(year: year, month: month + 1)),
              let range = calendar.range(of: .day, in: .month, for: date) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: date) - 1
        return Array(repeating: 0, count: firstWeekday) + Array(range)
    }

    private func phaseForDay(_ day: Int) -> Color {
        // Simplified: use a mock cycle starting from day 1
        let cycleDay = ((day - 1) % 28) + 1
        if cycleDay <= 5 { return Color(red: 0.85, green: 0.35, blue: 0.40) }
        if cycleDay <= 13 { return Color(red: 0.40, green: 0.75, blue: 0.65) }
        if cycleDay <= 15 { return Color(red: 0.95, green: 0.80, blue: 0.30) }
        if cycleDay <= 21 { return Color(red: 0.60, green: 0.50, blue: 0.85) }
        return Color(red: 0.75, green: 0.45, blue: 0.70)
    }

    private func isToday(_ day: Int) -> Bool {
        let today = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return today.year == year && today.month == month + 1 && today.day == day
    }
}

struct DayCell: View {
    let day: Int
    let phase: Color
    let isToday: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isToday ? phase : phase.opacity(0.2))
                .frame(width: 36, height: 36)
            Text("\(day)")
                .font(.system(size: 13, weight: isToday ? .bold : .regular))
                .foregroundColor(isToday ? .black : .white)
        }
        .frame(height: 44)
    }
}

// MARK: - Best Windows

struct BestWindowsView: View {
    @EnvironmentObject var lm: LocalizationManager
    let year: Int
    let month: Int

    private let eventTypes = ["negotiation", "presentation", "meeting", "focus", "rest"]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(lm.string("calendar.best_days"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                ForEach(eventTypes, id: \.self) { type in
                    BestWindowCard(eventType: type)
                }
                Spacer(minLength: 40)
            }
            .padding(.top, 8)
        }
    }
}

struct BestWindowCard: View {
    @EnvironmentObject var lm: LocalizationManager
    let eventType: String

    // Mock best days
    private var bestDays: [Int] {
        switch eventType {
        case "negotiation", "presentation": return [13, 14, 15]
        case "focus": return [9, 10, 11]
        case "rest": return [1, 2, 28]
        default: return [8, 9, 16]
        }
    }

    var body: some View {
        HStack(spacing: 16) {
            Text(lm.string("eventtype.\(eventType)"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 100, alignment: .leading)
            HStack(spacing: 8) {
                ForEach(bestDays, id: \.self) { day in
                    Text("\(day)")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 36, height: 36)
                        .background(Color.white.opacity(0.15))
                        .cornerRadius(8)
                        .foregroundColor(.white)
                }
            }
            Spacer()
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

// MARK: - History View

struct HistoryView: View {
    @EnvironmentObject var lm: LocalizationManager
    let history: [DailyState]

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(history.prefix(14)) { state in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(state.phase.color)
                            .frame(width: 10, height: 10)
                        Text(lm.string("general.cycle_day", state.cycleDay))
                            .font(.system(size: 13))
                            .foregroundColor(.gray)
                            .frame(width: 80, alignment: .leading)
                        Text(lm.string("phase.\(state.phase.rawValue.replacingOccurrences(of: "_early", with: "").replacingOccurrences(of: "_late", with: ""))"))
                            .font(.system(size: 13))
                            .foregroundColor(.white)
                        Spacer()
                        Text("HRV \(Int(state.hrv))")
                            .font(.system(size: 12))
                            .foregroundColor(.cyan)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                Spacer(minLength: 40)
            }
            .padding(.top, 8)
        }
    }
}
