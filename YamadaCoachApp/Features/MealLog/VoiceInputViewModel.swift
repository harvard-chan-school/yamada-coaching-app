import AVFoundation
import Foundation
import Observation
import Speech

/// ViewModel for Voice Input in Meal Logging (F21).
///
/// Uses AVAudioRecorder + SFSpeechURLRecognitionRequest for stable
/// on-device speech recognition. Records to a temp file, then transcribes.
/// Per SSOT §7.2: voice is one of 3 input modes for meal logging.
///
/// T156: SpeechAnalyzer iOS 26 readiness — when Apple ships the SpeechAnalyzer
/// framework (expected iOS 26+), use `#available(iOS 26, *)` to prefer the
/// streaming-capable API while keeping this AVAudioRecorder path as fallback.
@MainActor
@Observable
final class VoiceInputViewModel {

  // MARK: - State

  enum RecordingState: Sendable {
    case idle
    case requesting
    case recording
    case processing
    case done(String)
    case error(String)
  }

  private(set) var recordingState: RecordingState = .idle
  private(set) var transcript: String = ""
  private(set) var isAuthorized: Bool = false

  /// Consecutive failure count for auto-fallback to text search (§5A.1)
  private(set) var failureCount = 0
  /// Set to true when 2 consecutive failures trigger fallback
  var shouldFallbackToSearch = false

  // MARK: - Private

  private var audioRecorder: AVAudioRecorder?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var speechRecognizer: SFSpeechRecognizer?
  private var isRequestingPermission = false

  private var recordingURL: URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("voice_meal.m4a")
  }

  // MARK: - Authorization

  /// Checks current speech recognition + microphone authorization.
  func checkAuthorization() {
    let speechStatus = SFSpeechRecognizer.authorizationStatus()
    let micStatus = AVAudioApplication.shared.recordPermission

    let authorized = speechStatus == .authorized && micStatus == .granted
    isAuthorized = authorized

    if authorized && speechRecognizer == nil {
      speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }
  }

  /// Requests speech recognition and microphone permissions.
  func requestAuthorization() async {
    guard !isRequestingPermission else { return }
    isRequestingPermission = true
    recordingState = .requesting

    // 1. マイク許可
    let micStatus = AVAudioApplication.shared.recordPermission
    let micGranted: Bool
    if micStatus == .granted {
      micGranted = true
    } else {
      micGranted = await AVAudioApplication.requestRecordPermission()
    }

    guard micGranted else {
      isAuthorized = false
      recordingState = .error("Microphone permission denied. Enable in Settings.")
      isRequestingPermission = false
      return
    }

    // 2. 音声認識許可
    let speechStatus = SFSpeechRecognizer.authorizationStatus()
    let speechGranted: Bool
    if speechStatus == .authorized {
      speechGranted = true
    } else {
      speechGranted = await withUnsafeContinuation { continuation in
        SFSpeechRecognizer.requestAuthorization { status in
          continuation.resume(returning: status == .authorized)
        }
      }
    }

    guard speechGranted else {
      isAuthorized = false
      recordingState = .error("Speech recognition permission denied. Enable in Settings.")
      isRequestingPermission = false
      return
    }

    isAuthorized = true
    if speechRecognizer == nil {
      speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }
    recordingState = .idle
    isRequestingPermission = false
  }

  // MARK: - Recording (AVAudioRecorder)

  /// Starts audio recording to a temporary file.
  func startRecording() {
    guard isAuthorized else {
      recordingState = .error("Permissions not granted.")
      return
    }

    if speechRecognizer == nil {
      speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }

    guard speechRecognizer?.isAvailable == true else {
      recordingState = .error("Speech recognition is not available on this device.")
      return
    }

    // 既存の録音をクリーンアップ
    cleanup()

    do {
      let audioSession = AVAudioSession.sharedInstance()
      try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
      try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

      let settings: [String: Any] = [
        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
        AVSampleRateKey: 16000,
        AVNumberOfChannelsKey: 1,
        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
      ]

      let recorder = try AVAudioRecorder(url: recordingURL, settings: settings)
      recorder.record()
      self.audioRecorder = recorder

      transcript = ""
      recordingState = .recording
    } catch {
      recordingState = .error("Could not start recording: \(error.localizedDescription)")
    }
  }

  /// Stops recording and begins transcription.
  func stopRecording() {
    guard audioRecorder?.isRecording == true else {
      if case .recording = recordingState {
        recordingState = .idle
      }
      return
    }

    audioRecorder?.stop()
    audioRecorder = nil
    recordingState = .processing

    transcribeRecording()
  }

  // MARK: - Transcription (SFSpeechURLRecognitionRequest)

  private func transcribeRecording() {
    let url = recordingURL
    guard FileManager.default.fileExists(atPath: url.path) else {
      recordingState = .error("Recording file not found.")
      return
    }

    // iOS 26+はSpeechAnalyzerを優先。失敗時はSFSpeechにフォールバック。
    if #available(iOS 26.0, *), SpeechTranscriber.isAvailable {
      Task {
        do {
          let text = try await transcribeWithSpeechAnalyzer(url: url)
          finalizeTranscript(
            text, successMessage: "I didn't catch that — could you say it once more?")
        } catch {
          transcribeRecordingWithSFSpeech(url: url)
        }
      }
      return
    }

    transcribeRecordingWithSFSpeech(url: url)
  }

  @available(iOS 26.0, *)
  private func transcribeWithSpeechAnalyzer(url: URL) async throws -> String {
    let audioFile = try AVAudioFile(forReading: url)
    let transcriber = SpeechTranscriber(
      locale: Locale(identifier: "en-US"),
      preset: .progressiveTranscription
    )
    let analyzer = SpeechAnalyzer(modules: [transcriber])
    try await analyzer.start(inputAudioFile: audioFile, finishAfterFile: true)

    var bestTranscript = ""
    for try await result in transcriber.results {
      let text = String(result.text.characters).trimmingCharacters(in: .whitespacesAndNewlines)
      if !text.isEmpty {
        bestTranscript = text
      }
      if result.isFinal && !bestTranscript.isEmpty {
        break
      }
    }

    if bestTranscript.isEmpty {
      throw VoiceInputError.emptyTranscript
    }
    try? FileManager.default.removeItem(at: url)
    return bestTranscript
  }

  private func transcribeRecordingWithSFSpeech(url: URL) {
    guard let recognizer = speechRecognizer, recognizer.isAvailable else {
      recordingState = .error("Speech recognition not available.")
      return
    }

    let request = SFSpeechURLRecognitionRequest(url: url)
    request.shouldReportPartialResults = false
    request.addsPunctuation = true

    recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
      Task { @MainActor [weak self] in
        guard let self else { return }

        if let result, result.isFinal {
          self.finalizeTranscript(
            result.bestTranscription.formattedString,
            successMessage: "I didn't catch that — could you say it once more?"
          )
        } else if let error {
          let nsError = error as NSError
          // kAFAssistantErrorDomain 216 = キャンセル
          if nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 216 {
            return
          }
          self.failureCount += 1
          self.recordingState = .error("Hmm, that didn't come through clearly. Let's try again!")
          self.checkFallback()
        }

        try? FileManager.default.removeItem(at: url)
      }
    }
  }

  private func finalizeTranscript(_ text: String, successMessage: String) {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    transcript = trimmed
    if trimmed.isEmpty {
      failureCount += 1
      recordingState = .error(successMessage)
      checkFallback()
    } else {
      failureCount = 0
      recordingState = .done(trimmed)
    }
  }

  // MARK: - State Helpers

  var isRecording: Bool {
    if case .recording = recordingState { return true }
    return false
  }

  var isProcessing: Bool {
    if case .processing = recordingState { return true }
    return false
  }

  var isDone: Bool {
    if case .done = recordingState { return true }
    return false
  }

  var errorMessage: String? {
    if case .error(let msg) = recordingState { return msg }
    return nil
  }

  var hasTranscript: Bool {
    !transcript.isEmpty
  }

  /// Checks if voice has failed enough times to trigger search fallback (§5A.1)
  private func checkFallback() {
    if failureCount >= 2 {
      shouldFallbackToSearch = true
      recordingState = .error("Switching to text input — sometimes that's easier!")
    }
  }

  /// Resets to idle state.
  func reset() {
    cleanup()
    transcript = ""
    recordingState = .idle
    shouldFallbackToSearch = false
  }

  // MARK: - Private

  private func cleanup() {
    audioRecorder?.stop()
    audioRecorder = nil

    recognitionTask?.cancel()
    recognitionTask = nil

    try? FileManager.default.removeItem(at: recordingURL)
  }
}

private enum VoiceInputError: Error {
  case emptyTranscript
}
