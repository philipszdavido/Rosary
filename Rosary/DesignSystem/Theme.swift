//
//  Theme.swift
//  Rosary
//
//  Monochrome, editorial design language: ink on paper, serif headlines,
//  organic blobs and fine dot/hatch textures.
//

import SwiftUI

// MARK: - Palette

extension Color {
    /// Primary foreground: near-black on light, near-white on dark.
    static let ink = Color.adaptiveWhite(light: 0.04, dark: 0.96)
    /// Page background.
    static let paper = Color.adaptiveWhite(light: 1.0, dark: 0.05)
    /// Soft neutral used for cards and highlights.
    static let mist = Color.adaptiveWhite(light: 0.94, dark: 0.13)
    /// Secondary text.
    static let inkSecondary = Color.adaptiveWhite(light: 0.38, dark: 0.62)
    /// Tertiary text.
    static let inkTertiary = Color.adaptiveWhite(light: 0.72, dark: 0.36)
    /// Hairline separators.
    static let hairline = Color.adaptiveAlpha(light: 0.09, dark: 0.12)
}

// MARK: - Typography

extension Font {
    /// Big editorial serif headline (e.g. "Step-by-step Guide").
    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .bold)
    }

    /// Serif headline at a fixed size that still scales with Dynamic Type.
    static func serif(_ size: CGFloat, weight: Font.Weight = .bold, relativeTo style: Font.TextStyle = .title) -> Font {
        .system(size: scaledFontSize(size, relativeTo: style), weight: weight, design: .serif)
    }

    /// Small, tracked, uppercase label used for kicker text and buttons.
    static let kicker = Font.system(.caption, design: .default, weight: .semibold)
}

extension View {
    /// Uppercase tracked label style ("NEXT STEP", "STEP 1/12").
    func kickerStyle(_ color: Color = .inkSecondary) -> some View {
        self.font(.kicker)
            .textCase(.uppercase)
            .tracking(1.2)
            .foregroundStyle(color)
    }

    /// Standard horizontal page margin.
    func pageMargin() -> some View {
        self.padding(.horizontal, 24)
    }
}

// MARK: - Metrics

enum Metrics {
    static let page: CGFloat = 24
    static let corner: CGFloat = 6
    static let buttonHeight: CGFloat = 52
}
