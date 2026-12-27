//
//  Types.swift
//  Rosary
//
//  Created by Chidume Nnamdi on 24/04/2025.
//

import Foundation
import CryptoKit

struct Prayer: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var type: PrayerEnum
    var sectionId: UUID?
    var data: String
    /// Optional supporting line shown under the title (e.g. a mystery's fruit and scripture).
    var caption: String?

    init(id: UUID = UUID(), name: String, type: PrayerEnum, data: String, caption: String? = nil) {
        self.id = id
        self.name = name
        self.type = type
        self.data = data
        self.caption = caption
    }

    /// Same prayer, counted on a bead.
    func asBead() -> Prayer {
        var p = Prayer(name: name, type: .bead, data: data, caption: caption)
        p.sectionId = sectionId
        return p
    }
}

enum PrayerEnum: Int, Codable, CaseIterable {
    case single = 0
    case rosary = 1
    case series = 3
    case bead = 4

    var displayName: String {
        switch self {
        case .single: return "Single Prayer"
        case .series: return "Series Prayer"
        case .rosary: return "Rosary"
        case .bead: return "Bead"
        }
    }
}

extension UUID {
    /// Deterministic UUID derived from a string, so built-in content keeps
    /// the same identity across launches (used for favourites).
    static func stable(_ key: String) -> UUID {
        let digest = Insecure.MD5.hash(data: Data(key.utf8))
        var bytes = Array(digest)
        bytes[6] = (bytes[6] & 0x0F) | 0x30   // version 3 (name-based, MD5)
        bytes[8] = (bytes[8] & 0x3F) | 0x80   // RFC 4122 variant
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}
