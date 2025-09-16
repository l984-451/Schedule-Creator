//
//  Schedule_CreatorApp.swift
//  Schedule Creator
//
//  Created by Bain Gurley on 9/16/25.
//

import SwiftUI
import SwiftData

@main
struct Schedule_CreatorApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Artist.self,
            Client.self,
            TimeSlot.self,
            Schedule.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.automatic)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Schedule Creator") {
                    NSApplication.shared.orderFrontStandardAboutPanel(
                        options: [
                            NSApplication.AboutPanelOptionKey.applicationName: "Schedule Creator",
                            NSApplication.AboutPanelOptionKey.applicationVersion: "1.0",
                            NSApplication.AboutPanelOptionKey.copyright: "© 2025 Wedding Schedule Creator"
                        ]
                    )
                }
            }
        }
    }
}
