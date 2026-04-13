// DailyState.swift
// Rhythm Bio-Assistant — Shared
// CycleStore now integrates HealthKitManager, CycleDataStore, and WatchConnectivityManager.
// All biometric data comes from HealthKit; check-ins are persisted to JSON.

import Foundation
import SwiftUI
import Combine

// MARK: - Cycle Phase

enum CyclePhase: String, CaseIterable, Codable {
    case menstrual     = "menstrual"
    case follicular    = "follicular"
    case ovulatory     = "ovulatory"
    case lutealEarly   = "luteal_early"
    case lutealLate    = "luteal_late"

    var color: Color {
        switch self {
        case .menstrual:   return Color(red: 0.85, green: 0.35, blue: 0.40)
        case .follicular:  return Color(red: 0.40, green: 0.75, blue: 0.65)
        case .ovulatory:   return Color(red: 0.95, green: 0.80, blue: 0.30)
        case .lutealEarly: return Color(red: 0.60, green: 0.50, blue: 0.85)
        case .lutealLate:  return Color(red: 0.75, green: 0.45, blue: 0.70)
        }
    }

    var icon: String {
        switch self {
        case .menstrual:   return "drop.fill"
        case .follicular:  return "leaf.fill"
        case .ovulatory:   return "sun.max.fill"
        case .lutealEarly: return "moon.fill"
        case .lutealLate:  return "cloud.moon.fill"
        }
    }
}

// MARK: - Cognitive Dimensions

struct CognitiveDimensions {
    var verbal: Double
    var decision: Double
    var creativity: Double
    var focus: Double
    var emotional: Double

    var overall: Double {
        (verbal + decision + creativity + focus + emotional) / 5.0
    }
}

// MARK: - Morning Check-in

struct MorningCheckin: Codable {
    var sleepScore: Double
    var clarityScore: Double
    var moodScore: Double
    var timestamp: Date
}

// MARK: - Daily State

struct DailyState: Identifiable {
    var id: UUID = UUID()
    var date: Date
    var cycleDay: Int
    var phase: CyclePhase
    var hrv: Double
    var tempDelta: Double
    var wristTempDaysAvailable: Int = 0  // 近 7 天有效腕温天数，< 7 则显示校准中
    var restingHR: Double
    var sleepScore: Double
    var energyLevel: Double
    var checkedIn: Bool = false
    var morningCheckin: MorningCheckin?

    var cognitive: CognitiveDimensions {
        var base = CognitiveDimensions.forPhase(phase, day: cycleDay)
        if hrv < 25 {
            base.focus      = max(20, base.focus - 15)
            base.decision   = max(20, base.decision - 12)
            base.emotional  = max(20, base.emotional - 18)
        }
        if let c = morningCheckin {
            let sb = (c.sleepScore - 5) * 2.0
            let cb = (c.clarityScore - 5) * 3.0
            base.focus      = min(100, max(0, base.focus + sb + cb))
            base.decision   = min(100, max(0, base.decision + sb))
            base.emotional  = min(100, max(0, base.emotional + (c.moodScore - 5) * 2.5))
        }
        return base
    }
}

extension CognitiveDimensions {
    static func forPhase(_ phase: CyclePhase, day: Int) -> CognitiveDimensions {
        switch phase {
        case .ovulatory:
            return CognitiveDimensions(verbal: 92, decision: 88, creativity: 85, focus: 82, emotional: 80)
        case .follicular:
            return CognitiveDimensions(verbal: 78, decision: 75, creativity: 90, focus: 85, emotional: 82)
        case .lutealEarly:
            return CognitiveDimensions(verbal: 72, decision: 78, creativity: 70, focus: 88, emotional: 72)
        case .lutealLate:
            let decay = Double(max(0, day - 3)) * 3.0
            return CognitiveDimensions(
                verbal:     max(45, 65 - decay),
                decision:   max(40, 60 - decay),
                creativity: max(50, 68 - decay),
                focus:      max(42, 62 - decay),
                emotional:  max(38, 55 - decay)
            )
        case .menstrual:
            return CognitiveDimensions(verbal: 55, decision: 50, creativity: 60, focus: 52, emotional: 48)
        }
    }
}

// MARK: - Cycle Store (with HealthKit + Persistence + Watch Sync)

@MainActor
final class CycleStore: ObservableObject {

    @Published var today: DailyState
    @Published var history: [DailyState] = []
    @Published var events: [CycleEvent] = []
    @Published var isLoadingHealth: Bool = false

    private let dataStore = CycleDataStore.shared
    private let healthKit = HealthKitManager.shared
    private let watchManager = WatchConnectivityManager.shared

    init() {
        // Build today from persisted data first (fast path)
        let cycleDay = Self.loadCycleDay()
        let phase    = Self.phaseForDay(cycleDay)
        let checkin  = Self.loadTodayCheckin()

        today = DailyState(
            date:          Date(),
            cycleDay:      cycleDay,
            phase:         phase,
            hrv:           checkin?.hrv           ?? 0,
            tempDelta:     checkin?.tempDelta      ?? 0,
            restingHR:     checkin?.restingHR      ?? 0,
            sleepScore:    checkin?.sleepScore     ?? 0,
            energyLevel:   Self.energyForPhase(phase),
            checkedIn:     checkin != nil,
            morningCheckin: checkin.map {
                MorningCheckin(sleepScore: $0.sleepScore,
                               clarityScore: $0.clarityScore,
                               moodScore: $0.moodScore,
                               timestamp: $0.date)
            }
        )

        // Load history from persisted check-ins
        loadHistoryFromStore()

        // Load calendar events
        loadCalendarEvents()

        // Async: fetch fresh HealthKit data
        Task { await refreshHealthData() }

        // Observe incoming Watch check-ins
        observeWatchCheckins()
    }

    // MARK: - HealthKit Refresh

    func refreshHealthData() async {
        isLoadingHealth = true
        defer { isLoadingHealth = false }

        let authorized = await healthKit.requestAuthorization()
        guard authorized else { return }

        await healthKit.fetchAllMetrics()

        // Update today with real data
        today.hrv        = healthKit.latestHRV > 0 ? healthKit.latestHRV : today.hrv
        today.tempDelta              = healthKit.latestTempDelta
        today.wristTempDaysAvailable = healthKit.wristTempDaysAvailable
        today.restingHR              = healthKit.latestRestingHR > 0 ? healthKit.latestRestingHR : today.restingHR
        today.sleepScore = healthKit.latestSleepScore > 0 ? healthKit.latestSleepScore : today.sleepScore
        today.energyLevel = computeEnergy()

        // Push updated snapshot to Watch
        pushSnapshotToWatch()
    }

    // MARK: - Morning Check-in

    func checkIn(checkin: MorningCheckin) {
        today.checkedIn     = true
        today.morningCheckin = checkin
        today.sleepScore    = checkin.sleepScore
        today.energyLevel   = computeEnergy()
        objectWillChange.send()

        // Persist
        let record = PersistedCheckin(
            date:          Date(),
            cycleDay:      today.cycleDay,
            phase:         today.phase.rawValue,
            sleepScore:    checkin.sleepScore,
            clarityScore:  checkin.clarityScore,
            moodScore:     checkin.moodScore,
            hrv:           today.hrv,
            restingHR:     today.restingHR,
            tempDelta:     today.tempDelta,
            energyLevel:   today.energyLevel
        )
        dataStore.saveCheckin(record)

        // Push to Watch
        pushSnapshotToWatch()
    }

    // MARK: - Calendar Events

    func addEvent(_ event: CycleEvent) {
        events.append(event)
        let persisted = PersistedCalEvent(
            id:        event.id,
            date:      event.date,
            title:     event.title,
            eventType: event.eventType,
            notes:     event.notes
        )
        dataStore.addEvent(persisted)
    }

    func deleteEvent(id: UUID) {
        events.removeAll { $0.id == id }
        dataStore.deleteEvent(id: id)
    }

    // MARK: - Watch Snapshot Push

    func pushSnapshotToWatch() {
        let userProfile = UserProfile()
        let biometrics  = healthKit.buildBiometrics()
        let config      = CycleConfig.standard
        let cycleData   = CycleEngine.cycleDayData(for: Date(), config: config)
        let rec         = RecommendationEngine.generate(
            cycleData:   cycleData,
            config:      config,
            biometrics:  biometrics,
            userProfile: userProfile
        )

        watchManager.sendDailySnapshot(
            cycleDay:      today.cycleDay,
            phase:         today.phase.rawValue,
            hrv:           today.hrv,
            hrvBaseline:   healthKit.hrvBaseline,
            energyScore:   Int(today.energyLevel),
            tempDelta:     today.tempDelta,
            wristTempDays: today.wristTempDaysAvailable,
            restingHR:     today.restingHR,
            sleepScore:    today.sleepScore,
            watchSummary:  rec.watchSummary,
            isPro:         userProfile.isPro
        )
    }

    // MARK: - Observe Watch Check-ins

    private func observeWatchCheckins() {
        // Poll for incoming Watch check-ins every time the store is active
        // (In production, use NotificationCenter or Combine publisher)
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let payload = self.watchManager.lastCheckinFromWatch,
                   !self.today.checkedIn {
                    let checkin = MorningCheckin(
                        sleepScore:   payload.sleepScore,
                        clarityScore: payload.clarityScore,
                        moodScore:    payload.moodScore,
                        timestamp:    payload.timestamp
                    )
                    self.checkIn(checkin: checkin)
                }
            }
        }
    }

    // MARK: - Load Helpers

    private func loadHistoryFromStore() {
        let persisted = dataStore.recentCheckins(days: 90)
        history = persisted.map { record in
            let phase = CyclePhase(rawValue: record.phase) ?? .follicular
            return DailyState(
                date:        record.date,
                cycleDay:    record.cycleDay,
                phase:       phase,
                hrv:         record.hrv,
                tempDelta:   record.tempDelta,
                restingHR:   record.restingHR,
                sleepScore:  record.sleepScore,
                energyLevel: record.energyLevel,
                checkedIn:   true,
                morningCheckin: MorningCheckin(
                    sleepScore:   record.sleepScore,
                    clarityScore: record.clarityScore,
                    moodScore:    record.moodScore,
                    timestamp:    record.date
                )
            )
        }
    }

    private func loadCalendarEvents() {
        let persisted = dataStore.calendarEvents
        events = persisted.map { e in
            CycleEvent(id: e.id, date: e.date, title: e.title, eventType: e.eventType, notes: e.notes)
        }
    }

    // MARK: - Static Helpers

    private static func loadCycleDay() -> Int {
        UserDefaults.standard.integer(forKey: "rhythm_cycle_day").nonZero ?? 14
    }

    private static func loadTodayCheckin() -> PersistedCheckin? {
        CycleDataStore.shared.checkin(for: Date())
    }

    static func phaseForDay(_ day: Int) -> CyclePhase {
        if day <= 5  { return .menstrual }
        if day <= 13 { return .follicular }
        if day <= 15 { return .ovulatory }
        if day <= 21 { return .lutealEarly }
        return .lutealLate
    }

    static func energyForPhase(_ phase: CyclePhase) -> Double {
        switch phase {
        case .ovulatory:   return 88
        case .follicular:  return 80
        case .lutealEarly: return 72
        case .lutealLate:  return 55
        case .menstrual:   return 45
        }
    }

    private func computeEnergy() -> Double {
        var base = Self.energyForPhase(today.phase)
        if today.hrv > 0 && healthKit.hrvBaseline > 0 {
            let ratio = today.hrv / healthKit.hrvBaseline
            base = base * min(1.2, max(0.7, ratio))
        }
        if today.sleepScore > 0 {
            base = base * (0.7 + 0.3 * today.sleepScore / 100.0)
        }
        return min(100, max(20, base))
    }
}

// MARK: - Int Helper

private extension Int {
    var nonZero: Int? { self == 0 ? nil : self }
}

// MARK: - Calendar Event

struct CycleEvent: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var title: String
    var eventType: String
    var notes: String = ""
}

// MARK: - User Profile

final class UserProfile: ObservableObject {
    @Published var name: String = ""
    @Published var workType: WorkType = .executive
    @Published var exerciseFrequency: ExerciseFrequency = .moderate
    @Published var hasCompletedOnboarding: Bool = false
    @Published var isPro: Bool = false
    @Published var cycleSettings: CycleSettings = CycleSettings()

    enum WorkType: String, CaseIterable, Codable {
        case executive, lawyer, consultant, investor, entrepreneur, creative, medical, tech, sales, other
        var localizedKey: String { "worktype.\(rawValue)" }
    }

    enum ExerciseFrequency: String, CaseIterable, Codable {
        case rarely, light, moderate, frequent
        var localizedKey: String { "exercise.frequency.\(rawValue)" }
    }

    struct CycleSettings: Codable {
        var cycleLength: Int = 28
        var menstrualDays: Int = 5
        var lastPeriodStart: Date = Calendar.current.date(byAdding: .day, value: -14, to: Date())!
    }

    private static let key = "rhythm_user_profile_v3"

    init() { load() }

    func save() {
        let dict: [String: Any] = [
            "name":                   name,
            "workType":               workType.rawValue,
            "exerciseFrequency":      exerciseFrequency.rawValue,
            "hasCompletedOnboarding": hasCompletedOnboarding,
            "isPro":                  isPro,
            "cycleLength":            cycleSettings.cycleLength,
            "menstrualDays":          cycleSettings.menstrualDays,
            "lastPeriodStart":        cycleSettings.lastPeriodStart.timeIntervalSince1970,
        ]
        UserDefaults.standard.set(dict, forKey: Self.key)
        // Also update cycle day based on last period start
        updateCycleDay()
    }

    private func updateCycleDay() {
        let calendar = Calendar.current
        let diff = calendar.dateComponents([.day], from: cycleSettings.lastPeriodStart, to: Date()).day ?? 0
        let cycleDay = (diff % cycleSettings.cycleLength) + 1
        UserDefaults.standard.set(cycleDay, forKey: "rhythm_cycle_day")
    }

    private func load() {
        guard let dict = UserDefaults.standard.dictionary(forKey: Self.key) else { return }
        name                   = dict["name"]             as? String ?? ""
        if let wt = dict["workType"] as? String { workType = WorkType(rawValue: wt) ?? .executive }
        if let ef = dict["exerciseFrequency"] as? String { exerciseFrequency = ExerciseFrequency(rawValue: ef) ?? .moderate }
        hasCompletedOnboarding = dict["hasCompletedOnboarding"] as? Bool ?? false
        isPro                  = dict["isPro"]            as? Bool   ?? false
        cycleSettings.cycleLength   = dict["cycleLength"]   as? Int ?? 28
        cycleSettings.menstrualDays = dict["menstrualDays"] as? Int ?? 5
        if let ts = dict["lastPeriodStart"] as? Double {
            cycleSettings.lastPeriodStart = Date(timeIntervalSince1970: ts)
        }
    }
}
