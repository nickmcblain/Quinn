// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI

struct QuinnPalette {
    let background: Color
    let text: Color
    let holdToTalk: Color
    let showMeSomething: Color
    let typeAQuestion: Color
    let buttonLabel: Color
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
        holdToTalk: color(hex: QuinnTokens.holdToTalk),
        showMeSomething: color(hex: QuinnTokens.showMeSomething),
        typeAQuestion: color(hex: QuinnTokens.typeAQuestion),
        buttonLabel: color(hex: QuinnTokens.buttonLabel)
    )
}

func buttonHeight(_ available: Double, fraction: Double) -> Double {
    max(available * fraction, QuinnTokens.minTouchTargetPt)
}

struct ScaledBody: ViewModifier {
    var weight: Font.Weight = .regular
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content.font(.system(size: min(scale * QuinnTokens.bodyTextMinPt, QuinnTokens.bodyTextMaxPt), weight: weight))
    }
}
