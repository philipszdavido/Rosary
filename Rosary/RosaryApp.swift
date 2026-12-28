//
//  RosaryApp.swift
//  Rosary
//
//  Created by Chidume Nnamdi on 24/04/2025.
//

import SwiftUI
import SwiftData

@main
struct RosaryApp: App {
    let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            PrayerSwiftDataItem.self,
            CustomPrayer.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    @State private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(settings)
                .preferredColorScheme(settings.theme.colorScheme)
        }
        .modelContainer(sharedModelContainer)
        #if os(macOS)
        .defaultSize(width: 1040, height: 780)
        .windowToolbarStyle(.unified)
        #endif
    }
}
