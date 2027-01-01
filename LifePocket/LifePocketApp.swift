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
    @State private var focus: FocusTimerCoordinator
    @Environment(\.scenePhase) private var scenePhase

    init() {
        LPAppearance.configure()
        do {
            container = try LifePocketSchema.makeContainer()
        } catch {
            fatalError("Could not initialize storage: \(error)")
        }
        StarterContent.seedIfFirstLaunch(into: container.mainContext)
        SortOrderBackfill.runIfNeeded(in: container.mainContext)
        _focus = State(initialValue: FocusTimerCoordinator(context: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(focus: focus)
                .lpLaunchScreen()
                .lpAppearanceMode()
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active: focus.sceneDidBecomeActive()
            case .background: focus.sceneDidEnterBackground()
            default: break
            }
        }
        .modelContainer(container)
    }
}

#Preview {
    MainTabView()
        .modelContainer(LifePocketSchema.previewContainer)
}