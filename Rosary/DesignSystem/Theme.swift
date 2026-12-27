//
//  Theme.swift
//  Rosary
//
//  Monochrome, editorial design language: ink on paper, serif headlines,
//  organic blobs and fine dot/hatch textures.
//

import SwiftUI
import UIKit

// MARK: - Palette

extension Color {
    /// Primary foreground: near-black on light, near-white on dark.
    static let ink = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(white: 0.96, alpha: 1)
        : UIColor(white: 0.04, alpha: 1) })

    /// Page background.
    static let paper = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(white: 0.05, alpha: 1)
        : UIColor.white })

    /// Soft neutral used for the backdrop circles and cards.
    static let mist = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(white: 0.13, alpha: 1)
        : UIColor(white: 0.94, alpha: 1) })

    /// Secondary text.
    static let inkSecondary = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(white: 0.62, alpha: 1)
        : UIColor(white: 0.38, alpha: 1) })

    /// Tertiary text / hairlines.
    static let inkTertiary = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(white: 0.36, alpha: 1)
        : UIColor(white: 0.72, alpha: 1) })

    /// Hairline separators.
    static let hairline = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(white: 1, alpha: 0.12)
        : UIColor(white: 0, alpha: 0.09) })
}

// MARK: - Typography

extension Font {
    /// Big editorial serif headline (e.g. "Step-by-step Guide").
    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .bold)
    }

    /// Serif headline at a fixed size that still scales with Dynamic Type.
    static func serif(_ size: CGFloat, weight: Font.Weight = .bold, relativeTo style: Font.TextStyle = .title) -> Font {
        let scaled = UIFontMetrics(forTextStyle: style.uiKit).scaledValue(for: size)
        return .system(size: scaled, weight: weight, design: .serif)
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

extension Font.TextStyle {
    var uiKit: UIFont.TextStyle {
        switch self {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }
}

// MARK: - Metrics

enum Metrics {
    static let page: CGFloat = 24
    static let corner: CGFloat = 6
    static let buttonHeight: CGFloat = 52
}
