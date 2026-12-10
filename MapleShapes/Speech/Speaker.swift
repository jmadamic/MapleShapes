import AVFoundation
import Observation
import UIKit

/// Says the questions and praise out loud. Young players can't read, so the voice is the game.
/// When VoiceOver is running, lines go to VoiceOver instead so two voices never talk over each other.
@MainActor @Observable
final class Speaker: NSObject {
    private(set) var isSpeaking = false
    var slow = true

    private let synth = AVSpeechSynthesizer()
    private var voice: AVSpeechSynthesisVoice?
    private var sessionReady = false

    override init() {
        super.init()
        synth.delegate = self
        voice = Self.bestVoice()
    }

    /// Speaks a line, cutting off anything still being said.
    func say(_ text: String) {
        if UIAccessibility.isVoiceOverRunning {
            let line = NSAttributedString(string: text, attributes: [.accessibilitySpeechQueueAnnouncement: false])
            UIAccessibility.post(notification: .announcement, argument: line)
            return
        }
        prepareSession()
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = slow ? 0.40 : 0.48
        utterance.pitchMultiplier = 1.08
        utterance.postUtteranceDelay = 0.05
        synth.speak(utterance)
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }

    /// Plays through the silent switch (the voice is the whole game) and ducks other audio.
    private func prepareSession() {
        guard !sessionReady else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
        sessionReady = true
    }

    /// Prefers a Canadian English voice (it says "colour" the right way round), then any
    /// English voice, taking an enhanced or premium download when one is installed.
    static func bestVoice() -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()
        func best(_ language: String) -> AVSpeechSynthesisVoice? {
            voices
                .filter { $0.language == language && !$0.voiceTraits.contains(.isNoveltyVoice) }
                .max { $0.quality.rawValue < $1.quality.rawValue }
        }
        let preferred = Locale.preferredLanguages.first ?? "en-CA"
        for language in [preferred, "en-CA", "en-US", "en-GB", "en-AU"] where language.hasPrefix("en") {
            if let v = best(language), v.quality != .default { return v }
        }
        return AVSpeechSynthesisVoice(language: "en-CA") ?? AVSpeechSynthesisVoice(language: "en-US")
    }
}

extension Speaker: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isSpeaking = true }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isSpeaking = synthesizer.isSpeaking }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isSpeaking = synthesizer.isSpeaking }
    }
}
