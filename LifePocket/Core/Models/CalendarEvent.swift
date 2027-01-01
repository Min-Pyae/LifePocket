//
//  CalendarEvent.swift
//  LifePocket
//

import Foundation
import SwiftData

enum CalendarEventKind: String, CaseIterable, Identifiable {
    case meeting
    case personal
    case deadline
    case reminder
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .meeting: "Meeting"
        case .personal: "Personal"
        case .deadline: "Deadline"
        case .reminder: "Reminder"
        case .other: "Event"
        }
    }

    var symbol: String {
        switch self {
        case .meeting: "person.2.fill"
        case .personal: "heart.fill"
        case .deadline: "flag.fill"
        case .reminder: "bell.fill"
        case .other: "calendar"
        }
    }
}

@Model
final class CalendarEvent {
    var title: String
    var notes: String
    var location: String
    var startAt: Date
    var endAt: Date
    var isAllDay: Bool
    var kindRaw: String
    var colorName: String
    var createdAt: Date

    var kind: CalendarEventKind {
        get { CalendarEventKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }

    init(
        title: String,
        notes: String = "",
        location: String = "",
        startAt: Date,
        endAt: Date? = nil,
        isAllDay: Bool = false,
        kind: CalendarEventKind = .other,
        colorName: String = "teal"
    ) {
        self.title = title
        self.notes = notes
        self.location = location
        self.startAt = startAt
        self.endAt = endAt ?? startAt.addingTimeInterval(60 * 60)
        self.isAllDay = isAllDay
        self.kindRaw = kind.rawValue
        self.colorName = colorName
        self.createdAt = Date()
    }

    func occurs(on day: Date, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: day)
        guard let next = calendar.date(byAdding: .day, value: 1, to: start) else { return false }
        if isAllDay {
            return calendar.isDate(startAt, inSameDayAs: day)
        }
        return startAt < next && endAt > start
    }

    var timeLabel: String {
        if isAllDay { return "All day" }
        return startAt.formatted(date: .omitted, time: .shortened)
    }

    static func on(
        _ day: Date,
        from events: [CalendarEvent],
        calendar: Calendar = .current
    ) -> [CalendarEvent] {
        events
            .filter { $0.occurs(on: day, calendar: calendar) }
            .sorted {
                if $0.isAllDay != $1.isAllDay { return $0.isAllDay && !$1.isAllDay }
                return $0.startAt < $1.startAt
            }
    }

    static func suggestedStart(on day: Date, now: Date = Date(), calendar: Calendar = .current) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        if calendar.isDate(day, inSameDayAs: now) {
            components.hour = min(calendar.component(.hour, from: now) + 1, 23)
        } else {
            components.hour = 9
        }
        components.minute = 0
        return calendar.date(from: components) ?? day
    }
}

enum CalendarMonthLayout {
    static func startOfMonth(for date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date))
            ?? calendar.startOfDay(for: date)
    }

    static func weekdaySymbols(calendar: Calendar = .current) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let shift = calendar.firstWeekday - 1
        return Array(symbols[shift...] + symbols[..<shift])
    }

    static func weeks(for month: Date, calendar: Calendar = .current) -> [[Date?]] {
        let start = startOfMonth(for: month, calendar: calendar)
        guard let range = calendar.range(of: .day, in: .month, for: start) else { return [] }
        let days = range.compactMap { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: start).map { calendar.startOfDay(for: $0) }
        }
        let leading = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: leading) + days.map { Optional($0) }
        while !cells.count.isMultiple(of: 7) { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }
}
