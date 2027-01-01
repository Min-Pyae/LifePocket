//
//  GoalsView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct GoalsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Goal.sortOrder) private var goals: [Goal]
    @AppStorage("lp.goals.sort") private var sortRaw = GoalSort.manual.rawValue
    @State private var showingAdd = false
    @State private var selectedGoal: Goal?

    private enum GoalSort: String, CaseIterable, Identifiable {
        case manual = "My order"
        case targetDate = "Target date"
        case createdNewest = "Newest first"
        case title = "Title"
        var id: String { rawValue }
    }

    private var sort: GoalSort { GoalSort(rawValue: sortRaw) ?? .manual }
    private var canReorder: Bool { sort == .manual }

    private func sorted(_ subset: [Goal]) -> [Goal] {
        switch sort {
        case .manual:
            return subset
        case .targetDate:
            return subset.sorted { ($0.targetDate ?? .distantFuture) < ($1.targetDate ?? .distantFuture) }
        case .createdNewest:
            return subset.sorted { $0.createdAt > $1.createdAt }
        case .title:
            return subset.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }
    }

    private var active: [Goal] {
        sorted(goals.filter { !$0.isCompleted })
    }

    private var completed: [Goal] {
        switch sort {
        case .manual:
            return goals.filter(\.isCompleted)
        case .targetDate, .title:
            return sorted(goals.filter(\.isCompleted))
        case .createdNewest:
            return goals.filter(\.isCompleted).sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
        }
    }

    var body: some View {
        Group {
            if goals.isEmpty {
                LPEmptyState(
                    symbol: "target",
                    title: "No goals yet",
                    message: "Set a goal and break it into small milestones.",
                    area: .goals
                )
            } else {
                List {
                    section("In progress", goals: active, activeSection: true)
                    section("Completed", goals: completed, activeSection: false)
                }
                .listStyle(.insetGrouped)
                .lpListSurface()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground()
        .lpPushedTitle("Goals")
        .lpSkyNavigationBar()
        .navigationDestination(item: $selectedGoal) { GoalDetailView(goal: $0) }
        .toolbar {
            if !goals.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Sort by", selection: $sortRaw) {
                            ForEach(GoalSort.allCases) { option in
                                Text(option.rawValue).tag(option.rawValue)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                    .accessibilityLabel("Sort goals")
                }
            }
            if canReorder, !goals.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    LPReorderToolbarButton()
                }
            }
        }
        .lpFloatingAddButton(area: .goals, label: "Add goal") { showingAdd = true }
        .sheet(isPresented: $showingAdd) { GoalEditorSheet(goal: nil) }
        .lpAreaAccent(.goals)
    }

    @ViewBuilder
    private func section(_ title: String, goals: [Goal], activeSection: Bool) -> some View {
        if !goals.isEmpty {
            LPSection(title) {
                ForEach(goals) { goal in
                    Button { selectedGoal = goal } label: { GoalRow(goal: goal) }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                context.delete(goal)
                                try? context.save()
                            }
                            .tint(.red)
                        }
                        .listRowBackground(LPColor.card)
                }
                .onMove { source, destination in
                    moveGoals(
                        activeSection: activeSection,
                        sectionGoals: goals,
                        from: source,
                        to: destination
                    )
                }
            }
        }
    }

    private func moveGoals(
        activeSection: Bool,
        sectionGoals: [Goal],
        from source: IndexSet,
        to destination: Int
    ) {
        guard canReorder else { return }
        var reordered = sectionGoals
        LPItemOrdering.move(&reordered, fromOffsets: source, toOffset: destination)
        let active: [Goal]
        let completed: [Goal]
        if activeSection {
            active = reordered
            completed = goals.filter(\.isCompleted).sorted { $0.sortOrder < $1.sortOrder }
        } else {
            active = goals.filter { !$0.isCompleted }.sorted { $0.sortOrder < $1.sortOrder }
            completed = reordered
        }
        for (index, goal) in (active + completed).enumerated() {
            goal.sortOrder = index
        }
        try? context.save()
    }
}

private struct GoalRow: View {
    let goal: Goal

    var body: some View {
        let color = LPTheme.habitColor(goal.colorName)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(goal.title)
                    .font(.headline)
                    .foregroundStyle(LPColor.textPrimary)
                Spacer()
                if goal.isCompleted {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(color)
                } else {
                    Text(goal.progress, format: .percent.precision(.fractionLength(0)))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(color)
                }
            }
            GoalProgressBar(progress: goal.progress, color: color)
            Text(GoalText.subtitle(goal))
                .font(.caption)
                .foregroundStyle(LPColor.textSecondary)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

struct GoalProgressBar: View {
    let progress: Double
    let color: Color
    var height: CGFloat = 8

    var body: some View {
        Capsule()
            .fill(color.opacity(0.16))
            .frame(height: height)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(color)
                        .frame(width: progress > 0 ? max(height, proxy.size.width * progress) : 0)
                }
            }
            .animation(.smooth, value: progress)
            .accessibilityHidden(true)
    }
}

enum GoalText {
    static func subtitle(_ goal: Goal) -> String {
        if let done = goal.completedAt {
            return "Completed \(done.formatted(date: .abbreviated, time: .omitted))"
        }
        var parts: [String] = []
        if !goal.milestones.isEmpty {
            parts.append("\(goal.doneCount) of \(goal.milestones.count) milestones")
        }
        if let target = goal.targetDate { parts.append(due(target)) }
        return parts.isEmpty ? "No target date" : parts.joined(separator: " · ")
    }

    static func due(_ date: Date, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: date)).day ?? 0
        switch days {
        case 0: return "Due today"
        case 1: return "1 day left"
        case 2...: return "\(days) days left"
        case -1: return "1 day overdue"
        default: return "\(-days) days overdue"
        }
    }
}
