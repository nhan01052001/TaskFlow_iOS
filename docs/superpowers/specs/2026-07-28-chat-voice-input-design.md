# Chat Voice Input — Design

**Goal:** Let the user speak a chat request instead of typing it, using a
push-to-talk microphone button next to the chat input.

## Architecture

Uses Apple's built-in `Speech` + `AVFoundation` frameworks — no third-party
service, no extra cost. Consistent with the app's on-device-first design:
speech recognition is requested on-device when the current locale supports
it, falling back to Apple's cloud recognizer (not Gemini/any third party)
only when on-device isn't available for that locale.

### New component: `SpeechRecognizer`

`TaskFlow/Chat/SpeechRecognizer.swift` — a small `@MainActor` class wrapping
`SFSpeechRecognizer` + `AVAudioEngine`:

- `requestAuthorization() async -> Bool` — requests mic + speech-recognition
  permission the first time the mic button is used.
- `startRecording(locale: Locale)` — starts the audio engine + recognition
  task, publishes the live partial transcript via `@Published var transcript: String`.
- `stopRecording() -> String` — stops the engine/task, returns the final
  transcript.
- `@Published var isRecording: Bool` for UI state.

Locale is derived from the app's current `LocalizationManager.language`
("vi" → `vi-VN`, "en" → `en-US`) — no separate language picker.

### UI: push-to-talk mic button in `ChatView`

A mic icon button next to the send button, using a combined long-press +
drag gesture (press down = start recording, release = stop):

- While held: pulsing animation on the button + the live partial transcript
  shown above the input bar (read-only preview) so the user can see what's
  being heard.
- On release: stop recording, take the final transcript, call
  `viewModel.send(text)` directly — same path as typing + hitting send.
  Nothing is pre-filled into the text field.
- If the transcript is empty (e.g. released immediately, or recognition
  failed), nothing is sent.

### Permissions

Add to `Info.plist`: `NSMicrophoneUsageDescription`,
`NSSpeechRecognitionUsageDescription` (Vietnamese copy, matching the existing
camera/photo-library permission strings' style). Permission is requested
lazily on first mic-button press, not at app launch.

### Known trade-off

Since recognized speech is sent immediately (no edit-before-send step), a
misrecognized command (e.g. wrong amount for a spending entry) will create
a wrong record. This is mitigated by the chat's existing per-message "Undo"
button on task/spending-creation replies.

### Out of scope

- No text-to-speech / reading replies aloud.
- No manual language override for recognition (follows app language).
- No continuous/hands-free listening mode — push-to-talk only.
