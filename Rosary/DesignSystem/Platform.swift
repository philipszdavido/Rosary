//
//  Platform.swift
//  Rosary
//
//  The few places where iOS and macOS differ. Everything else is shared.
//

import SwiftUI

#if canImport(UIKit)
import UIKit
typealias PlatformColor = UIColor
#elseif canImport(AppKit)
import AppKit
typealias PlatformColor = NSColor
#endif

// MARK: - Colors

extension Color {
    init(platformColor: PlatformColor) {
        #if canImport(UIKit)
        self.init(uiColor: platformColor)
        #else
        self.init(nsColor: platformColor)
        #endif
    }

    /// A grey that adapts to light/dark appearance.
    static func adaptiveWhite(light: CGFloat, dark: CGFloat) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(white: dark, alpha: 1) : UIColor(white: light, alpha: 1) })
        #else
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(white: dark, alpha: 1) : NSColor(white: light, alpha: 1) })
        #endif
    }

    /// Black or white with an adaptive alpha (for hairlines).
    static func adaptiveAlpha(light: CGFloat, dark: CGFloat) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: dark) : UIColor(white: 0, alpha: light) })
        #else
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(white: 1, alpha: dark) : NSColor(white: 0, alpha: light) })
        #endif
    }
}

// MARK: - Type scaling

/// Scales a point size with Dynamic Type on iOS; macOS has no Dynamic Type.
func scaledFontSize(_ size: CGFloat, relativeTo style: Font.TextStyle) -> CGFloat {
    #if canImport(UIKit)
    let ui: UIFont.TextStyle
    switch style {
    case .largeTitle: ui = .largeTitle
    case .title: ui = .title1
    case .title2: ui = .title2
    case .title3: ui = .title3
    case .headline: ui = .headline
    case .subheadline: ui = .subheadline
    case .callout: ui = .callout
    case .footnote: ui = .footnote
    case .caption: ui = .caption1
    case .caption2: ui = .caption2
    default: ui = .body
    }
    return UIFontMetrics(forTextStyle: ui).scaledValue(for: size)
    #else
    return size
    #endif
}

// MARK: - Keep the screen awake while praying aloud

enum IdleTimer {
    #if os(macOS)
    private static var activity: NSObjectProtocol?
    #endif

    static func setDisabled(_ disabled: Bool) {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = disabled
        #elseif os(macOS)
        if disabled, activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(
                options: [.idleDisplaySleepDisabled, .userInitiated], reason: "Praying aloud")
        } else if !disabled, let a = activity {
            ProcessInfo.processInfo.endActivity(a)
            activity = nil
        }
        #endif
    }
}

// MARK: - View modifiers

extension View {
    /// Inline navigation title on iOS; no-op on macOS.
    @ViewBuilder func inlineNavigationTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    /// Hides the navigation bar on iOS (the screen draws its own masthead); no-op on macOS.
    @ViewBuilder func hidesNavigationBar() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }

    /// Full-bleed reader: hides system bars on iOS; hides the duplicate back button on macOS.
    @ViewBuilder func readerChrome() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
            .toolbar(.hidden, for: .tabBar)
        #else
        self.navigationBarBackButtonHidden(true)
        #endif
    }

    /// Full-screen cover on iOS; a roomy sheet on macOS.
    @ViewBuilder func readerCover<Item: Identifiable, Content: View>(
        item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        #if os(iOS)
        self.fullScreenCover(item: item, content: content)
        #else
        self.sheet(item: item) { content($0).frame(minWidth: 620, idealWidth: 720, minHeight: 680, idealHeight: 820) }
        #endif
    }

    /// Search field that stays visible on iOS; standard toolbar search on macOS.
    @ViewBuilder func pinnedSearchable(text: Binding<String>, prompt: String) -> some View {
        #if os(iOS)
        self.searchable(text: text, placement: .navigationBarDrawer(displayMode: .always), prompt: prompt)
        #else
        self.searchable(text: text, prompt: prompt)
        #endif
    }

    /// Caps line length on wide windows (Mac, iPad) and centres the content.
    func readableWidth(_ maxWidth: CGFloat = 760) -> some View {
        self.frame(maxWidth: maxWidth).frame(maxWidth: .infinity)
    }

    /// Window-toolbar title on macOS; iOS screens draw their own headings.
    @ViewBuilder func macNavigationTitle(_ title: String) -> some View {
        #if os(macOS)
        self.navigationTitle(title)
        #else
        self
        #endif
    }

    /// Gives sheets a sensible size on macOS (iOS sizes them itself).
    @ViewBuilder func macSheetFrame(width: CGFloat = 560, height: CGFloat = 680) -> some View {
        #if os(macOS)
        self.frame(minWidth: width, idealWidth: width, minHeight: height, idealHeight: height)
        #else
        self
        #endif
    }
}
