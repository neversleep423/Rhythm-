// Shared/Models/CycleModels.swift
// Rhythm — 生理节律助理
// Shared between iOS and watchOS targets

import Foundation

// MARK: - Phase Type
public enum PhaseType: String, Codable, CaseIterable {
    case menstrual   = "menstrual"
    case follicular  = "follicular"
    case ovulatory   = "ovulatory"
    case luteal      = "luteal"

    public var localizedName: String {
        NSLocalizedString("phase.\(rawValue)", comment: "")
    }

    public var colorHex: String {
        switch self {
        case .menstrual:  return "#E07050"
        case .follicular: return "#50A0C8"
        case .ovulatory:  return "#C8A96E"
        case .luteal:     return "#9070C0"
        }
    }
}

// MARK: - Cycle Day Data
public struct CycleDayData: Equatable {
    public let cycleDay: Int
    public let phase: PhaseType
    public let score: Int
    public let phaseLabel: String

    public init(cycleDay: Int, phase: PhaseType, score: Int, phaseLabel: String) {
        self.cycleDay = cycleDay
        self.phase = phase
        self.score = score
        self.phaseLabel = phaseLabel
    }
}

// MARK: - Cycle Configuration
public struct CycleConfig: Codable, Equatable {
    public var cycleLength: Int
    public var menstrualDays: Int
    public var follicularDays: Int
    public var ovulatoryDays: Int
    public var cycleStartDate: Date
    public var dataSource: DataSource
    public var hrvEnabled: Bool
    public var tempEnabled: Bool

    public enum DataSource: String, Codable, CaseIterable {
        case appleHealth    = "apple_health"
        case healthConnect  = "health_connect"
        case manual         = "manual"

        public var localizedName: String {
            NSLocalizedString("datasource.\(rawValue)", comment: "")
        }
    }

    public static let standard = CycleConfig(
        cycleLength: 28,
        menstrualDays: 5,
        follicularDays: 8,
        ovulatoryDays: 3,
        cycleStartDate: Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 1))!,
        dataSource: .appleHealth,
        hrvEnabled: true,
        tempEnabled: true
    )

    public static let short = CycleConfig(
        cycleLength: 24,
        menstrualDays: 4,
        follicularDays: 6,
        ovulatoryDays: 2,
        cycleStartDate: Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 1))!,
        dataSource: .appleHealth,
        hrvEnabled: true,
        tempEnabled: true
    )

    public static let long = CycleConfig(
        cycleLength: 35,
        menstrualDays: 6,
        follicularDays: 10,
        ovulatoryDays: 3,
        cycleStartDate: Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 1))!,
        dataSource: .appleHealth,
        hrvEnabled: true,
        tempEnabled: true
    )
}

// MARK: - Biometrics
public struct Biometrics: Equatable {
    public var hrv: Double          // ms
    public var hrvBaseline: Double  // ms
    public var tempDelta: Double    // °C deviation
    public var restingHR: Double    // bpm
    public var sleepScore: Double   // 0-100

    public var hrvDelta: Double { hrv - hrvBaseline }
    public var hrvDropPercent: Double { hrvBaseline > 0 ? (hrvBaseline - hrv) / hrvBaseline : 0 }

    public static let `default` = Biometrics(
        hrv: 68, hrvBaseline: 68, tempDelta: 0, restingHR: 62, sleepScore: 75
    )
}

// MARK: - User Profile
public enum WorkType: String, Codable, CaseIterable {
    case executive, lawyer, consultant, investor, entrepreneur
    case creative, medical, tech, sales, other

    public var localizedName: String {
        NSLocalizedString("worktype.\(rawValue)", comment: "")
    }
}

public enum ExerciseFrequency: String, Codable, CaseIterable {
    case rarely, light, moderate, frequent

    public var localizedName: String {
        NSLocalizedString("exercise.frequency.\(rawValue)", comment: "")
    }
}

public struct UserProfile: Codable, Equatable {
    public var workType: WorkType
    public var exerciseFrequency: ExerciseFrequency
    public var isOnboarded: Bool

    public static let `default` = UserProfile(
        workType: .executive,
        exerciseFrequency: .moderate,
        isOnboarded: false
    )
}

// MARK: - Subscription
public enum SubscriptionPlan: String, Codable {
    case free, monthly, annual

    public var isPro: Bool { self != .free }
}

// MARK: - Calendar Event
public struct CalEvent: Identifiable, Codable, Equatable {
    public let id: UUID
    public var year: Int
    public var month: Int
    public var day: Int
    public var title: String
    public var eventType: EventType

    public init(id: UUID = UUID(), year: Int, month: Int, day: Int, title: String, eventType: EventType) {
        self.id = id
        self.year = year
        self.month = month
        self.day = day
        self.title = title
        self.eventType = eventType
    }
}

public enum EventType: String, Codable, CaseIterable {
    case negotiation, presentation, meeting, focus, rest

    public var localizedName: String {
        NSLocalizedString("eventtype.\(rawValue)", comment: "")
    }

    public var colorHex: String {
        switch self {
        case .negotiation:  return "#C8A96E"
        case .presentation: return "#50A0C8"
        case .meeting:      return "#9070C0"
        case .focus:        return "#50C890"
        case .rest:         return "#E07050"
        }
    }
}

// MARK: - Recommendation Output
public struct DailyRecommendation {
    public let phase: PhaseType
    public let phaseLabel: String
    public let cycleDay: Int
    public let energyScore: Int
    public let watchSummary: String
    public let actions: [ActionItem]
    public let cognitiveScores: CognitiveScores
    public let movementRec: MovementRecommendation
    public let nutritionRec: NutritionRecommendation
    public let quietRisk: QuietRisk
}

public struct ActionItem {
    public let time: String
    public let action: String
    public let priority: Priority

    public enum Priority: String {
        case high = "high"
        case medium = "medium"
        case low = "low"

        public var localizedName: String {
            NSLocalizedString("priority.\(rawValue)", comment: "")
        }
    }
}

public struct CognitiveScores {
    public let verbal: Int
    public let decision: Int
    public let creativity: Int
    public let focus: Int
    public let emotional: Int

    public var overall: Int {
        (verbal + decision + creativity + focus + emotional) / 5
    }
}

public struct MovementRecommendation {
    public let primary: String
    public let alternatives: [String]
    public let intensity: Int      // 1-5
    public let durationMin: Int
    public let note: String
}

public struct NutritionRecommendation {
    public let metabolicNote: String
    public let keyNutrients: [String]
    public let seedSyncing: String
    public let avoidList: [String]
}

public enum QuietRisk: String {
    case low, medium, high

    public var localizedName: String {
        NSLocalizedString("quiet.risk.\(rawValue)", comment: "")
    }
}

// MARK: - Symptom
public enum SymptomKey: String, Codable, CaseIterable {
    case brainFog, fatigue, anxiety, focused, energized, moodGood

    public var isPositive: Bool {
        switch self {
        case .focused, .energized, .moodGood: return true
        default: return false
        }
    }

    public var localizedName: String {
        NSLocalizedString("symptom.\(rawValue)", comment: "")
    }

    public var icon: String {
        switch self {
        case .brainFog:   return "🌫"
        case .fatigue:    return "😴"
        case .anxiety:    return "💫"
        case .focused:    return "🎯"
        case .energized:  return "⚡"
        case .moodGood:   return "✨"
        }
    }
}
