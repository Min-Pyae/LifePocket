//
//  FocusActivityAttributes.swift
//  LifePocket
//

import ActivityKit
import Foundation

/// Shared between the app and the widget extension that draws the Live Activity.
nonisolated struct FocusActivityAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable, Sendable {
        var phase: String
        var startDate: Date
        var endDate: Date
        /// Seconds left while paused; `nil` while running.
        var pausedRemaining: Int?

        var isPaused: Bool { pausedRemaining != nil }
        var interval: ClosedRange<Date> { startDate...max(startDate, endDate) }
    }

    static let deepLink = URL(string: "lifepocket://focus")!
    static let meditationDeepLink = URL(string: "lifepocket://meditation")!
    static let meditationPhase = "meditation"

    static func deepLink(for phase: String) -> URL {
        phase == meditationPhase ? meditationDeepLink : deepLink
    }
}
