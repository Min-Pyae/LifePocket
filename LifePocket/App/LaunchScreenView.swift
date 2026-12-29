//
//  LaunchScreenView.swift
//  LifePocket
//

import SwiftUI

/// Mirrors the system launch screen configured in `Config/App-Info.plist`.
struct LaunchScreenView: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground")
            Image("LaunchArtwork")
                .accessibilityLabel("Life Pocket. Your daily wins in one place.")
        }
        .ignoresSafeArea()
    }
}

private struct LaunchScreenModifier: ViewModifier {
    @State private var isShowing = true

    func body(content: Content) -> some View {
        ZStack {
            content
                .accessibilityHidden(isShowing)
            if isShowing {
                LaunchScreenView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            guard isShowing else { return }
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation(.easeOut(duration: 0.4)) { isShowing = false }
        }
    }
}

extension View {
    /// Briefly holds the launch screen, then fades into the app.
    func lpLaunchScreen() -> some View {
        modifier(LaunchScreenModifier())
    }
}
