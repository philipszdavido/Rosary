//
//  ContentView.swift
//  Rosary
//
//  Created by Chidume Nnamdi on 24/04/2025.
//

import SwiftUI
import SwiftData
import UIKit

enum AppTab: Hashable { case today, library, mine, settings }

struct ContentView: View {
    @State private var tab: AppTab = .today
    /// One composer sheet for the whole app, so any screen can start it.
    @State private var composer: ComposerStart?

    var body: some View {
        TabView(selection: $tab) {
            Tab("Today", systemImage: "sun.max", value: AppTab.today) {
                HomeView(composer: $composer)
            }
            Tab("Library", systemImage: "books.vertical", value: AppTab.library) {
                LibraryView()
            }
            Tab("My Prayers", systemImage: "square.and.pencil", value: AppTab.mine) {
                MyPrayersView(composer: $composer)
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView()
            }
        }
        .tint(Color.ink)
        .sheet(item: $composer) { start in
            ComposerSheet(start: start) { _ in
                if case .new = start { tab = .mine }
            }
        }
    }
}

/// Keep the edge swipe-back gesture working on screens that hide the navigation bar.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [PrayerSwiftDataItem.self, CustomPrayer.self], inMemory: true)
        .environment(AppSettings())
}
