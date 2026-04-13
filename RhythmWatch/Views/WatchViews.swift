// WatchViews.swift
// Rhythm Bio-Assistant — watchOS
// Updated: all screens consume WatchLiveState (real data from iPhone via WCSession).
// Morning check-in and Ultra marker are sent back to iPhone via WatchSessionManager.

import SwiftUI

// MARK: - Root

struct WatchRootView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var liveState: WatchLiveState
    @EnvironmentObject var sessionMgr: WatchSessionManager

    var body: some View {
        TabView {
            WatchFaceView()
            WatchSmartStackView()
            WatchCheckinView()
            WatchBreathingView()
            WatchUltraView()
        }
        .tabViewStyle(.page)
    }
}

// MARK: - Phase Helpers

private func phaseColor(_ phase: String) -> Color {
    switch phase {
    case "menstrual":    return Color(red: 0.85, green: 0.35, blue: 0.40)
    case "follicular":   return Color(red: 0.40, green: 0.75, blue: 0.65)
    case "ovulatory":    return Color(red: 0.95, green: 0.80, blue: 0.30)
    case "luteal_early": return Color(red: 0.60, green: 0.50, blue: 0.85)
    default:             return Color(red: 0.75, green: 0.45, blue: 0.70)
    }
}

private func phaseIcon(_ phase: String) -> String {
    switch phase {
    case "menstrual":    return "drop.fill"
    case "follicular":   return "leaf.fill"
    case "ovulatory":    return "sun.max.fill"
    case "luteal_early": return "moon.fill"
    default:             return "cloud.moon.fill"
    }
}

private func moonEmoji(cycleDay: Int, cycleLength: Int = 28) -> String {
    let progress = Double(max(1, cycleDay) - 1) / Double(max(1, cycleLength))
    switch progress {
    case 0..<0.125:  return "🌑"
    case 0.125..<0.25: return "🌒"
    case 0.25..<0.375: return "🌓"
    case 0.375..<0.5:  return "🌔"
    case 0.5..<0.625:  return "🌕"
    case 0.625..<0.75: return "🌖"
    case 0.75..<0.875: return "🌗"
    default:           return "🌘"
    }
}

// MARK: - 1. Watch Face

struct WatchFaceView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var liveState: WatchLiveState

    private var color: Color { phaseColor(liveState.phase) }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 4) {
                // Moon + cycle day
                HStack(spacing: 6) {
                    Text(moonEmoji(cycleDay: max(1, liveState.cycleDay)))
                        .font(.system(size: 22))
                    Text(liveState.cycleDay > 0 ? "Day \(liveState.cycleDay)" : "--")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundColor(color)
                }

                // Energy arc
                ZStack {
                    Circle()
                        .stroke(color.opacity(0.2), lineWidth: 6)
                        .frame(width: 80, height: 80)
                    Circle()
                        .trim(from: 0, to: CGFloat(liveState.energyScore) / 100.0)
                        .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .frame(width: 80, height: 80)
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(liveState.energyScore)")
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                        Text(lm.string("home.energy"))
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(color)
                    }
                }

                // Complications row
                HStack(spacing: 8) {
                    ComplicationBadge(
                        icon: "heart.fill",
                        value: liveState.restingHR > 0 ? "\(Int(liveState.restingHR))" : "--",
                        unit: "bpm",
                        color: .red
                    )
                    ComplicationBadge(
                        icon: "waveform.path.ecg",
                        value: liveState.hrv > 0 ? "\(Int(liveState.hrv))" : "--",
                        unit: "ms",
                        color: .cyan
                    )
                    // 腕温卡片：天数不足 7 天时显示校准进度
                    if liveState.wristTempDaysAvailable < 7 {
                        VStack(spacing: 1) {
                            Image(systemName: "thermometer")
                                .font(.system(size: 9))
                                .foregroundColor(.orange.opacity(0.5))
                            Text("\(max(0, liveState.wristTempDaysAvailable))/7")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(.orange.opacity(0.8))
                            Text("cal")
                                .font(.system(size: 8))
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(Color.orange.opacity(0.08))
                        .cornerRadius(8)
                    } else {
                        ComplicationBadge(
                            icon: "thermometer",
                            value: liveState.tempDelta != 0
                                ? String(format: "%+.1f", liveState.tempDelta)
                                : "--",
                            unit: "°C",
                            color: .orange
                        )
                    }
                }

                // Sync status
                if let syncDate = liveState.lastSyncDate {
                    let mins = Int(Date().timeIntervalSince(syncDate) / 60)
                    Text(mins < 2 ? "Synced just now" : "Synced \(mins)m ago")
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                } else {
                    Text(liveState.hasRealData ? "Synced" : "Waiting for iPhone…")
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 8)
        }
    }
}

private struct ComplicationBadge: View {
    let icon: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 1) {
            Image(systemName: icon)
                .font(.system(size: 9))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(.white)
            Text(unit)
                .font(.system(size: 8))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.07))
        .cornerRadius(8)
    }
}

// MARK: - 2. Smart Stack

struct WatchSmartStackView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var liveState: WatchLiveState

    private var color: Color { phaseColor(liveState.phase) }

    private var hrvStatus: String {
        guard liveState.hrv > 0, liveState.hrvBaseline > 0 else { return "--" }
        let drop = (liveState.hrvBaseline - liveState.hrv) / liveState.hrvBaseline
        if drop > 0.20 { return "⚠ Low" }
        if drop > 0.10 { return "↓ Below avg" }
        return "✓ Normal"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                // Summary card
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: phaseIcon(liveState.phase))
                            .foregroundColor(color)
                            .font(.system(size: 12))
                        Text(liveState.cycleDay > 0
                             ? lm.string("general.cycle_day", liveState.cycleDay)
                             : lm.string("watch.stack.title"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    if !liveState.watchSummary.isEmpty {
                        Text(liveState.watchSummary)
                            .font(.system(size: 11))
                            .foregroundColor(.gray)
                            .lineLimit(3)
                    } else {
                        Text(lm.string("watch.summary.\(liveState.phase)"))
                            .font(.system(size: 11))
                            .foregroundColor(.gray)
                            .lineLimit(3)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.white.opacity(0.08))
                .cornerRadius(10)

                // Metrics
                HStack(spacing: 6) {
                    MetricTile(
                        label: "HRV",
                        value: liveState.hrv > 0 ? "\(Int(liveState.hrv))" : "--",
                        unit: "ms",
                        color: .cyan
                    )
                    MetricTile(
                        label: "Sleep",
                        value: liveState.sleepScore > 0 ? "\(Int(liveState.sleepScore))" : "--",
                        unit: "/100",
                        color: .purple
                    )
                }

                // HRV status
                HStack {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 11))
                        .foregroundColor(.cyan)
                    Text(hrvStatus)
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(8)
                .background(Color.white.opacity(0.06))
                .cornerRadius(8)

                // Movement hint
                HStack(spacing: 6) {
                    Image(systemName: "figure.run")
                        .font(.system(size: 11))
                        .foregroundColor(.green)
                    Text(lm.string("watch.stack.movement"))
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                }
                .padding(8)
                .background(Color.white.opacity(0.06))
                .cornerRadius(8)

                // Nutrition hint
                HStack(spacing: 6) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.orange)
                    Text(lm.string("watch.stack.nutrition"))
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                }
                .padding(8)
                .background(Color.white.opacity(0.06))
                .cornerRadius(8)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .background(Color.black.ignoresSafeArea())
    }
}

private struct MetricTile: View {
    let label: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.gray)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            Text(unit)
                .font(.system(size: 8))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.07))
        .cornerRadius(10)
    }
}

// MARK: - 3. Morning Check-in (sends to iPhone via WCSession)

struct WatchCheckinView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var sessionMgr: WatchSessionManager

    @State private var step = 0
    @State private var sleepScore: Double   = 7
    @State private var clarityScore: Double = 7
    @State private var moodScore: Double    = 7
    @State private var submitted = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if submitted {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 36))
                        .foregroundColor(.green)
                    Text(lm.string("checkin.complete"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                    Text(lm.string("checkin.complete_desc"))
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                    Button(lm.string("checkin.redo")) {
                        step = 0
                        submitted = false
                    }
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
                    .buttonStyle(.plain)
                }
                .padding(10)
            } else {
                VStack(spacing: 8) {
                    Text(lm.string("checkin.title"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.gray)

                    let titles = [lm.string("checkin.sleep"), lm.string("checkin.clarity"), lm.string("checkin.mood")]
                    let bindings: [Binding<Double>] = [$sleepScore, $clarityScore, $moodScore]

                    Text(titles[step])
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                    Text(String(format: "%.0f", bindings[step].wrappedValue))
                        .font(.system(size: 36, weight: .black))
                        .foregroundColor(.white)
                    Slider(value: bindings[step], in: 1...10, step: 1)
                        .accentColor(.white)
                    Text(lm.string("checkin.crown_hint"))
                        .font(.system(size: 9))
                        .foregroundColor(.gray)

                    Button(action: {
                        if step < 2 {
                            step += 1
                        } else {
                            // ✅ Send check-in to iPhone via WCSession
                            sessionMgr.sendCheckin(
                                sleep:   sleepScore,
                                clarity: clarityScore,
                                mood:    moodScore
                            )
                            withAnimation { submitted = true }
                        }
                    }) {
                        Text(step < 2 ? lm.string("checkin.next") : lm.string("checkin.done"))
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(Color.white)
                            .foregroundColor(.black)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)

                    // Step dots
                    HStack(spacing: 4) {
                        ForEach(0..<3) { i in
                            Circle()
                                .fill(i == step ? Color.white : Color.white.opacity(0.3))
                                .frame(width: 5, height: 5)
                        }
                    }
                }
                .padding(10)
            }
        }
    }
}

// MARK: - 4. Breathing (4-7-8 technique, local timer)

struct WatchBreathingView: View {
    @EnvironmentObject var lm: LocalizationManager

    enum WBreathPhase { case ready, inhale, hold, exhale }

    @State private var phase: WBreathPhase = .ready
    @State private var timeLeft = 4
    @State private var round = 0
    @State private var scale: CGFloat = 1.0
    @State private var timer: Timer?
    @State private var complete = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if complete {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 30))
                        .foregroundColor(.teal)
                    Text(lm.string("breathing.complete"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Button(lm.string("breathing.again")) {
                        complete = false
                        phase = .ready
                        round = 0
                    }
                    .font(.system(size: 11))
                    .foregroundColor(.teal)
                    .buttonStyle(.plain)
                }
            } else {
                VStack(spacing: 6) {
                    Text(lm.string("breathing.title"))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.gray)

                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.2))
                            .frame(width: 70, height: 70)
                            .scaleEffect(scale)
                            .animation(.easeInOut(duration: 1), value: scale)
                        VStack(spacing: 2) {
                            Text(phaseLabel)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                            Text("\(timeLeft)")
                                .font(.system(size: 22, weight: .black))
                                .foregroundColor(.white)
                        }
                    }

                    Text(lm.string("breathing.round") + " \(round + 1)/4")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)

                    if phase == .ready {
                        Button(action: startBreathing) {
                            Text(lm.string("breathing.start"))
                                .font(.system(size: 12, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.3))
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
            }
        }
        .onDisappear { timer?.invalidate() }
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
        round = 0
        startRound()
    }

    private func startRound() {
        runPhase(.inhale, duration: 4) {
            scale = 1.4
            runPhase(.hold, duration: 7) {
                runPhase(.exhale, duration: 8) {
                    scale = 1.0
                    if round + 1 < 4 {
                        round += 1
                        startRound()
                    } else {
                        complete = true
                    }
                }
            }
        }
        scale = 1.0
    }

    private func runPhase(_ p: WBreathPhase, duration: Int, completion: @escaping () -> Void) {
        phase = p
        timeLeft = duration
        timer?.invalidate()
        var remaining = duration
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            remaining -= 1
            timeLeft = remaining
            if remaining <= 0 {
                t.invalidate()
                completion()
            }
        }
    }
}

// MARK: - 5. Ultra Marker (sends to iPhone via WCSession)

struct WatchUltraView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var liveState: WatchLiveState
    @EnvironmentObject var sessionMgr: WatchSessionManager

    @State private var marked = false
    @State private var sending = false

    private var isHighRisk: Bool {
        guard liveState.hrv > 0, liveState.hrvBaseline > 0 else { return false }
        return (liveState.hrvBaseline - liveState.hrv) / liveState.hrvBaseline > 0.20
    }

    private var dropPercent: Int {
        guard liveState.hrvBaseline > 0 else { return 0 }
        return Int(((liveState.hrvBaseline - liveState.hrv) / liveState.hrvBaseline) * 100)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 10) {
                Image(systemName: marked ? "exclamationmark.triangle.fill" : "bolt.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(marked ? .orange : (isHighRisk ? .red : .yellow))

                Text(marked
                     ? lm.string("watch.ultra.marked")
                     : (isHighRisk ? lm.string("watch.ultra.alert") : lm.string("watch.ultra.title")))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)

                if isHighRisk && !marked {
                    Text("HRV ↓\(dropPercent)%")
                        .font(.system(size: 10))
                        .foregroundColor(.red)
                }

                if !marked {
                    Button(action: {
                        sending = true
                        // ✅ Send Ultra marker to iPhone via WCSession
                        sessionMgr.sendUltraMarker()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            marked = true
                            sending = false
                        }
                    }) {
                        HStack {
                            if sending {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.orange)
                                    .scaleEffect(0.7)
                            }
                            Text(sending
                                 ? lm.string("watch.ultra.sending")
                                 : lm.string("watch.ultra.mark"))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(Color.orange.opacity(0.2))
                        .foregroundColor(.orange)
                        .cornerRadius(10)
                    }
                    .disabled(sending)
                    .buttonStyle(.plain)
                } else {
                    Text(lm.string("watch.ultra.sent"))
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                    Button(lm.string("watch.ultra.reset")) {
                        marked = false
                    }
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
        }
    }
}
