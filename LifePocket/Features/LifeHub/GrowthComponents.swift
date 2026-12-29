//
//  GrowthComponents.swift
//  LifePocket
//

import SwiftUI
import SwiftData

/// Full-width red delete row for editor forms.
struct LPDeleteButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(role: .destructive, action: action) {
            Text(title)
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
        }
        .tint(.red)
    }
}

extension ModelContext {
    /// Removes a model once the screen showing it has closed.
    func lpDeleteAfterDismiss(_ model: some PersistentModel) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.delete(model)
            try? self.save()
        }
    }
}
