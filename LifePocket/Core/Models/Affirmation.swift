//
//  Affirmation.swift
//  LifePocket
//

import Foundation
import SwiftData

@Model
final class Affirmation {
    var text: String
    var sortOrder: Int = 0
    var createdAt: Date

    init(text: String) {
        self.text = text
        self.createdAt = Date()
    }
}

enum AffirmationLibrary {
    static let builtIn = [
        "Small steps every day add up to big change.",
        "I am allowed to grow at my own pace.",
        "I can do hard things, one step at a time.",
        "Progress matters more than perfection.",
        "I trust myself to figure things out.",
        "Today is a fresh start.",
        "I choose calm over worry.",
        "My effort today is building my future.",
        "I am proud of how far I've come.",
        "Rest is part of the work.",
        "I learn something from every mistake.",
        "I am enough, just as I am.",
        "I focus on what I can control.",
        "Good things are on their way to me.",
        "I keep the promises I make to myself.",
        "I deserve the kindness I give to others.",
        "Every day I get a little stronger.",
        "I am open to new possibilities.",
        "My voice and ideas matter.",
        "I breathe in calm and breathe out tension.",
        "Showing up is already a win.",
        "I have overcome challenges before, and I can again.",
        "I make room for joy today.",
        "Consistency beats intensity.",
        "I am becoming the person I want to be.",
        "It's okay to ask for help.",
        "I notice the good in ordinary moments.",
        "My potential is bigger than my doubts.",
        "I give my best and let go of the rest.",
        "I am grateful for this day.",
    ]

    /// The same affirmation all day, moving to the next one each day.
    static func pick(from pool: [String], on date: Date = Date(), offset: Int = 0, calendar: Calendar = .current) -> String {
        let pool = pool.isEmpty ? builtIn : pool
        let start = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let day = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
        let index = ((day + offset) % pool.count + pool.count) % pool.count
        return pool[index]
    }
}
