// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI

enum QuinnChromeKind: Equatable {
    case outlined
    case linen
    case glass
    case keycap
    case botanical
}

/// Colours, type, and control chrome for one style in Light or Dark mode.
struct QuinnTheme {
    var style: QuinnStyle
    var background: Color
    var ink: Color
    var greetingInk: Color
    var mutedInk: Color
    var placeholderInk: Color

    var userBubbleFill: Color
    var userBubbleInk: Color
    var userBubbleStroke: Color
    var userBubbleStrokeWidth: CGFloat
    var userBubbleRadius: CGFloat

    var replyInk: Color
    var replyFill: Color
    var replyStroke: Color
    var replyStrokeWidth: CGFloat
    var replyRadius: CGFloat
    var replyUsesCard: Bool
    var replyAccent: Color?
    var replyAccentWidth: CGFloat
    var replyUsesElevation: Bool

    var controlFill: Color
    var controlStroke: Color
    var controlStrokeWidth: CGFloat
    var listenFill: Color
    var listenStroke: Color
    var composerFill: Color
    var composerStroke: Color
    var composerStrokeWidth: CGFloat
    var composerRadius: CGFloat

    var sendFill: Color
    var sendArrow: Color
    var sendFillDisabled: Color
    var sendArrowDisabled: Color

    var chrome: QuinnChromeKind
    var keycapEdge: Color
    var shadow: Color

    var greetingDesign: Font.Design
    var bodyDesign: Font.Design
    var controlDesign: Font.Design
    var greetingWeight: Font.Weight
    var bodyWeight: Font.Weight
    var controlWeight: Font.Weight
    var greetingPointSize: CGFloat
    var bodyPointSize: CGFloat

    var usesGlass: Bool { chrome == .glass }

    static func make(style: QuinnStyle, scheme: ColorScheme) -> QuinnTheme {
        let dark = scheme == .dark
        switch style {
        case .clearPrint:
            return dark ? .clearPrintDark : .clearPrintLight
        case .warmPaper:
            return dark ? .warmPaperDark : .warmPaperLight
        case .liquidGlass:
            return dark ? .liquidGlassDark : .liquidGlassLight
        case .tactileCeramic:
            return dark ? .tactileCeramicDark : .tactileCeramicLight
        case .calmBotanical:
            return dark ? .calmBotanicalDark : .calmBotanicalLight
        }
    }

    func greetingFont(scale: CGFloat) -> Font {
        .system(size: greetingPointSize * scale, weight: greetingWeight, design: greetingDesign)
    }

    func bodyFont(scale: CGFloat, weight: Font.Weight? = nil) -> Font {
        .system(size: bodyPointSize * scale, weight: weight ?? bodyWeight, design: bodyDesign)
    }

    func controlFont(scale: CGFloat, weight: Font.Weight? = nil) -> Font {
        .system(size: bodyPointSize * scale, weight: weight ?? controlWeight, design: controlDesign)
    }
}

extension QuinnTheme {
    static let clearPrintLight = QuinnTheme(
        style: .clearPrint,
        background: color(hex: 0xFFFFFF),
        ink: color(hex: 0x000000),
        greetingInk: color(hex: 0x000000),
        mutedInk: color(hex: 0x3A3A3A),
        placeholderInk: color(hex: 0x3A3A3A),
        userBubbleFill: color(hex: 0xFFF4CC),
        userBubbleInk: color(hex: 0x000000),
        userBubbleStroke: color(hex: 0x111111),
        userBubbleStrokeWidth: 1.5,
        userBubbleRadius: 22,
        replyInk: color(hex: 0x000000),
        replyFill: color(hex: 0xFFFFFF),
        replyStroke: color(hex: 0xFFFFFF),
        replyStrokeWidth: 0,
        replyRadius: 0,
        replyUsesCard: false,
        replyAccent: color(hex: 0x111111),
        replyAccentWidth: 3,
        replyUsesElevation: false,
        controlFill: color(hex: 0xFFFFFF),
        controlStroke: color(hex: 0x111111),
        controlStrokeWidth: 2,
        listenFill: color(hex: 0xFFFFFF),
        listenStroke: color(hex: 0x111111),
        composerFill: color(hex: 0xFFFFFF),
        composerStroke: color(hex: 0x111111),
        composerStrokeWidth: 2,
        composerRadius: 36,
        sendFill: color(hex: 0x000000),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0xD1D1D1),
        sendArrowDisabled: color(hex: 0x000000),
        chrome: .outlined,
        keycapEdge: color(hex: 0xFFFFFF),
        shadow: color(hex: 0x000000).opacity(0),
        greetingDesign: .default,
        bodyDesign: .default,
        controlDesign: .default,
        greetingWeight: .medium,
        bodyWeight: .medium,
        controlWeight: .semibold,
        greetingPointSize: 23,
        bodyPointSize: 19
    )

    static let clearPrintDark = QuinnTheme(
        style: .clearPrint,
        background: color(hex: 0x000000),
        ink: color(hex: 0xFFFFFF),
        greetingInk: color(hex: 0xFFFFFF),
        mutedInk: color(hex: 0xEBEBEB),
        placeholderInk: color(hex: 0xEBEBEB),
        userBubbleFill: color(hex: 0x3A3214),
        userBubbleInk: color(hex: 0xFFFFFF),
        userBubbleStroke: color(hex: 0xFFE680),
        userBubbleStrokeWidth: 1.5,
        userBubbleRadius: 22,
        replyInk: color(hex: 0xFFFFFF),
        replyFill: color(hex: 0x000000),
        replyStroke: color(hex: 0x000000),
        replyStrokeWidth: 0,
        replyRadius: 0,
        replyUsesCard: false,
        replyAccent: color(hex: 0xFFFFFF),
        replyAccentWidth: 3,
        replyUsesElevation: false,
        controlFill: color(hex: 0x000000),
        controlStroke: color(hex: 0xFFFFFF),
        controlStrokeWidth: 2,
        listenFill: color(hex: 0x000000),
        listenStroke: color(hex: 0xFFFFFF),
        composerFill: color(hex: 0x000000),
        composerStroke: color(hex: 0xFFFFFF),
        composerStrokeWidth: 2,
        composerRadius: 36,
        sendFill: color(hex: 0xFFFFFF),
        sendArrow: color(hex: 0x000000),
        sendFillDisabled: color(hex: 0x3A3A3A),
        sendArrowDisabled: color(hex: 0xFFFFFF),
        chrome: .outlined,
        keycapEdge: color(hex: 0x000000),
        shadow: color(hex: 0x000000).opacity(0),
        greetingDesign: .default,
        bodyDesign: .default,
        controlDesign: .default,
        greetingWeight: .medium,
        bodyWeight: .medium,
        controlWeight: .semibold,
        greetingPointSize: 23,
        bodyPointSize: 19
    )

    static let warmPaperLight = QuinnTheme(
        style: .warmPaper,
        background: color(hex: 0xFAF7F2),
        ink: color(hex: 0x1C1B18),
        greetingInk: color(hex: 0x524D45),
        mutedInk: color(hex: 0x524D45),
        placeholderInk: color(hex: 0x524D45),
        userBubbleFill: color(hex: 0xF0EBE1),
        userBubbleInk: color(hex: 0x1C1B18),
        userBubbleStroke: color(hex: 0xDDD5C7),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 22,
        replyInk: color(hex: 0x1C1B18),
        replyFill: color(hex: 0xFAF7F2),
        replyStroke: color(hex: 0xFAF7F2),
        replyStrokeWidth: 0,
        replyRadius: 0,
        replyUsesCard: false,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: false,
        controlFill: color(hex: 0xF0EBE1),
        controlStroke: color(hex: 0xDDD5C7),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0xF0EBE1),
        listenStroke: color(hex: 0xDDD5C7),
        composerFill: color(hex: 0xF0EBE1),
        composerStroke: color(hex: 0xDDD5C7),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0x2F5D46),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0xD5D0C6),
        sendArrowDisabled: color(hex: 0x1C1B18),
        chrome: .linen,
        keycapEdge: color(hex: 0xFAF7F2),
        shadow: color(hex: 0x1C1B18).opacity(0),
        greetingDesign: .serif,
        bodyDesign: .serif,
        controlDesign: .default,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )

    static let warmPaperDark = QuinnTheme(
        style: .warmPaper,
        background: color(hex: 0x191714),
        ink: color(hex: 0xF5EFE6),
        greetingInk: color(hex: 0xC9C0B3),
        mutedInk: color(hex: 0xC9C0B3),
        placeholderInk: color(hex: 0xC9C0B3),
        userBubbleFill: color(hex: 0x26231E),
        userBubbleInk: color(hex: 0xF5EFE6),
        userBubbleStroke: color(hex: 0x3A352E),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 22,
        replyInk: color(hex: 0xF5EFE6),
        replyFill: color(hex: 0x191714),
        replyStroke: color(hex: 0x191714),
        replyStrokeWidth: 0,
        replyRadius: 0,
        replyUsesCard: false,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: false,
        controlFill: color(hex: 0x26231E),
        controlStroke: color(hex: 0x3A352E),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0x26231E),
        listenStroke: color(hex: 0x3A352E),
        composerFill: color(hex: 0x26231E),
        composerStroke: color(hex: 0x3A352E),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0x2F5D46),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0x3A352E),
        sendArrowDisabled: color(hex: 0xF5EFE6),
        chrome: .linen,
        keycapEdge: color(hex: 0x191714),
        shadow: color(hex: 0x000000).opacity(0),
        greetingDesign: .serif,
        bodyDesign: .serif,
        controlDesign: .default,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )

    static let liquidGlassLight = QuinnTheme(
        style: .liquidGlass,
        background: color(hex: 0xF4F4F6),
        ink: color(hex: 0x111111),
        greetingInk: color(hex: 0x3A3A3A),
        mutedInk: color(hex: 0x3A3A3A),
        placeholderInk: color(hex: 0x3A3A3A),
        userBubbleFill: color(hex: 0xFFFFFF),
        userBubbleInk: color(hex: 0x111111),
        userBubbleStroke: color(hex: 0xC7C7C7),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 22,
        replyInk: color(hex: 0x111111),
        replyFill: color(hex: 0xFFFFFF),
        replyStroke: color(hex: 0xE4E4E8),
        replyStrokeWidth: 1,
        replyRadius: 22,
        replyUsesCard: true,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: true,
        controlFill: color(hex: 0xFFFFFF),
        controlStroke: color(hex: 0xC7C7C7),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0xFFFFFF),
        listenStroke: color(hex: 0xC7C7C7),
        composerFill: color(hex: 0xFFFFFF),
        composerStroke: color(hex: 0xC7C7C7),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0x111111),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0xD1D1D1),
        sendArrowDisabled: color(hex: 0x111111),
        chrome: .glass,
        keycapEdge: color(hex: 0xF4F4F6),
        shadow: color(hex: 0x111111).opacity(0.08),
        greetingDesign: .default,
        bodyDesign: .default,
        controlDesign: .default,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )

    static let liquidGlassDark = QuinnTheme(
        style: .liquidGlass,
        background: color(hex: 0x000000),
        ink: color(hex: 0xFFFFFF),
        greetingInk: color(hex: 0xEBEBEB),
        mutedInk: color(hex: 0xEBEBEB),
        placeholderInk: color(hex: 0xEBEBEB),
        userBubbleFill: color(hex: 0x2C2C2C),
        userBubbleInk: color(hex: 0xFFFFFF),
        userBubbleStroke: color(hex: 0x8E8E8E),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 22,
        replyInk: color(hex: 0xFFFFFF),
        replyFill: color(hex: 0x2C2C2C),
        replyStroke: color(hex: 0x3A3A3A),
        replyStrokeWidth: 1,
        replyRadius: 22,
        replyUsesCard: true,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: true,
        controlFill: color(hex: 0x2C2C2C),
        controlStroke: color(hex: 0x8E8E8E),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0x2C2C2C),
        listenStroke: color(hex: 0x8E8E8E),
        composerFill: color(hex: 0x2C2C2C),
        composerStroke: color(hex: 0x8E8E8E),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0xFFFFFF),
        sendArrow: color(hex: 0x000000),
        sendFillDisabled: color(hex: 0x3A3A3A),
        sendArrowDisabled: color(hex: 0xFFFFFF),
        chrome: .glass,
        keycapEdge: color(hex: 0x000000),
        shadow: color(hex: 0x000000).opacity(0.35),
        greetingDesign: .default,
        bodyDesign: .default,
        controlDesign: .default,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )

    static let tactileCeramicLight = QuinnTheme(
        style: .tactileCeramic,
        background: color(hex: 0xECE9E2),
        ink: color(hex: 0x1A1815),
        greetingInk: color(hex: 0x4A453E),
        mutedInk: color(hex: 0x4A453E),
        placeholderInk: color(hex: 0x4A453E),
        userBubbleFill: color(hex: 0xE2DDD3),
        userBubbleInk: color(hex: 0x1A1815),
        userBubbleStroke: color(hex: 0xD8D3C8),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 22,
        replyInk: color(hex: 0x1A1815),
        replyFill: color(hex: 0xECE9E2),
        replyStroke: color(hex: 0xECE9E2),
        replyStrokeWidth: 0,
        replyRadius: 0,
        replyUsesCard: false,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: false,
        controlFill: color(hex: 0xFFFFFF),
        controlStroke: color(hex: 0xD8D3C8),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0xFFFFFF),
        listenStroke: color(hex: 0xD8D3C8),
        composerFill: color(hex: 0xFFFFFF),
        composerStroke: color(hex: 0xD8D3C8),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0x8F3E23),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0xD5CFC3),
        sendArrowDisabled: color(hex: 0x1A1815),
        chrome: .keycap,
        keycapEdge: color(hex: 0xD5CFC3),
        shadow: color(hex: 0x1A1815).opacity(0.12),
        greetingDesign: .rounded,
        bodyDesign: .rounded,
        controlDesign: .rounded,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )

    static let tactileCeramicDark = QuinnTheme(
        style: .tactileCeramic,
        background: color(hex: 0x1C1B18),
        ink: color(hex: 0xF4F1EA),
        greetingInk: color(hex: 0xC9C2B6),
        mutedInk: color(hex: 0xC9C2B6),
        placeholderInk: color(hex: 0xC9C2B6),
        userBubbleFill: color(hex: 0x33302A),
        userBubbleInk: color(hex: 0xF4F1EA),
        userBubbleStroke: color(hex: 0x3D3A34),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 22,
        replyInk: color(hex: 0xF4F1EA),
        replyFill: color(hex: 0x1C1B18),
        replyStroke: color(hex: 0x1C1B18),
        replyStrokeWidth: 0,
        replyRadius: 0,
        replyUsesCard: false,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: false,
        controlFill: color(hex: 0x2A2824),
        controlStroke: color(hex: 0x3D3A34),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0x2A2824),
        listenStroke: color(hex: 0x3D3A34),
        composerFill: color(hex: 0x2A2824),
        composerStroke: color(hex: 0x3D3A34),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0x8F3E23),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0x3D3A34),
        sendArrowDisabled: color(hex: 0xF4F1EA),
        chrome: .keycap,
        keycapEdge: color(hex: 0x12110F),
        shadow: color(hex: 0x000000).opacity(0.45),
        greetingDesign: .rounded,
        bodyDesign: .rounded,
        controlDesign: .rounded,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )

    static let calmBotanicalLight = QuinnTheme(
        style: .calmBotanical,
        background: color(hex: 0xF1F5F2),
        ink: color(hex: 0x172B22),
        greetingInk: color(hex: 0x2F4A3C),
        mutedInk: color(hex: 0x2F4A3C),
        placeholderInk: color(hex: 0x2F4A3C),
        userBubbleFill: color(hex: 0xDDE8E0),
        userBubbleInk: color(hex: 0x172B22),
        userBubbleStroke: color(hex: 0xD4E0D8),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 26,
        replyInk: color(hex: 0x172B22),
        replyFill: color(hex: 0xFFFFFF),
        replyStroke: color(hex: 0xD4E0D8),
        replyStrokeWidth: 1,
        replyRadius: 26,
        replyUsesCard: true,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: true,
        controlFill: color(hex: 0xE2ECE5),
        controlStroke: color(hex: 0xD4E0D8),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0xE2ECE5),
        listenStroke: color(hex: 0xD4E0D8),
        composerFill: color(hex: 0xFFFFFF),
        composerStroke: color(hex: 0xD4E0D8),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0x1F4E3D),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0xD4E0D8),
        sendArrowDisabled: color(hex: 0x172B22),
        chrome: .botanical,
        keycapEdge: color(hex: 0xF1F5F2),
        shadow: color(hex: 0x172B22).opacity(0.10),
        greetingDesign: .default,
        bodyDesign: .default,
        controlDesign: .default,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )

    static let calmBotanicalDark = QuinnTheme(
        style: .calmBotanical,
        background: color(hex: 0x121C17),
        ink: color(hex: 0xEAF2EC),
        greetingInk: color(hex: 0xB7C9BE),
        mutedInk: color(hex: 0xB7C9BE),
        placeholderInk: color(hex: 0xB7C9BE),
        userBubbleFill: color(hex: 0x22362C),
        userBubbleInk: color(hex: 0xEAF2EC),
        userBubbleStroke: color(hex: 0x2B3F35),
        userBubbleStrokeWidth: 1,
        userBubbleRadius: 26,
        replyInk: color(hex: 0xEAF2EC),
        replyFill: color(hex: 0x1A2922),
        replyStroke: color(hex: 0x2B3F35),
        replyStrokeWidth: 1,
        replyRadius: 26,
        replyUsesCard: true,
        replyAccent: nil,
        replyAccentWidth: 0,
        replyUsesElevation: true,
        controlFill: color(hex: 0x22362C),
        controlStroke: color(hex: 0x2B3F35),
        controlStrokeWidth: 1,
        listenFill: color(hex: 0x22362C),
        listenStroke: color(hex: 0x2B3F35),
        composerFill: color(hex: 0x1A2922),
        composerStroke: color(hex: 0x2B3F35),
        composerStrokeWidth: 1,
        composerRadius: 36,
        sendFill: color(hex: 0x275C4C),
        sendArrow: color(hex: 0xFFFFFF),
        sendFillDisabled: color(hex: 0x2B3F35),
        sendArrowDisabled: color(hex: 0xEAF2EC),
        chrome: .botanical,
        keycapEdge: color(hex: 0x121C17),
        shadow: color(hex: 0x000000).opacity(0.35),
        greetingDesign: .default,
        bodyDesign: .default,
        controlDesign: .default,
        greetingWeight: .regular,
        bodyWeight: .regular,
        controlWeight: .medium,
        greetingPointSize: 22,
        bodyPointSize: 17
    )
}

struct QuinnCapsuleChrome: ViewModifier {
    var theme: QuinnTheme
    var reduceTransparency: Bool
    var fill: Color
    var stroke: Color
    var strokeWidth: CGFloat

    func body(content: Content) -> some View {
        if theme.usesGlass && !reduceTransparency {
            content.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
                .background(fill, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(stroke, lineWidth: strokeWidth)
                }
                .modifier(QuinnSurfaceLift(theme: theme, shape: .capsule))
        }
    }
}

struct QuinnCircleChrome: ViewModifier {
    var theme: QuinnTheme
    var reduceTransparency: Bool

    func body(content: Content) -> some View {
        if theme.usesGlass && !reduceTransparency {
            content.glassEffect(.regular.interactive(), in: .circle)
        } else {
            content
                .background(theme.controlFill, in: Circle())
                .overlay {
                    Circle().strokeBorder(theme.controlStroke, lineWidth: theme.controlStrokeWidth)
                }
                .modifier(QuinnSurfaceLift(theme: theme, shape: .circle))
        }
    }
}

struct QuinnCardChrome: ViewModifier {
    var theme: QuinnTheme
    var reduceTransparency: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: theme.replyRadius, style: .continuous)
        if theme.usesGlass && !reduceTransparency {
            content.glassEffect(.regular, in: .rect(cornerRadius: theme.replyRadius))
        } else {
            content
                .background(theme.replyFill, in: shape)
                .overlay {
                    shape.strokeBorder(theme.replyStroke, lineWidth: theme.replyStrokeWidth)
                }
                .shadow(
                    color: theme.replyUsesElevation ? theme.shadow : .clear,
                    radius: theme.replyUsesElevation ? 10 : 0,
                    y: theme.replyUsesElevation ? 3 : 0
                )
        }
    }
}

enum QuinnLiftShape {
    case capsule
    case circle
}

struct QuinnSurfaceLift: ViewModifier {
    var theme: QuinnTheme
    var shape: QuinnLiftShape = .capsule

    func body(content: Content) -> some View {
        switch theme.chrome {
        case .keycap:
            content
                .background(alignment: .bottom) {
                    keycapEdge
                }
                .shadow(color: theme.shadow, radius: 5, y: 2)
        case .botanical:
            content.shadow(color: theme.shadow, radius: 8, y: 2)
        case .outlined, .linen, .glass:
            content
        }
    }

    @ViewBuilder
    private var keycapEdge: some View {
        switch shape {
        case .capsule:
            Capsule()
                .fill(theme.keycapEdge)
                .offset(y: 3)
        case .circle:
            Circle()
                .fill(theme.keycapEdge)
                .offset(y: 3)
        }
    }
}
