//
//  PreferencesStore.swift
//  LifePocket
//

import Foundation

enum PreferencesStore {
    private enum Key {
        static let workMinutes = "lp.focus.workMinutes"
        static let shortBreakMinutes = "lp.focus.shortBreakMinutes"
        static let longBreakMinutes = "lp.focus.longBreakMinutes"
        static let sessionsUntilLongBreak = "lp.focus.sessionsUntilLongBreak"
        static let currencyCode = "lp.finance.currencyCode"
        static let hapticsEnabled = "lp.general.hapticsEnabled"
    }

    static let defaultCurrencyCode = Locale.current.currency?.identifier ?? "USD"

    static var supportedCurrencyCodes: [String] { LPCurrencyCatalog.supportedCurrencyCodes }

    static let maxBreakMinutes = 60

    static func loadFocusSettings() -> PomodoroEngine.Settings {
        let defaults = UserDefaults.standard
        var settings = PomodoroEngine.Settings()
        if defaults.object(forKey: Key.workMinutes) != nil {
            settings.workMinutes = defaults.integer(forKey: Key.workMinutes)
        }
        if defaults.object(forKey: Key.shortBreakMinutes) != nil {
            settings.shortBreakMinutes = min(maxBreakMinutes, max(1, defaults.integer(forKey: Key.shortBreakMinutes)))
        }
        if defaults.object(forKey: Key.longBreakMinutes) != nil {
            settings.longBreakMinutes = min(maxBreakMinutes, max(1, defaults.integer(forKey: Key.longBreakMinutes)))
        }
        if defaults.object(forKey: Key.sessionsUntilLongBreak) != nil {
            settings.sessionsUntilLongBreak = defaults.integer(forKey: Key.sessionsUntilLongBreak)
        }
        return settings
    }

    static func saveFocusSettings(_ settings: PomodoroEngine.Settings) {
        let defaults = UserDefaults.standard
        defaults.set(settings.workMinutes, forKey: Key.workMinutes)
        defaults.set(settings.shortBreakMinutes, forKey: Key.shortBreakMinutes)
        defaults.set(settings.longBreakMinutes, forKey: Key.longBreakMinutes)
        defaults.set(settings.sessionsUntilLongBreak, forKey: Key.sessionsUntilLongBreak)
    }

    static var currencyCode: String {
        get { UserDefaults.standard.string(forKey: Key.currencyCode) ?? defaultCurrencyCode }
        set { UserDefaults.standard.set(newValue, forKey: Key.currencyCode) }
    }

    static var hapticsEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: Key.hapticsEnabled) == nil { return true }
            return UserDefaults.standard.bool(forKey: Key.hapticsEnabled)
        }
        set { UserDefaults.standard.set(newValue, forKey: Key.hapticsEnabled) }
    }

    static func applyFocusSettings(to engine: PomodoroEngine) {
        let settings = loadFocusSettings()
        engine.configure(from: settings)
    }

    static func persistFocusSettings(from engine: PomodoroEngine) {
        saveFocusSettings(engine.settings)
        engine.configure(from: engine.settings)
    }
}