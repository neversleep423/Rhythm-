// Shared/Health/HealthKitManager.swift
// Rhythm — 生理节律助理
// Handles HealthKit authorization and data queries for HRV, wrist temperature,
// resting heart rate, and sleep analysis.
// Shared between iOS and watchOS targets.

import Foundation
import HealthKit
import Combine

// MARK: - HealthKit Read Types

private let readTypes: Set<HKObjectType> = {
    var types: Set<HKObjectType> = [
        HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
        HKObjectType.quantityType(forIdentifier: .restingHeartRate)!,
        HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!,
    ]
    // Apple Watch Series 8+ / Ultra: wrist temperature
    if #available(iOS 16.0, watchOS 9.0, *) {
        if let tempType = HKObjectType.quantityType(forIdentifier: .appleSleepingWristTemperature) {
            types.insert(tempType)
        }
    }
    return types
}()

// MARK: - HealthKit Manager

@MainActor
public final class HealthKitManager: ObservableObject {

    public static let shared = HealthKitManager()

    private let store = HKHealthStore()

    @Published public private(set) var isAuthorized: Bool = false
    @Published public private(set) var latestHRV: Double = 0          // ms (SDNN)
    @Published public private(set) var hrvBaseline: Double = 0        // 30-day average
    @Published public private(set) var latestRestingHR: Double = 0    // bpm
    @Published public private(set) var latestTempDelta: Double = 0    // °C deviation
    @Published public private(set) var wristTempDaysAvailable: Int = 0  // 近 7 天有效腕温天数（< 7 则显示校准中）
    @Published public private(set) var latestSleepScore: Double = 0   // 0–100
    @Published public private(set) var lastFetchDate: Date?
    @Published public private(set) var fetchError: String?

    private init() {}

    // MARK: - Authorization

    public func requestAuthorization() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else {
            fetchError = "HealthKit is not available on this device."
            return false
        }
        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
            isAuthorized = true
            return true
        } catch {
            fetchError = error.localizedDescription
            isAuthorized = false
            return false
        }
    }

    // MARK: - Fetch All Metrics

    public func fetchAllMetrics() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        async let hrv       = fetchLatestHRV()
        async let baseline  = fetchHRVBaseline()
        async let hr        = fetchLatestRestingHR()
        async let temp      = fetchLatestTempDeltaWithDays()
        async let sleep     = fetchLatestSleepScore()

        let (h, b, r, t, s) = await (hrv, baseline, hr, temp, sleep)
        latestHRV              = h
        hrvBaseline            = b
        latestRestingHR        = r
        latestTempDelta        = t.delta
        wristTempDaysAvailable = t.days
        latestSleepScore       = s
        lastFetchDate          = Date()
    }

    // MARK: - HRV (SDNN, last 24 h)

    private func fetchLatestHRV() async -> Double {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return 0 }
        let anchor = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: anchor, end: Date(), options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                if let sample = samples?.first as? HKQuantitySample {
                    let ms = sample.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
                    continuation.resume(returning: ms)
                } else {
                    continuation.resume(returning: 0)
                }
            }
            store.execute(query)
        }
    }

    // MARK: - HRV Baseline (30-day average)

    private func fetchHRVBaseline() async -> Double {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return 0 }
        let end   = Date()
        let start = Calendar.current.date(byAdding: .day, value: -30, to: end)!
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .discreteAverage
            ) { _, stats, _ in
                let avg = stats?.averageQuantity()?.doubleValue(for: HKUnit.secondUnit(with: .milli)) ?? 0
                continuation.resume(returning: avg)
            }
            store.execute(query)
        }
    }

    // MARK: - Resting Heart Rate (last 24 h)

    private func fetchLatestRestingHR() async -> Double {
        guard let type = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return 0 }
        let anchor = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: anchor, end: Date(), options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                if let sample = samples?.first as? HKQuantitySample {
                    let bpm = sample.quantity.doubleValue(for: HKUnit(from: "count/min"))
                    continuation.resume(returning: bpm)
                } else {
                    continuation.resume(returning: 0)
                }
            }
            store.execute(query)
        }
    }

    // MARK: - Wrist Temperature Delta (Apple Watch Series 8+ / Ultra)

    /// 返回 (delta, 有效天数) 元组。
    /// 天数 < 7 时表示数据不足，应在 UI 上显示“校准中”提示。
    private func fetchLatestTempDeltaWithDays() async -> (delta: Double, days: Int) {
        guard #available(iOS 16.0, watchOS 9.0, *),
              let type = HKQuantityType.quantityType(forIdentifier: .appleSleepingWristTemperature) else {
            return (0, 0)
        }
        let end   = Date()
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end)!
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: 7, sortDescriptors: [sort]) { _, samples, _ in
                guard let samples = samples as? [HKQuantitySample], !samples.isEmpty else {
                    continuation.resume(returning: (0, 0))
                    return
                }
                let unit   = HKUnit.degreeCelsius()
                let values = samples.map { $0.quantity.doubleValue(for: unit) }
                let latest  = values[0]
                let average = values.reduce(0, +) / Double(values.count)
                // 只有满 7 天时 delta 才有意义；天数不足时返回 (0, count) 供 UI 判断
                let delta = values.count >= 7 ? (latest - average) : 0
                continuation.resume(returning: (delta, values.count))
            }
            store.execute(query)
        }
    }

    // MARK: - Sleep Score (last night)

    private func fetchLatestSleepScore() async -> Double {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return 0 }
        let end   = Date()
        let start = Calendar.current.date(byAdding: .day, value: -1, to: end)!
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKCategorySample] else {
                    continuation.resume(returning: 0)
                    return
                }
                // Sum asleep minutes (inBed excluded)
                var asleepSeconds: Double = 0
                for s in samples {
                    let isAsleep: Bool
                    if #available(iOS 16.0, watchOS 9.0, *) {
                        isAsleep = s.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue
                            || s.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue
                            || s.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue
                    } else {
                        isAsleep = s.value == HKCategoryValueSleepAnalysis.asleep.rawValue
                    }
                    if isAsleep {
                        asleepSeconds += s.endDate.timeIntervalSince(s.startDate)
                    }
                }
                let hours = asleepSeconds / 3600.0
                // Score: 0h→0, 6h→70, 8h→100, 9h→95 (diminishing returns)
                let score: Double
                switch hours {
                case ..<4:   score = hours / 4.0 * 40
                case 4..<6:  score = 40 + (hours - 4) / 2.0 * 30
                case 6..<8:  score = 70 + (hours - 6) / 2.0 * 30
                case 8..<9:  score = 100
                default:     score = max(80, 100 - (hours - 9) * 5)
                }
                continuation.resume(returning: min(100, max(0, score)))
            }
            store.execute(query)
        }
    }

    // MARK: - Build Biometrics Snapshot

    public func buildBiometrics() -> Biometrics {
        Biometrics(
            hrv:          latestHRV > 0 ? latestHRV : 55,
            hrvBaseline:  hrvBaseline > 0 ? hrvBaseline : 60,
            tempDelta:    latestTempDelta,
            restingHR:    latestRestingHR > 0 ? latestRestingHR : 62,
            sleepScore:   latestSleepScore > 0 ? latestSleepScore : 75
        )
    }
}
