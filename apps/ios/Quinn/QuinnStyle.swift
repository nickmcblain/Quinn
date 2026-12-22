// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI

let uiStyleStorageKey = "quinn.uiStyle"

/// The five looks someone can pick in Settings. Clear Print is the default.
enum QuinnStyle: String, CaseIterable, Identifiable, Equatable {
    case clearPrint
    case warmPaper
    case liquidGlass
    case tactileCeramic
    case calmBotanical

    var id: String { rawValue }

    static let fallback = QuinnStyle.clearPrint

    static func resolved(_ raw: String) -> QuinnStyle {
        QuinnStyle(rawValue: raw) ?? .fallback
    }

    /// Spoken name for VoiceOver. The Settings row itself shows only colour.
    var accessibilityName: String {
        switch self {
        case .clearPrint: "Clear Print"
        case .warmPaper: "Warm Paper"
        case .liquidGlass: "Liquid Glass"
        case .tactileCeramic: "Tactile Ceramic"
        case .calmBotanical: "Calm Botanical"
        }
    }

    var swatchHex: UInt32 {
        switch self {
        case .clearPrint: 0xFFF4CC
        case .warmPaper: 0x2F5D46
        case .liquidGlass: 0xD8D8DE
        case .tactileCeramic: 0xC85A32
        case .calmBotanical: 0x9BBAA6
        }
    }

    var swatch: Color { color(hex: swatchHex) }

    /// Light swatches need a ring so they stay visible on a pale Settings sheet.
    var swatchRingHex: UInt32 {
        switch self {
        case .clearPrint: 0x111111
        case .warmPaper: 0x1C3D2E
        case .liquidGlass: 0x6E6E76
        case .tactileCeramic: 0x8A3D22
        case .calmBotanical: 0x3E5C4C
        }
    }

    var swatchCheckHex: UInt32 {
        switch self {
        case .clearPrint, .liquidGlass, .calmBotanical: 0x111111
        case .warmPaper, .tactileCeramic: 0xFFFFFF
        }
    }
}
