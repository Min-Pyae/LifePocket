//
//  JournalView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct JournalView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\JournalEntry.date, order: .reverse), SortDescriptor(\JournalEntry.createdAt, order: .reverse)])
    private var entries: [JournalEntry]
    @State private var search = ""
    @State private var editor: EditorTarget?

    private struct EditorTarget: Identifiable {
        let id = UUID()
        let entry: JournalEntry?
    }

    private struct MonthGroup: Identifiable {
        let id: Date
        var entries: [JournalEntry]
    }

    private var filtered: [JournalEntry] {
        guard !search.isEmpty else { return entries }
        return entries.filter {
            $0.title.localizedCaseInsensitiveContains(search)
                || $0.body.localizedCaseInsensitiveContains(search)
        }
    }

    private var months: [MonthGroup] {
        var groups: [MonthGroup] = []
        for entry in filtered {
            let month = Calendar.current.dateInterval(of: .month, for: entry.date)?.start ?? entry.date
            if groups.last?.id == month {
                groups[groups.count - 1].entries.append(entry)
            } else {
                groups.append(MonthGroup(id: month, entries: [entry]))
            }
        }
        return groups
    }

    var body: some View {
        Group {
            if entries.isEmpty {
                LPEmptyState(
                    symbol: "book.closed",
                    title: "Start your journal",
                    message: "Write a few lines about how your day went.",
                    area: .journal
                )
            } else if filtered.isEmpty {
                ContentUnavailableView.search(text: search)
            } else {
                List {
                    ForEach(months) { month in
                        Section(month.id.formatted(.dateTime.month(.wide).year())) {
                            ForEach(month.entries) { entry in
                                Button {
                                    editor = EditorTarget(entry: entry)
                                } label: {
                                    JournalRow(entry: entry)
                                }
                                .listRowBackground(LPColor.card)
                            }
                            .onDelete { offsets in
                                for index in offsets {
                                    context.delete(month.entries[index])
                                }
                                try? context.save()
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .lpListSurface()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground()
        .navigationTitle("Journal")
        .lpSkyNavigationBar()
        .searchable(text: $search, prompt: "Search journal")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editor = EditorTarget(entry: nil)
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .accessibilityLabel("New journal entry")
            }
        }
        .sheet(item: $editor) { target in
            JournalEditorSheet(entry: target.entry)
        }
        .lpAreaAccent(.journal)
    }
}

private struct JournalRow: View {
    let entry: JournalEntry

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Text(entry.date.formatted(.dateTime.day()))
                    .font(.title3.weight(.semibold))
                Text(entry.date.formatted(.dateTime.weekday(.abbreviated)))
                    .font(.caption2)
            }
            .foregroundStyle(LPArea.journal.accent)
            .frame(minWidth: 48, minHeight: 48)
            .background(LPArea.journal.accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(entry.title.isEmpty ? entry.date.formatted(.dateTime.weekday(.wide)) : entry.title)
                        .font(.headline)
                        .foregroundStyle(LPColor.textPrimary)
                    Spacer(minLength: 4)
                    if let mood = entry.mood {
                        Text(mood.emoji)
                            .accessibilityLabel("Mood: \(mood.label)")
                    }
                }
                if !entry.body.isEmpty {
                    Text(entry.body)
                        .font(.subheadline)
                        .foregroundStyle(LPColor.textSecondary)
                        .lineLimit(3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

private struct JournalEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let entry: JournalEntry?
    @State private var title: String
    @State private var text: String
    @State private var date: Date
    @State private var mood: JournalMood?

    init(entry: JournalEntry?) {
        self.entry = entry
        _title = State(initialValue: entry?.title ?? "")
        _text = State(initialValue: entry?.body ?? "")
        _date = State(initialValue: entry?.date ?? Date())
        _mood = State(initialValue: entry?.mood)
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var hasChanges: Bool {
        trimmedTitle != (entry?.title ?? "") || trimmedText != (entry?.body ?? "") || mood != entry?.mood
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Date", selection: $date, in: ...max(Date(), date), displayedComponents: .date)
                    TextField("Title (optional)", text: $title)
                }

                Section("How was your day?") {
                    HStack(spacing: 0) {
                        ForEach(JournalMood.allCases) { option in
                            moodButton(option)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }

                Section {
                    TextField("Write about your day…", text: $text, axis: .vertical)
                        .lineLimit(8...)
                }
            }
            .navigationTitle(entry == nil ? "New Entry" : "Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedTitle.isEmpty && trimmedText.isEmpty)
                }
            }
            .lpAreaAccent(.journal)
        }
        .interactiveDismissDisabled(hasChanges)
    }

    private func moodButton(_ option: JournalMood) -> some View {
        let isSelected = mood == option
        let accent = LPArea.journal.accent

        return Button {
            withAnimation(LPMotion.snappy) {
                mood = isSelected ? nil : option
            }
            LPHaptics.lightTap()
        } label: {
            VStack(spacing: 4) {
                Text(option.emoji)
                    .font(.title2)
                Text(option.label)
                    .font(.caption2.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? accent : LPColor.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(isSelected ? accent.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func save() {
        if let entry {
            entry.title = trimmedTitle
            entry.body = trimmedText
            entry.date = date
            entry.mood = mood
        } else {
            context.insert(JournalEntry(title: trimmedTitle, body: trimmedText, date: date, mood: mood))
        }
        try? context.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        JournalView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}
