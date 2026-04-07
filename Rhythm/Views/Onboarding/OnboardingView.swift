// OnboardingView.swift
// Rhythm Bio-Assistant — iOS
// Fixed: cycle params now written to userProfile; HealthKit auth is real;
// Google Health Connect option removed (iOS-only, Apple Health + Manual only).

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var userProfile: UserProfile
    @State private var step = 0

    // Shared state passed between steps
    @State private var selectedDataSource: DataSourceChoice = .appleHealth
    @State private var cycleLength: Double = 28
    @State private var menstrualDays: Double = 5
    @State private var lastPeriodDate: Date = Calendar.current.date(byAdding: .day, value: -14, to: Date())!

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch step {
            case 0:
                WelcomeStep(onNext: { withAnimation { step = 1 } })
            case 1:
                DataSourceStep(
                    selected: $selectedDataSource,
                    onNext: { withAnimation { step = 2 } }
                )
            case 2:
                CycleParamsStep(
                    cycleLength: $cycleLength,
                    menstrualDays: $menstrualDays,
                    lastPeriodDate: $lastPeriodDate,
                    onNext: {
                        // ✅ Write cycle params to model immediately
                        userProfile.cycleSettings.cycleLength   = Int(cycleLength)
                        userProfile.cycleSettings.menstrualDays = Int(menstrualDays)
                        userProfile.cycleSettings.lastPeriodStart = lastPeriodDate
                        withAnimation { step = 3 }
                    }
                )
            case 3:
                ProfileStep(onNext: { withAnimation { step = 4 } })
            case 4:
                AuthStep(
                    dataSource: selectedDataSource,
                    onNext: {
                        // ✅ Save all settings before completing
                        userProfile.save()
                        withAnimation { step = 5 }
                    }
                )
            default:
                CompleteStep(onStart: {
                    userProfile.hasCompletedOnboarding = true
                    userProfile.save()
                })
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Data Source Choice (iOS only: Apple Health + Manual)

enum DataSourceChoice: String, CaseIterable {
    case appleHealth = "apple_health"
    case manual      = "manual"

    var icon: String {
        switch self {
        case .appleHealth: return "heart.fill"
        case .manual:      return "pencil"
        }
    }

    var locKey: String { "datasource.\(rawValue)" }
}

// MARK: - Welcome

struct WelcomeStep: View {
    @EnvironmentObject var lm: LocalizationManager
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Image(systemName: "waveform.path.ecg.rectangle.fill")
                .font(.system(size: 80))
                .foregroundColor(.white)
            VStack(spacing: 12) {
                Text(lm.string("onboarding.welcome.title"))
                    .font(.system(size: 32, weight: .black))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                Text(lm.string("onboarding.welcome.subtitle"))
                    .font(.system(size: 15))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            Spacer()
            Button(action: onNext) {
                Text(lm.string("onboarding.next"))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Data Source (Apple Health + Manual only)

struct DataSourceStep: View {
    @EnvironmentObject var lm: LocalizationManager
    @Binding var selected: DataSourceChoice
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(lm.string("onboarding.source.title"))
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)
            Text(lm.string("onboarding.source.subtitle"))
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            VStack(spacing: 12) {
                ForEach(DataSourceChoice.allCases, id: \.self) { choice in
                    Button(action: { selected = choice }) {
                        HStack(spacing: 14) {
                            Image(systemName: choice.icon)
                                .font(.system(size: 20))
                                .foregroundColor(selected == choice ? .black : .white)
                                .frame(width: 36)
                            Text(lm.string(choice.locKey))
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(selected == choice ? .black : .white)
                            Spacer()
                            if selected == choice {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.black)
                            }
                        }
                        .padding(16)
                        .background(selected == choice ? Color.white : Color.white.opacity(0.08))
                        .cornerRadius(14)
                    }
                }
            }
            .padding(.horizontal, 32)

            Spacer()
            Button(action: onNext) {
                Text(lm.string("onboarding.next"))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Cycle Params (with last period date picker)

struct CycleParamsStep: View {
    @EnvironmentObject var lm: LocalizationManager
    @Binding var cycleLength: Double
    @Binding var menstrualDays: Double
    @Binding var lastPeriodDate: Date
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(lm.string("onboarding.cycle.title"))
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(lm.string("settings.cycle_length") + ": \(Int(cycleLength)) \(lm.string("general.days"))")
                        .foregroundColor(.white)
                    Slider(value: $cycleLength, in: 21...35, step: 1)
                        .accentColor(.white)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(lm.string("settings.menstrual_days") + ": \(Int(menstrualDays)) \(lm.string("general.days"))")
                        .foregroundColor(.white)
                    Slider(value: $menstrualDays, in: 2...8, step: 1)
                        .accentColor(.white)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(lm.string("onboarding.last_period"))
                        .foregroundColor(.white)
                    DatePicker(
                        "",
                        selection: $lastPeriodDate,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                    .colorScheme(.dark)
                    .labelsHidden()
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.07))
            .cornerRadius(16)
            .padding(.horizontal, 32)

            Spacer()
            Button(action: onNext) {
                Text(lm.string("onboarding.next"))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Profile

struct ProfileStep: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var userProfile: UserProfile
    @State private var name = ""
    @State private var selectedWork = 0
    let onNext: () -> Void

    let workTypes = UserProfile.WorkType.allCases

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(lm.string("onboarding.profile.title"))
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            VStack(spacing: 16) {
                TextField("Name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .colorScheme(.dark)

                Picker("", selection: $selectedWork) {
                    ForEach(0..<workTypes.count, id: \.self) { i in
                        Text(lm.string(workTypes[i].localizedKey)).tag(i)
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 120)
                .clipped()
            }
            .padding(.horizontal, 32)

            Spacer()
            Button(action: {
                userProfile.name     = name
                userProfile.workType = workTypes[selectedWork]
                onNext()
            }) {
                Text(lm.string("onboarding.next"))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .onAppear { name = userProfile.name }
    }
}

// MARK: - Auth (real HealthKit authorization)

struct AuthStep: View {
    @EnvironmentObject var lm: LocalizationManager
    let dataSource: DataSourceChoice
    @State private var authorized = false
    @State private var authorizing = false
    @State private var authError: String?
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 60))
                .foregroundColor(.white)
            Text(lm.string("onboarding.auth.title"))
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            if dataSource == .manual {
                // Manual mode: skip HealthKit
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    Text(lm.string("onboarding.manual_mode")).foregroundColor(.green)
                }
                .onAppear { authorized = true }
            } else if authorized {
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    Text(lm.string("onboarding.authorized")).foregroundColor(.green)
                }
            } else {
                VStack(spacing: 12) {
                    Button(action: {
                        authorizing = true
                        authError = nil
                        Task {
                            let ok = await HealthKitManager.shared.requestAuthorization()
                            await MainActor.run {
                                authorizing = false
                                authorized = ok
                                if !ok {
                                    authError = HealthKitManager.shared.fetchError ?? "Authorization failed"
                                }
                            }
                        }
                    }) {
                        HStack {
                            if authorizing {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.white)
                                    .scaleEffect(0.8)
                            }
                            Text(authorizing
                                 ? lm.string("onboarding.authorizing")
                                 : lm.string("onboarding.authorize"))
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white.opacity(0.15))
                        .foregroundColor(.white)
                        .cornerRadius(14)
                    }
                    .padding(.horizontal, 32)
                    .disabled(authorizing)

                    if let err = authError {
                        Text(err)
                            .font(.system(size: 12))
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    // Allow skipping
                    Button(action: { authorized = true }) {
                        Text(lm.string("onboarding.skip_auth"))
                            .font(.system(size: 13))
                            .foregroundColor(.gray)
                    }
                }
            }

            Spacer()
            Button(action: onNext) {
                Text(lm.string("onboarding.next"))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(authorized ? Color.white : Color.white.opacity(0.3))
                    .foregroundColor(.black)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
            .disabled(!authorized)
        }
    }
}

// MARK: - Complete

struct CompleteStep: View {
    @EnvironmentObject var lm: LocalizationManager
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 80))
                .foregroundColor(.green)
            Text(lm.string("onboarding.complete.title"))
                .font(.system(size: 32, weight: .black))
                .foregroundColor(.white)
            Spacer()
            Button(action: onStart) {
                Text(lm.string("onboarding.start"))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
    }
}
