//
//  HomeWidgets.swift
//  LifePocket
//

import SwiftUI

enum HomeWidget: String, CaseIterable, Identifiable {
    case wins, focus, tasks, habits
    case inProgress, streak, meditation, goals, reading, booksFinished, spent, balance, journal, notes, events

    static let limit = 6
    static let defaults: [HomeWidget] = [.wins, .focus, .tasks, .habits]
    static let storageKey = "lp.home.widgets"

    var id: String { rawValue }

    static func decode(_ raw: String) -> [HomeWidget] {
        var result: [HomeWidget] = []
        for part in raw.split(separator: ",") {
            if let widget = HomeWidget(rawValue: String(part)), !result.contains(widget) { result.append(widget) }
        }
        return result.isEmpty ? defaults : Array(result.prefix(limit))
    }

    static func encode(_ widgets: [HomeWidget]) -> String {
        widgets.map(\.rawValue).joined(separator: ",")
    }

    private var info: (title: String, detail: String, symbol: String, color: Color) {
        switch self {
        case .wins: ("Wins today", "Wins stacked today", "trophy.fill", LPColor.coral)
        case .focus: ("Focus", "Focus time today", "brain.head.profile", LPColor.brand)
        case .tasks: ("Tasks", "Today's tasks completed", "checkmark.circle.fill", LPColor.tasks)
        case .habits: ("Habits", "Habits done today", "flame.fill", LPColor.habits)
        case .inProgress: ("In progress", "Tasks you're working on", "clock.fill", LPColor.notes)
        case .streak: ("Best streak", "Longest active habit streak", "bolt.fill", LPColor.habits)
        case .meditation: ("Meditation", "Meditation time today", "figure.mind.and.body", LPColor.coral)
        case .goals: ("Goals", "Goals in progress", "target", LPColor.money)
        case .reading: ("Reading", "Books you're reading now", "book.fill", LPColor.habits)
        case .booksFinished: ("Books read", "Books finished this year", "books.vertical.fill", LPColor.habits)
        case .spent: ("Spent", "Spending this month", "creditcard.fill", LPColor.coral)
        case .balance: ("Balance", "Income minus spending this month", "dollarsign.circle.fill", LPColor.money)
        case .journal: ("Journal", "Entries this month", "book.closed.fill", LPColor.coral)
        case .notes: ("Notes", "All saved notes", "note.text", LPColor.notes)
        case .events: ("Events", "Events on the calendar today", "calendar", LPColor.brand)
        }
    }

    var title: String { info.title }
    var detail: String { info.detail }
    var symbol: String { info.symbol }
    var color: Color { info.color }
}

struct HomeWidgetEditor: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(HomeWidget.storageKey) private var stored = HomeWidget.encode(HomeWidget.defaults)

    private var chosen: [HomeWidget] { HomeWidget.decode(stored) }
    private var available: [HomeWidget] { HomeWidget.allCases.filter { !chosen.contains($0) } }
    private var isFull: Bool { chosen.count >= HomeWidget.limit }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(chosen) { widget in
                        row(widget, isChosen: true)
                    }
                    .onMove { source, destination in
                        update { $0.move(fromOffsets: source, toOffset: destination) }
                    }
                } header: {
                    Text("On Home · \(chosen.count) of \(HomeWidget.limit)")
                } footer: {
                    Text("Drag to reorder.")
                }

                Section {
                    ForEach(available) { widget in
                        row(widget, isChosen: false)
                    }
                } header: {
                    Text("Available")
                } footer: {
                    if isFull { Text("You can show up to \(HomeWidget.limit) widgets. Remove one to add another.") }
                }

                if chosen != HomeWidget.defaults {
                    Button("Reset to default") { update { $0 = HomeWidget.defaults } }
                        .frame(maxWidth: .infinity)
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Edit Widgets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .lpAreaAccent(.home)
        }
    }

    private func row(_ widget: HomeWidget, isChosen: Bool) -> some View {
        let isDisabled = isChosen ? chosen.count == 1 : isFull
        return HStack(spacing: 12) {
            Button {
                LPHaptics.lightTap()
                update { widgets in
                    if isChosen {
                        if widgets.count > 1 { widgets.removeAll { $0 == widget } }
                    } else if widgets.count < HomeWidget.limit, !widgets.contains(widget) {
                        widgets.append(widget)
                    }
                }
            } label: {
                Image(systemName: isChosen ? "minus.circle.fill" : "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.white, isDisabled ? Color.gray : (isChosen ? .red : .green))
            }
            .buttonStyle(.borderless)
            .disabled(isDisabled)
            .accessibilityLabel("\(isChosen ? "Remove" : "Add") \(widget.title)")

            Image(systemName: widget.symbol)
                .foregroundStyle(widget.color)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(widget.title).foregroundStyle(LPColor.textPrimary)
                Text(widget.detail)
                    .font(.caption)
                    .foregroundStyle(LPColor.textSecondary)
            }
            .opacity(!isChosen && isDisabled ? 0.5 : 1)
        }
    }

    private func update(_ change: (inout [HomeWidget]) -> Void) {
        var widgets = chosen
        change(&widgets)
        withAnimation(.smooth) { stored = HomeWidget.encode(widgets) }
    }
}
