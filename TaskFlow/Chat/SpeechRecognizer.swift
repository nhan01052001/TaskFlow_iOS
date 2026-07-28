import Foundation
import Speech
import AVFoundation

@MainActor
final class SpeechRecognizer: ObservableObject {
    @Published var transcript: String = ""
    @Published var isRecording: Bool = false
    @Published var authorizationDenied: Bool = false

    private var recognizer: SFSpeechRecognizer?
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func requestAuthorization() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else {
            authorizationDenied = true
            return false
        }

        let micGranted = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        guard micGranted else {
            authorizationDenied = true
            return false
        }

        return true
    }

    func startRecording(locale: Locale) {
        // A fast press-then-release on the mic button (or a stray repeat of
        // the long-press callback) could call this again before the
        // previous session tore down, starting a second AVAudioEngine tap
        // on top of the first — that race is what produced the
        // "BUG IN CLIENT OF LIBDISPATCH" / AXSpeech crash. Make this a
        // no-op while already recording instead of layering sessions.
        guard !isRecording else { return }
        transcript = ""
        recognizer = SFSpeechRecognizer(locale: locale)

        guard let recognizer, recognizer.isAvailable else { return }

        let audioSession = AVAudioSession.sharedInstance()
        try? audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try? audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        let newRequest = SFSpeechAudioBufferRecognitionRequest()
        newRequest.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            newRequest.requiresOnDeviceRecognition = true
        }
        request = newRequest

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }

        audioEngine.prepare()
        guard (try? audioEngine.start()) != nil else { return }
        isRecording = true

        task = recognizer.recognitionTask(with: newRequest) { [weak self] result, _ in
            guard let self, let result else { return }
            _Concurrency.Task { @MainActor in
                self.transcript = result.bestTranscription.formattedString
            }
        }
    }

    @discardableResult
    func stopRecording() -> String {
        guard isRecording else { return transcript.trimmingCharacters(in: .whitespacesAndNewlines) }
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        // `.finish()` (not `.cancel()`) lets the task wind down gracefully
        // after the endAudio() signal above instead of aborting it
        // mid-flight — cancelling immediately after endAudio() raced with
        // the recognizer's own internal teardown and was the actual cause
        // of the AXSpeech libdispatch crash, not just a defensive nicety.
        task?.finish()
        task = nil
        request = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
