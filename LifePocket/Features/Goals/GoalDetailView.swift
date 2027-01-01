//
//  GoalDetailView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct GoalDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let goal: Goal

    @State private var showingEditor = false
    @State private var deleteRequested = false
    @State private var newMilestone = ""
    @State private var renaming: GoalMilestone?
    @State private var renameText = ""
    @State private var sliderValue: Double?

    private var color: Color { LPTheme.habitColor(goal.colorName) }
    private var shownProgress: Double { sliderValue ?? goal.progress }
    private var trimmedMilestone: String { newMilestone.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Text(goal.title)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(LPColor.textPrimary)
                    if !goal.details.isEmpty {
                        Text(goal.details)
                            .font(.subheadline)
                            .foregroundStyle(LPColor.textSecondary)
                    }
                    HStack(alignment: .firstTextBaseline) {
                        Text(shownProgress, format: .percent.precision(.fractionLength(0)))
                            .font(.title.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(color)
                            .contentTransition(.numericText())
                        Spacer()
                        Text(GoalText.subtitle(goal))
                            .font(.caption)
                            .foregroundStyle(LPColor.textSecondary)
                    }
                    .padding(.top, 4)
                    GoalProgressBar(progress: shownProgress, color: color, height: 10)
                    if let target = goal.targetDate {
                        Label("Target: \(target.formatted(date: .abbreviated, time: .omitted))", systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(LPColor.textSecondary)
                    }
                }
                .padding(.vertical, 8)
                .listRowBackground(LPColor.card)
            }

            if goal.milestones.isEmpty {
                Section {
                    Slider(
                        value: Binding(get: { shownProgress }, set: { sliderValue = $0 }),
                        in: 0...1,
                        step: 0.05
                    ) { editing in
                        guard !editing, let value = sliderValue else { return }
                        sliderValue = nil
                        update { goal.setManualProgress(value) }
                    }
                    .tint(color)
                    .accessibilityLabel("Goal progress")
                    .accessibilityAdjustableAction { direction in
                        let step = direction == .increment ? 0.1 : -0.1
                        update { goal.setManualProgress((goal.progress * 10).rounded() / 10 + step) }
                    }
                    .listRowBackground(LPColor.card)
                } header: {
                    Text("Progress").lpWallpaperText()
                } footer: {
                    Text("Add milestones to track progress automatically.").lpWallpaperText()
                }
            }

            LPSection("Milestones") {
                ForEach(goal.sortedMilestones) { milestone in
                    milestoneRow(milestone)
                        .listRowBackground(LPColor.card)
                }
                .onMove { source, destination in
                    update { goal.reorderMilestones(fromOffsets: source, toOffset: destination) }
                }
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(color)
                    TextField("Add a milestone", text: $newMilestone)
                        .submitLabel(.done)
                        .onSubmit(addMilestone)
                    if !trimmedMilestone.isEmpty {
                        Button("Add", action: addMilestone)
                            .buttonStyle(.borderless)
                            .fontWeight(.semibold)
                            .foregroundStyle(color)
                    }
                }
                .listRowBackground(LPColor.card)
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
        .scrollDismissesKeyboard(.interactively)
        .lpScreenBackground()
        .navigationTitle("Goal")
        .navigationBarTitleDisplayMode(.inline)
        .lpSkyNavigationBar()
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Edit") { showingEditor = true }
                if !goal.milestones.isEmpty {
                    LPReorderToolbarButton()
                }
            }
        }
        .sheet(isPresented: $showingEditor, onDismiss: {
            guard deleteRequested else { return }
            dismiss()
            context.lpDeleteAfterDismiss(goal)
        }) {
            GoalEditorSheet(goal: goal) { deleteRequested = true }
        }
        .alert("Rename milestone", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Milestone", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                let text = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    renaming?.title = text
                    try? context.save()
                }
            }
        }
        .tint(color)
    }

    private func milestoneRow(_ milestone: GoalMilestone) -> some View {
        Button {
            update { goal.toggle(milestone) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: milestone.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(milestone.isDone ? color : LPColor.textSecondary)
                    .contentTransition(.symbolEffect(.replace))
                Text(milestone.title)
                    .strikethrough(milestone.isDone)
                    .foregroundStyle(milestone.isDone ? LPColor.textSecondary : LPColor.textPrimary)
                Spacer()
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(milestone.isDone ? .isSelected : [])
        .swipeActions(edge: .trailing) {
            Button("Delete", systemImage: "trash", role: .destructive) {
                update {
                    goal.remove(milestone)
                    context.delete(milestone)
                }
            }
            .tint(.red)
            Button("Rename", systemImage: "pencil") {
                renameText = milestone.title
                renaming = milestone
            }
            .tint(color)
        }
    }

    private func addMilestone() {
        guard !trimmedMilestone.isEmpty else { return }
        let title = trimmedMilestone
        newMilestone = ""
        update { goal.addMilestone(title) }
    }

    private func update(_ change: () -> Void) {
        let wasCompleted = goal.isCompleted
        withAnimation(.smooth) { change() }
        if goal.isCompleted && !wasCompleted { LPHaptics.success() } else { LPHaptics.lightTap() }
        try? context.save()
    }
}
