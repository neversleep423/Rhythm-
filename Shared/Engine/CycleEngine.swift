// Shared/Engine/CycleEngine.swift
// Rhythm — 生理节律助理

import Foundation

public struct CycleEngine {

    // MARK: - Compute cycle day data for a given date
    public static func cycleDayData(for date: Date, config: CycleConfig) -> CycleDayData {
        let calendar = Calendar.current
        let startComponents = calendar.dateComponents([.year, .month, .day], from: config.cycleStartDate)
        let dateComponents  = calendar.dateComponents([.year, .month, .day], from: date)

        guard let start = calendar.date(from: startComponents),
              let target = calendar.date(from: dateComponents) else {
            return CycleDayData(cycleDay: 1, phase: .menstrual, score: 50, phaseLabel: PhaseType.menstrual.localizedName)
        }

        let diff = calendar.dateComponents([.day], from: start, to: target).day ?? 0
        let cycleLength = config.cycleLength
        let rawDay = diff % cycleLength
        let cycleDay = ((rawDay % cycleLength) + cycleLength) % cycleLength + 1

        let menstrualEnd  = config.menstrualDays
        let follicularEnd = menstrualEnd + config.follicularDays
        let ovulatoryEnd  = follicularEnd + config.ovulatoryDays

        let phase: PhaseType
        let score: Int
        let label: String

        if cycleDay <= menstrualEnd {
            phase = .menstrual
            label = PhaseType.menstrual.localizedName
            score = Int(30 + Double(cycleDay) / Double(menstrualEnd) * 20)
        } else if cycleDay <= follicularEnd {
            phase = .follicular
            label = PhaseType.follicular.localizedName
            let progress = Double(cycleDay - menstrualEnd) / Double(config.follicularDays)
            score = Int(55 + progress * 35)
        } else if cycleDay <= ovulatoryEnd {
            phase = .ovulatory
            label = PhaseType.ovulatory.localizedName
            let mid = (follicularEnd + ovulatoryEnd) / 2
            score = cycleDay == mid ? 97 : 93
        } else {
            phase = .luteal
            let lutealLength = cycleLength - ovulatoryEnd
            let daysIntoLuteal = cycleDay - ovulatoryEnd
            let rawScore = max(38.0, 86.0 - Double(daysIntoLuteal) / Double(lutealLength) * 50.0)
            score = Int(rawScore)
            label = daysIntoLuteal >= Int(Double(lutealLength) * 0.7)
                ? NSLocalizedString("phase.premenstrual", comment: "")
                : PhaseType.luteal.localizedName
        }

        return CycleDayData(cycleDay: cycleDay, phase: phase, score: score, phaseLabel: label)
    }

    // MARK: - Best windows for event type in a month
    public static func bestWindows(year: Int, month: Int, eventType: EventType, config: CycleConfig) -> [(day: Int, score: Int, data: CycleDayData)] {
        let calendar = Calendar.current
        guard let range = calendar.range(of: .day, in: .month, for: calendar.date(from: DateComponents(year: year, month: month + 1))!) else { return [] }

        var scored: [(day: Int, score: Int, data: CycleDayData)] = []
        for day in range {
            guard let date = calendar.date(from: DateComponents(year: year, month: month + 1, day: day)) else { continue }
            let data = cycleDayData(for: date, config: config)
            var adjusted = data.score
            switch eventType {
            case .negotiation, .presentation:
                if data.phase == .ovulatory  { adjusted += 10 }
                if data.phase == .luteal && data.score < 60 { adjusted -= 20 }
                if data.phase == .menstrual  { adjusted -= 15 }
            case .focus:
                if data.phase == .follicular { adjusted += 5 }
                if data.phase == .luteal && data.score >= 70 { adjusted += 5 }
            case .rest:
                adjusted = 100 - data.score
            case .meeting:
                break
            }
            scored.append((day: day, score: min(100, max(0, adjusted)), data: data))
        }
        return scored.sorted { $0.score > $1.score }.prefix(3).sorted { $0.day < $1.day }
    }

    // MARK: - Moon phase illumination (0=new, 1=full)
    public static func moonIllumination(cycleDay: Int, cycleLength: Int) -> Double {
        let progress = Double(cycleDay - 1) / Double(cycleLength)
        return (1 - cos(progress * 2 * .pi)) / 2
    }
}
