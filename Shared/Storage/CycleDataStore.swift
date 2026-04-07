// Shared/Storage/CycleDataStore.swift
// Rhythm — 生理节律助理
// Persistent storage for morning check-ins, daily history, and calendar events.
// Uses JSON files in the app's Application Support directory.
// Shared between iOS and watchOS targets.

import Foundation
import Combine

// MARK: - Persisted Check-in Record

public struct PersistedCheckin: Codable, Identifiable {
    public var id: UUID
    public var date: Date
    public var cycleDay: Int
    public var phase: String
    public var sleepScore: Double
    public var clarityScore: Double
    public var moodScore: Double
    public var hrv: Double
    public var restingHR: Double
    public var tempDelta: Double
    public var energyLevel: Double
    public var symptoms: [String]

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        cycleDay: Int,
        phase: String,
        sleepScore: Double,
        clarityScore: Double,
        moodScore: Double,
        hrv: Double,
        restingHR: Double,
        tempDelta: Double,
        energyLevel: Double,
        symptoms: [String] = []
    ) {
        self.id            = id
        self.date          = date
        self.cycleDay      = cycleDay
        self.phase         = phase
        self.sleepScore    = sleepScore
        self.clarityScore  = clarityScore
        self.moodScore     = moodScore
        self.hrv           = hrv
        self.restingHR     = restingHR
        self.tempDelta     = tempDelta
        self.energyLevel   = energyLevel
        self.symptoms      = symptoms
    }
}

// MARK: - Persisted Calendar Event

public struct PersistedCalEvent: Codable, Identifiable {
    public var id: UUID
    public var date: Date
    public var title: String
    public var eventType: String
    public var notes: String

    public init(
        id: UUID = UUID(),
        date: Date,
        title: String,
        eventType: String,
        notes: String = ""
    ) {
        self.id        = id
        self.date      = date
        self.title     = title
        self.eventType = eventType
        self.notes     = notes
    }
}

// MARK: - Cycle Data Store

@MainActor
public final class CycleDataStore: ObservableObject {

    public static let shared = CycleDataStore()

    @Published public private(set) var checkins: [PersistedCheckin] = []
    @Published public private(set) var calendarEvents: [PersistedCalEvent] = []

    // MARK: - File URLs

    private static var appSupportURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Rhythm", isDirectory: true)
    }

    private static var checkinsURL: URL {
        appSupportURL.appendingPathComponent("checkins.json")
    }

    private static var eventsURL: URL {
        appSupportURL.appendingPathComponent("calendar_events.json")
    }

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = .prettyPrinted
        return e
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    // MARK: - Init

    private init() {
        createDirectoryIfNeeded()
        checkins       = loadCheckins()
        calendarEvents = loadEvents()
    }

    private func createDirectoryIfNeeded() {
        let dir = Self.appSupportURL
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }

    // MARK: - Check-in CRUD

    /// Save or update today's check-in (one per calendar day)
    public func saveCheckin(_ checkin: PersistedCheckin) {
        let calendar = Calendar.current
        // Remove existing entry for same day
        checkins.removeAll { calendar.isDate($0.date, inSameDayAs: checkin.date) }
        checkins.append(checkin)
        // Keep last 365 days
        let cutoff = calendar.date(byAdding: .day, value: -365, to: Date())!
        checkins = checkins.filter { $0.date >= cutoff }
        // Sort descending
        checkins.sort { $0.date > $1.date }
        persistCheckins()
    }

    public func checkin(for date: Date) -> PersistedCheckin? {
        let calendar = Calendar.current
        return checkins.first { calendar.isDate($0.date, inSameDayAs: date) }
    }

    public func recentCheckins(days: Int = 30) -> [PersistedCheckin] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        return checkins.filter { $0.date >= cutoff }
    }

    // MARK: - Calendar Event CRUD

    public func addEvent(_ event: PersistedCalEvent) {
        calendarEvents.append(event)
        persistEvents()
    }

    public func deleteEvent(id: UUID) {
        calendarEvents.removeAll { $0.id == id }
        persistEvents()
    }

    public func updateEvent(_ event: PersistedCalEvent) {
        if let idx = calendarEvents.firstIndex(where: { $0.id == event.id }) {
            calendarEvents[idx] = event
            persistEvents()
        }
    }

    public func events(for date: Date) -> [PersistedCalEvent] {
        let calendar = Calendar.current
        return calendarEvents.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }

    public func events(in month: Int, year: Int) -> [PersistedCalEvent] {
        let calendar = Calendar.current
        return calendarEvents.filter {
            let comps = calendar.dateComponents([.year, .month], from: $0.date)
            return comps.year == year && comps.month == month
        }
    }

    // MARK: - Persistence Helpers

    private func persistCheckins() {
        do {
            let data = try encoder.encode(checkins)
            try data.write(to: Self.checkinsURL, options: .atomic)
        } catch {
            print("[CycleDataStore] Failed to save checkins: \(error)")
        }
    }

    private func loadCheckins() -> [PersistedCheckin] {
        guard FileManager.default.fileExists(atPath: Self.checkinsURL.path),
              let data = try? Data(contentsOf: Self.checkinsURL),
              let decoded = try? decoder.decode([PersistedCheckin].self, from: data)
        else { return [] }
        return decoded
    }

    private func persistEvents() {
        do {
            let data = try encoder.encode(calendarEvents)
            try data.write(to: Self.eventsURL, options: .atomic)
        } catch {
            print("[CycleDataStore] Failed to save events: \(error)")
        }
    }

    private func loadEvents() -> [PersistedCalEvent] {
        guard FileManager.default.fileExists(atPath: Self.eventsURL.path),
              let data = try? Data(contentsOf: Self.eventsURL),
              let decoded = try? decoder.decode([PersistedCalEvent].self, from: data)
        else { return [] }
        return decoded
    }

    // MARK: - Statistics

    /// Average HRV over the last N days (for baseline calculation fallback)
    public func averageHRV(days: Int = 30) -> Double {
        let recent = recentCheckins(days: days).filter { $0.hrv > 0 }
        guard !recent.isEmpty else { return 0 }
        return recent.map(\.hrv).reduce(0, +) / Double(recent.count)
    }

    /// Average sleep score over the last N days
    public func averageSleepScore(days: Int = 7) -> Double {
        let recent = recentCheckins(days: days).filter { $0.sleepScore > 0 }
        guard !recent.isEmpty else { return 0 }
        return recent.map(\.sleepScore).reduce(0, +) / Double(recent.count)
    }
}
