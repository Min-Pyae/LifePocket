//
//  GoalEditorSheet.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct GoalEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private struct Draft: Equatable {
        var title = ""
        var details = ""
        var colorName = "money"
        var hasTarget = false
        var targetDate = Calendar.current.date(byAdding: .month, value: 3, to: Date()) ?? Date()
        var milestones: [String] = []
        var newMilestone = ""
    }

    private let goal: Goal?
    private let onDelete: (() -> Void)?
    private let original: Draft
    @State private var draft: Draft
    @State private var confirmingDelete = false
    @State private var showsTitleError = false
    @FocusState private var titleFocused: Bool

    init(goal: Goal?, onDelete: (() -> Void)? = nil) {
        self.goal = goal
        self.onDelete = onDelete
        var draft = Draft()
        if let goal {
            draft.title = goal.title
            draft.details = goal.details
            draft.colorName = goal.colorName
            if let target = goal.targetDate {
                draft.hasTarget = true
                draft.targetDate = target
            }
        }
        original = draft
        _draft = State(initialValue: draft)
    }

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What do you want to achieve?", text: $draft.title)
                        .focused($titleFocused)
                        .onChange(of: draft.title) { _, _ in
                            if !trimmed(draft.title).isEmpty { showsTitleError = false }
                        }
                    TextField("Why it matters (optional)", text: $draft.details, axis: .vertical)
                        .lineLimit(2...6)
                } footer: {
                    if showsTitleError {
                        Label("Required", systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Toggle("Target date", isOn: $draft.hasTarget.animation())
                    if draft.hasTarget {
                        LPDatePicker("Date", selection: $draft.targetDate, displayedComponents: .date)
                    }
                }

                if goal == nil {
                    Section {
                        ForEach(Array(draft.milestones.enumerated()), id: \.offset) { _, title in
                            Label(title, systemImage: "circle")
                        }
                        .onDelete { draft.milestones.remove(atOffsets: $0) }
                        HStack {
                            TextField("Add a milestone", text: $draft.newMilestone)
                                .onSubmit(addMilestone)
                            Button(action: addMilestone) {
                                Image(systemName: "plus.circle.fill").font(.title3)
                            }
                            .buttonStyle(.borderless)
                            .disabled(trimmed(draft.newMilestone).isEmpty)
                            .accessibilityLabel("Add milestone")
                        }
                    } header: {
                        Text("Milestones")
                    } footer: {
                        Text("Optional. You can add more later.")
                    }
                }

                Section("Color") {
                    HStack(spacing: 0) {
                        ForEach(LPTheme.habitPalette, id: \.self) { name in
                            colorDot(name).frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if goal != nil {
                    Section {
                        LPDeleteButton(title: "Delete goal") { confirmingDelete = true }
                    }
                }
            }
            .animation(.smooth(duration: 0.2), value: showsTitleError)
            .scrollDismissesKeyboard(.interactively)
            .confirmationDialog("Delete this goal?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    dismiss()
                    onDelete?()
                }
            }
            .navigationTitle(goal == nil ? "New Goal" : "Edit Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
            .lpAreaAccent(.goals)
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

    private func addMilestone() {
        let title = trimmed(draft.newMilestone)
        guard !title.isEmpty else { return }
        draft.milestones.append(title)
        draft.newMilestone = ""
    }

    private func save() {
        let title = trimmed(draft.title)
        guard !title.isEmpty else {
            showsTitleError = true
            titleFocused = true
            AccessibilityNotification.Announcement("Required").post()
            return
        }
        let target = goal ?? Goal(title: title)
        target.title = title
        target.details = trimmed(draft.details)
        target.colorName = draft.colorName
        target.targetDate = draft.hasTarget ? draft.targetDate : nil
        if goal == nil {
            addMilestone()
            let existing = (try? context.fetch(FetchDescriptor<Goal>())) ?? []
            target.sortOrder = LPItemOrdering.nextSortOrder(among: existing, order: \.sortOrder)
            context.insert(target)
            for milestone in draft.milestones { target.addMilestone(milestone) }
        }
        try? context.save()
        dismiss()
    }
}
