//
//  RosaryTests.swift
//  RosaryTests
//

import Testing
import Foundation
import SwiftData
@testable import Rosary

struct RosaryContentTests {

    @Test func standardRosaryHas59BeadsAnd80Steps() {
        let r = RosaryBuilder.rosary(.sorrowful)
        #expect(r.filter { $0.type == .bead }.count == 59)
        #expect(r.count == 80) // 7 opening + 5 × 14 + 3 closing
        #expect(r.first?.name == "Sign of the Cross")
        #expect(r.contains { $0.name == "Hail, Holy Queen" })
        #expect(r.filter { $0.name == "Fatima Prayer" }.count == 5)
    }

    @Test func weekdayMysteries() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        func day(_ d: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: d))! } // Dec 27 2026 = Sunday
        #expect(MysterySet.forDate(day(27), calendar: cal) == .glorious)
        #expect(MysterySet.forDate(day(28), calendar: cal) == .joyful)
        #expect(MysterySet.forDate(day(29), calendar: cal) == .sorrowful)
        #expect(MysterySet.forDate(day(31), calendar: cal) == .luminous)
    }

    @Test func libraryIsConsistent() {
        #expect(PrayerLibrary.all.count >= 40)
        #expect(Set(PrayerLibrary.all.map(\.slug)).count == PrayerLibrary.all.count)
        for e in PrayerLibrary.all {
            #expect(!e.steps.isEmpty, "\(e.slug) has no content")
            #expect(e.steps.allSatisfy { !$0.data.isEmpty }, "\(e.slug) has empty text")
        }
    }

    @Test func stableIDsAreDeterministic() {
        #expect(UUID.stable("hail-mary") == UUID.stable("hail-mary"))
        #expect(UUID.stable("hail-mary") != UUID.stable("our-father"))
        #expect(PrayerLibrary.entry("memorare").prayer?.id == PrayerLibrary.entry("memorare").prayer?.id)
    }
}

struct BeadMapTests {

    @Test func rosaryRunsAndLabels() {
        let steps = RosaryBuilder.rosary(.joyful)
        let map = BeadMap(steps: steps)
        #expect(map.runs.count == 6)
        #expect(map.runs[0].count == 4)
        #expect(map.runs.dropFirst().allSatisfy { $0.count == 11 })
        #expect(map.hasOpening)
        #expect(map.label(forRun: 0) == "Opening")
        #expect(map.label(forRun: 2) == "Decade 2 of 5")
        // The Sign of the Cross (before any bead) previews the opening run.
        #expect(map.runForStep[0] == 0)
        // Closing prayers stay on the last run.
        #expect(map.runForStep[steps.count - 1] == 5)
    }

    @Test func noBeads() {
        let map = BeadMap(steps: PrayerSeries.morningRoutine)
        #expect(map.isEmpty)
        #expect(map.runForStep.allSatisfy { $0 == -1 })
    }
}

struct DraftTests {

    @Test func validation() {
        var d = PrayerDraft(kind: .single)
        #expect(!d.hasContent)
        #expect(d.problems == [.missingTitle, .missingText])
        d.title = "  For my family "
        d.text = "Lord, bless them."
        #expect(d.isValid)

        var s = PrayerDraft(kind: .series, title: "Morning")
        #expect(s.problems == [.missingSteps])
        s.steps = [DraftStep(name: "Our Father", text: "…")]
        #expect(s.isValid)
    }
}

@MainActor
struct StoreTests {

    private func context() throws -> ModelContext {
        let schema = Schema([PrayerSwiftDataItem.self, CustomPrayer.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
        return ModelContext(container)
    }

    @Test func saveAndEditSeriesKeepsOrderAndID() throws {
        let ctx = try context()
        var draft = PrayerDraft(kind: .rosary, title: "Mine",
                                steps: RosaryBuilder.decade().map(DraftStep.init))
        let id = try PrayerStore.save(draft, in: ctx)
        let stored = try #require(PrayerStore.fetchCustom(id: id, in: ctx))
        #expect(stored.isRosary)
        let steps = PrayerStore.steps(of: stored)
        #expect(steps.map(\.name) == draft.steps.map(\.name))
        #expect(steps.filter { $0.type == .bead }.count == 11)

        // Edit: reorder + rename, same id, no orphaned items left behind.
        draft = PrayerStore.draft(from: stored)
        draft.title = "Renamed"
        draft.steps.reverse()
        try PrayerStore.save(draft, in: ctx)
        let edited = try #require(PrayerStore.fetchCustom(id: id, in: ctx))
        #expect(edited.name == "Renamed")
        #expect(PrayerStore.steps(of: edited).first?.name == "Fatima Prayer")
        let allItems = try ctx.fetch(FetchDescriptor<PrayerSwiftDataItem>())
        #expect(allItems.count == draft.steps.count)
        #expect(allItems.allSatisfy { $0.customPrayer != nil })
    }

    @Test func singleRoundTripAndDelete() throws {
        let ctx = try context()
        var d = PrayerDraft(kind: .single, title: "Blessing", text: "May the Lord bless us.")
        let id = try PrayerStore.save(d, in: ctx)
        let item = try #require(PrayerStore.fetchSingle(id: id, in: ctx))
        d = PrayerStore.draft(from: item)
        d.text = "Updated"
        try PrayerStore.save(d, in: ctx)
        #expect(PrayerStore.fetchSingle(id: id, in: ctx)?.data == "Updated")
        PrayerStore.delete(try #require(PrayerStore.fetchSingle(id: id, in: ctx)), in: ctx)
        #expect(PrayerStore.fetchSingle(id: id, in: ctx) == nil)
    }

    @Test func deletingSeriesRemovesSteps() throws {
        let ctx = try context()
        let id = try PrayerStore.save(PrayerDraft(kind: .series, title: "S",
                                                  steps: PrayerSeries.angelus.map(DraftStep.init)), in: ctx)
        PrayerStore.delete(try #require(PrayerStore.fetchCustom(id: id, in: ctx)), in: ctx)
        #expect(try ctx.fetch(FetchDescriptor<PrayerSwiftDataItem>()).isEmpty)
    }
}
