//
//  ReaderView.swift
//  Rosary
//
//  One reader for everything: single prayers (dot-grid layout) and guided
//  series / rosaries (blob header, bead strip, NEXT STEP).
//

import SwiftUI
import UIKit

struct ReaderView: View {
    @State private var session: ReaderSession
    @State private var player: PrayerPlayer
    @State private var beads: BeadMap
    @State private var showSteps = false

    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    init(session: ReaderSession) {
        _session = State(initialValue: session)
        _player = State(initialValue: PrayerPlayer(steps: session.steps))
        _beads = State(initialValue: BeadMap(steps: session.steps))
    }

    private var stepTitle: String {
        if session.isSingle { return session.kicker }
        if player.isFinished { return "Complete" }
        return "Step \(player.index + 1)/\(player.steps.count)"
    }

    var body: some View {
        VStack(spacing: 0) {
            ReaderHeader(
                title: stepTitle,
                isBookmarked: settings.isFavorite(session.favoriteKey),
                onBack: { dismiss() },
                onBookmark: { settings.toggleFavorite(session.favoriteKey) },
                menu: { menuContent }
            )
            if !session.isSingle {
                ProgressHairline(progress: player.progress)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    Color.clear.frame(height: 0).id("top")
                    if session.isSingle {
                        SingleLayout(session: session, player: player)
                    } else {
                        SeriesLayout(session: session, player: player, beads: beads,
                                     showBeads: settings.showBeadCounting)
                    }
                }
                .scrollIndicators(.hidden)
                // Each step starts at the top, even after a long prayer.
                .onChange(of: player.index) { proxy.scrollTo("top", anchor: .top) }
            }

            if !session.isSingle {
                SeriesControls(player: player, onDone: { dismiss() })
            }
        }
        .background(Color.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .sheet(isPresented: $showSteps) {
            StepsOutline(steps: player.steps, current: player.index) { player.jump(to: $0) }
                .presentationDetents([.medium, .large])
        }
        .onAppear { configurePlayer() }
        .onChange(of: settings.speakAloud) { configurePlayer() }
        .onChange(of: settings.voiceRate) { configurePlayer() }
        .onChange(of: settings.voice) { configurePlayer() }
        .onChange(of: player.isPlaying) { _, playing in
            UIApplication.shared.isIdleTimerDisabled = playing
        }
        .onDisappear {
            player.teardown()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .sensoryFeedback(.impact(weight: .light), trigger: player.index)
        .sensoryFeedback(.success, trigger: player.isFinished) { _, new in new }
    }

    private func configurePlayer() {
        player.configure(voice: settings.voice, rate: settings.voiceRate, speakAloud: settings.speakAloud)
    }

    @ViewBuilder private var menuContent: some View {
        @Bindable var settings = settings
        if !session.isSingle {
            Button { showSteps = true } label: { Label("All steps", systemImage: "list.number") }
        }
        if let current = session.mysterySet {
            Picker(selection: Binding(get: { current }, set: { changeMysteries($0) })) {
                ForEach(MysterySet.allCases) { set in
                    Text(set.title).tag(set)
                }
            } label: {
                Label("Mysteries", systemImage: "sparkles")
            }
            .pickerStyle(.menu)
        }
        Section("Reading") {
            Toggle(isOn: $settings.speakAloud) { Label("Read aloud", systemImage: "speaker.wave.2") }
            Button { settings.textScale = min(1.5, settings.textScale + 0.1) } label: {
                Label("Larger text", systemImage: "textformat.size.larger")
            }
            .disabled(settings.textScale >= 1.5)
            Button { settings.textScale = max(0.85, settings.textScale - 0.1) } label: {
                Label("Smaller text", systemImage: "textformat.size.smaller")
            }
            .disabled(settings.textScale <= 0.85)
        }
        if !session.isSingle {
            Button { player.restart() } label: { Label("Start over", systemImage: "arrow.counterclockwise") }
        }
        ShareLink(item: shareText) { Label("Share text", systemImage: "square.and.arrow.up") }
    }

    private var shareText: String {
        if session.isSingle, let p = session.steps.first { return "\(p.name)\n\n\(p.data)" }
        return player.current.map { "\($0.name)\n\n\($0.data)" } ?? session.title
    }

    private func changeMysteries(_ set: MysterySet) {
        let new = ReaderSession.rosary(set)
        session = new
        beads = BeadMap(steps: new.steps)
        player.load(new.steps)
    }
}

// MARK: - Progress

private struct ProgressHairline: View {
    let progress: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.hairline)
                Rectangle().fill(Color.ink).frame(width: geo.size.width * progress)
            }
        }
        .frame(height: 2)
        .animation(.snappy, value: progress)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(progress * 100)) percent")
    }
}

// MARK: - Single prayer layout (design screen 2)

private struct SingleLayout: View {
    let session: ReaderSession
    let player: PrayerPlayer

    var body: some View {
        let prayer = session.steps[0]
        VStack(alignment: .leading, spacing: 0) {
            DotGrid(spacing: 10, radius: 0.85, color: .inkTertiary)
                .frame(height: 190)
                .padding(.top, 8)

            CircleIconButton(
                systemImage: player.isPlaying ? "pause.fill" : "play.fill",
                size: 44,
                accessibilityLabel: player.isPlaying ? "Pause" : "Listen"
            ) { player.togglePlay() }
            .padding(.top, 32)

            Text(prayer.name)
                .font(.serif(34, relativeTo: .largeTitle))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 24)

            HighlightedPrayerText(text: prayer.data, player: player)
                .padding(.top, 20)
                .padding(.bottom, 48)
        }
        .pageMargin()
    }
}

// MARK: - Series layout (design screen 3)

private struct SeriesLayout: View {
    let session: ReaderSession
    let player: PrayerPlayer
    let beads: BeadMap
    let showBeads: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if player.isFinished {
                FinishedHero(title: session.title)
            } else if let step = player.current {
                ZStack {
                    StepHero(title: step.name, kicker: session.kicker)
                        .id(player.index)
                        .transition(.opacity)
                }
                .animation(.easeInOut(duration: 0.2), value: player.index)

                VStack(alignment: .leading, spacing: 24) {
                    if showBeads, !beads.isEmpty {
                        BeadStrip(map: beads, steps: player.steps, index: player.index,
                                  isFinished: player.isFinished) { player.jump(to: $0) }
                    }
                    if let caption = step.caption {
                        Text(caption)
                            .font(.footnote)
                            .foregroundStyle(Color.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HighlightedPrayerText(text: step.data, player: player)
                }
                .pageMargin()
                .padding(.top, 24)
                .padding(.bottom, 32)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: player.isFinished)
    }
}

private struct StepHero: View {
    let title: String
    let kicker: String

    var body: some View {
        ZStack(alignment: .leading) {
            Blob(variant: 2).fill(Color.mist)
                .frame(width: 340, height: 230)
                .offset(x: 150, y: 10)
            DotGrid(spacing: 7, radius: 0.9, color: .inkTertiary)
                .frame(width: 110, height: 120)
                .offset(x: 250, y: -20)
            Blob(variant: 1).fill(Color.ink)
                .frame(width: 300, height: 250)
                .offset(x: -70)
            DotGrid(spacing: 7, radius: 1, color: .paper.opacity(0.85))
                .frame(width: 26, height: 56)
                .offset(x: 200, y: 82)
            VStack(alignment: .leading, spacing: 8) {
                Text(kicker).kickerStyle(.paper.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(title)
                    .font(.serif(30, relativeTo: .largeTitle))
                    .foregroundStyle(Color.paper)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 190, alignment: .leading)
            .padding(.leading, Metrics.page)
        }
        .frame(maxWidth: .infinity, minHeight: 250, maxHeight: 250, alignment: .leading)
        .clipped()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct FinishedHero: View {
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            EditorialArt(style: .cover).frame(height: 240)
            Text("Amen.")
                .font(.serif(44, relativeTo: .largeTitle))
                .foregroundStyle(Color.ink)
            Text("You have prayed \(title). Peace be with you.")
                .font(.body)
                .foregroundStyle(Color.inkSecondary)
        }
        .pageMargin()
        .padding(.top, 8)
    }
}

// MARK: - Controls

private struct SeriesControls: View {
    let player: PrayerPlayer
    var onDone: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            CircleIconButton(systemImage: "chevron.left", size: 52, filled: false,
                             accessibilityLabel: "Previous step") { player.previous() }
                .disabled(player.isFirst && !player.isFinished)
                .opacity(player.isFirst && !player.isFinished ? 0.3 : 1)

            CircleIconButton(systemImage: player.isPlaying ? "pause.fill" : "play.fill", size: 52,
                             accessibilityLabel: player.isPlaying ? "Pause" : "Read aloud") { player.togglePlay() }

            if player.isFinished {
                Button("Done", action: onDone).buttonStyle(.primary)
            } else {
                Button(player.isLast ? "Finish" : "Next step") { player.next() }
                    .buttonStyle(.primary)
            }
        }
        .pageMargin()
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Color.paper)
        .overlay(alignment: .top) { Rectangle().fill(Color.hairline).frame(height: 1) }
    }
}

// MARK: - Highlighted text

/// The only view that reads `player.wordRange`, so per-word updates stay local.
struct HighlightedPrayerText: View {
    let text: String
    let player: PrayerPlayer
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Text(attributed)
            .font(.system(size: 18 * settings.textScale))
            .lineSpacing(7 * settings.textScale)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
    }

    private var attributed: AttributedString {
        let ns = text as NSString
        guard let range = player.wordRange, player.status != .idle,
              range.location != NSNotFound, NSMaxRange(range) <= ns.length else {
            var a = AttributedString(text)
            a.foregroundColor = .ink
            return a
        }
        var spoken = AttributedString(ns.substring(to: range.location))
        spoken.foregroundColor = .ink
        var word = AttributedString(ns.substring(with: range))
        word.foregroundColor = settings.highlightColor
        word.underlineStyle = .single
        var rest = AttributedString(ns.substring(from: NSMaxRange(range)))
        rest.foregroundColor = .inkSecondary
        return spoken + word + rest
    }
}

// MARK: - Steps outline

private struct StepsOutline: View {
    let steps: [Prayer]
    let current: Int
    var onSelect: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    ForEach(steps.indices, id: \.self) { i in
                        Button {
                            onSelect(i)
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                Text("\(i + 1)")
                                    .font(.system(.footnote, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inkSecondary)
                                    .frame(width: 28, alignment: .trailing)
                                if steps[i].type == .bead {
                                    Circle().fill(Color.ink).frame(width: 6, height: 6)
                                }
                                Text(steps[i].name)
                                    .font(i == current ? .body.weight(.semibold) : .body)
                                    .foregroundStyle(Color.ink)
                                Spacer()
                                if i == current {
                                    Image(systemName: "arrow.left").font(.footnote).foregroundStyle(Color.ink)
                                }
                            }
                        }
                        .id(i)
                        .listRowBackground(i == current ? Color.mist : Color.paper)
                    }
                }
                .listStyle(.plain)
                .onAppear { proxy.scrollTo(current, anchor: .center) }
            }
            .navigationTitle("All steps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } }
            }
        }
        .tint(Color.ink)
    }
}
