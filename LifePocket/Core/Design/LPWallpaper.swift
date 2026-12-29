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

    static let defaultFade = 0.68
    static let fadeRange = 0.0...0.85

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: "Default"
        case .library: "Library"
        case .city: "City"
        case .galaxy: "Sky"
        case .neon: "Neon Room"
        case .hammock: "Hammock"
        }
    }

    static func stored(_ raw: String) -> LPWallpaper { LPWallpaper(rawValue: raw) ?? .none }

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

/// The app background: the plain theme color, or the chosen wallpaper softened for legibility.
struct LPWallpaperBackground: View {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = ""
    @AppStorage(PreferencesStorageKey.wallpaperFade) private var fade = LPWallpaper.defaultFade
    @AppStorage(PreferencesStorageKey.backgroundColor) private var colorRaw = ""

    var body: some View {
        let wallpaper = LPWallpaper.stored(raw)
        (wallpaper == .none ? LPBackgroundColor.stored(colorRaw).color : LPColor.background)
            .overlay {
                if wallpaper != .none {
                    Image(wallpaper.rawValue)
                        .resizable()
                        .scaledToFill()
                        .overlay { LPColor.background.opacity(fade) }
                }
            }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// Backs translucent surfaces with the card color only while a wallpaper is showing.
private struct LPWallpaperBacking<S: Shape>: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = ""
    let shape: S
    let opacity: Double

    func body(content: Content) -> some View {
        content.background(LPWallpaper.stored(raw) == .none ? Color.clear : LPColor.card.opacity(opacity), in: shape)
    }
}

extension View {
    func lpWallpaperBacking(in shape: some Shape, opacity: Double = 1) -> some View {
        modifier(LPWallpaperBacking(shape: shape, opacity: opacity))
    }
}
