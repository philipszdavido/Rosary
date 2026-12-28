//
//  PrayerPlayer.swift
//  Rosary
//
//  Drives a guided prayer session: a list of steps, the current step, and
//  text-to-speech with word-level progress for highlighting.
//
//  Performance: this is `@Observable`, so the per-word `wordRange` updates only
//  invalidate the one text view that reads it, not the whole screen.
//

import Foundation
import AVFoundation
import Observation

@MainActor
@Observable
final class PrayerPlayer {

    enum Status { case idle, playing, paused }

    private(set) var steps: [Prayer] = []
    private(set) var index = 0
    private(set) var status: Status = .idle
    private(set) var wordRange: NSRange?
    /// True once the last step has been completed.
    private(set) var isFinished = false

    // Configuration (not observed; read when an utterance starts).
    @ObservationIgnored var voiceIdentifier: String?
    @ObservationIgnored var rate: Float = AVSpeechUtteranceDefaultSpeechRate
    @ObservationIgnored var speakAloud = true

    @ObservationIgnored private let delegate = SynthDelegate()
    /// Created on first use so constructing a player is cheap.
    @ObservationIgnored private lazy var synth: AVSpeechSynthesizer = {
        let s = AVSpeechSynthesizer()
        s.delegate = delegate
        return s
    }()
    @ObservationIgnored private var hasSynth = false
    @ObservationIgnored private var currentUtterance: ObjectIdentifier?

    init(steps: [Prayer] = []) {
        self.steps = steps
        delegate.onRange = { [weak self] id, range in self?.handleRange(id, range) }
        delegate.onFinish = { [weak self] id in self?.handleFinish(id) }
    }

    // MARK: Derived

    var current: Prayer? { steps.indices.contains(index) ? steps[index] : nil }
    var isPlaying: Bool { status == .playing }
    var isFirst: Bool { index == 0 }
    var isLast: Bool { index >= steps.count - 1 }
    var progress: Double { steps.isEmpty ? 0 : Double(index + (isFinished ? 1 : 0)) / Double(steps.count) }

    // MARK: Setup

    func load(_ steps: [Prayer]) {
        stop()
        self.steps = steps
        index = 0
        isFinished = false
    }

    func configure(voice: String?, rate: Float, speakAloud: Bool) {
        self.voiceIdentifier = voice
        self.rate = rate
        self.speakAloud = speakAloud
    }

    // MARK: Transport

    func togglePlay() {
        switch status {
        case .playing: pause()
        case .paused: resume()
        case .idle:
            if isFinished { restart() }
            play()
        }
    }

    func play() {
        guard current != nil else { return }
        status = .playing
        speakCurrent()
    }

    func pause() {
        guard status == .playing else { return }
        synth.pauseSpeaking(at: .word)
        status = .paused
    }

    func resume() {
        guard status == .paused else { return }
        activateAudio()
        if !synth.continueSpeaking() { speakCurrent() }
        status = .playing
    }

    /// Stops speech and leaves the current step where it is.
    func stop() {
        currentUtterance = nil
        wordRange = nil
        status = .idle
        guard hasSynth else { return }
        if synth.isSpeaking || synth.isPaused { synth.stopSpeaking(at: .immediate) }
        status = .idle
        wordRange = nil
    }

    /// Call when the reader goes away.
    func teardown() {
        stop()
        #if os(iOS)
        DispatchQueue.global(qos: .utility).async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        #endif
    }

    func next() {
        guard !steps.isEmpty else { return }
        if isLast {
            stop()
            isFinished = true
            return
        }
        jump(to: index + 1)
    }

    func previous() {
        if isFinished { isFinished = false; return }
        guard index > 0 else { return }
        jump(to: index - 1)
    }

    /// Moves to a step. Keeps reading if a session was playing.
    func jump(to newIndex: Int) {
        guard steps.indices.contains(newIndex) else { return }
        let keepPlaying = status == .playing
        stop()
        isFinished = false
        index = newIndex
        if keepPlaying { play() }
    }

    func restart() {
        stop()
        isFinished = false
        index = 0
    }

    // MARK: Speech

    private func speakCurrent() {
        guard let step = current else { return }
        hasSynth = true
        if synth.isSpeaking || synth.isPaused {
            currentUtterance = nil
            synth.stopSpeaking(at: .immediate)
        }
        wordRange = nil
        activateAudio()

        let utterance = AVSpeechUtterance(string: step.data)
        utterance.voice = voiceIdentifier.flatMap(AVSpeechSynthesisVoice.init(identifier:))
            ?? AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode())
        utterance.rate = rate
        utterance.postUtteranceDelay = 0.35
        // Silent mode still synthesises so the words are highlighted at a natural pace.
        utterance.volume = speakAloud ? 1 : 0
        currentUtterance = ObjectIdentifier(utterance)
        synth.speak(utterance)
    }

    @ObservationIgnored private var audioCategoryIsLoud: Bool?

    private func activateAudio() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        if audioCategoryIsLoud != speakAloud {
            if speakAloud {
                try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            } else {
                try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            }
            audioCategoryIsLoud = speakAloud
        }
        try? session.setActive(true)
        #endif
    }

    private func handleRange(_ id: ObjectIdentifier, _ range: NSRange) {
        guard id == currentUtterance else { return }
        wordRange = range
    }

    private func handleFinish(_ id: ObjectIdentifier) {
        guard id == currentUtterance else { return }
        currentUtterance = nil
        wordRange = nil
        guard status == .playing else { return }
        if isLast {
            status = .idle
            isFinished = true
        } else {
            index += 1
            speakCurrent()
        }
    }
}

/// Forwards synthesizer callbacks to the main actor.
private final class SynthDelegate: NSObject, AVSpeechSynthesizerDelegate {
    nonisolated(unsafe) var onRange: (@MainActor (ObjectIdentifier, NSRange) -> Void)?
    nonisolated(unsafe) var onFinish: (@MainActor (ObjectIdentifier) -> Void)?

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let cb = onRange
        Task { @MainActor in cb?(id, characterRange) }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let cb = onFinish
        Task { @MainActor in cb?(id) }
    }
}

/// Plays a short voice sample from Settings without spinning up a full player.
@MainActor
enum VoicePreview {
    private static let synth = AVSpeechSynthesizer()

    static func play(_ voice: AVSpeechSynthesisVoice, rate: Float) {
        synth.stopSpeaking(at: .immediate)
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        let u = AVSpeechUtterance(string: "Hail Mary, full of grace, the Lord is with thee.")
        u.voice = voice
        u.rate = rate
        synth.speak(u)
    }
}
