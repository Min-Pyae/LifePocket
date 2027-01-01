//
//  CalendarEventEditorSheet.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct CalendarEventEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private struct Draft: Equatable {
        var title = ""
        var location = ""
        var notes = ""
        var isAllDay = false
        var startAt = Date()
        var endAt = Date().addingTimeInterval(60 * 60)
        var kind = CalendarEventKind.other
        var colorName = "teal"
    }

    private let event: CalendarEvent?
    private let original: Draft
    @State private var draft: Draft
    @State private var confirmingDelete = false
    @State private var showsTitleError = false
    @FocusState private var titleFocused: Bool

    init(event: CalendarEvent?, day: Date = Date()) {
        self.event = event
        var draft = Draft()
        if let event {
            draft.title = event.title
            draft.location = event.location
            draft.notes = event.notes
            draft.isAllDay = event.isAllDay
            draft.startAt = event.startAt
            draft.endAt = event.endAt
            draft.kind = event.kind
            draft.colorName = event.colorName
        } else {
            let start = CalendarEvent.suggestedStart(on: day)
            draft.startAt = start
            draft.endAt = start.addingTimeInterval(60 * 60)
        }
        original = draft
        _draft = State(initialValue: draft)
    }

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $draft.title)
                        .focused($titleFocused)
                        .onChange(of: draft.title) { _, _ in
                            if !trimmed(draft.title).isEmpty { showsTitleError = false }
                        }
                    TextField("Location (optional)", text: $draft.location)
                } footer: {
                    if showsTitleError {
                        Label("Required", systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Picker("Type", selection: $draft.kind) {
                        ForEach(CalendarEventKind.allCases) { kind in
                            Label(kind.label, systemImage: kind.symbol).tag(kind)
                        }
                    }
                    Toggle("All day", isOn: $draft.isAllDay.animation())
                    LPDatePicker(
                        "Starts",
                        selection: $draft.startAt,
                        displayedComponents: draft.isAllDay ? .date : [.date, .hourAndMinute]
                    )
                    if !draft.isAllDay {
                        LPDatePicker(
                            "Ends",
                            selection: $draft.endAt,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }
                }

                Section {
                    TextField("Notes (optional)", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...6)
                }

                Section("Color") {
                    HStack(spacing: 0) {
                        ForEach(LPTheme.habitPalette, id: \.self) { name in
                            colorDot(name).frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if event != nil {
                    Section {
                        LPDeleteButton(title: "Delete event") { confirmingDelete = true }
                    }
                }
            }
            .animation(.smooth(duration: 0.2), value: showsTitleError)
            .animation(.smooth(duration: 0.2), value: draft.isAllDay)
            .scrollDismissesKeyboard(.interactively)
            .confirmationDialog("Delete this event?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    guard let event else { return }
                    dismiss()
                    context.lpDeleteAfterDismiss(event)
                }
            }
            .navigationTitle(event == nil ? "New Event" : "Edit Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
            .onChange(of: draft.startAt) { _, newStart in
                if draft.endAt <= newStart {
                    draft.endAt = newStart.addingTimeInterval(60 * 60)
                }
            }
            .lpAreaAccent(.calendar)
        }
        .interactiveDismissDisabled(draft != original)
    }

    private func colorDot(_ name: String) -> some View {
        let color = LPTheme.habitColor(name)
        let isSelected = draft.colorName == name
        return Button {
            draft.colorName = name
            LPHaptics.lightTap()
        } label: {
            Circle()
                .fill(color)
                .frame(width: 26, height: 26)
                .padding(4)
                .overlay { Circle().strokeBorder(isSelected ? color : .clear, lineWidth: 2) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LPTheme.habitDisplayName(name))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func save() {
        let title = trimmed(draft.title)
        guard !title.isEmpty else {
            showsTitleError = true
            titleFocused = true
            AccessibilityNotification.Announcement("Required").post()
            return
        }

        let start = draft.startAt
        let end = draft.isAllDay ? start : max(draft.endAt, start.addingTimeInterval(60 * 15))
        let target = event ?? CalendarEvent(title: title, startAt: start)
        target.title = title
        target.location = trimmed(draft.location)
        target.notes = trimmed(draft.notes)
        target.isAllDay = draft.isAllDay
        target.startAt = start
        target.endAt = end
        target.kind = draft.kind
        target.colorName = draft.colorName
        if event == nil {
            context.insert(target)
        }
        try? context.save()
        dismiss()
    }
}
