//
//  LPWallpaper.swift
//  LifePocket
//

import SwiftUI
import UIKit

enum LPWallpaper: String, CaseIterable, Identifiable {
    case none = ""
    case library = "Wallpaper1"
    case city = "Wallpaper2"
    case galaxy = "Wallpaper3"
    case neon = "Wallpaper4"
    case hammock = "Wallpaper5"
    case sunset = "Wallpaper6"
    case blossom = "Wallpaper7"
    case seaside = "Wallpaper8"

    static let initial = LPWallpaper.neon
    static let defaultFade = 0.5
    static let fadeRange = 0.0...1.0

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: "Simple"
        case .library: "Library"
        case .city: "City"
        case .galaxy: "Sky"
        case .neon: "Neon Room"
        case .hammock: "Hammock"
        case .sunset: "Sunset"
        case .blossom: "Blossom"
        case .seaside: "Seaside"
        }
    }

    static func stored(_ raw: String) -> LPWallpaper { LPWallpaper(rawValue: raw) ?? initial }

    private static var thumbnails: [LPWallpaper: UIImage] = [:]

    var thumbnail: UIImage? {
        guard self != .none else { return nil }
        if let cached = Self.thumbnails[self] { return cached }
        guard let image = UIImage(named: rawValue) else { return nil }
        let width: CGFloat = 300
        let size = CGSize(width: width, height: width * image.size.height / max(1, image.size.width))
        let thumb = image.preparingThumbnail(of: size) ?? image
        Self.thumbnails[self] = thumb
        return thumb
    }
}

/// Solid background colors used with the default wallpaper.
enum LPBackgroundColor: String, CaseIterable, Identifiable {
    case cream = ""
    case gray
    case sand
    case peach
    case rose
    case lavender
    case blue
    case mint

    var id: String { rawValue }

    var title: String { self == .cream ? "Cream" : rawValue.capitalized }

    var color: Color {
        switch self {
        case .cream: LPColor.background
        case .gray: Self.adaptive(0xEDEEF0, 0x000000)
        case .sand: Self.adaptive(0xF3EADB, 0x2A2116)
        case .peach: Self.adaptive(0xFBE6DA, 0x301C12)
        case .rose: Self.adaptive(0xF9E3E9, 0x2E1620)
        case .lavender: Self.adaptive(0xEAE5F8, 0x211A38)
        case .blue: Self.adaptive(0xE0EBF7, 0x12233A)
        case .mint: Self.adaptive(0xDFF1E8, 0x10291F)
        }
    }

    static func stored(_ raw: String) -> LPBackgroundColor { LPBackgroundColor(rawValue: raw) ?? .cream }

    private static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(uiColor: UIColor { @Sendable traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

/// The app background: a solid color, or the chosen wallpaper lightly dimmed so white text stays readable.
struct LPWallpaperBackground: View {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    @AppStorage(PreferencesStorageKey.wallpaperFade) private var fade = LPWallpaper.defaultFade
    @AppStorage(PreferencesStorageKey.backgroundColor) private var colorRaw = ""

    var body: some View {
        let wallpaper = LPWallpaper.stored(raw)
        (wallpaper == .none ? LPBackgroundColor.stored(colorRaw).color : Color.black)
            .overlay {
                if wallpaper != .none {
                    Image(wallpaper.rawValue)
                        .resizable()
                        .scaledToFill()
                }
            }
            .overlay {
                if wallpaper != .none {
                    Color.black.opacity(fade)
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.35), location: 0),
                            .init(color: .clear, location: 0.3),
                            .init(color: .clear, location: 0.8),
                            .init(color: .black.opacity(0.3), location: 1),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// Backs translucent surfaces with the card color only while a wallpaper is showing.
private struct LPWallpaperBacking<S: Shape>: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    let shape: S
    let opacity: Double

    func body(content: Content) -> some View {
        content.background(LPWallpaper.stored(raw) == .none ? Color.clear : LPColor.card.opacity(opacity), in: shape)
    }
}

/// Content drawn directly over a wallpaper uses light-on-dark colors in both appearance modes.
private struct LPOnWallpaper: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    @Environment(\.colorScheme) private var colorScheme
    let shadow: Bool

    func body(content: Content) -> some View {
        let active = LPWallpaper.stored(raw) != .none
        content
            .environment(\.colorScheme, active ? .dark : colorScheme)
            .shadow(color: .black.opacity(active && shadow ? 0.55 : 0), radius: 4, y: 1)
    }
}

private struct LPOnWallpaperText: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    let fallback: Color?

    func body(content: Content) -> some View {
        let active = LPWallpaper.stored(raw) != .none
        Group {
            if active {
                content.foregroundStyle(Color.white.opacity(0.92))
            } else if let fallback {
                content.foregroundStyle(fallback)
            } else {
                content
            }
        }
        .shadow(color: .black.opacity(active ? 0.6 : 0), radius: 3, y: 1)
    }
}

/// A list section whose header stays readable over a wallpaper.
struct LPSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        Section {
            content
        } header: {
            Text(title).lpWallpaperText()
        }
    }
}

extension View {
    func lpWallpaperBacking(in shape: some Shape, opacity: Double = 1) -> some View {
        modifier(LPWallpaperBacking(shape: shape, opacity: opacity))
    }

    func lpOnWallpaper(shadow: Bool = true) -> some View {
        modifier(LPOnWallpaper(shadow: shadow))
    }

    /// Colors text that sits directly on the screen background.
    func lpWallpaperText(_ fallback: Color? = nil) -> some View {
        modifier(LPOnWallpaperText(fallback: fallback))
    }
}

/// Large titles on pushed screens ignore the bar's color scheme, so use an inline title over a wallpaper.
private struct LPPushedTitle: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    let title: String

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(LPWallpaper.stored(raw) == .none ? .automatic : .inline)
    }
}

extension View {
    func lpPushedTitle(_ title: String) -> some View {
        modifier(LPPushedTitle(title: title))
    }
}
