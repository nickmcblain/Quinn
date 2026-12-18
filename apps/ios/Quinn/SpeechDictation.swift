// SPDX-License-Identifier: Apache-2.0 OR MIT

import AVFoundation
import Foundation
import Speech

/// Live speech-to-text for the Speak button. Prefers British English.
@MainActor
final class SpeechDictation {
    private let recognizer: SFSpeechRecognizer?
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var tapInstalled = false
    private(set) var isListening = false

    var onPartial: ((String) -> Void)?
    var onFinished: ((String) -> Void)?
    var onFailed: ((String) -> Void)?

    init() {
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-GB"))
            ?? SFSpeechRecognizer(locale: .current)
        recognizer?.defaultTaskHint = .dictation
    }

    func start() async -> String? {
        stop(keepAudioSession: true)

        let speech = await speechAllowed()
        if let speech {
            return speech
        }
        let microphone = await microphoneAllowed()
        if let microphone {
            return microphone
        }
        guard let recognizer, recognizer.isAvailable else {
            return "Speaking isn't available on this phone just now. You can type your question instead."
        }

        do {
            try beginListening(with: recognizer)
            return nil
        } catch {
            stop()
            return "Quinn couldn't start listening. You can type your question instead."
        }
    }

    func stop(keepAudioSession: Bool = false) {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        if tapInstalled {
            audioEngine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isListening = false
        if !keepAudioSession {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func beginListening(with recognizer: SFSpeechRecognizer) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = false
        self.request = request

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw SpeechStartError.noInput
        }
        if tapInstalled {
            input.removeTap(onBus: 0)
            tapInstalled = false
        }
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        tapInstalled = true

        audioEngine.prepare()
        try audioEngine.start()
        isListening = true

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                self?.handle(result: result, error: error)
            }
        }
    }

    private func handle(result: SFSpeechRecognitionResult?, error: Error?) {
        if let result {
            let text = result.bestTranscription.formattedString
            if result.isFinal {
                onFinished?(text)
                stop()
            } else {
                onPartial?(text)
            }
            return
        }
        if error != nil, isListening {
            onFailed?("Quinn couldn't hear that clearly. You can try Speak again, or type your question.")
            stop()
        }
    }

    private func speechAllowed() async -> String? {
        let status = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        switch status {
        case .authorized:
            return nil
        case .denied, .restricted:
            return "Quinn needs permission to turn your speech into your question. You can turn on Speech Recognition in Settings, or type instead."
        case .notDetermined:
            return "Quinn needs permission to turn your speech into your question. Please try Speak again."
        @unknown default:
            return "Speaking isn't available on this phone just now. You can type your question instead."
        }
    }

    private func microphoneAllowed() async -> String? {
        let granted = await AVAudioApplication.requestRecordPermission()
        if granted {
            return nil
        }
        return "Quinn needs the microphone so you can speak your question. You can turn on Microphone in Settings, or type instead."
    }
}

private enum SpeechStartError: Error {
    case noInput
}
