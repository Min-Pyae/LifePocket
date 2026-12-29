//
//  LifeHubView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct LifeHubView: View {
    @Bindable var pomodoro: PomodoroEngine

    var body: some View {
        NavigationStack {
            List {
                Section {
                    hubLink(index: 0, destination: JournalView()) {
                        HubRow(
                            area: .journal,
                            title: "Journal",
                            subtitle: "Daily reflections and moods",
                            symbol: "book.closed"
                        )
                    }

                    hubLink(index: 1, destination: NotesView()) {
                        HubRow(
                            area: .notes,
                            title: "Notes",
                            subtitle: "Ideas and quick thoughts",
                            symbol: "note.text"
                        )
                    }
                } header: {
                    Text("Capture")
                }

                Section {
                    hubLink(index: 2, destination: ReadingListView()) {
                        HubRow(
                            area: .reading,
                            title: "Reading List",
                            subtitle: "Books, progress, and yearly goals",
                            symbol: "books.vertical"
                        )
                    }

                    hubLink(index: 3, destination: FinanceView()) {
                        HubRow(
                            area: .money,
                            title: "Finance",
                            subtitle: "Spending and income",
                            symbol: "dollarsign.circle"
                        )
                    }

                    hubLink(index: 4, destination: HealthView()) {
                        HubRow(
                            area: .health,
                            title: "Health",
                            subtitle: "Water, sleep, mood, steps",
                            symbol: "heart.text.square"
                        )
                    }

                    hubLink(index: 5, destination: MentalView()) {
                        HubRow(
                            area: .mental,
                            title: "Mental",
                            subtitle: "Meditation timer and calm streaks",
                            symbol: "brain.head.profile"
                        )
                    }
                } header: {
                    Text("Balance")
                }

                Section {
                    hubLink(index: 6, destination: SettingsView(engine: pomodoro)) {
                        HubRow(
                            area: .home,
                            title: "Settings",
                            subtitle: "Timer, currency, appearance, and app info",
                            symbol: "gearshape"
                        )
                    }
                } header: {
                    Text("App")
                }
            }
            .listStyle(.insetGrouped)
            .lpListSurface()
            .lpScreenBackground()
            .navigationTitle("Life")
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
    LifeHubView(pomodoro: PomodoroEngine())
        .modelContainer(LifePocketSchema.previewContainer)
}