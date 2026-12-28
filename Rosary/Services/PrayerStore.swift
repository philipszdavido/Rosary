//
//  PrayerStore.swift
//  Rosary
//
//  All SwiftData reads/writes for user-created prayers. The schema is unchanged
//  from earlier versions so existing data keeps working:
//   - a single custom prayer is a `PrayerSwiftDataItem` with `customPrayer == nil`;
//   - a series/rosary is a `CustomPrayer` owning ordered `PrayerSwiftDataItem`s.
//

import Foundation
import SwiftData

// MARK: - Draft

enum DraftKind: String, CaseIterable, Identifiable {
    case single, series, rosary
    var id: String { rawValue }

    var title: String {
        switch self {
        case .single: return "Single prayer"
        case .series: return "Prayer series"
        case .rosary: return "Custom rosary"
        }
    }

    /// SF Symbol describing the kind.
    var symbol: String {
        switch self {
        case .single: return "text.quote"
        case .series: return "list.number"
        case .rosary: return "circle.dotted"
        }
    }

    var shortTitle: String {
        switch self {
        case .single: return "Single"
        case .series: return "Series"
        case .rosary: return "Rosary"
        }
    }
}

struct DraftStep: Identifiable, Hashable {
    var id = UUID()
    var name: String
    var text: String
    var isBead: Bool = false
    var caption: String? = nil

    init(name: String, text: String, isBead: Bool = false, caption: String? = nil) {
        self.name = name
        self.text = text
        self.isBead = isBead
        self.caption = caption
    }

    init(_ prayer: Prayer) {
        self.init(name: prayer.name, text: prayer.data, isBead: prayer.type == .bead, caption: prayer.caption)
    }

    func duplicated() -> DraftStep {
        var copy = self
        copy.id = UUID()
        return copy
    }
}

/// The value the composer edits. Nothing touches SwiftData until `save`.
struct PrayerDraft: Equatable {
    /// The id of the stored prayer (kept when editing so links stay valid).
    var id: UUID = UUID()
    var kind: DraftKind
    var title: String = ""
    var text: String = ""
    var steps: [DraftStep] = []
    var isExisting = false

    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var hasContent: Bool {
        !trimmedTitle.isEmpty || (kind == .single ? !trimmedText.isEmpty : !steps.isEmpty)
    }

    enum Problem: Equatable { case missingTitle, missingText, missingSteps }

    var problems: [Problem] {
        var p: [Problem] = []
        if trimmedTitle.isEmpty { p.append(.missingTitle) }
        if kind == .single, trimmedText.isEmpty { p.append(.missingText) }
        if kind != .single, steps.isEmpty { p.append(.missingSteps) }
        return p
    }

    var isValid: Bool { problems.isEmpty }
    var beadCount: Int { steps.filter(\.isBead).count }

    /// Steps as playable prayers (used for the in-editor preview).
    var playableSteps: [Prayer] {
        if kind == .single {
            return [Prayer(id: id, name: trimmedTitle.isEmpty ? "Untitled prayer" : trimmedTitle, type: .single, data: text)]
        }
        return steps.map { Prayer(name: $0.name, type: $0.isBead ? .bead : .single, data: $0.text, caption: $0.caption) }
    }
}

// MARK: - Templates

struct DraftTemplate: Identifiable {
    let id: String
    let title: String
    let summary: String
    let make: () -> PrayerDraft

    static let all: [DraftTemplate] = [
        DraftTemplate(id: "rosary", title: "Rosary, your way",
                      summary: "Today's mysteries, ready to rearrange or extend.") {
            PrayerDraft(kind: .rosary, title: "My Rosary",
                        steps: RosaryBuilder.rosary(.forDate()).map(DraftStep.init))
        },
        DraftTemplate(id: "chaplet", title: "Divine Mercy Chaplet",
                      summary: "Five decades on the beads, with opening and closing prayers.") {
            PrayerDraft(kind: .rosary, title: "Divine Mercy Chaplet",
                        steps: PrayerSeries.divineMercyChaplet.map(DraftStep.init))
        },
        DraftTemplate(id: "morning", title: "Morning routine",
                      summary: "Offer the day: seven short prayers to start well.") {
            PrayerDraft(kind: .series, title: "Morning Routine",
                        steps: PrayerSeries.morningRoutine.map(DraftStep.init))
        },
        DraftTemplate(id: "evening", title: "Evening prayers",
                      summary: "Contrition, Our Lady and the angels before sleep.") {
            PrayerDraft(kind: .series, title: "Evening Prayers",
                        steps: PrayerSeries.eveningPrayers.map(DraftStep.init))
        },
    ]
}

// MARK: - Store

enum PrayerStore {

    /// Ordered steps of a stored series/rosary.
    static func steps(of custom: CustomPrayer) -> [Prayer] {
        custom.prayerSwiftDataItems
            .sorted { $0.orderIndex < $1.orderIndex }
            .map(Prayer.init(from:))
    }

    static func draft(from custom: CustomPrayer) -> PrayerDraft {
        PrayerDraft(
            id: custom.id,
            kind: custom.isRosary ? .rosary : .series,
            title: custom.name,
            steps: steps(of: custom).map(DraftStep.init),
            isExisting: true
        )
    }

    static func draft(from item: PrayerSwiftDataItem) -> PrayerDraft {
        PrayerDraft(id: item.id, kind: .single, title: item.name, text: item.data, isExisting: true)
    }

    static func fetchCustom(id: UUID, in context: ModelContext) -> CustomPrayer? {
        try? context.fetch(FetchDescriptor<CustomPrayer>(predicate: #Predicate { $0.id == id })).first
    }

    static func fetchSingle(id: UUID, in context: ModelContext) -> PrayerSwiftDataItem? {
        try? context.fetch(FetchDescriptor<PrayerSwiftDataItem>(
            predicate: #Predicate { $0.id == id && $0.customPrayer == nil }
        )).first
    }

    /// Next order value so new prayers sort first (lists sort by orderIndex, descending).
    private static func nextOrder<T: PersistentModel>(_ type: T.Type, in context: ModelContext, key: KeyPath<T, Int>) -> Int {
        var d = FetchDescriptor<T>(sortBy: [SortDescriptor(key, order: .reverse)])
        d.fetchLimit = 1
        return ((try? context.fetch(d).first?[keyPath: key]) ?? 0) + 1
    }

    /// Inserts or updates the stored prayer for a draft. Returns the saved id.
    @discardableResult
    static func save(_ draft: PrayerDraft, in context: ModelContext) throws -> UUID {
        switch draft.kind {
        case .single:
            if draft.isExisting, let item = fetchSingle(id: draft.id, in: context) {
                item.name = draft.trimmedTitle
                item.data = draft.trimmedText
            } else {
                let item = PrayerSwiftDataItem(
                    name: draft.trimmedTitle,
                    data: draft.trimmedText,
                    orderIndex: nextOrder(PrayerSwiftDataItem.self, in: context, key: \.orderIndex)
                )
                item.id = draft.id
                context.insert(item)
            }

        case .series, .rosary:
            let custom: CustomPrayer
            if draft.isExisting, let existing = fetchCustom(id: draft.id, in: context) {
                custom = existing
                // Relationship has no cascade rule: delete old steps explicitly.
                for old in existing.prayerSwiftDataItems { context.delete(old) }
                existing.prayerSwiftDataItems = []
            } else {
                custom = CustomPrayer(
                    name: draft.trimmedTitle,
                    orderIndex: nextOrder(CustomPrayer.self, in: context, key: \.orderIndex),
                    prayerSwiftDataItems: []
                )
                custom.id = draft.id
                context.insert(custom)
            }
            custom.name = draft.trimmedTitle
            custom.isRosary = draft.kind == .rosary
            custom.prayerSwiftDataItems = draft.steps.enumerated().map { i, step in
                let item = PrayerSwiftDataItem(
                    name: step.name,
                    data: step.text,
                    orderIndex: i,
                    type: step.isBead ? .bead : .single,
                    customPrayer: custom
                )
                return item
            }
        }
        try context.save()
        return draft.id
    }

    static func delete(_ custom: CustomPrayer, in context: ModelContext) {
        for item in custom.prayerSwiftDataItems { context.delete(item) }
        context.delete(custom)
        try? context.save()
    }

    static func delete(_ item: PrayerSwiftDataItem, in context: ModelContext) {
        context.delete(item)
        try? context.save()
    }

    static func duplicate(_ custom: CustomPrayer, in context: ModelContext) {
        var draft = draft(from: custom)
        draft.id = UUID()
        draft.isExisting = false
        draft.title = "\(custom.name) copy"
        _ = try? save(draft, in: context)
    }

    static func duplicate(_ item: PrayerSwiftDataItem, in context: ModelContext) {
        var draft = draft(from: item)
        draft.id = UUID()
        draft.isExisting = false
        draft.title = "\(item.name) copy"
        _ = try? save(draft, in: context)
    }
}
