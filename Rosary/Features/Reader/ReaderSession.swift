//
//  ReaderSession.swift
//  Rosary
//
//  Navigation routes and the resolved, playable session the reader shows.
//

import SwiftUI
import SwiftData

enum PrayerRoute: Hashable {
    case library(String)        // built-in entry slug
    case rosary(MysterySet)
    case customSeries(UUID)     // CustomPrayer.id
    case customSingle(UUID)     // PrayerSwiftDataItem.id (customPrayer == nil)

    var favoriteKey: String {
        switch self {
        case .library(let slug): return "builtin:\(slug)"
        case .rosary: return "rosary"
        case .customSeries(let id), .customSingle(let id): return "custom:\(id.uuidString)"
        }
    }

    static func from(favoriteKey key: String) -> PrayerRoute? {
        if key == "rosary" { return .rosary(.forDate()) }
        if key.hasPrefix("builtin:") { return .library(String(key.dropFirst(8))) }
        return nil // custom favourites are resolved against SwiftData by the caller
    }
}

struct ReaderSession {
    var title: String
    var kicker: String
    var steps: [Prayer]
    var favoriteKey: String
    var mysterySet: MysterySet?

    var isSingle: Bool { steps.count == 1 }

    static func rosary(_ set: MysterySet) -> ReaderSession {
        ReaderSession(title: "Holy Rosary", kicker: set.title, steps: RosaryBuilder.rosary(set),
                      favoriteKey: PrayerRoute.rosary(set).favoriteKey, mysterySet: set)
    }

    @MainActor
    static func resolve(_ route: PrayerRoute, context: ModelContext) -> ReaderSession? {
        switch route {
        case .library(let slug):
            guard let e = PrayerLibrary.bySlug[slug] else { return nil }
            return ReaderSession(title: e.title, kicker: e.category.rawValue, steps: e.steps, favoriteKey: route.favoriteKey)
        case .rosary(let set):
            return .rosary(set)
        case .customSeries(let id):
            guard let c = PrayerStore.fetchCustom(id: id, in: context) else { return nil }
            return ReaderSession(title: c.name, kicker: c.isRosary ? "My rosary" : "My series",
                                 steps: PrayerStore.steps(of: c), favoriteKey: route.favoriteKey)
        case .customSingle(let id):
            guard let item = PrayerStore.fetchSingle(id: id, in: context) else { return nil }
            return ReaderSession(title: item.name, kicker: "My prayer",
                                 steps: [Prayer(from: item)], favoriteKey: route.favoriteKey)
        }
    }
}

/// Navigation destination: resolves a route, then shows the reader.
struct ReaderDestination: View {
    let route: PrayerRoute
    @Environment(\.modelContext) private var context
    @State private var session: ReaderSession?
    @State private var resolved = false

    var body: some View {
        Group {
            if let session, !session.steps.isEmpty {
                ReaderView(session: session)
            } else if resolved {
                MissingPrayerView()
            } else {
                Color.paper
            }
        }
        .task(id: route) {
            session = ReaderSession.resolve(route, context: context)
            resolved = true
        }
    }
}

private struct MissingPrayerView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            EditorialEmptyState(title: "Nothing to pray here",
                                message: "This prayer was deleted or has no steps yet. Add some prayers to it from My Prayers.",
                                art: .dots) {
                Button("Go back") { dismiss() }.buttonStyle(.primary)
            }
        }
        .pageMargin()
        .frame(maxHeight: .infinity)
        .background(Color.paper)
    }
}
