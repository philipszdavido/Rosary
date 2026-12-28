//
//  ContentView.swift
//  Rosary
//
//  Created by Chidume Nnamdi on 24/04/2025.
//

import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#endif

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
        .tabViewStyle(.sidebarAdaptable)   // tab bar on iPhone, sidebar on Mac/iPad
        .tint(Color.ink)
        .background {
            // ⌘N: new prayer from anywhere (Mac, iPad keyboards).
            Button("New Prayer") { composer = .new(nil) }
                .keyboardShortcut("n", modifiers: .command)
                .hidden()
        }
        .sheet(item: $composer) { start in
            ComposerSheet(start: start) { _ in
                if case .new = start { tab = .mine }
            }
        }
    }
}

#if os(iOS)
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
#endif

#Preview {
    ContentView()
        .modelContainer(for: [PrayerSwiftDataItem.self, CustomPrayer.self], inMemory: true)
        .environment(AppSettings())
}
