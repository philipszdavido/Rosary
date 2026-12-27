//
//  Prayer+Models.swift
//  Rosary
//
//  SwiftData models → `Prayer`. A `CustomPrayer` keeps the same `id` so its
//  steps can be re-fetched from it.
//

import Foundation

extension Prayer {
    init(from custom: CustomPrayer) {
        self.init(id: custom.id, name: custom.name, type: custom.isRosary ? .rosary : .series, data: "")
    }

    init(from item: PrayerSwiftDataItem) {
        self.init(id: item.id, name: item.name, type: item.type, data: item.data)
        self.sectionId = item.sectionId
    }
}
