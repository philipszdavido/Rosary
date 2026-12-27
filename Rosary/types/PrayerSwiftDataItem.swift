//
//  PrayerSwiftDataItem.swift
//  Rosary
//
//  Created by Chidume Nnamdi on 24/04/2025.
//
//  NOTE: stored properties are the persisted schema. Do not rename or remove
//  them without a SwiftData migration plan.
//

import Foundation
import SwiftData

@Model
class PrayerSwiftDataItem {
    var id: UUID = UUID()
    var name: String
    var data: String
    var orderIndex: Int
    var type: PrayerEnum
    var sectionId: UUID?
    var customPrayer: CustomPrayer?

    init(
        name: String,
        data: String,
        orderIndex: Int,
        type: PrayerEnum = .single,
        sectionId: UUID? = nil,
        customPrayer: CustomPrayer? = nil
    ) {
        self.name = name
        self.data = data
        self.orderIndex = orderIndex
        self.type = type
        self.sectionId = sectionId
        self.customPrayer = customPrayer
    }
}

@Model
class CustomPrayer {
    var id: UUID = UUID()
    var name: String
    var orderIndex: Int
    var prayerSwiftDataItems: [PrayerSwiftDataItem]
    var isRosary: Bool = false

    init(
        name: String,
        orderIndex: Int,
        prayerSwiftDataItems: [PrayerSwiftDataItem]
    ) {
        self.name = name
        self.orderIndex = orderIndex
        self.prayerSwiftDataItems = prayerSwiftDataItems
    }
}
