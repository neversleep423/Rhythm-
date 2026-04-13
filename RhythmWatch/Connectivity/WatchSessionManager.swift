// RhythmWatch/Connectivity/WatchSessionManager.swift
// Rhythm — 生理节律助理
// watchOS-side WCSession manager: receives DailyState from iPhone,
// sends morning check-in and Ultra marker back to iPhone.

import Foundation
import WatchConnectivity
import Combine

// MARK: - Watch Live State (received from iPhone)

@MainActor
public final class WatchLiveState: ObservableObject {

    public static let shared = WatchLiveState()

    // Received from iPhone
    @Published public var cycleDay: Int      = 0
    @Published public var phase: String      = "follicular"
    @Published public var hrv: Double        = 0
    @Published public var hrvBaseline: Double = 0
    @Published public var energyScore: Int   = 0
    @Published public var tempDelta: Double  = 0
    @Published public var wristTempDaysAvailable: Int = 0  // < 7 则显示校准中
    @Published public var restingHR: Double  = 0
    @Published public var sleepScore: Double = 0
    @Published public var watchSummary: String = ""
    @Published public var isPro: Bool        = false
    @Published public var lastSyncDate: Date?

    /// Whether we have received at least one real snapshot from iPhone
    public var hasRealData: Bool { cycleDay > 0 }

    private init() {
        loadCached()
    }

    // MARK: - Apply Snapshot

    func applySnapshot(_ payload: [String: Any]) {
        cycleDay      = payload[WCMessageKey.cycleDay]      as? Int    ?? cycleDay
        phase         = payload[WCMessageKey.phase]         as? String ?? phase
        hrv           = payload[WCMessageKey.hrv]           as? Double ?? hrv
        hrvBaseline   = payload[WCMessageKey.hrvBaseline]   as? Double ?? hrvBaseline
        energyScore   = payload[WCMessageKey.energyScore]   as? Int    ?? energyScore
        tempDelta              = payload[WCMessageKey.tempDelta]     as? Double ?? tempDelta
        wristTempDaysAvailable = payload["wristTempDays"]              as? Int    ?? wristTempDaysAvailable
        restingHR              = payload[WCMessageKey.restingHR]     as? Double ?? restingHR
        sleepScore    = payload[WCMessageKey.sleepScore]    as? Double ?? sleepScore
        watchSummary  = payload[WCMessageKey.watchSummary]  as? String ?? watchSummary
        isPro         = payload[WCMessageKey.isPro]         as? Bool   ?? isPro
        lastSyncDate  = Date()
        saveCache()
    }

    // MARK: - Persistence (UserDefaults cache for Watch)

    private let cacheKey = "rhythm_watch_snapshot_v1"

    private func saveCache() {
        let dict: [String: Any] = [
            "cycleDay":     cycleDay,
            "phase":        phase,
            "hrv":          hrv,
            "hrvBaseline":  hrvBaseline,
            "energyScore":  energyScore,
            "tempDelta":    tempDelta,
            "wristTempDays": wristTempDaysAvailable,
            "restingHR":    restingHR,
            "sleepScore":   sleepScore,
            "watchSummary": watchSummary,
            "isPro":        isPro,
            "lastSyncDate": lastSyncDate?.timeIntervalSince1970 ?? 0,
        ]
        UserDefaults.standard.set(dict, forKey: cacheKey)
    }

    private func loadCached() {
        guard let dict = UserDefaults.standard.dictionary(forKey: cacheKey) else { return }
        cycleDay      = dict["cycleDay"]     as? Int    ?? 0
        phase         = dict["phase"]        as? String ?? "follicular"
        hrv           = dict["hrv"]          as? Double ?? 0
        hrvBaseline   = dict["hrvBaseline"]  as? Double ?? 0
        energyScore   = dict["energyScore"]  as? Int    ?? 0
        tempDelta              = dict["tempDelta"]    as? Double ?? 0
        wristTempDaysAvailable = dict["wristTempDays"] as? Int    ?? 0
        restingHR              = dict["restingHR"]    as? Double ?? 0
        sleepScore    = dict["sleepScore"]   as? Double ?? 0
        watchSummary  = dict["watchSummary"] as? String ?? ""
        isPro         = dict["isPro"]        as? Bool   ?? false
        if let ts = dict["lastSyncDate"] as? Double, ts > 0 {
            lastSyncDate = Date(timeIntervalSince1970: ts)
        }
    }
}

// MARK: - Watch Session Manager

@MainActor
public final class WatchSessionManager: NSObject, ObservableObject {

    public static let shared = WatchSessionManager()

    @Published public private(set) var isReachable: Bool = false

    private var session: WCSession?

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        s.delegate = self
        s.activate()
        session = s
    }

    // MARK: - Send Check-in to iPhone

    public func sendCheckin(sleep: Double, clarity: Double, mood: Double) {
        guard let session, session.activationState == .activated else { return }

        let payload: [String: Any] = [
            WCMessageKey.checkinPayload: [
                WCMessageKey.checkinSleep:     sleep,
                WCMessageKey.checkinClarity:   clarity,
                WCMessageKey.checkinMood:      mood,
                WCMessageKey.checkinTimestamp: Date().timeIntervalSince1970,
            ]
        ]

        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: { _ in
                session.transferUserInfo(payload)
            })
        } else {
            session.transferUserInfo(payload)
        }
    }

    // MARK: - Send Ultra Marker to iPhone

    public func sendUltraMarker() {
        guard let session, session.activationState == .activated else { return }

        let payload: [String: Any] = [
            WCMessageKey.ultraTimestamp: Date().timeIntervalSince1970
        ]

        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: { _ in
                session.transferUserInfo(payload)
            })
        } else {
            session.transferUserInfo(payload)
        }
    }
}

// MARK: - WCSessionDelegate (watchOS)

extension WatchSessionManager: WCSessionDelegate {

    public nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            self.isReachable = session.isReachable
        }
    }

    public nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isReachable = session.isReachable
        }
    }

    // Receive daily snapshot from iPhone (foreground)
    public nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any]
    ) {
        Task { @MainActor in
            if let snapshot = message[WCMessageKey.dailySnapshot] as? [String: Any] {
                WatchLiveState.shared.applySnapshot(snapshot)
            }
        }
    }

    // Receive daily snapshot from iPhone (background / queued)
    public nonisolated func session(
        _ session: WCSession,
        didReceiveUserInfo userInfo: [String: Any]
    ) {
        Task { @MainActor in
            if let snapshot = userInfo[WCMessageKey.dailySnapshot] as? [String: Any] {
                WatchLiveState.shared.applySnapshot(snapshot)
            }
        }
    }
}
