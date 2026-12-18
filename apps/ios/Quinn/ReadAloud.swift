// SPDX-License-Identifier: Apache-2.0 OR MIT

import AVFoundation
import Foundation

/// Reads a reply aloud in a calm British voice.
@MainActor
final class ReadAloud: NSObject, AVSpeechSynthesizerDelegate {
    private let speaker = AVSpeechSynthesizer()
    private(set) var speakingLineId: UUID?

    var onChange: (() -> Void)?

    override init() {
        super.init()
        speaker.delegate = self
    }

    var isSpeaking: Bool {
        speakingLineId != nil && speaker.isSpeaking
    }

    func speak(_ text: String, lineId: UUID) {
        stop()
        let spoken = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !spoken.isEmpty else {
            return
        }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? session.setActive(true)

        let utterance = AVSpeechUtterance(string: spoken)
        utterance.voice = britishVoice()
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.88
        utterance.pitchMultiplier = 1.0
        utterance.preUtteranceDelay = 0.05
        speakingLineId = lineId
        onChange?()
        speaker.speak(utterance)
    }

    func stop() {
        if speaker.isSpeaking {
            speaker.stopSpeaking(at: .immediate)
        }
        if speakingLineId != nil {
            speakingLineId = nil
            onChange?()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.speakingLineId = nil
            self.onChange?()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.speakingLineId = nil
            self.onChange?()
        }
    }
}

func britishVoice() -> AVSpeechSynthesisVoice? {
    let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "en-GB" }
    if let preferred = voices.first(where: { $0.quality == .enhanced }) ?? voices.first {
        return preferred
    }
    return AVSpeechSynthesisVoice(language: "en-GB") ?? AVSpeechSynthesisVoice(language: Locale.current.identifier)
}
