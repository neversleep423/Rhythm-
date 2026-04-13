// Shared/Connectivity/WatchConnectivityManager.swift
// Rhythm — 生理节律助理
// iOS-side WCSession manager: sends DailyState snapshot to Apple Watch
// and receives morning check-in data from Watch.

import Foundation
import WatchConnectivity
import Combine

// MARK: - Message Keys

public enum WCMessageKey {
    // iOS → Watch
    static let dailySnapshot    = "daily_snapshot"
    static let cycleDay         = "cycle_day"
    static let phase            = "phase"
    static let hrv              = "hrv"
    static let hrvBaseline      = "hrv_baseline"
    static let energyScore      = "energy_score"
    static let tempDelta        = "temp_delta"
    static let restingHR        = "resting_hr"
    static let sleepScore       = "sleep_score"
    static let watchSummary     = "watch_summary"
    static let isPro            = "is_pro"

    // Watch → iOS
    static let checkinPayload   = "checkin_payload"
    static let checkinSleep     = "checkin_sleep"
    static let checkinClarity   = "checkin_clarity"
    static let checkinMood      = "checkin_mood"
    static let checkinTimestamp = "checkin_timestamp"
    static let ultraMarker      = "ultra_marker"
    static let ultraTimestamp   = "ultra_marker_ts"
}

// MARK: - iOS WatchConnectivityManager

@MainActor
public final class WatchConnectivityManager: NSObject, ObservableObject {

    public static let shared = WatchConnectivityManager()

    @Published public private(set) var isReachable: Bool = false
    @Published public private(set) var lastCheckinFromWatch: WatchCheckinPayload?
    @Published public private(set) var lastUltraMarkerDate: Date?

    private var session: WCSession?

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        s.delegate = self
        s.activate()
        session = s
    }

    // MARK: - Send Daily Snapshot to Watch

    public func sendDailySnapshot(
        cycleDay: Int,
        phase: String,
        hrv: Double,
        hrvBaseline: Double,
        energyScore: Int,
        tempDelta: Double,
        wristTempDays: Int = 0,
        restingHR: Double,
        sleepScore: Double,
        watchSummary: String,
        isPro: Bool
    ) {
        guard let session, session.activationState == .activated else { return }

        let payload: [String: Any] = [
            WCMessageKey.cycleDay:      cycleDay,
            WCMessageKey.phase:         phase,
            WCMessageKey.hrv:           hrv,
            WCMessageKey.hrvBaseline:   hrvBaseline,
            WCMessageKey.energyScore:   energyScore,
            WCMessageKey.tempDelta:     tempDelta,
            "wristTempDays":            wristTempDays,
            WCMessageKey.restingHR:     restingHR,
            WCMessageKey.sleepScore:    sleepScore,
            WCMessageKey.watchSummary:  watchSummary,
            WCMessageKey.isPro:         isPro,
        ]

        if session.isReachable {
            // Immediate delivery when Watch app is in foreground
            session.sendMessage(
                [WCMessageKey.dailySnapshot: payload],
                replyHandler: nil,
                errorHandler: { error in
                    print("[WC] sendMessage error: \(error.localizedDescription)")
                    // Fallback to background transfer
                    Task { @MainActor in
                        self.transferUserInfo(payload: payload)
                    }
                }
            )
        } else {
            // Background delivery (queued until Watch app opens)
            transferUserInfo(payload: payload)
        }
    }

    private func transferUserInfo(payload: [String: Any]) {
        guard let session, session.activationState == .activated else { return }
        session.transferUserInfo([WCMessageKey.dailySnapshot: payload])
    }

    // MARK: - Update Reachability

    private func updateReachability() {
        isReachable = session?.isReachable ?? false
    }
}

// MARK: - WCSessionDelegate

extension WatchConnectivityManager: WCSessionDelegate {

    public nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            self.updateReachability()
        }
    }

    public nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.updateReachability()
        }
    }

    // Receive check-in from Watch
    public nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any]
    ) {
        Task { @MainActor in
            self.handleIncomingMessage(message)
        }
    }

    public nonisolated func session(
        _ session: WCSession,
        didReceiveUserInfo userInfo: [String: Any]
    ) {
        Task { @MainActor in
            self.handleIncomingMessage(userInfo)
        }
    }

    // Required on iOS only
    public nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    public nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    // MARK: - Handle Incoming Messages

    @MainActor
    private func handleIncomingMessage(_ message: [String: Any]) {
        // Morning check-in from Watch
        if let checkin = message[WCMessageKey.checkinPayload] as? [String: Any] {
            let sleep    = checkin[WCMessageKey.checkinSleep]    as? Double ?? 5
            let clarity  = checkin[WCMessageKey.checkinClarity]  as? Double ?? 5
            let mood     = checkin[WCMessageKey.checkinMood]     as? Double ?? 5
            let tsRaw    = checkin[WCMessageKey.checkinTimestamp] as? Double ?? Date().timeIntervalSince1970
            let ts       = Date(timeIntervalSince1970: tsRaw)
            lastCheckinFromWatch = WatchCheckinPayload(
                sleepScore: sleep,
                clarityScore: clarity,
                moodScore: mood,
                timestamp: ts
            )
        }
        // Ultra abnormal marker from Watch
        if let tsRaw = message[WCMessageKey.ultraTimestamp] as? Double {
            lastUltraMarkerDate = Date(timeIntervalSince1970: tsRaw)
        }
    }
}

// MARK: - Watch Checkin Payload

public struct WatchCheckinPayload {
    public let sleepScore: Double
    public let clarityScore: Double
    public let moodScore: Double
    public let timestamp: Date
}
