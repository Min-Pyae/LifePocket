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
    @State private var listEditMode: EditMode = .inactive

    private struct EditorTarget: Identifiable {
        let id = UUID()
        let entry: JournalEntry?
    }

    private var filtered: [JournalEntry] {
        guard !search.isEmpty else { return entries }
        return entries.filter {
            $0.title.localizedCaseInsensitiveContains(search)
                || $0.body.localizedCaseInsensitiveContains(search)
        }
    }

    private var listIsEmpty: Bool { entries.isEmpty || filtered.isEmpty }
    private var isListEditing: Bool { listEditMode == .active }
    private var showJournalList: Bool { !entries.isEmpty && !filtered.isEmpty }

    private var journalList: some View {
        List {
            Section {
                ForEach(Array(filtered.enumerated()), id: \.element.id) { index, entry in
                    VStack(alignment: .leading, spacing: 8) {
                        if showsMonthHeader(at: index) {
                            Text(journalMonthTitle(for: entry))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(LPColor.textSecondary)
                                .lpWallpaperText()
                                .padding(.top, index == 0 ? 0 : 10)
                        }
                        Button {
                            guard !isListEditing else { return }
                            editor = EditorTarget(entry: entry)
                        } label: {
                            JournalRow(entry: entry)
                        }
                    }
                    .listRowBackground(LPColor.card)
                }
                .onDelete(perform: deleteFiltered)
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
    }

    private func showsMonthHeader(at index: Int) -> Bool {
        guard index > 0 else { return true }
        let calendar = Calendar.current
        let previous = filtered[index - 1].date
        let current = filtered[index].date
        return calendar.component(.year, from: previous) != calendar.component(.year, from: current)
            || calendar.component(.month, from: previous) != calendar.component(.month, from: current)
    }

    private func journalMonthTitle(for entry: JournalEntry) -> String {
        let month = Calendar.current.dateInterval(of: .month, for: entry.date)?.start ?? entry.date
        return month.formatted(.dateTime.month(.wide).year())
    }

    var body: some View {
        ZStack {
            journalList
                .opacity(showJournalList ? 1 : 0)
                .allowsHitTesting(showJournalList)
                .accessibilityHidden(!showJournalList)

            if entries.isEmpty {
                LPEmptyState(
                    symbol: "book.closed",
                    title: "Start your journal",
                    message: "Write a few lines about how your day went.",
                    area: .journal
                )
            } else if filtered.isEmpty {
                LPEmptyState.search(search, area: .journal)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground(.embedded)
        .searchable(text: $search, prompt: "Search journal")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !listIsEmpty {
                    LPListEditToolbarButton()
                }
                Button {
                    editor = EditorTarget(entry: nil)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("New journal entry")
            }
        }
        .sheet(item: $editor) { target in
            JournalEditorSheet(entry: target.entry)
        }
        .environment(\.editMode, $listEditMode)
        .lpAreaAccent(.journal)
    }

    private func deleteFiltered(at offsets: IndexSet) {
        listEditMode = .inactive

        let willEmptyJournal = entries.count == offsets.count && offsets.count == filtered.count
        if willEmptyJournal {
            search = ""
        }
        for index in offsets.sorted(by: >) {
            context.delete(filtered[index])
        }
        try? context.save()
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

    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case title, body
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 12) {
                            LPDatePicker("Date", selection: $date, in: ...max(Date(), date), displayedComponents: .date)
                            TextField("Title (optional)", text: $title)
                                .font(.headline)
                                .foregroundStyle(LPColor.textPrimary)
                                .focused($focus, equals: .title)
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("How was your day?")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(LPColor.textSecondary)
                            HStack(spacing: 0) {
                                ForEach(JournalMood.allCases) { option in
                                    moodButton(option)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                        }

                        journalWritingBlock(minHeight: max(280, geo.size.height - 280))
                    }
                    .padding(LPTheme.cardPadding)
                    .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .topLeading)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .lpScreenBackground(.plain)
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
            .lpTapAnywhereDismissesKeyboard()
        }
        .interactiveDismissDisabled(hasChanges)
    }

    private func journalWritingBlock(minHeight: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text("Write about your day…")
                    .font(.body)
                    .foregroundStyle(LPColor.textSecondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 8)
                    .allowsHitTesting(false)
            }
            TextEditor(text: $text)
                .font(.body)
                .foregroundStyle(LPColor.textPrimary)
                .scrollContentBackground(.hidden)
                .focused($focus, equals: .body)
                .frame(minHeight: minHeight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func moodButton(_ option: JournalMood) -> some View {
        let isSelected = mood == option
        let accent = LPArea.journal.accent

        return Button {
            focus = nil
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
