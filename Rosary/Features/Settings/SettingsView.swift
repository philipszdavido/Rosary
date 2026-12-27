//
//  SettingsView.swift
//  Rosary
//

import SwiftUI
import AVFoundation

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Preferences").kickerStyle()
                        Text("Settings").font(.serif(40, relativeTo: .largeTitle)).foregroundStyle(Color.ink)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 8, trailing: 0))
                }

                Section("Appearance") {
                    Picker("Theme", selection: $settings.theme) {
                        ForEach(AppTheme.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    ColorPicker("Spoken-word highlight", selection: $settings.highlightColor, supportsOpacity: false)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Reading size")
                            Spacer()
                            Text("\(Int((settings.textScale * 100).rounded()))%")
                                .monospacedDigit().foregroundStyle(Color.inkSecondary)
                        }
                        Slider(value: $settings.textScale, in: 0.85...1.5, step: 0.05) {
                            Text("Reading size")
                        } minimumValueLabel: {
                            Image(systemName: "textformat.size.smaller")
                        } maximumValueLabel: {
                            Image(systemName: "textformat.size.larger")
                        }
                        Text("Hail Mary, full of grace, the Lord is with thee.")
                            .font(.system(size: 18 * settings.textScale))
                            .foregroundStyle(Color.inkSecondary)
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Toggle("Read prayers aloud", isOn: $settings.speakAloud)
                    NavigationLink {
                        VoicePickerView()
                    } label: {
                        LabeledContent("Voice", value: currentVoiceName)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Speaking pace")
                            Spacer()
                            Text(paceLabel).foregroundStyle(Color.inkSecondary)
                        }
                        Slider(value: $settings.voiceRate, in: 0.3...0.6, step: 0.01) {
                            Text("Speaking pace")
                        } minimumValueLabel: {
                            Image(systemName: "tortoise")
                        } maximumValueLabel: {
                            Image(systemName: "hare")
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Speech")
                } footer: {
                    Text("When reading aloud is off, words are still highlighted at a natural praying pace.")
                }

                Section("Rosary") {
                    Toggle("Show bead counter", isOn: $settings.showBeadCounting)
                }

                Section {
                    NavigationLink("About") { AboutView() }
                }
            }
            .tint(Color.ink)
            .scrollContentBackground(.hidden)
            .background(Color.paper)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var currentVoiceName: String {
        settings.voice.flatMap(AVSpeechSynthesisVoice.init(identifier:))?.name ?? "System default"
    }

    private var paceLabel: String {
        switch settings.voiceRate {
        case ..<0.4: return "Slow"
        case ..<0.5: return "Gentle"
        case ..<0.55: return "Natural"
        default: return "Brisk"
        }
    }
}

// MARK: - Voices

struct VoicePickerView: View {
    @Environment(AppSettings.self) private var settings
    @State private var showAllLanguages = false

    /// Loaded once per screen; `speechVoices()` is relatively expensive.
    @State private var voices: [AVSpeechSynthesisVoice] = []

    private var languagePrefix: String {
        String(AVSpeechSynthesisVoice.currentLanguageCode().prefix(2))
    }

    private var grouped: [(String, [AVSpeechSynthesisVoice])] {
        let visible = showAllLanguages ? voices : voices.filter { $0.language.hasPrefix(languagePrefix) }
        let dict = Dictionary(grouping: visible, by: \.language)
        return dict.keys.sorted().map { lang in
            (lang, dict[lang]!.sorted { ($0.quality.rawValue, $1.name) > ($1.quality.rawValue, $0.name) })
        }
    }

    var body: some View {
        List {
            Section {
                row(name: "System default", detail: nil, id: nil, voice: nil)
                Toggle("Show all languages", isOn: $showAllLanguages)
            }
            ForEach(grouped, id: \.0) { lang, list in
                Section(Locale.current.localizedString(forIdentifier: lang) ?? lang) {
                    ForEach(list, id: \.identifier) { v in
                        row(name: v.name, detail: qualityLabel(v.quality), id: v.identifier, voice: v)
                    }
                }
            }
        }
        .tint(Color.ink)
        .navigationTitle("Voice")
        .navigationBarTitleDisplayMode(.inline)
        .task { if voices.isEmpty { voices = AVSpeechSynthesisVoice.speechVoices() } }
    }

    private func row(name: String, detail: String?, id: String?, voice: AVSpeechSynthesisVoice?) -> some View {
        HStack {
            Button {
                settings.voice = id
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name).foregroundStyle(Color.ink)
                        if let detail { Text(detail).font(.caption).foregroundStyle(Color.inkSecondary) }
                    }
                    Spacer()
                    if settings.voice == id {
                        Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Color.ink)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let voice {
                Button {
                    VoicePreview.play(voice, rate: settings.voiceRate)
                } label: {
                    Image(systemName: "play.circle").font(.title3).foregroundStyle(Color.ink)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Preview \(name)")
            }
        }
    }

    private func qualityLabel(_ q: AVSpeechSynthesisVoiceQuality) -> String {
        switch q {
        case .premium: return "Premium"
        case .enhanced: return "Enhanced"
        default: return "Standard"
        }
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                EditorialArt(style: .cover).frame(height: 220)
                Text("Rosary Companion").font(.serif(32, relativeTo: .largeTitle)).foregroundStyle(Color.ink)
                Text("Pray the Holy Rosary and the Church's traditional prayers, read aloud or at your own pace, and compose prayers of your own.")
                    .foregroundStyle(Color.inkSecondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Made by Chidume Nnamdi")
                    Text("kurtwanger40@gmail.com")
                }
                .font(.footnote).foregroundStyle(Color.inkSecondary).padding(.top, 8)
            }
            .pageMargin()
            .padding(.vertical, 16)
        }
        .background(Color.paper)
        .navigationBarTitleDisplayMode(.inline)
    }
}
