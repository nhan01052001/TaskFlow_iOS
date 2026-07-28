import Foundation
import AVFoundation

/// Reads bot chat replies aloud when the user turns on the "read replies"
/// option. Purely on-device (system TTS) — no network involved.
@MainActor
final class SpeechSynthesizer {
    static let shared = SpeechSynthesizer()

    private let synthesizer = AVSpeechSynthesizer()

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
    }

    func speak(_ text: String, language: String) {
        guard !text.isEmpty else { return }
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.bestVoice(for: language == "vi" ? "vi-VN" : "en-US")
        // Default rate reads flat/robotic; a touch slower plus a slightly
        // higher pitch reads warmer and more natural without sounding
        // exaggerated. speak() plays the utterance exactly once — there is
        // no repeat/looping to opt out of.
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        utterance.pitchMultiplier = 1.05
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    /// System TTS quality varies a lot by installed voice: the default
    /// per-language voice is the robotic-sounding "compact" one, while an
    /// "enhanced"/"premium" voice (Siri-quality, downloaded automatically
    /// on most modern devices, or manually via Settings > Accessibility >
    /// Spoken Content > Voices) sounds far more natural. Prefer the best
    /// quality installed for the language instead of always using the
    /// generic default.
    private static func bestVoice(for languageCode: String) -> AVSpeechSynthesisVoice? {
        let candidates = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == languageCode }
        let best = candidates.max { lhs, rhs in
            qualityRank(lhs.quality) < qualityRank(rhs.quality)
        }
        return best ?? AVSpeechSynthesisVoice(language: languageCode)
    }

    private static func qualityRank(_ quality: AVSpeechSynthesisVoiceQuality) -> Int {
        switch quality {
        case .premium: return 2
        case .enhanced: return 1
        default: return 0
        }
    }
}
