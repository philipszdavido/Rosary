//
//  PrayerLibrary.swift
//  Rosary
//
//  The built-in catalogue. Texts live in `PrayerText+*.swift`.
//

import Foundation

enum PrayerCategory: String, CaseIterable, Identifiable {
    case essentials = "Essentials"
    case marian = "Marian"
    case daily = "Morning & Evening"
    case spirit = "Holy Spirit & Eucharist"
    case saints = "Saints & Angels"
    case contrition = "Faith & Contrition"
    case departed = "For the Departed"
    case devotions = "Devotions"

    var id: String { rawValue }
}

/// A built-in library item: either a single text or a guided series of steps.
struct LibraryEntry: Identifiable, Hashable {
    enum Content: Hashable {
        case text(String)
        case steps([Prayer])
    }

    let slug: String
    let title: String
    let category: PrayerCategory
    let content: Content

    var id: String { slug }
    var favoriteKey: String { "builtin:\(slug)" }

    var isSeries: Bool { if case .steps = content { return true } else { return false } }

    /// First meaningful line, used as a preview in lists.
    var preview: String {
        switch content {
        case .text(let t): return t.firstLine
        case .steps(let s): return "\(s.count) steps · \(s.prefix(3).map(\.name).joined(separator: ", "))…"
        }
    }

    /// The prayer as a single `Prayer` (for `.text`), with a stable id.
    var prayer: Prayer? {
        guard case .text(let t) = content else { return nil }
        return Prayer(id: .stable(slug), name: title, type: .single, data: t)
    }

    var steps: [Prayer] {
        switch content {
        case .text: return prayer.map { [$0] } ?? []
        case .steps(let s): return s
        }
    }
}

extension String {
    var firstLine: String {
        let line = split(whereSeparator: \.isNewline).first.map(String.init) ?? self
        return line.trimmingCharacters(in: .whitespaces)
    }

    var wordCount: Int {
        var count = 0
        enumerateSubstrings(in: startIndex..., options: [.byWords, .substringNotRequired]) { _, _, _, _ in count += 1 }
        return count
    }
}

enum PrayerLibrary {

    private static func t(_ slug: String, _ title: String, _ cat: PrayerCategory, _ text: String) -> LibraryEntry {
        LibraryEntry(slug: slug, title: title, category: cat, content: .text(text))
    }

    /// Every built-in entry, computed once.
    static let all: [LibraryEntry] = [
        // Essentials
        t("sign-of-the-cross", "Sign of the Cross", .essentials, PrayerText.signOfTheCross),
        t("our-father", "Our Father", .essentials, PrayerText.ourFather),
        t("hail-mary", "Hail Mary", .essentials, PrayerText.hailMary),
        t("glory-be", "Glory Be", .essentials, PrayerText.gloryBe),
        t("apostles-creed", "Apostles' Creed", .essentials, PrayerText.apostlesCreed),
        t("nicene-creed", "Nicene Creed", .essentials, PrayerText.niceneCreed),
        t("fatima", "Fatima Prayer", .essentials, PrayerText.fatima),

        // Marian
        t("hail-holy-queen", "Hail, Holy Queen", .marian, PrayerText.hailHolyQueen),
        t("memorare", "Memorare", .marian, PrayerText.memorare),
        t("magnificat", "Magnificat", .marian, PrayerText.magnificat),
        t("sub-tuum", "Sub Tuum Praesidium", .marian, PrayerText.subTuum),
        t("regina-caeli", "Regina Caeli", .marian, PrayerText.reginaCaeli),
        t("miraculous-medal", "Miraculous Medal Prayer", .marian, PrayerText.miraculousMedal),
        LibraryEntry(slug: "angelus", title: "The Angelus", category: .marian, content: .steps(PrayerSeries.angelus)),

        // Morning & Evening
        t("morning-offering", "Morning Offering", .daily, PrayerText.morningOffering),
        t("morning-surrender", "Morning Surrender", .daily, PrayerText.morningSurrender),
        t("dedication-of-the-day", "Dedication of the Day", .daily, PrayerText.dedicationOfTheDay),
        t("short-prayer", "A Short Prayer for Today", .daily, PrayerText.shortPrayer),
        t("grace-before-meals", "Grace Before Meals", .daily, PrayerText.graceBeforeMeals),
        t("grace-after-meals", "Grace After Meals", .daily, PrayerText.graceAfterMeals),
        t("night-prayer", "Night Prayer", .daily, PrayerText.nightPrayer),

        // Holy Spirit & Eucharist
        t("come-holy-spirit", "Come, Holy Spirit", .spirit, PrayerText.comeHolySpirit),
        t("anima-christi", "Anima Christi", .spirit, PrayerText.animaChristi),
        t("spiritual-communion", "Act of Spiritual Communion", .spirit, PrayerText.spiritualCommunion),
        t("suscipe", "Suscipe", .spirit, PrayerText.suscipe),
        t("before-a-crucifix", "Prayer Before a Crucifix", .spirit, PrayerText.beforeACrucifix),

        // Saints & Angels
        t("st-michael", "St. Michael the Archangel", .saints, PrayerText.saintMichael),
        t("guardian-angel", "Guardian Angel Prayer", .saints, PrayerText.guardianAngel),
        t("st-joseph", "Prayer to St. Joseph", .saints, PrayerText.joseph),
        t("st-francis", "Peace Prayer of St. Francis", .saints, PrayerText.stFrancis),
        t("st-patrick", "Breastplate of St. Patrick", .saints, PrayerText.stPatrick),

        // Faith & Contrition
        t("act-of-contrition", "Act of Contrition", .contrition, PrayerText.actOfContrition),
        t("act-of-faith", "Act of Faith", .contrition, PrayerText.actOfFaith),
        t("act-of-hope", "Act of Hope", .contrition, PrayerText.actOfHope),
        t("act-of-love", "Act of Love", .contrition, PrayerText.actOfLove),
        t("jesus-prayer", "The Jesus Prayer", .contrition, PrayerText.jesusPrayer),

        // For the Departed
        t("eternal-rest", "Eternal Rest", .departed, PrayerText.eternalRest),
        t("faithful-departed", "For the Faithful Departed", .departed, PrayerText.faithfulDeparted),
        t("de-profundis", "De Profundis (Psalm 130)", .departed, PrayerText.deProfundis),

        // Devotions
        LibraryEntry(slug: "divine-mercy-chaplet", title: "Divine Mercy Chaplet", category: .devotions, content: .steps(PrayerSeries.divineMercyChaplet)),
        LibraryEntry(slug: "morning-routine", title: "Morning Routine", category: .devotions, content: .steps(PrayerSeries.morningRoutine)),
        LibraryEntry(slug: "evening-examen", title: "Evening Prayers", category: .devotions, content: .steps(PrayerSeries.eveningPrayers)),
    ]

    static let bySlug: [String: LibraryEntry] = Dictionary(uniqueKeysWithValues: all.map { ($0.slug, $0) })

    static let byCategory: [(PrayerCategory, [LibraryEntry])] = PrayerCategory.allCases.compactMap { cat in
        let items = all.filter { $0.category == cat }
        return items.isEmpty ? nil : (cat, items)
    }

    /// Short, everyday prayers for the home screen.
    static let quick: [LibraryEntry] = ["morning-offering", "st-michael", "guardian-angel", "memorare", "act-of-contrition", "grace-before-meals"]
        .compactMap { bySlug[$0] }

    /// Single prayers available to compose into custom series/rosaries.
    static let composable: [LibraryEntry] = all.filter { !$0.isSeries }

    static func entry(_ slug: String) -> LibraryEntry { bySlug[slug]! }

    // Convenience builders used by the rosary and templates.
    static func step(_ slug: String, bead: Bool = false) -> Prayer {
        let e = entry(slug)
        return Prayer(name: e.title, type: bead ? .bead : .single, data: e.prayer?.data ?? "")
    }
}
