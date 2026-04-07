// LocalizationManager.swift
// Rhythm Bio-Assistant — Shared
// Supports: zh-Hans, zh-Hant, en, ja, fr, es

import Foundation
import SwiftUI

// MARK: - Supported Languages

enum AppLanguage: String, CaseIterable, Identifiable {
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case en     = "en"
    case ja     = "ja"
    case fr     = "fr"
    case es     = "es"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .en:     return "English"
        case .ja:     return "日本語"
        case .fr:     return "Français"
        case .es:     return "Español"
        }
    }

    /// Map to Bundle's lprojName
    var lprojName: String { rawValue }
}

// MARK: - LocalizationManager

final class LocalizationManager: ObservableObject {

    static let shared = LocalizationManager()

    @Published private(set) var currentLanguage: AppLanguage = .en

    private var bundle: Bundle = .main
    private let storageKey = "rhythm_app_language"

    private init() {
        currentLanguage = detectLanguage()
        bundle = makeBundle(for: currentLanguage)
    }

    // MARK: - Public API

    func string(_ key: String) -> String {
        bundle.localizedString(forKey: key, value: key, table: "Localizable")
    }

    /// Convenience overload for keys with a single integer argument (e.g. "general.cycle_day")
    func string(_ key: String, _ arg: Int) -> String {
        let template = string(key)
        return String(format: template, arg)
    }

    func setLanguage(_ language: AppLanguage) {
        guard language != currentLanguage else { return }
        currentLanguage = language
        bundle = makeBundle(for: language)
        UserDefaults.standard.set(language.rawValue, forKey: storageKey)
        objectWillChange.send()
    }

    // MARK: - Private Helpers

    private func detectLanguage() -> AppLanguage {
        // 1. User override stored in UserDefaults
        if let saved = UserDefaults.standard.string(forKey: storageKey),
           let lang = AppLanguage(rawValue: saved) {
            return lang
        }
        // 2. Match system preferred languages
        for preferred in Locale.preferredLanguages {
            let lower = preferred.lowercased()
            if lower.hasPrefix("zh-hant") || lower.hasPrefix("zh-tw") || lower.hasPrefix("zh-hk") {
                return .zhHant
            }
            if lower.hasPrefix("zh") {
                return .zhHans
            }
            if lower.hasPrefix("ja") { return .ja }
            if lower.hasPrefix("fr") { return .fr }
            if lower.hasPrefix("es") { return .es }
            if lower.hasPrefix("en") { return .en }
        }
        return .en
    }

    private func makeBundle(for language: AppLanguage) -> Bundle {
        guard let path = Bundle.main.path(forResource: language.lprojName, ofType: "lproj"),
              let b = Bundle(path: path) else {
            // Fallback to English
            if language != .en,
               let fallbackPath = Bundle.main.path(forResource: "en", ofType: "lproj"),
               let fb = Bundle(path: fallbackPath) {
                return fb
            }
            return .main
        }
        return b
    }
}
