//
//  PrayerSeries.swift
//  Rosary
//
//  Built-in guided series. Each call creates fresh step ids.
//

import Foundation

extension PrayerText {
    static let eternalFather = """
    Eternal Father, I offer Thee the Body and Blood,
    Soul and Divinity of Thy dearly beloved Son,
    our Lord Jesus Christ,
    in atonement for our sins and those of the whole world.
    """

    static let sorrowfulPassion = """
    For the sake of His sorrowful Passion,
    have mercy on us and on the whole world.
    """

    static let holyGod = """
    Holy God, Holy Mighty One, Holy Immortal One,
    have mercy on us and on the whole world.
    """
}

enum PrayerSeries {

    private static func p(_ name: String, _ text: String, bead: Bool = false) -> Prayer {
        Prayer(name: name, type: bead ? .bead : .single, data: text)
    }

    static var angelus: [Prayer] {
        [
            p("The Angel of the Lord", PrayerText.angelus1),
            p("Hail Mary", PrayerText.hailMary),
            p("Behold the Handmaid", PrayerText.angelus2),
            p("Hail Mary", PrayerText.hailMary),
            p("The Word Was Made Flesh", PrayerText.angelus3),
            p("Hail Mary", PrayerText.hailMary),
            p("Pray for Us", PrayerText.angelus4),
            p("Closing Prayer", PrayerText.angelusPrayer),
        ]
    }

    static var divineMercyChaplet: [Prayer] {
        var s: [Prayer] = [
            p("Sign of the Cross", PrayerText.signOfTheCross),
            p("Our Father", PrayerText.ourFather),
            p("Hail Mary", PrayerText.hailMary),
            p("Apostles' Creed", PrayerText.apostlesCreed),
        ]
        for _ in 0..<5 {
            s.append(p("Eternal Father", PrayerText.eternalFather, bead: true))
            for _ in 0..<10 { s.append(p("For the Sake of His Sorrowful Passion", PrayerText.sorrowfulPassion, bead: true)) }
        }
        for _ in 0..<3 { s.append(p("Holy God", PrayerText.holyGod)) }
        s.append(p("Sign of the Cross", PrayerText.signOfTheCross))
        return s
    }

    static var morningRoutine: [Prayer] {
        [
            p("Sign of the Cross", PrayerText.signOfTheCross),
            p("Morning Offering", PrayerText.morningOffering),
            p("Our Father", PrayerText.ourFather),
            p("Hail Mary", PrayerText.hailMary),
            p("Glory Be", PrayerText.gloryBe),
            p("Guardian Angel Prayer", PrayerText.guardianAngel),
            p("St. Michael the Archangel", PrayerText.saintMichael),
        ]
    }

    static var eveningPrayers: [Prayer] {
        [
            p("Sign of the Cross", PrayerText.signOfTheCross),
            p("Act of Contrition", PrayerText.actOfContrition),
            p("Our Father", PrayerText.ourFather),
            p("Hail, Holy Queen", PrayerText.hailHolyQueen),
            p("Night Prayer", PrayerText.nightPrayer),
            p("Guardian Angel Prayer", PrayerText.guardianAngel),
            p("Eternal Rest", PrayerText.eternalRest),
        ]
    }
}
