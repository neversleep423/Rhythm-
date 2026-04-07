// QuietModeView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct QuietModeView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore
    @State private var quietActivated = false
    @State private var showBreathing = false

    private var risk: String {
        let hrv = cycleStore.today.hrv
        if hrv < 28 { return "high" }
        if hrv < 40 { return "medium" }
        return "low"
    }

    private var riskColor: Color {
        switch risk {
        case "high":   return .red
        case "medium": return .orange
        default:       return .green
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Risk indicator
                    ZStack {
                        Circle()
                            .fill(riskColor.opacity(0.15))
                            .frame(width: 160, height: 160)
                        Circle()
                            .stroke(riskColor.opacity(0.4), lineWidth: 2)
                            .frame(width: 160, height: 160)
                        VStack(spacing: 4) {
                            Text(lm.string("quiet.risk.\(risk)"))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(riskColor)
                            Text(lm.string("home.hrv") + " \(Int(cycleStore.today.hrv)) ms")
                                .font(.system(size: 13))
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.top, 20)

                    if risk == "high" || risk == "medium" {
                        // Trigger banner
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(lm.string("quiet.trigger"))
                                .font(.system(size: 14))
                                .foregroundColor(.white)
                        }
                        .padding(16)
                        .background(Color.orange.opacity(0.15))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // HRV Trend (simple bar chart)
                    HRVTrendView(history: cycleStore.history)

                    if !quietActivated {
                        // Action buttons
                        VStack(spacing: 12) {
                            Button(action: { withAnimation { quietActivated = true } }) {
                                Text(lm.string("quiet.activate"))
                                    .font(.system(size: 16, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.purple.opacity(0.8))
                                    .foregroundColor(.white)
                                    .cornerRadius(14)
                            }
                            Button(action: { showBreathing = true }) {
                                Text(lm.string("quiet.breathing"))
                                    .font(.system(size: 16, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.white.opacity(0.1))
                                    .foregroundColor(.white)
                                    .cornerRadius(14)
                            }
                        }
                        .padding(.horizontal)
                    } else {
                        // Activated state
                        VStack(spacing: 8) {
                            Image(systemName: "moon.stars.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.purple)
                            Text(lm.string("quiet.activated"))
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                            Text(lm.string("quiet.protect_desc"))
                                .font(.system(size: 13))
                                .foregroundColor(.gray)
                        }
                        .padding(24)
                        .background(Color.purple.opacity(0.15))
                        .cornerRadius(16)
                        .padding(.horizontal)
                    }

                    Spacer(minLength: 40)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(lm.string("quiet.title"))
            .navigationBarTitleDisplayMode(.large)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showBreathing) {
            BreathingView()
        }
    }
}

// MARK: - HRV Trend

struct HRVTrendView: View {
    @EnvironmentObject var lm: LocalizationManager
    let history: [DailyState]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(lm.string("quiet.hrv_trend"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)

            let sorted = history.suffix(14).sorted { $0.cycleDay < $1.cycleDay }
            let maxHRV = sorted.map { $0.hrv }.max() ?? 80

            HStack(alignment: .bottom, spacing: 4) {
                ForEach(sorted) { state in
                    let h = CGFloat(state.hrv / maxHRV) * 60
                    RoundedRectangle(cornerRadius: 3)
                        .fill(state.hrv < 30 ? Color.red : state.hrv < 45 ? Color.orange : Color.cyan)
                        .frame(width: 14, height: max(4, h))
                }
            }
            .frame(height: 70, alignment: .bottom)
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .padding(.horizontal)
    }
}

// MARK: - Breathing View

struct BreathingView: View {
    @EnvironmentObject var lm: LocalizationManager
    @Environment(\.dismiss) var dismiss

    @State private var phase: BreathPhase = .ready
    @State private var round = 0
    @State private var timeLeft = 4
    @State private var timer: Timer?
    @State private var scale: CGFloat = 1.0
    @State private var isComplete = false

    enum BreathPhase { case ready, inhale, hold, exhale }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if isComplete {
                completionView
            } else {
                breathingContent
            }
        }
        .preferredColorScheme(.dark)
        .onDisappear { timer?.invalidate() }
    }

    private var breathingContent: some View {
        VStack(spacing: 40) {
            Text(lm.string("breathing.title"))
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)

            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.15))
                    .frame(width: 200, height: 200)
                    .scaleEffect(scale)
                    .animation(.easeInOut(duration: 1), value: scale)
                Circle()
                    .stroke(Color.blue.opacity(0.5), lineWidth: 2)
                    .frame(width: 200, height: 200)

                VStack(spacing: 8) {
                    Text(phaseLabel)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                    Text("\(timeLeft)")
                        .font(.system(size: 48, weight: .black))
                        .foregroundColor(.white)
                }
            }

            Text(lm.string("breathing.round") + " \(round + 1) / 4")
                .font(.system(size: 14))
                .foregroundColor(.gray)

            if phase == .ready {
                Button(action: startBreathing) {
                    Text(lm.string("breathing.start"))
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 160)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                }
            }
        }
    }

    private var completionView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            Text(lm.string("breathing.done"))
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.white)
            Text(lm.string("breathing.complete_desc"))
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            HStack(spacing: 16) {
                Button(lm.string("breathing.again")) {
                    isComplete = false
                    phase = .ready
                    round = 0
                }
                .padding()
                .background(Color.white.opacity(0.1))
                .foregroundColor(.white)
                .cornerRadius(12)

                Button(lm.string("general.back")) { dismiss() }
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }
    }

    private var phaseLabel: String {
        switch phase {
        case .ready:  return lm.string("breathing.ready")
        case .inhale: return lm.string("breathing.inhale")
        case .hold:   return lm.string("breathing.hold")
        case .exhale: return lm.string("breathing.exhale")
        }
    }

    private func startBreathing() {
        phase = .inhale
        timeLeft = 4
        scale = 1.3
        runTimer()
    }

    private func runTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeLeft > 1 {
                timeLeft -= 1
            } else {
                advancePhase()
            }
        }
    }

    private func advancePhase() {
        switch phase {
        case .ready:
            break
        case .inhale:
            phase = .hold
            timeLeft = 7
            scale = 1.3
        case .hold:
            phase = .exhale
            timeLeft = 8
            scale = 1.0
        case .exhale:
            round += 1
            if round >= 4 {
                timer?.invalidate()
                withAnimation { isComplete = true }
            } else {
                phase = .inhale
                timeLeft = 4
                scale = 1.3
            }
        }
    }
}
