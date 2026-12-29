//
//  SettingsView.swift
//  LifePocket
//

import SwiftUI

struct SettingsView: View {
    @Bindable var engine: PomodoroEngine
    @AppStorage(PreferencesStorageKey.currencyCode) private var currencyCode = PreferencesStore.defaultCurrencyCode
    @AppStorage(PreferencesStorageKey.hapticsEnabled) private var hapticsEnabled = true
    @AppStorage(PreferencesStorageKey.wallpaper) private var wallpaperRaw = LPWallpaper.initial.rawValue
    @AppStorage(PreferencesStorageKey.appearanceMode) private var appearanceModeRaw = LPAppearanceMode.initial.rawValue

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        List {
            Section {
                FocusTimerSettingsContent(engine: engine)
                    .listRowBackground(LPColor.card)
            } header: {
                Text("Focus timer").lpWallpaperText()
            } footer: {
                Text("Changes apply the next time you reset or start a session.").lpWallpaperText()
                    .lpWallpaperText(LPColor.textSecondary)
            }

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
                Text("Finance").lpWallpaperText()
            } footer: {
                Text("Used for amounts in Finance and summaries.").lpWallpaperText()
                    .lpWallpaperText(LPColor.textSecondary)
            }

            Section {
                Picker("Appearance", selection: $appearanceModeRaw) {
                    ForEach(LPAppearanceMode.allCases) { mode in
                        Text(mode.title).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .listRowBackground(LPColor.card)

                NavigationLink {
                    WallpaperPickerView()
                } label: {
                    HStack {
                        Text("Wallpaper")
                            .foregroundStyle(LPColor.textPrimary)
                        Spacer()
                        Text(LPWallpaper.stored(wallpaperRaw).title)
                            .foregroundStyle(LPColor.textSecondary)
                    }
                }
                .listRowBackground(LPColor.card)

                Toggle("Haptic feedback", isOn: $hapticsEnabled)
                    .tint(LPColor.brand)
                    .listRowBackground(LPColor.card)
            } header: {
                Text("General").lpWallpaperText()
            } footer: {
                Text("Light haptics when you complete tasks and habits.").lpWallpaperText()
                    .lpWallpaperText(LPColor.textSecondary)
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
                Text("About").lpWallpaperText()
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
        .lpScreenBackground()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .lpSkyNavigationBar()
        .lpAreaAccent(.home)
    }
}

/// Keys shared with `@AppStorage` (must match `PreferencesStore` values).
enum PreferencesStorageKey {
    static let currencyCode = "lp.finance.currencyCode"
    static let hapticsEnabled = "lp.general.hapticsEnabled"
    static let appearanceMode = "lp.general.appearanceMode"
    static let wallpaper = "lp.general.wallpaper"
    static let wallpaperFade = "lp.general.wallpaperDim"
    static let backgroundColor = "lp.general.backgroundColor"
    static let meditationMinutes = "lp.mental.meditationMinutes"
}

#Preview {
    NavigationStack {
        SettingsView(engine: PomodoroEngine())
    }
    .lpAppearanceMode()
}