//
//  JournalEntry.swift
//  LifePocket
//

import Foundation
import SwiftData

enum JournalMood: Int, CaseIterable, Identifiable {
    case awful = 1
    case low
    case okay
    case good
    case great

    var id: Int { rawValue }

    var emoji: String {
        switch self {
        case .awful: "😞"
        case .low: "😕"
        case .okay: "😐"
        case .good: "🙂"
        case .great: "😄"
        }
    }

    var label: String {
        switch self {
        case .awful: "Awful"
        case .low: "Low"
        case .okay: "Okay"
        case .good: "Good"
        case .great: "Great"
        }
    }
}

@Model
final class JournalEntry {
    var title: String
    var body: String
    var date: Date
    var moodRaw: Int
    var createdAt: Date

    var mood: JournalMood? {
        get { JournalMood(rawValue: moodRaw) }
        set { moodRaw = newValue?.rawValue ?? 0 }
    }

    init(title: String = "", body: String = "", date: Date = Date(), mood: JournalMood? = nil) {
        self.title = title
        self.body = body
        self.date = date
        self.moodRaw = mood?.rawValue ?? 0
        self.createdAt = Date()
    }
}
