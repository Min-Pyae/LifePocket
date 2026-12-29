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
                    NavigationLink {
                        NotesView()
                    } label: {
                        HubRow(
                            area: .notes,
                            title: "Notes",
                            subtitle: "Ideas and quick thoughts",
                            symbol: "note.text"
                        )
                    }
                    .listRowBackground(LPColor.card)
                } header: {
                    Text("Capture")
                }

                Section {
                    NavigationLink {
                        FinanceView()
                    } label: {
                        HubRow(
                            area: .money,
                            title: "Finance",
                            subtitle: "Spending and income",
                            symbol: "dollarsign.circle"
                        )
                    }
                    .listRowBackground(LPColor.card)

                    NavigationLink {
                        HealthView()
                    } label: {
                        HubRow(
                            area: .health,
                            title: "Health",
                            subtitle: "Water, sleep, mood, steps",
                            symbol: "heart.text.square"
                        )
                    }
                    .listRowBackground(LPColor.card)
                } header: {
                    Text("Balance")
                }
            }
            .listStyle(.insetGrouped)
            .lpListSurface()
            .lpScreenBackground()
            .navigationTitle("Life")
            .toolbarBackground(LPColor.background, for: .navigationBar)
            .lpAreaAccent(.life)
        }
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