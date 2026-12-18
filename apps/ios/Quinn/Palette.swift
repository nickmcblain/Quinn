// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI

struct QuinnPalette {
    let background: Color
    let text: Color
    let secondaryText: Color
    let mutedText: Color
    let pillSolid: Color
    let chat: Color
    let onChat: Color
    let chromeSolid: Color
    let stroke: Color
    let sendFillDisabled: Color
    let sendArrowDisabled: Color
}

func color(hex: UInt32) -> Color {
    let red = Double((hex >> 16) & 0xFF) / 255
    let green = Double((hex >> 8) & 0xFF) / 255
    let blue = Double(hex & 0xFF) / 255
    return Color(red: red, green: green, blue: blue)
}

func palette(for scheme: ColorScheme) -> QuinnPalette {
    let dark = scheme == .dark
    return QuinnPalette(
        background: color(hex: dark ? QuinnTokens.backgroundDark : QuinnTokens.backgroundLight),
        text: color(hex: dark ? QuinnTokens.textDark : QuinnTokens.textLight),
        secondaryText: color(hex: dark ? QuinnTokens.secondaryTextDark : QuinnTokens.secondaryTextLight),
        mutedText: color(hex: dark ? QuinnTokens.mutedTextDark : QuinnTokens.mutedTextLight),
        pillSolid: color(hex: dark ? QuinnTokens.pillSolidDark : QuinnTokens.pillSolidLight),
        chat: color(hex: dark ? QuinnTokens.chatDark : QuinnTokens.chatLight),
        onChat: color(hex: dark ? QuinnTokens.onChatDark : QuinnTokens.onChatLight),
        chromeSolid: color(hex: dark ? QuinnTokens.chromeSolidDark : QuinnTokens.chromeSolidLight),
        stroke: color(hex: dark ? QuinnTokens.strokeDark : QuinnTokens.strokeLight),
        sendFillDisabled: color(hex: dark ? QuinnTokens.sendFillDisabledDark : QuinnTokens.sendFillDisabledLight),
        sendArrowDisabled: color(hex: dark ? QuinnTokens.sendArrowDisabledDark : QuinnTokens.sendArrowDisabledLight)
    )
}
