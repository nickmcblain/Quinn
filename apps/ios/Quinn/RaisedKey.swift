// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI
import UIKit

/// Firm tap when a key goes down. No click sound: a bundled clip would be extra, and this skeleton stays quiet.
func playKeyHaptic() {
    let generator = UIImpactFeedbackGenerator(style: .heavy)
    generator.prepare()
    generator.impactOccurred(intensity: 1)
}

struct RaisedKey: View {
    let title: String
    var pressedTitle: String? = nil
    let fill: Color
    let skirt: Color
    let highlight: Color
    let label: Color
    var showsListeningLight = false
    let pressed: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let sunk = pressed && !reduceMotion
        let lip = sunk ? max(0, QuinnTokens.skirtDepthPt - QuinnTokens.pressTravelPt) : QuinnTokens.skirtDepthPt
        let shape = RoundedRectangle(cornerRadius: QuinnTokens.cornerRadiusPt, style: .continuous)

        ZStack(alignment: .top) {
            shape.fill(skirt)
            shape
                .fill(faceGradient)
                .padding(.bottom, lip)
            faceContent
                .padding(.horizontal, QuinnTokens.spacingPt)
                .padding(.bottom, lip)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(shape)
        .shadow(
            color: shadowColor(sunk: sunk),
            radius: sunk ? QuinnTokens.pressedShadowBlurPt : QuinnTokens.shadowBlurPt,
            x: 0,
            y: sunk ? QuinnTokens.pressedShadowOffsetYPt : QuinnTokens.shadowOffsetYPt
        )
        .animation(reduceMotion ? nil : .spring(response: 0.15, dampingFraction: 0.82), value: pressed)
    }

    private var shownTitle: String {
        if pressed, let pressedTitle {
            return pressedTitle
        }
        return title
    }

    private var faceGradient: LinearGradient {
        let sunkWithoutTravel = pressed && reduceMotion
        return LinearGradient(
            colors: sunkWithoutTravel ? [skirt, skirt] : [highlight, fill],
            startPoint: .top,
            endPoint: UnitPoint(x: 0.5, y: 0.42)
        )
    }

    private func shadowColor(sunk: Bool) -> Color {
        let amount = sunk ? QuinnTokens.pressedShadowOpacity : QuinnTokens.shadowOpacity
        return color(hex: QuinnTokens.shadow).opacity(amount)
    }

    private var faceContent: some View {
        let lamp = color(hex: QuinnTokens.listeningLight)
        return VStack(spacing: 10) {
            if showsListeningLight && pressed {
                Circle()
                    .fill(lamp)
                    .frame(width: QuinnTokens.listeningLightPt, height: QuinnTokens.listeningLightPt)
                    .shadow(color: lamp, radius: QuinnTokens.listeningGlowPt)
                    .accessibilityHidden(true)
            }
            Text(shownTitle)
                .modifier(ScaledBody(weight: .semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(label)
                .accessibilityHidden(true)
        }
    }
}

struct RaisedKeyStyle: ButtonStyle {
    let title: String
    let fill: Color
    let skirt: Color
    let highlight: Color
    let label: Color
    let height: Double

    func makeBody(configuration: Configuration) -> some View {
        RaisedKey(
            title: title,
            fill: fill,
            skirt: skirt,
            highlight: highlight,
            label: label,
            pressed: configuration.isPressed
        )
        .frame(maxWidth: .infinity)
        .frame(minHeight: QuinnTokens.minTouchTargetPt)
        .frame(height: height)
        .onChange(of: configuration.isPressed) { isDown in
            if isDown {
                playKeyHaptic()
            }
        }
    }
}
