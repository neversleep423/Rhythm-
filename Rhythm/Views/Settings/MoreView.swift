// MoreView.swift
// Rhythm Bio-Assistant — iOS
// Fixed: CycleSettingsView now correctly writes values back to userProfile and calls save().

import SwiftUI

struct MoreView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var userProfile: UserProfile
    @State private var showSubscription = false
    @State private var showLanguage = false

    var body: some View {
        NavigationView {
            List {
                Section {
                    NavigationLink(destination: CycleSettingsView()) {
                        Label(lm.string("settings.title"), systemImage: "slider.horizontal.3")
                    }
                    NavigationLink(destination: MovementView()) {
                        Label(lm.string("movement.title"), systemImage: "figure.run")
                    }
                    NavigationLink(destination: NutritionView()) {
                        Label(lm.string("nutrition.title"), systemImage: "leaf.fill")
                    }
                }

                Section {
                    Button(action: { showLanguage = true }) {
                        HStack {
                            Label("Language / 语言", systemImage: "globe")
                            Spacer()
                            Text(lm.currentLanguage.displayName)
                                .foregroundColor(.gray)
                                .font(.system(size: 13))
                        }
                    }
                    .foregroundColor(.primary)
                }

                Section {
                    Button(action: { showSubscription = true }) {
                        HStack {
                            Label(lm.string("subscription.title"), systemImage: "star.fill")
                            Spacer()
                            if userProfile.isPro {
                                Text(lm.string("subscription.pro_badge"))
                                    .font(.system(size: 11, weight: .bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.yellow.opacity(0.3))
                                    .foregroundColor(.yellow)
                                    .cornerRadius(8)
                            } else {
                                Text(lm.string("subscription.free"))
                                    .foregroundColor(.gray)
                                    .font(.system(size: 13))
                            }
                        }
                    }
                    .foregroundColor(.primary)
                }

                // App version info
                Section {
                    HStack {
                        Text("Rhythm")
                            .foregroundColor(.gray)
                        Spacer()
                        Text("v1.0.0")
                            .foregroundColor(.gray)
                            .font(.system(size: 13))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .background(Color.black.ignoresSafeArea())
            .scrollContentBackground(.hidden)
            .navigationTitle(lm.string("nav.more"))
            .navigationBarTitleDisplayMode(.large)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSubscription) {
            SubscriptionView()
        }
        .sheet(isPresented: $showLanguage) {
            LanguagePickerView()
        }
    }
}

// MARK: - Language Picker

struct LanguagePickerView: View {
    @EnvironmentObject var lm: LocalizationManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            List(AppLanguage.allCases) { lang in
                Button(action: {
                    lm.setLanguage(lang)
                    dismiss()
                }) {
                    HStack {
                        Text(lang.displayName)
                            .foregroundColor(.primary)
                        Spacer()
                        if lm.currentLanguage == lang {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .navigationTitle("Language / 语言")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Cycle Settings (fixed: writes back to model + saves)

struct CycleSettingsView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var userProfile: UserProfile
    @State private var cycleLength: Double = 28
    @State private var menstrualDays: Double = 5
    @State private var lastPeriodDate: Date = Calendar.current.date(byAdding: .day, value: -14, to: Date())!
    @State private var saved = false

    var body: some View {
        Form {
            Section(header: Text(lm.string("settings.cycle_length"))) {
                HStack {
                    Slider(value: $cycleLength, in: 21...35, step: 1)
                    Text("\(Int(cycleLength)) \(lm.string("general.days"))")
                        .frame(width: 60)
                }
            }

            Section(header: Text(lm.string("settings.menstrual_days"))) {
                HStack {
                    Slider(value: $menstrualDays, in: 2...8, step: 1)
                    Text("\(Int(menstrualDays)) \(lm.string("general.days"))")
                        .frame(width: 60)
                }
            }

            Section(header: Text(lm.string("onboarding.last_period"))) {
                DatePicker(
                    lm.string("onboarding.last_period"),
                    selection: $lastPeriodDate,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                .labelsHidden()
            }

            Section {
                Button(action: {
                    // ✅ Write values back to model
                    userProfile.cycleSettings.cycleLength    = Int(cycleLength)
                    userProfile.cycleSettings.menstrualDays  = Int(menstrualDays)
                    userProfile.cycleSettings.lastPeriodStart = lastPeriodDate
                    // ✅ Persist to UserDefaults
                    userProfile.save()
                    // Show confirmation
                    saved = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { saved = false }
                }) {
                    HStack {
                        Text(saved ? lm.string("settings.saved") : lm.string("settings.save"))
                            .foregroundColor(saved ? .green : .blue)
                        if saved {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(lm.string("settings.title"))
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
        .onAppear {
            cycleLength    = Double(userProfile.cycleSettings.cycleLength)
            menstrualDays  = Double(userProfile.cycleSettings.menstrualDays)
            lastPeriodDate = userProfile.cycleSettings.lastPeriodStart
        }
    }
}

// MARK: - Subscription View

struct SubscriptionView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var userProfile: UserProfile
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    Text(lm.string("subscription.title"))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.top, 20)

                    VStack(spacing: 12) {
                        PlanCard(
                            title: lm.string("subscription.free"),
                            price: "",
                            isSelected: !userProfile.isPro,
                            isPro: false
                        )
                        PlanCard(
                            title: lm.string("subscription.monthly"),
                            price: lm.string("subscription.monthly_price"),
                            isSelected: false,
                            isPro: true
                        )
                        PlanCard(
                            title: lm.string("subscription.annual"),
                            price: lm.string("subscription.annual_price"),
                            isSelected: userProfile.isPro,
                            isPro: true,
                            badge: lm.string("subscription.save_percent")
                        )
                    }
                    .padding(.horizontal)

                    if !userProfile.isPro {
                        Button(action: {
                            // NOTE: Replace with StoreKit 2 purchase flow in production
                            userProfile.isPro = true
                            userProfile.save()
                            dismiss()
                        }) {
                            Text(lm.string("subscription.upgrade"))
                                .font(.system(size: 16, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.yellow)
                                .foregroundColor(.black)
                                .cornerRadius(14)
                        }
                        .padding(.horizontal)

                        Text(lm.string("subscription.trial"))
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                    }

                    Spacer(minLength: 40)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lm.string("general.cancel")) { dismiss() }
                        .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct PlanCard: View {
    let title: String
    let price: String
    let isSelected: Bool
    let isPro: Bool
    var badge: String? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                    if let badge = badge {
                        Text(badge)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.3))
                            .foregroundColor(.green)
                            .cornerRadius(6)
                    }
                }
                if !price.isEmpty {
                    Text(price)
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
            }
            Spacer()
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.yellow)
            }
        }
        .padding(16)
        .background(isSelected ? Color.yellow.opacity(0.1) : Color.white.opacity(0.07))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.yellow.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }
}
