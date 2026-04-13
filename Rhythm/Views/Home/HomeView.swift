// HomeView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore
    @EnvironmentObject var userProfile: UserProfile
    @State private var showCheckin = false

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return lm.string("home.greeting.morning") }
        if hour < 18 { return lm.string("home.greeting.afternoon") }
        return lm.string("home.greeting.evening")
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(greeting)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.gray)
                            Text(userProfile.name.isEmpty ? lm.string("app.name") : userProfile.name)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                        }
                        Spacer()
                        // Check-in button
                        Button(action: { showCheckin = true }) {
                            HStack(spacing: 6) {
                                Image(systemName: cycleStore.today.checkedIn ? "checkmark.circle.fill" : "plus.circle")
                                Text(cycleStore.today.checkedIn ? lm.string("home.checked") : lm.string("home.checkin"))
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(cycleStore.today.checkedIn ? Color.green.opacity(0.3) : Color.white.opacity(0.15))
                            .foregroundColor(.white)
                            .cornerRadius(20)
                        }
                        .disabled(cycleStore.today.checkedIn)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    // Phase Card
                    PhaseCardView(state: cycleStore.today)

                    // Vitals Row
                    VitalsRowView(state: cycleStore.today)

                    // Today Actions
                    TodayActionsView(state: cycleStore.today)

                    // Cognitive Preview
                    NavigationLink(destination: CognitiveView()) {
                        CognitivePreviewCard(state: cycleStore.today)
                    }
                    .buttonStyle(PlainButtonStyle())

                    Spacer(minLength: 40)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showCheckin) {
            CheckinSheetView()
        }
    }
}

// MARK: - Phase Card

struct PhaseCardView: View {
    @EnvironmentObject var lm: LocalizationManager
    let state: DailyState

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [state.phase.color.opacity(0.8), state.phase.color.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Text(lm.string("home.current_phase"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                    Text(lm.string("phase.\(state.phase.rawValue.replacingOccurrences(of: "_early", with: "").replacingOccurrences(of: "_late", with: ""))"))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                    Text(lm.string("general.cycle_day", state.cycleDay))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                }
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: state.phase.icon)
                        .font(.system(size: 40))
                        .foregroundColor(.white)
                    Text("\(Int(state.energyLevel))")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)
                    Text(lm.string("home.energy"))
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            .padding(20)
        }
        .frame(height: 140)
        .padding(.horizontal)
    }
}

// MARK: - Vitals Row

struct VitalsRowView: View {
    @EnvironmentObject var lm: LocalizationManager
    let state: DailyState

    var body: some View {
        HStack(spacing: 12) {
            VitalCard(title: lm.string("home.hrv"), value: "\(Int(state.hrv))", unit: "ms", icon: "waveform.path.ecg", color: .cyan)
            TempDeltaCard(state: state)
            VitalCard(title: lm.string("home.resting_hr"), value: "\(Int(state.restingHR))", unit: "bpm", icon: "heart.fill", color: .red)
        }
        .padding(.horizontal)
    }
}

// MARK: - Temperature Delta Card (支持校准中状态)

struct TempDeltaCard: View {
    @EnvironmentObject var lm: LocalizationManager
    let state: DailyState
    @State private var showCalibrationTip = false

    private var isCalibrating: Bool {
        state.wristTempDaysAvailable < 7
    }
    private var daysCollected: Int {
        max(0, min(7, state.wristTempDaysAvailable))
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "thermometer")
                    .font(.system(size: 18))
                    .foregroundColor(isCalibrating ? .orange.opacity(0.5) : .orange)
                if isCalibrating {
                    Button(action: { showCalibrationTip = true }) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.orange.opacity(0.7))
                    }
                }
            }

            if isCalibrating {
                Text(lm.string("home.temp_calibrating"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.orange.opacity(0.9))

                // 进度条：7 格小方块
                HStack(spacing: 2) {
                    ForEach(0..<7, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(i < daysCollected ? Color.orange : Color.white.opacity(0.15))
                            .frame(width: 7, height: 4)
                    }
                }

                Text("\(daysCollected)/7 \(lm.string("home.temp_days"))")
                    .font(.system(size: 9))
                    .foregroundColor(.gray)
            } else {
                Text(String(format: "%+.1f", state.tempDelta))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("°C")
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
            }

            Text(lm.string("home.temp_delta"))
                .font(.system(size: 10))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.07))
        .cornerRadius(14)
        .alert(lm.string("home.temp_calibrating"), isPresented: $showCalibrationTip) {
            Button(lm.string("general.ok"), role: .cancel) {}
        } message: {
            Text(lm.string("home.temp_calibration_tip"))
        }
    }
}

struct VitalCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
            Text(unit)
                .font(.system(size: 10))
                .foregroundColor(.gray)
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.07))
        .cornerRadius(14)
    }
}

// MARK: - Today Actions

struct TodayActionsView: View {
    @EnvironmentObject var lm: LocalizationManager
    let state: DailyState

    private var actions: [(String, String, String)] {
        let phase = state.phase
        switch phase {
        case .ovulatory:
            return [
                ("time.morning", "action.ovulatory.1", "priority.high"),
                ("time.afternoon", "action.ovulatory.2", "priority.high"),
                ("time.evening", "action.ovulatory.3", "priority.medium")
            ]
        case .follicular:
            return [
                ("time.morning", "action.follicular.1", "priority.high"),
                ("time.afternoon", "action.follicular.2", "priority.medium"),
                ("time.evening", "action.follicular.3", "priority.low")
            ]
        case .lutealEarly:
            return [
                ("time.morning", "action.luteal_early.1", "priority.high"),
                ("time.afternoon", "action.luteal_early.2", "priority.medium"),
                ("time.evening", "action.luteal_early.3", "priority.low")
            ]
        case .lutealLate:
            return [
                ("time.morning", "action.luteal_late.1", "priority.medium"),
                ("time.afternoon", "action.luteal_late.2", "priority.medium"),
                ("time.evening", "action.luteal_late.3", "priority.low")
            ]
        case .menstrual:
            return [
                ("time.morning", "action.menstrual.1", "priority.low"),
                ("time.afternoon", "action.menstrual.2", "priority.medium"),
                ("time.evening", "action.menstrual.3", "priority.low")
            ]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(lm.string("home.today_actions"))
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal)

            VStack(spacing: 8) {
                ForEach(actions, id: \.1) { timeKey, actionKey, priorityKey in
                    HStack(spacing: 12) {
                        Text(lm.string(timeKey))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.gray)
                            .frame(width: 50, alignment: .leading)

                        Text(lm.string(actionKey))
                            .font(.system(size: 13))
                            .foregroundColor(.white)
                            .lineLimit(2)

                        Spacer()

                        Text(lm.string(priorityKey))
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(priorityColor(priorityKey).opacity(0.25))
                            .foregroundColor(priorityColor(priorityKey))
                            .cornerRadius(8)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
            }
        }
    }

    private func priorityColor(_ key: String) -> Color {
        switch key {
        case "priority.high":   return .red
        case "priority.medium": return .orange
        default:                return .green
        }
    }
}

// MARK: - Cognitive Preview Card

struct CognitivePreviewCard: View {
    @EnvironmentObject var lm: LocalizationManager
    let state: DailyState

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(lm.string("cognitive.title"))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text(lm.string("cognitive.overall") + " \(Int(state.cognitive.overall))")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(state.phase.color)
            }
            Spacer()
            Image(systemName: "brain.head.profile")
                .font(.system(size: 32))
                .foregroundColor(state.phase.color.opacity(0.8))
            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
        }
        .padding(20)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .padding(.horizontal)
    }
}

// MARK: - Check-in Sheet

struct CheckinSheetView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore
    @Environment(\.dismiss) var dismiss

    @State private var step = 0
    @State private var sleepScore: Double = 5
    @State private var clarityScore: Double = 5
    @State private var moodScore: Double = 5

    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                if step < 3 {
                    checkinStep
                } else {
                    completionView
                }
            }
            .padding()
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(lm.string("checkin.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lm.string("general.cancel")) { dismiss() }
                        .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var checkinStep: some View {
        let titles = [lm.string("checkin.sleep"), lm.string("checkin.clarity"), lm.string("checkin.mood")]
        let lowLabels = [lm.string("checkin.sleep.low"), lm.string("checkin.clarity.low"), lm.string("checkin.mood.low")]
        let highLabels = [lm.string("checkin.sleep.high"), lm.string("checkin.clarity.high"), lm.string("checkin.mood.high")]
        let bindings: [Binding<Double>] = [$sleepScore, $clarityScore, $moodScore]

        VStack(spacing: 24) {
            Spacer()
            Text(titles[step])
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.white)

            Text(String(format: "%.0f", bindings[step].wrappedValue))
                .font(.system(size: 56, weight: .black))
                .foregroundColor(.white)

            Slider(value: bindings[step], in: 1...10, step: 1)
                .accentColor(.white)
                .padding(.horizontal)

            HStack {
                Text(lowLabels[step]).font(.caption).foregroundColor(.gray)
                Spacer()
                Text(highLabels[step]).font(.caption).foregroundColor(.gray)
            }
            .padding(.horizontal)

            Spacer()

            Button(action: { withAnimation { step += 1 } }) {
                Text(step < 2 ? lm.string("checkin.next") : lm.string("checkin.done"))
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(14)
            }
        }
    }

    private var completionView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
            Text(lm.string("checkin.complete"))
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white)
            Text(lm.string("checkin.complete_desc"))
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            Spacer()
            Button(action: {
                let checkin = MorningCheckin(
                    sleepScore: sleepScore,
                    clarityScore: clarityScore,
                    moodScore: moodScore,
                    timestamp: Date()
                )
                cycleStore.checkIn(checkin: checkin)
                dismiss()
            }) {
                Text(lm.string("general.confirm"))
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(14)
            }
        }
    }
}
