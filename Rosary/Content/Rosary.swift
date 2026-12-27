//
//  Rosary.swift
//  Rosary
//
//  Mysteries and the standard rosary sequence.
//

import Foundation

struct Mystery: Hashable {
    let title: String
    let fruit: String
    let scripture: String
}

enum MysterySet: String, CaseIterable, Identifiable {
    case joyful = "Joyful"
    case luminous = "Luminous"
    case sorrowful = "Sorrowful"
    case glorious = "Glorious"

    var id: String { rawValue }
    var title: String { "The \(rawValue) Mysteries" }

    /// Traditional weekday assignment.
    static func forDate(_ date: Date = .now, calendar: Calendar = .current) -> MysterySet {
        switch calendar.component(.weekday, from: date) {
        case 2, 7: return .joyful      // Monday, Saturday
        case 3, 6: return .sorrowful   // Tuesday, Friday
        case 5: return .luminous       // Thursday
        default: return .glorious      // Sunday, Wednesday
        }
    }

    var prayedOn: String {
        switch self {
        case .joyful: return "Monday & Saturday"
        case .luminous: return "Thursday"
        case .sorrowful: return "Tuesday & Friday"
        case .glorious: return "Wednesday & Sunday"
        }
    }

    var mysteries: [Mystery] {
        switch self {
        case .joyful: return [
            Mystery(title: "The Annunciation", fruit: "Humility", scripture: "Luke 1:26–38"),
            Mystery(title: "The Visitation", fruit: "Love of neighbour", scripture: "Luke 1:39–56"),
            Mystery(title: "The Nativity", fruit: "Poverty of spirit", scripture: "Luke 2:1–20"),
            Mystery(title: "The Presentation in the Temple", fruit: "Obedience", scripture: "Luke 2:22–38"),
            Mystery(title: "The Finding in the Temple", fruit: "Joy in finding Jesus", scripture: "Luke 2:41–52"),
        ]
        case .luminous: return [
            Mystery(title: "The Baptism of Jesus", fruit: "Openness to the Holy Spirit", scripture: "Matthew 3:13–17"),
            Mystery(title: "The Wedding at Cana", fruit: "To Jesus through Mary", scripture: "John 2:1–11"),
            Mystery(title: "The Proclamation of the Kingdom", fruit: "Repentance and trust in God", scripture: "Mark 1:14–15"),
            Mystery(title: "The Transfiguration", fruit: "Desire for holiness", scripture: "Matthew 17:1–8"),
            Mystery(title: "The Institution of the Eucharist", fruit: "Adoration", scripture: "Matthew 26:26–28"),
        ]
        case .sorrowful: return [
            Mystery(title: "The Agony in the Garden", fruit: "Sorrow for sin", scripture: "Matthew 26:36–46"),
            Mystery(title: "The Scourging at the Pillar", fruit: "Purity", scripture: "Mark 15:15"),
            Mystery(title: "The Crowning with Thorns", fruit: "Courage", scripture: "Matthew 27:27–31"),
            Mystery(title: "The Carrying of the Cross", fruit: "Patience", scripture: "John 19:16–17"),
            Mystery(title: "The Crucifixion", fruit: "Perseverance", scripture: "Luke 23:33–46"),
        ]
        case .glorious: return [
            Mystery(title: "The Resurrection", fruit: "Faith", scripture: "Matthew 28:1–10"),
            Mystery(title: "The Ascension", fruit: "Hope", scripture: "Acts 1:6–11"),
            Mystery(title: "The Descent of the Holy Spirit", fruit: "Love of God", scripture: "Acts 2:1–4"),
            Mystery(title: "The Assumption of Mary", fruit: "Grace of a happy death", scripture: "Revelation 12:1"),
            Mystery(title: "The Coronation of Mary", fruit: "Trust in Mary's intercession", scripture: "Revelation 12:1–6"),
        ]
        }
    }

    private static let ordinals = ["First", "Second", "Third", "Fourth", "Fifth"]

    /// A mystery announcement step.
    func announcement(_ index: Int) -> Prayer {
        let m = mysteries[index]
        let ordinal = "The \(Self.ordinals[index]) \(rawValue) Mystery"
        return Prayer(
            name: m.title,
            type: .single,
            data: "\(ordinal): \(m.title).",
            caption: "\(ordinal) · Fruit: \(m.fruit) · \(m.scripture)"
        )
    }

    /// All twenty mystery announcements, for composing custom rosaries.
    static var allAnnouncements: [Prayer] {
        allCases.flatMap { set in set.mysteries.indices.map { set.announcement($0) } }
    }
}

enum RosaryBuilder {

    static func opening() -> [Prayer] {
        var s: [Prayer] = [
            LibraryStep.signOfTheCross,
            LibraryStep.apostlesCreed,
            LibraryStep.ourFather.asBead(),
        ]
        for _ in 0..<3 { s.append(LibraryStep.hailMary.asBead()) }
        s.append(LibraryStep.gloryBe)
        return s
    }

    /// Our Father, ten Hail Marys, Glory Be and the Fatima Prayer.
    static func decade(announcing mystery: Prayer? = nil) -> [Prayer] {
        let section = UUID()
        var s: [Prayer] = []
        if let mystery { s.append(mystery) }
        s.append(LibraryStep.ourFather.asBead())
        for _ in 0..<10 { s.append(LibraryStep.hailMary.asBead()) }
        s.append(LibraryStep.gloryBe)
        s.append(LibraryStep.fatima)
        return s.map { var p = $0; p.sectionId = section; return p }
    }

    static func closing() -> [Prayer] {
        [
            LibraryStep.hailHolyQueen,
            Prayer(name: "Closing Prayer", type: .single, data: PrayerText.rosaryClosing),
            LibraryStep.signOfTheCross,
        ]
    }

    static func rosary(_ set: MysterySet) -> [Prayer] {
        var s = opening()
        for i in 0..<5 { s += decade(announcing: set.announcement(i)) }
        s += closing()
        return s
    }
}

/// Fresh single-prayer steps (each access creates a new id).
enum LibraryStep {
    static var signOfTheCross: Prayer { .init(name: "Sign of the Cross", type: .single, data: PrayerText.signOfTheCross) }
    static var apostlesCreed: Prayer { .init(name: "Apostles' Creed", type: .single, data: PrayerText.apostlesCreed) }
    static var ourFather: Prayer { .init(name: "Our Father", type: .single, data: PrayerText.ourFather) }
    static var hailMary: Prayer { .init(name: "Hail Mary", type: .single, data: PrayerText.hailMary) }
    static var gloryBe: Prayer { .init(name: "Glory Be", type: .single, data: PrayerText.gloryBe) }
    static var fatima: Prayer { .init(name: "Fatima Prayer", type: .single, data: PrayerText.fatima) }
    static var hailHolyQueen: Prayer { .init(name: "Hail, Holy Queen", type: .single, data: PrayerText.hailHolyQueen) }
}
