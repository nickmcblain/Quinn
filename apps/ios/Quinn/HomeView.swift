// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI

struct HomeView: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let colors = palette(for: scheme)
        NavigationStack {
            GeometryReader { geo in
                let spacing = QuinnTokens.spacingPt
                VStack(spacing: spacing) {
                    TalkKey(
                        colors: colors,
                        height: buttonHeight(geo.size.height, fraction: QuinnTokens.holdToTalkHeightFraction)
                    )
                    pageKey(
                        title: "Show Me Something",
                        message: "There is nothing to show yet.",
                        fill: colors.showMeSomething,
                        skirt: colors.showMeSomethingSkirt,
                        highlight: colors.showMeSomethingHighlight,
                        height: buttonHeight(geo.size.height, fraction: QuinnTokens.showMeSomethingHeightFraction),
                        colors: colors
                    )
                    pageKey(
                        title: "Type a Question",
                        message: "Typing a question is not ready yet.",
                        fill: colors.typeAQuestion,
                        skirt: colors.typeAQuestionSkirt,
                        highlight: colors.typeAQuestionHighlight,
                        height: buttonHeight(geo.size.height, fraction: QuinnTokens.typeAQuestionHeightFraction),
                        colors: colors
                    )
                    Spacer(minLength: 0)
                }
                .padding(spacing)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .background(colors.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func pageKey(
        title: String,
        message: String,
        fill: Color,
        skirt: Color,
        highlight: Color,
        height: Double,
        colors: QuinnPalette
    ) -> some View {
        NavigationLink {
            PlaceholderView(title: title, message: message)
        } label: {
            Color.clear
        }
        .buttonStyle(
            RaisedKeyStyle(
                title: title,
                fill: fill,
                skirt: skirt,
                highlight: highlight,
                label: colors.buttonLabel,
                height: height
            )
        )
        .accessibilityLabel(title)
    }
}

/// Intercom-style key. Stays down while a finger is on it. VoiceOver uses the actions instead of a hold.
struct TalkKey: View {
    let colors: QuinnPalette
    let height: Double
    @State private var holding = false
    @State private var listening = false

    var body: some View {
        let down = holding || listening
        RaisedKey(
            title: "Hold to Talk",
            pressedTitle: "Listening",
            fill: colors.holdToTalk,
            skirt: colors.holdToTalkSkirt,
            highlight: colors.holdToTalkHighlight,
            label: colors.buttonLabel,
            showsListeningLight: true,
            pressed: down
        )
        .frame(maxWidth: .infinity)
        .frame(minHeight: QuinnTokens.minTouchTargetPt)
        .frame(height: height)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !holding {
                        holding = true
                        playKeyHaptic()
                    }
                }
                .onEnded { _ in
                    holding = false
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(down ? "Listening" : "Hold to Talk")
        .accessibilityHint("Press and hold. Double tap to start or stop.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            listening.toggle()
            if listening {
                playKeyHaptic()
            }
        }
        .accessibilityAction(named: Text("Start listening")) {
            if !listening {
                playKeyHaptic()
            }
            listening = true
        }
        .accessibilityAction(named: Text("Stop listening")) {
            listening = false
        }
    }
}

struct PlaceholderView: View {
    let title: String
    let message: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let colors = palette(for: scheme)
        Text(message)
            .modifier(ScaledBody())
            .foregroundStyle(colors.text)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(QuinnTokens.spacingPt)
            .background(colors.background.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }
}
