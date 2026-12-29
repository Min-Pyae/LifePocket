//
//  GoalsView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct GoalsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Goal.createdAt, order: .reverse) private var goals: [Goal]
    @State private var showingAdd = false
    @State private var selectedGoal: Goal?

    private var active: [Goal] {
        goals.filter { !$0.isCompleted }.sorted { ($0.targetDate ?? .distantFuture) < ($1.targetDate ?? .distantFuture) }
    }

    private var completed: [Goal] {
        goals.filter(\.isCompleted).sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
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
                    section("In progress", goals: active)
                    section("Completed", goals: completed)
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
            ToolbarItem(placement: .primaryAction) {
                Button { showingAdd = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Add goal")
            }
        }
        .sheet(isPresented: $showingAdd) { GoalEditorSheet(goal: nil) }
        .lpAreaAccent(.goals)
    }

    @ViewBuilder
    private func section(_ title: String, goals: [Goal]) -> some View {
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
            }
        }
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
