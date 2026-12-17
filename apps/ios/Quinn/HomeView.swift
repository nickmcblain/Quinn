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
                    homeLink(
                        title: "Hold to Talk",
                        message: "Holding to talk is not ready yet.",
                        fill: colors.holdToTalk,
                        height: buttonHeight(geo.size.height, fraction: QuinnTokens.holdToTalkHeightFraction),
                        colors: colors
                    )
                    homeLink(
                        title: "Show Me Something",
                        message: "There is nothing to show yet.",
                        fill: colors.showMeSomething,
                        height: buttonHeight(geo.size.height, fraction: QuinnTokens.showMeSomethingHeightFraction),
                        colors: colors
                    )
                    homeLink(
                        title: "Type a Question",
                        message: "Typing a question is not ready yet.",
                        fill: colors.typeAQuestion,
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

    private func homeLink(
        title: String,
        message: String,
        fill: Color,
        height: Double,
        colors: QuinnPalette
    ) -> some View {
        NavigationLink {
            PlaceholderView(title: title, message: message)
        } label: {
            Text(title)
                .modifier(ScaledBody(weight: .semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(colors.buttonLabel)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, QuinnTokens.spacingPt)
                .background(fill)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(minHeight: QuinnTokens.minTouchTargetPt)
        .frame(height: height)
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
