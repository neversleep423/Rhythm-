// CycleView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct CycleView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore
    @State private var selectedDay: Int = 1

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Moon phase + cycle ring
                    CycleRingView(today: cycleStore.today, selectedDay: $selectedDay)

                    // Selected day info
                    SelectedDayInfoView(cycleDay: selectedDay)

                    // Temperature chart
                    TempChartView(history: cycleStore.history)

                    Spacer(minLength: 40)
                }
                .padding(.top, 8)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(lm.string("cycle.title"))
            .navigationBarTitleDisplayMode(.large)
        }
        .preferredColorScheme(.dark)
        .onAppear { selectedDay = cycleStore.today.cycleDay }
    }
}

// MARK: - Cycle Ring

struct CycleRingView: View {
    @EnvironmentObject var lm: LocalizationManager
    let today: DailyState
    @Binding var selectedDay: Int

    private let totalDays = 28

    var body: some View {
        ZStack {
            // Outer ring with phase segments
            ForEach(1...totalDays, id: \.self) { day in
                let angle = Double(day - 1) / Double(totalDays) * 360 - 90
                let isSelected = day == selectedDay
                let isToday = day == today.cycleDay
                Circle()
                    .fill(phaseColor(day: day))
                    .frame(width: isToday ? 14 : 10, height: isToday ? 14 : 10)
                    .scaleEffect(isSelected ? 1.4 : 1.0)
                    .offset(x: cos(angle * .pi / 180) * 120, y: sin(angle * .pi / 180) * 120)
                    .onTapGesture { withAnimation(.spring()) { selectedDay = day } }
            }

            // Center info
            VStack(spacing: 4) {
                Text(moonEmoji)
                    .font(.system(size: 36))
                Text(lm.string("general.cycle_day", selectedDay))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Text(phaseName(day: selectedDay))
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
        }
        .frame(width: 280, height: 280)
        .padding(.vertical, 20)
    }

    private var moonEmoji: String {
        let progress = Double(today.cycleDay - 1) / 28.0
        let illumination = (1 - cos(progress * 2 * .pi)) / 2
        switch illumination {
        case 0..<0.15: return "🌑"
        case 0.15..<0.35: return "🌒"
        case 0.35..<0.65: return "🌓"
        case 0.65..<0.85: return "🌔"
        case 0.85...1.0: return "🌕"
        default: return "🌑"
        }
    }

    private func phaseColor(day: Int) -> Color {
        if day <= 5 { return Color(red: 0.85, green: 0.35, blue: 0.40) }
        if day <= 13 { return Color(red: 0.40, green: 0.75, blue: 0.65) }
        if day <= 15 { return Color(red: 0.95, green: 0.80, blue: 0.30) }
        if day <= 21 { return Color(red: 0.60, green: 0.50, blue: 0.85) }
        return Color(red: 0.75, green: 0.45, blue: 0.70)
    }

    private func phaseName(day: Int) -> String {
        if day <= 5 { return lm.string("phase.menstrual") }
        if day <= 13 { return lm.string("phase.follicular") }
        if day <= 15 { return lm.string("phase.ovulatory") }
        if day <= 21 { return lm.string("phase.luteal") }
        return lm.string("phase.premenstrual")
    }
}

// MARK: - Selected Day Info

struct SelectedDayInfoView: View {
    @EnvironmentObject var lm: LocalizationManager
    let cycleDay: Int

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(lm.string("cycle.day"))
                    .font(.caption).foregroundColor(.gray)
                Text("\(cycleDay)")
                    .font(.system(size: 32, weight: .bold)).foregroundColor(.white)
            }
            Divider().background(Color.gray.opacity(0.4)).frame(height: 50)
            VStack(alignment: .leading, spacing: 4) {
                Text(lm.string("cycle.score"))
                    .font(.caption).foregroundColor(.gray)
                Text("\(scoreForDay(cycleDay))")
                    .font(.system(size: 32, weight: .bold)).foregroundColor(.white)
            }
            Spacer()
        }
        .padding(20)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    private func scoreForDay(_ day: Int) -> Int {
        if day <= 5 { return Int(30 + Double(day) / 5.0 * 20) }
        if day <= 13 { return Int(55 + Double(day - 5) / 8.0 * 35) }
        if day <= 15 { return 93 }
        let lutealDay = day - 15
        return max(38, Int(86 - Double(lutealDay) / 13.0 * 48))
    }
}

// MARK: - Temperature Chart

struct TempChartView: View {
    @EnvironmentObject var lm: LocalizationManager
    let history: [DailyState]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(lm.string("cycle.temp_chart"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal)

            GeometryReader { geo in
                let w = geo.size.width - 32
                let h = geo.size.height
                let sorted = history.sorted { $0.cycleDay < $1.cycleDay }
                let deltas = sorted.map { $0.tempDelta }
                let minD = (deltas.min() ?? -0.5) - 0.1
                let maxD = (deltas.max() ?? 0.5) + 0.1
                let range = maxD - minD

                ZStack {
                    // Zero line
                    let zeroY = h - CGFloat((0 - minD) / range) * h
                    Path { p in
                        p.move(to: CGPoint(x: 16, y: zeroY))
                        p.addLine(to: CGPoint(x: w + 16, y: zeroY))
                    }
                    .stroke(Color.gray.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4]))

                    // Temp line
                    if sorted.count > 1 {
                        Path { p in
                            for (i, state) in sorted.enumerated() {
                                let x = 16 + CGFloat(i) / CGFloat(sorted.count - 1) * w
                                let y = h - CGFloat((state.tempDelta - minD) / range) * h
                                if i == 0 { p.move(to: CGPoint(x: x, y: y)) }
                                else { p.addLine(to: CGPoint(x: x, y: y)) }
                            }
                        }
                        .stroke(Color.orange, lineWidth: 2)
                    }
                }
            }
            .frame(height: 100)
            .padding(.horizontal)
        }
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .padding(.horizontal)
    }
}
