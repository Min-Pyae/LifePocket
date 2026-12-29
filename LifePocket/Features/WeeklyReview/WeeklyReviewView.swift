//
//  WeeklyReviewView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct WeeklyReviewView: View {
    @Query(sort: \WeeklyReview.weekStart, order: .reverse) private var reviews: [WeeklyReview]
    @Query private var todos: [TodoItem]
    @Query private var habits: [Habit]
    @Query private var focusSessions: [FocusSession]
    @Query private var meditationSessions: [MeditationSession]
    @Query private var milestones: [GoalMilestone]
    @Query private var books: [Book]

    @State private var weekStart = ReviewWeek.start(of: Date())
    @State private var showingEditor = false

    private var tint: Color { LPArea.review.accent }
    private var review: WeeklyReview? { ReviewWeek.review(for: weekStart, in: reviews) }
    private var isCurrentWeek: Bool { weekStart >= ReviewWeek.start(of: Date()) }

    private struct Stat: Identifiable {
        let title: String
        let value: String
        let symbol: String
        let color: Color
        var id: String { title }
    }

    private var doneTodos: [TodoItem] {
        todos.filter { $0.isCompleted && ReviewWeek.contains($0.completedAt, in: weekStart) }
    }

    private var doneMilestones: [GoalMilestone] {
        milestones.filter { ReviewWeek.contains($0.completedAt, in: weekStart) }
    }

    private var finishedBooks: [Book] {
        books.filter { ReviewWeek.contains($0.finishedAt, in: weekStart) }
    }

    private var stats: [Stat] {
        let checkIns = habits.reduce(0) { $0 + $1.completedDays().filter { ReviewWeek.contains($0, in: weekStart) }.count }
        let focus = focusSessions
            .filter { $0.completed && $0.phase == .work && ReviewWeek.contains($0.startedAt, in: weekStart) }
            .reduce(0) { $0 + $1.plannedMinutes }
        let meditation = meditationSessions
            .filter { $0.completed && ReviewWeek.contains($0.startedAt, in: weekStart) }
            .reduce(0) { $0 + $1.plannedMinutes }
        return [
            Stat(title: "Tasks done", value: "\(doneTodos.count)", symbol: "checkmark.circle.fill", color: LPColor.tasks),
            Stat(title: "Habit check-ins", value: "\(checkIns)", symbol: "flame.fill", color: LPColor.habits),
            Stat(title: "Focus", value: duration(focus), symbol: "timer", color: LPColor.brand),
            Stat(title: "Meditation", value: duration(meditation), symbol: "brain.head.profile", color: LPColor.coral),
            Stat(title: "Milestones", value: "\(doneMilestones.count)", symbol: "flag.fill", color: LPArea.goals.accent),
            Stat(title: "Books finished", value: "\(finishedBooks.count)", symbol: "books.vertical.fill", color: LPArea.reading.accent),
        ]
    }

    private var highlights: [String] {
        doneMilestones.map(\.title) + finishedBooks.map { "Finished \($0.title)" } + doneTodos.map(\.title)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    weekNavigator.id("top")

                    if let previous = ReviewWeek.review(for: ReviewWeek.shift(weekStart, by: -1), in: reviews),
                       !previous.improvements.isEmpty {
                        textCard("Your focus for this week", symbol: "scope", text: previous.improvements)
                    }

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                        ForEach(stats) { statCard($0) }
                    }

                    if !highlights.isEmpty { highlightsCard }

                    if let review {
                        reviewContent(review)
                    } else {
                        Button { showingEditor = true } label: {
                            Label("Write review", systemImage: "square.and.pencil")
                                .font(.headline)
                                .foregroundStyle(LPColor.card)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(tint, in: RoundedRectangle(cornerRadius: LPTheme.cornerRadius, style: .continuous))
                        }
                        .buttonStyle(.lpPressable)
                    }

                    let others = reviews.filter { $0 !== review }
                    if !others.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Other reviews").font(.headline).lpWallpaperText(LPColor.textPrimary)
                            VStack(spacing: 0) {
                                ForEach(others) { other in
                                    if other !== others.first { Divider() }
                                    Button {
                                        withAnimation(.smooth) {
                                            weekStart = ReviewWeek.start(of: Calendar.current.date(byAdding: .day, value: 3, to: other.weekStart) ?? other.weekStart)
                                            proxy.scrollTo("top", anchor: .top)
                                        }
                                    } label: {
                                        HStack {
                                            Text(other.rating?.emoji ?? "🗓️")
                                            Text(ReviewWeek.label(other.weekStart))
                                                .foregroundStyle(LPColor.textPrimary)
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(LPColor.textSecondary)
                                        }
                                        .padding(.vertical, 10)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .lpCard()
                        }
                    }
                }
                .padding()
            }
        }
        .lpScreenBackground()
        .lpPushedTitle("Weekly Review")
        .lpSkyNavigationBar()
        .toolbar {
            if review != nil {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { showingEditor = true }
                }
            }
        }
        .sheet(isPresented: $showingEditor) {
            WeeklyReviewEditorSheet(weekStart: weekStart, review: review)
        }
        .lpAreaAccent(.review)
    }

    private var weekNavigator: some View {
        HStack {
            arrow("chevron.left", label: "Previous week", by: -1)
            Spacer()
            VStack(spacing: 2) {
                Text(weekTitle).font(.headline).lpWallpaperText(LPColor.textPrimary)
                Text(ReviewWeek.label(weekStart))
                    .font(.caption)
                    .lpWallpaperText(LPColor.textSecondary)
            }
            Spacer()
            arrow("chevron.right", label: "Next week", by: 1)
                .disabled(isCurrentWeek)
                .opacity(isCurrentWeek ? 0.3 : 1)
        }
    }

    private var weekTitle: String {
        if isCurrentWeek { return "This week" }
        return weekStart == ReviewWeek.shift(ReviewWeek.start(of: Date()), by: -1) ? "Last week" : "Past week"
    }

    private func arrow(_ symbol: String, label: String, by weeks: Int) -> some View {
        Button {
            LPHaptics.lightTap()
            withAnimation(.smooth) { weekStart = ReviewWeek.shift(weekStart, by: weeks) }
        } label: {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.12), in: Circle())
                .lpWallpaperBacking(in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func statCard(_ stat: Stat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(stat.title, systemImage: stat.symbol)
                .font(.caption.weight(.medium))
                .foregroundStyle(stat.color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(stat.value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
        .accessibilityElement(children: .combine)
    }

    private var highlightsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("What you got done", systemImage: "sparkles")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            ForEach(Array(highlights.prefix(5).enumerated()), id: \.offset) { _, item in
                Label {
                    Text(item).font(.subheadline)
                } icon: {
                    Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(tint)
                }
            }
            if highlights.count > 5 {
                Text("and \(highlights.count - 5) more")
                    .font(.caption)
                    .foregroundStyle(LPColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
    }

    @ViewBuilder
    private func reviewContent(_ review: WeeklyReview) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Reflection").font(.headline).lpWallpaperText(LPColor.textPrimary)
                Spacer()
                if let rating = review.rating {
                    Text("\(rating.emoji) \(rating.label)")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(tint.opacity(0.12), in: Capsule())
                        .lpWallpaperBacking(in: Capsule())
                }
            }
            if !review.wins.isEmpty { textCard("Wins", symbol: "trophy", text: review.wins) }
            if !review.challenges.isEmpty { textCard("Challenges", symbol: "mountain.2", text: review.challenges) }
            if !review.improvements.isEmpty { textCard("To improve next week", symbol: "arrow.up.forward", text: review.improvements) }
        }
    }

    private func textCard(_ title: String, symbol: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            Text(text)
                .foregroundStyle(LPColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
    }

    private func duration(_ minutes: Int) -> String {
        minutes >= 60 ? "\(minutes / 60) hr \(minutes % 60) min" : "\(minutes) min"
    }
}

private struct WeeklyReviewEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private struct Draft: Equatable {
        var rating: JournalMood?
        var wins = ""
        var challenges = ""
        var improvements = ""
    }

    private let weekStart: Date
    private let review: WeeklyReview?
    private let original: Draft
    @State private var draft: Draft
    @State private var confirmingDelete = false

    init(weekStart: Date, review: WeeklyReview?) {
        self.weekStart = weekStart
        self.review = review
        var draft = Draft()
        if let review {
            draft = Draft(rating: review.rating, wins: review.wins, challenges: review.challenges, improvements: review.improvements)
        }
        original = draft
        _draft = State(initialValue: draft)
    }

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var isEmpty: Bool {
        draft.rating == nil && [draft.wins, draft.challenges, draft.improvements].allSatisfy { trimmed($0).isEmpty }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("How was your week?") {
                    HStack(spacing: 4) {
                        ForEach(JournalMood.allCases) { ratingButton($0) }
                    }
                }
                field("Wins", prompt: "What went well?", text: $draft.wins)
                field("Challenges", prompt: "What was difficult?", text: $draft.challenges)
                field("To improve next week", prompt: "What will you do differently?", text: $draft.improvements)
                if review != nil {
                    Section {
                        LPDeleteButton(title: "Delete review") { confirmingDelete = true }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .confirmationDialog("Delete this review?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    guard let review else { return }
                    dismiss()
                    context.lpDeleteAfterDismiss(review)
                }
            }
            .navigationTitle(review == nil ? "New Review" : "Edit Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(isEmpty)
                }
            }
            .lpAreaAccent(.review)
        }
        .interactiveDismissDisabled(draft != original)
    }

    private func field(_ title: String, prompt: String, text: Binding<String>) -> some View {
        Section(title) {
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(3...10)
        }
    }

    private func ratingButton(_ option: JournalMood) -> some View {
        let isSelected = draft.rating == option
        let accent = LPArea.review.accent
        return Button {
            withAnimation(LPMotion.snappy) { draft.rating = isSelected ? nil : option }
            LPHaptics.lightTap()
        } label: {
            VStack(spacing: 4) {
                Text(option.emoji).font(.title2)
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
        guard !isEmpty else { return }
        let target = review ?? WeeklyReview(weekStart: weekStart)
        target.rating = draft.rating
        target.wins = trimmed(draft.wins)
        target.challenges = trimmed(draft.challenges)
        target.improvements = trimmed(draft.improvements)
        if review == nil { context.insert(target) }
        try? context.save()
        LPHaptics.success()
        dismiss()
    }
}
