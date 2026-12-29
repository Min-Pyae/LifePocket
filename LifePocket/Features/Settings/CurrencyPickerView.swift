//
//  CurrencyPickerView.swift
//  LifePocket
//

import SwiftUI

struct CurrencyPickerView: View {
    @Binding var selection: String
    @State private var search = ""

    private var filteredGroups: [LPCurrencyCatalog.Group] {
        guard !search.isEmpty else { return LPCurrencyCatalog.groups }
        let query = search.lowercased()
        return LPCurrencyCatalog.groups.compactMap { group in
            let codes = group.codes.filter { code in
                code.lowercased().contains(query)
                    || LPCurrencyCatalog.localizedName(for: code).lowercased().contains(query)
            }
            guard !codes.isEmpty else { return nil }
            return LPCurrencyCatalog.Group(id: group.id, title: group.title, codes: codes)
        }
    }

    var body: some View {
        List {
            ForEach(filteredGroups) { group in
                Section(group.title) {
                    ForEach(group.codes, id: \.self) { code in
                        Button {
                            selection = code
                        } label: {
                            HStack {
                                Text(LPCurrencyCatalog.label(for: code))
                                    .foregroundStyle(LPColor.textPrimary)
                                Spacer()
                                if selection == code {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(LPColor.money)
                                }
                            }
                        }
                        .listRowBackground(LPColor.card)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
        .lpScreenBackground()
        .navigationTitle("Currency")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Search currency or country")
        .toolbarBackground(LPColor.background, for: .navigationBar)
        .lpAreaAccent(.money)
    }
}

#Preview {
    NavigationStack {
        CurrencyPickerView(selection: .constant("MMK"))
    }
}