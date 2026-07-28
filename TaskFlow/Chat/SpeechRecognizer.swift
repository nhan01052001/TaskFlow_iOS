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

    /// Bumped on every startRecording() so a recognitionTask completion
    /// callback from an earlier, already-superseded session can recognize
    /// itself as stale and skip touching `task`/`request` — otherwise a
    /// fast stop-then-start-again could let an old session's late callback
    /// null out the new session's live task/request.
    private var generation = 0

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
        guard !isRecording else { return }
        generation += 1
        let sessionGeneration = generation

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
        // This block runs on AVAudioEngine's real-time render thread, not
        // the main thread. `self?.request` reads a @MainActor-isolated
        // property from that thread with no synchronization at all —
        // racing against the main thread reassigning `request` in
        // startRecording()/handleRecognition() (torn/garbage pointer read).
        // That's an unsynchronized data race, which explains why every
        // crash so far has had a different internal assertion — undefined
        // behavior surfaces differently run to run. Capturing `newRequest`
        // directly closes over a stable object reference instead, so the
        // real-time thread never touches `self`/the actor at all.
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            newRequest.append(buffer)
        }

        audioEngine.prepare()
        guard (try? audioEngine.start()) != nil else { return }
        isRecording = true

        task = recognizer.recognitionTask(with: newRequest) { [weak self] result, error in
            guard let self else { return }
            _Concurrency.Task { @MainActor in
                self.handleRecognition(result: result, error: error, generation: sessionGeneration)
            }
        }
    }

    /// Mirrors Apple's own SFSpeechRecognizer sample: the tap is removed
    /// and the task/request dropped ONLY here, once recognition has
    /// actually finished or errored — not synchronously from the button
    /// release. Doing that teardown immediately on release used to race
    /// with the recognizer's own cleanup on its internal AXSpeech queue
    /// and crashed with "BUG IN CLIENT OF LIBDISPATCH".
    private func handleRecognition(result: SFSpeechRecognitionResult?, error: Error?, generation: Int) {
        guard generation == self.generation else { return }
        if let result {
            transcript = result.bestTranscription.formattedString
        }
        guard error != nil || (result?.isFinal ?? false) else { return }
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        task = nil
        request = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    @discardableResult
    func stopRecording() -> String {
        guard isRecording else { return transcript.trimmingCharacters(in: .whitespacesAndNewlines) }
        // Stop the engine and signal end-of-audio; the recognitionTask's
        // own completion callback (handleRecognition above) does the rest
        // once it actually finishes.
        audioEngine.stop()
        request?.endAudio()
        isRecording = false
        return transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
