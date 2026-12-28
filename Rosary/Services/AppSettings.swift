//
//  AppSettings.swift
//  Rosary
//
//  App-wide preferences. `@Observable` gives per-property tracking, so a view
//  only re-renders when a setting it actually reads changes.
//

import SwiftUI
import AVFoundation

enum AppTheme: Int, CaseIterable, Identifiable {
    case light = 0, dark = 1, system = 2
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        case .system: return "System"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

@Observable
final class AppSettings {

    @ObservationIgnored private let defaults: UserDefaults

    var theme: AppTheme { didSet { defaults.set(theme.rawValue, forKey: Keys.theme) } }
    var highlightColor: Color { didSet { defaults.setColor(highlightColor, forKey: Keys.highlightColor) } }
    var showBeadCounting: Bool { didSet { defaults.set(showBeadCounting, forKey: Keys.showBeadCounting) } }
    var voice: String? { didSet { defaults.set(voice, forKey: Keys.voice) } }
    var speakAloud: Bool { didSet { defaults.set(speakAloud, forKey: Keys.speakAloud) } }
    var voiceRate: Float { didSet { defaults.set(voiceRate, forKey: Keys.voiceRate) } }
    /// Reading text scale, 0.85 … 1.5.
    var textScale: Double { didSet { defaults.set(textScale, forKey: Keys.textScale) } }
    var favorites: Set<String> { didSet { defaults.set(Array(favorites), forKey: Keys.favorites) } }

    private enum Keys {
        static let theme = "theme"
        static let highlightColor = "highlightColor"
        static let showBeadCounting = "showBeadCounting"
        static let voice = "voice"
        static let speakAloud = "speakAloud"
        static let voiceRate = "voiceRate"
        static let textScale = "textScale"
        static let favorites = "favorites"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        theme = (defaults.object(forKey: Keys.theme) as? Int).flatMap(AppTheme.init(rawValue:)) ?? .system
        highlightColor = defaults.color(forKey: Keys.highlightColor) ?? .orange
        showBeadCounting = defaults.object(forKey: Keys.showBeadCounting) as? Bool ?? true
        speakAloud = defaults.object(forKey: Keys.speakAloud) as? Bool ?? true
        voiceRate = defaults.object(forKey: Keys.voiceRate) as? Float ?? 0.45
        textScale = defaults.object(forKey: Keys.textScale) as? Double ?? 1.0
        favorites = Set(defaults.stringArray(forKey: Keys.favorites) ?? [])

        // Drop a stored voice identifier that no longer exists on this device.
        let stored = defaults.string(forKey: Keys.voice)
        voice = stored.flatMap { AVSpeechSynthesisVoice(identifier: $0) != nil ? $0 : nil }
    }

    func isFavorite(_ key: String) -> Bool { favorites.contains(key) }

    func toggleFavorite(_ key: String) {
        if favorites.contains(key) { favorites.remove(key) } else { favorites.insert(key) }
    }
}

private extension UserDefaults {
    func setColor(_ color: Color, forKey key: String) {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: PlatformColor(color), requiringSecureCoding: true) {
            set(data, forKey: key)
        }
    }

    func color(forKey key: String) -> Color? {
        guard let data = data(forKey: key),
              let c = try? NSKeyedUnarchiver.unarchivedObject(ofClass: PlatformColor.self, from: data) else { return nil }
        return Color(platformColor: c)
    }
}
