//
//  LexiLabApp.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import SwiftUI

@main
struct LexiLabApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
