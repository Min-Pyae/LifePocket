//
//  LifeHubView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct LifeHubView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    hubLink(index: 0, destination: GoalsView()) {
                        HubRow(
                            area: .goals,
                            title: "Goals",
                            subtitle: "Big goals, milestones, and progress",
                            symbol: "target"
                        )
                    }

                    hubLink(index: 1, destination: WeeklyReviewView()) {
                        HubRow(
                            area: .review,
                            title: "Weekly Review",
                            subtitle: "Look back on wins and plan ahead",
                            symbol: "calendar.badge.checkmark"
                        )
                    }

                    hubLink(index: 2, destination: ReadingListView()) {
                        HubRow(
                            area: .reading,
                            title: "Reading List",
                            subtitle: "Books, progress, and yearly goals",
                            symbol: "books.vertical"
                        )
                    }
                }

                Section {
                    hubLink(index: 3, destination: HealthView()) {
                        HubRow(
                            area: .health,
                            title: "Health",
                            subtitle: "Water, sleep, mood, steps",
                            symbol: "heart.text.square"
                        )
                    }

                    hubLink(index: 4, destination: MentalView()) {
                        HubRow(
                            area: .mental,
                            title: "Meditation",
                            subtitle: "Meditation timer and calm streaks",
                            symbol: "brain.head.profile"
                        )
                    }

                    hubLink(index: 5, destination: AffirmationsView()) {
                        HubRow(
                            area: .affirmations,
                            title: "Affirmations",
                            subtitle: "A daily quote or your own reminders",
                            symbol: "sun.max"
                        )
                    }
                }
            }
            .listStyle(.insetGrouped)
            .lpListSurface()
            .lpScreenBackground()
            .navigationTitle("Growth")
            .toolbarTitleDisplayMode(.inlineLarge)
            .lpSkyNavigationBar()
            .lpAreaAccent(.life)
        }
    }

    @ViewBuilder
    private func hubLink<Destination: View, Label: View>(
        index: Int,
        destination: Destination,
        @ViewBuilder label: () -> Label
    ) -> some View {
        NavigationLink {
            destination
        } label: {
            // Animate the content only; transforming the row itself squares off the list's corners.
            label()
                .lpStaggeredAppear(index: index)
        }
        .listRowBackground(LPColor.card)
    }
}

private struct HubRow: View {
    let area: LPArea
    let title: String
    let subtitle: String
    let symbol: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(area.accent.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(area.accent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(LPColor.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(LPColor.textSecondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    LifeHubView()
        .modelContainer(LifePocketSchema.previewContainer)
}