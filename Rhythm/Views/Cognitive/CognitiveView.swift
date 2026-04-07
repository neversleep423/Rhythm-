// CognitiveView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct CognitiveView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Radar
                CognitiveRadarView(state: cycleStore.today)

                // Score breakdown
                ScoreBreakdownView(state: cycleStore.today)

                // 7-day forecast
                SevenDayForecastView(history: cycleStore.history, today: cycleStore.today)

                Spacer(minLength: 40)
            }
            .padding(.top, 8)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(lm.string("cognitive.title"))
        .navigationBarTitleDisplayMode(.large)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Radar Chart

struct CognitiveRadarView: View {
    @EnvironmentObject var lm: LocalizationManager
    let state: DailyState

    private var scores: [Double] {
        let c = state.cognitive
        return [c.verbal, c.decision, c.creativity, c.focus, c.emotional]
    }

    private var labels: [String] {
        ["cognitive.verbal", "cognitive.decision", "cognitive.creativity", "cognitive.focus", "cognitive.emotional"]
            .map { lm.string($0) }
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(lm.string("cognitive.radar"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)

            ZStack {
                // Grid rings
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { scale in
                    RadarGridShape(sides: 5, scale: scale)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        .frame(width: 200, height: 200)
                }
                // Filled polygon
                RadarFilledShape(values: scores.map { $0 / 100 }, sides: 5)
                    .fill(state.phase.color.opacity(0.4))
                    .frame(width: 200, height: 200)
                RadarFilledShape(values: scores.map { $0 / 100 }, sides: 5)
                    .stroke(state.phase.color, lineWidth: 2)
                    .frame(width: 200, height: 200)

                // Labels
                ForEach(0..<5) { i in
                    let angle = Double(i) * 72 - 90
                    let r = 120.0
                    let x = cos(angle * .pi / 180) * r
                    let y = sin(angle * .pi / 180) * r
                    Text(labels[i])
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                        .offset(x: x, y: y)
                }
            }
            .frame(width: 260, height: 260)
        }
        .padding(20)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .padding(.horizontal)
    }
}

struct RadarGridShape: Shape {
    let sides: Int
    let scale: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2 * scale
        for i in 0..<sides {
            let angle = Double(i) / Double(sides) * 2 * .pi - .pi / 2
            let x = center.x + CGFloat(cos(angle)) * r
            let y = center.y + CGFloat(sin(angle)) * r
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
            else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath()
        return path
    }
}

struct RadarFilledShape: Shape {
    let values: [Double]
    let sides: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let maxR = min(rect.width, rect.height) / 2
        for i in 0..<sides {
            let angle = Double(i) / Double(sides) * 2 * .pi - .pi / 2
            let r = maxR * (i < values.count ? values[i] : 0)
            let x = center.x + CGFloat(cos(angle)) * r
            let y = center.y + CGFloat(sin(angle)) * r
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
            else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Score Breakdown

struct ScoreBreakdownView: View {
    @EnvironmentObject var lm: LocalizationManager
    let state: DailyState

    private var items: [(String, Double)] {
        let c = state.cognitive
        return [
            (lm.string("cognitive.verbal"), c.verbal),
            (lm.string("cognitive.decision"), c.decision),
            (lm.string("cognitive.creativity"), c.creativity),
            (lm.string("cognitive.focus"), c.focus),
            (lm.string("cognitive.emotional"), c.emotional)
        ]
    }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(items, id: \.0) { label, value in
                HStack(spacing: 12) {
                    Text(label)
                        .font(.system(size: 13))
                        .foregroundColor(.white)
                        .frame(width: 90, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.white.opacity(0.1))
                            RoundedRectangle(cornerRadius: 4)
                                .fill(state.phase.color)
                                .frame(width: geo.size.width * value / 100)
                        }
                    }
                    .frame(height: 8)
                    Text("\(Int(value))")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 32, alignment: .trailing)
                }
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .padding(.horizontal)
    }
}

// MARK: - 7-Day Forecast

struct SevenDayForecastView: View {
    @EnvironmentObject var lm: LocalizationManager
    let history: [DailyState]
    let today: DailyState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(lm.string("cognitive.forecast"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(0..<7) { offset in
                        let day = ((today.cycleDay + offset - 1) % 28) + 1
                        let score = scoreForDay(day)
                        VStack(spacing: 6) {
                            Text(dayLabel(offset: offset))
                                .font(.system(size: 10))
                                .foregroundColor(.gray)
                            ZStack {
                                Circle()
                                    .fill(colorForScore(score).opacity(0.25))
                                    .frame(width: 44, height: 44)
                                Text("\(score)")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            Text(lm.string("general.cycle_day", day))
                                .font(.system(size: 9))
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    private func scoreForDay(_ day: Int) -> Int {
        if day <= 5 { return Int(30 + Double(day) / 5.0 * 20) }
        if day <= 13 { return Int(55 + Double(day - 5) / 8.0 * 35) }
        if day <= 15 { return 93 }
        return max(38, Int(86 - Double(day - 15) / 13.0 * 48))
    }

    private func colorForScore(_ score: Int) -> Color {
        if score >= 80 { return .green }
        if score >= 60 { return .yellow }
        return .red
    }

    private func dayLabel(offset: Int) -> String {
        if offset == 0 { return "Today" }
        let date = Calendar.current.date(byAdding: .day, value: offset, to: Date())!
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
}
