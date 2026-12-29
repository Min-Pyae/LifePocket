//
//  LPAppearance.swift
//  LifePocket
//

import SwiftUI
import UIKit

enum LPAppearance {
    static func configure() {
        let background = UIColor(named: "LPBackground")
        let card = UIColor(named: "LPCard")

        if let background {
            UITableView.appearance().backgroundColor = background
            UICollectionView.appearance().backgroundColor = background
        }
        if let card {
            UITableViewCell.appearance().backgroundColor = card
        }
    }
}

/// User-selected light/dark preference.
enum LPAppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    static let initial = LPAppearanceMode.dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }
}

extension View {
    /// Applies the appearance chosen in Settings to the hosting window.
    func lpAppearanceMode() -> some View {
        modifier(LPAppearanceModeModifier())
    }
}

private struct LPAppearanceModeModifier: ViewModifier {
    @AppStorage(PreferencesStorageKey.appearanceMode) private var modeRaw = LPAppearanceMode.initial.rawValue

    private var mode: LPAppearanceMode {
        LPAppearanceMode(rawValue: modeRaw) ?? .initial
    }

    func body(content: Content) -> some View {
        content.background(WindowInterfaceStyleSetter(style: mode.interfaceStyle))
    }
}

/// Sets the style on the window so sheets and alerts follow it and returning to `.system` takes effect immediately.
private struct WindowInterfaceStyleSetter: UIViewRepresentable {
    let style: UIUserInterfaceStyle

    func makeUIView(context: Context) -> StyleView {
        let view = StyleView()
        view.isUserInteractionEnabled = false
        view.style = style
        return view
    }

    func updateUIView(_ uiView: StyleView, context: Context) {
        uiView.style = style
    }

    final class StyleView: UIView {
        var style: UIUserInterfaceStyle = .unspecified {
            didSet { apply() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard let window, window.overrideUserInterfaceStyle != style else { return }
            window.overrideUserInterfaceStyle = style
        }
    }
}