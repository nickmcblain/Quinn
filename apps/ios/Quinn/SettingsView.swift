// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI

let themeStorageKey = "theme"
let textSizeStorageKey = "textSize"

enum AppTheme: String {
    case light
    case dark
    case system

    var title: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "System"
        }
    }

    var scheme: ColorScheme? {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: nil
        }
    }

    static let choices: [AppTheme] = [.light, .dark, .system]
}

enum TextSizeChoice: String {
    case standard
    case large
    case extraLarge

    var title: String {
        switch self {
        case .standard: "Standard"
        case .large: "Large"
        case .extraLarge: "Extra Large"
        }
    }

    var dynamicType: DynamicTypeSize {
        switch self {
        case .standard: .large
        case .large: .xxLarge
        case .extraLarge: .accessibility1
        }
    }

    static let choices: [TextSizeChoice] = [.standard, .large, .extraLarge]
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @AppStorage(themeStorageKey) private var themeRaw = AppTheme.system.rawValue
    @AppStorage(textSizeStorageKey) private var textSizeRaw = TextSizeChoice.standard.rawValue
    @AppStorage(uiStyleStorageKey) private var uiStyleRaw = QuinnStyle.fallback.rawValue

    @ScaledMetric(relativeTo: .footnote) private var sectionScale: CGFloat = 1
    @ScaledMetric(relativeTo: .body) private var bodyScale: CGFloat = 1

    private var chosen: AppTheme {
        AppTheme(rawValue: themeRaw) ?? .system
    }

    private var textSize: TextSizeChoice {
        TextSizeChoice(rawValue: textSizeRaw) ?? .standard
    }

    private var uiStyle: QuinnStyle {
        QuinnStyle.resolved(uiStyleRaw)
    }

    private var sectionSize: CGFloat { sectionScale * 13 }
    private var bodySize: CGFloat { bodyScale * 17 }

    var body: some View {
        let look = QuinnTheme.make(style: uiStyle, scheme: chosen.scheme ?? scheme)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    settingsHeader("Style", look: look)
                    styleSwatches(look: look)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 10)

                    settingsHeader("Theme", look: look)
                        .padding(.top, 8)
                    ForEach(AppTheme.choices, id: \.rawValue) { choice in
                        settingsRow(
                            title: choice.title,
                            selected: themeRaw == choice.rawValue,
                            look: look
                        ) {
                            themeRaw = choice.rawValue
                        }
                    }

                    settingsHeader("Text Size", look: look)
                        .padding(.top, 18)
                    ForEach(TextSizeChoice.choices, id: \.rawValue) { choice in
                        settingsRow(
                            title: choice.title,
                            selected: textSizeRaw == choice.rawValue,
                            look: look
                        ) {
                            textSizeRaw = choice.rawValue
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .background(look.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(chosen.scheme)
        .tint(look.ink)
        .dynamicTypeSize(textSize.dynamicType)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(look.background)
    }

    private func settingsHeader(_ title: String, look: QuinnTheme) -> some View {
        Text(title)
            .font(.system(size: sectionSize, weight: .medium, design: look.controlDesign))
            .foregroundStyle(look.mutedInk)
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 4)
            .accessibilityAddTraits(.isHeader)
    }

    private func styleSwatches(look: QuinnTheme) -> some View {
        HStack(spacing: 0) {
            ForEach(QuinnStyle.allCases) { style in
                styleSwatch(style, selected: uiStyle == style, look: look)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Style")
    }

    private func styleSwatch(_ style: QuinnStyle, selected: Bool, look: QuinnTheme) -> some View {
        Button {
            uiStyleRaw = style.rawValue
        } label: {
            ZStack {
                if selected {
                    Circle()
                        .strokeBorder(look.ink, lineWidth: 3)
                        .frame(width: 64, height: 64)
                }
                Circle()
                    .fill(style.swatch)
                    .frame(width: 52, height: 52)
                    .overlay {
                        Circle()
                            .strokeBorder(color(hex: style.swatchRingHex), lineWidth: style == .clearPrint ? 2 : 1.5)
                    }
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(color(hex: style.swatchCheckHex))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(style.accessibilityName)
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func settingsRow(
        title: String,
        selected: Bool,
        look: QuinnTheme,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(look.controlFont(scale: bodyScale))
                    .foregroundStyle(look.ink)
                Spacer(minLength: 12)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: bodySize, weight: .semibold))
                        .foregroundStyle(look.ink)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .padding(.horizontal, 22)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
