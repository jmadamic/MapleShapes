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
        #if DEBUG
        print("Speaker: using \(voice?.name ?? "system default") (\(voice?.language ?? "?"), \(voice.map { Self.qualityName($0.quality) } ?? "?"))")
        #endif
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
        // Natural pitch and close to the system's normal pace: slowing or raising a synthetic
        // voice much further is what makes it sound robotic. "Slower voice" is only a touch slower.
        let normal = AVSpeechUtteranceDefaultSpeechRate
        utterance.rate = slow ? normal * 0.9 : normal
        utterance.pitchMultiplier = 1.0
        utterance.preUtteranceDelay = 0.05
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

    /// Picks the most natural English voice installed: quality first (Premium, then Enhanced),
    /// then accent (the device's own English, then Canadian, US, British, Australian).
    /// Novelty voices and the old Eloquence voices (Eddy, Flo, Reed…) are skipped: they sound robotic.
    /// With no download, the system's default voice for the language is used.
    static func bestVoice() -> AVSpeechSynthesisVoice? {
        let preferred = Locale.preferredLanguages.first(where: { $0.hasPrefix("en") }) ?? "en-CA"
        var accents = [preferred, "en-CA", "en-US", "en-GB", "en-AU"]
        accents = accents.enumerated().filter { accents.firstIndex(of: $0.element) == $0.offset }.map(\.element)
        let candidates = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            accents.contains(voice.language)
                && voice.quality != .default
                && !voice.voiceTraits.contains(.isNoveltyVoice)
                && !voice.identifier.contains("eloquence")
        }
        let best = candidates.min { a, b in
            if a.quality != b.quality { return a.quality.rawValue > b.quality.rawValue }
            return (accents.firstIndex(of: a.language) ?? 99) < (accents.firstIndex(of: b.language) ?? 99)
        }
        return best ?? AVSpeechSynthesisVoice(language: preferred) ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    static func qualityName(_ quality: AVSpeechSynthesisVoiceQuality) -> String {
        switch quality {
        case .premium: "premium"
        case .enhanced: "enhanced"
        default: "default"
        }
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
