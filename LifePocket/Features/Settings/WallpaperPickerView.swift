//
//  WallpaperPickerView.swift
//  LifePocket
//

import SwiftUI

struct WallpaperPickerView: View {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    @AppStorage(PreferencesStorageKey.wallpaperFade) private var fade = LPWallpaper.defaultFade
    @AppStorage(PreferencesStorageKey.backgroundColor) private var colorRaw = ""

    private var selection: LPWallpaper { LPWallpaper.stored(raw) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Group {
                    if selection == .none {
                        colorPicker
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Dim").font(.headline)
                                Spacer()
                                Text(fade, format: .percent.precision(.fractionLength(0)))
                                    .font(.subheadline)
                                    .monospacedDigit()
                                    .foregroundStyle(LPColor.textSecondary)
                            }
                            Slider(value: $fade, in: LPWallpaper.fadeRange) {
                                Text("Wallpaper dimming")
                            }
                            Text("Dim the wallpaper to make text easier to read.")
                                .font(.caption)
                                .foregroundStyle(LPColor.textSecondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                .lpCard()

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 16) {
                    ForEach(LPWallpaper.allCases) { tile($0) }
                }
            }
            .padding()
        }
        .lpScreenBackground()
        .navigationTitle("Wallpaper")
        .navigationBarTitleDisplayMode(.inline)
        .lpSkyNavigationBar()
        .lpAreaAccent(.home)
    }

    private var colorPicker: some View {
        let current = LPBackgroundColor.stored(colorRaw)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Color").font(.headline)
                Spacer()
                Text(current.title)
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
            }
            HStack(spacing: 0) {
                ForEach(LPBackgroundColor.allCases) { option in
                    let isSelected = option == current
                    Button {
                        LPHaptics.lightTap()
                        colorRaw = option.rawValue
                    } label: {
                        Circle()
                            .fill(option.color)
                            .overlay { Circle().strokeBorder(LPColor.textSecondary.opacity(0.35), lineWidth: 1) }
                            .overlay {
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(LPColor.textPrimary)
                                }
                            }
                            .frame(width: 28, height: 28)
                            .padding(3)
                            .overlay { Circle().strokeBorder(isSelected ? LPColor.brand : .clear, lineWidth: 2) }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.title)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private func tile(_ wallpaper: LPWallpaper) -> some View {
        let isSelected = wallpaper == selection
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            LPHaptics.lightTap()
            raw = wallpaper.rawValue
        } label: {
            VStack(spacing: 8) {
                (wallpaper == .none ? LPBackgroundColor.stored(colorRaw).color : LPColor.background)
                    .aspectRatio(0.56, contentMode: .fit)
                    .overlay {
                        if let image = wallpaper.thumbnail {
                            Image(uiImage: image).resizable().scaledToFill()
                        }
                    }
                    .clipShape(shape)
                    .overlay {
                        shape.strokeBorder(isSelected ? LPColor.brand : LPColor.cardStroke, lineWidth: isSelected ? 3 : 1)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(LPColor.card, LPColor.brand)
                                .padding(8)
                        }
                    }
                    .contentShape(shape)
                Text(wallpaper.title)
                    .font(.caption.weight(isSelected ? .semibold : .regular))
                    .lpWallpaperText(LPColor.textPrimary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.lpPressable)
        .accessibilityLabel(wallpaper.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
