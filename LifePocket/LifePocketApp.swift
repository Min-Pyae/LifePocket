//
//  LifePocketApp.swift
//  LifePocket
//
//  Created by Chris Min on 29/12/2026.
//

import SwiftUI
import SwiftData

@main
struct LifePocketApp: App {
    private let container: ModelContainer

    init() {
        LPAppearance.configure()
        do {
            container = try LifePocketSchema.makeContainer()
        } catch {
            fatalError("Could not initialize storage: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .lpAppearanceMode()
        }
        .modelContainer(container)
    }
}

#Preview {
    MainTabView()
        .modelContainer(LifePocketSchema.previewContainer)
}