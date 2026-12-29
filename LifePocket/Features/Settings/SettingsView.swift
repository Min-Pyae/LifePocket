//
//  SettingsView.swift
//  LifePocket
//

import SwiftUI

struct SettingsView: View {
    @Bindable var engine: PomodoroEngine
    @AppStorage(PreferencesStorageKey.currencyCode) private var currencyCode = PreferencesStore.defaultCurrencyCode
    @AppStorage(PreferencesStorageKey.hapticsEnabled) private var hapticsEnabled = true
    @AppStorage(PreferencesStorageKey.appearanceMode) private var appearanceMode = LPAppearanceMode.system

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        List {
            FocusTimerSettingsForm(engine: engine)
                .listRowBackground(LPColor.card)

            Section {
                NavigationLink {
                    CurrencyPickerView(selection: $currencyCode)
                } label: {
                    HStack {
                        Text("Currency")
                            .foregroundStyle(LPColor.textPrimary)
                        Spacer()
                        Text(currencyCode)
                            .foregroundStyle(LPColor.textSecondary)
                    }
                }
                .listRowBackground(LPColor.card)
            } header: {
                Text("Finance")
            } footer: {
                Text("Used for amounts in Finance and summaries.")
                    .foregroundStyle(LPColor.textSecondary)
            }

            Section {
                Picker("Appearance", selection: $appearanceMode) {
                    ForEach(LPAppearanceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                .listRowBackground(LPColor.card)

                Toggle("Haptic feedback", isOn: $hapticsEnabled)
                    .tint(LPColor.brand)
                    .listRowBackground(LPColor.card)
            } header: {
                Text("General")
            } footer: {
                Text("Light taps when you complete tasks and habits.")
                    .foregroundStyle(LPColor.textSecondary)
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("LifePocket")
                        .font(.headline)
                        .foregroundStyle(LPColor.textPrimary)
                    Text("Your daily wins in one place.")
                        .font(.subheadline)
                        .foregroundStyle(LPColor.textSecondary)
                    Text("Version \(appVersion)")
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                }
                .padding(.vertical, 4)
                .listRowBackground(LPColor.card)
            } header: {
                Text("About")
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
        .lpScreenBackground()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LPColor.background, for: .navigationBar)
        .lpAreaAccent(.home)
    }

}

/// Keys shared with `@AppStorage` (must match `PreferencesStore` values).
enum PreferencesStorageKey {
    static let currencyCode = "lp.finance.currencyCode"
    static let hapticsEnabled = "lp.general.hapticsEnabled"
    static let appearanceMode = "lp.general.appearanceMode"
}

#Preview {
    NavigationStack {
        SettingsView(engine: PomodoroEngine())
    }
    .lpAppearanceMode()
}