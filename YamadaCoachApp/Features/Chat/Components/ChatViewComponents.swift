import SwiftUI

// Chat UI subcomponents are colocated for coherence across voice/photo/CSAT variants.
// swiftlint:disable file_length

// MARK: - Chat Input Bar

struct ChatInputBar: View {
  @Binding var text: String
  var hasPhotoAttachment: Bool = false
  let isDisabled: Bool
  let onSend: () -> Void
  var onVoiceTap: (() -> Void)?
  var onPhotoTap: (() -> Void)?

  private var canSend: Bool {
    !isDisabled && (!text.trimmingCharacters(in: .whitespaces).isEmpty || hasPhotoAttachment)
  }

  var body: some View {
    HStack(spacing: 8) {
      // Photo attachment button (§5A)
      if let onPhotoTap {
        Button(action: onPhotoTap) {
          Image(systemName: "camera.fill")
            .font(.body)
            .foregroundStyle(.secondary)
        }
        .disabled(isDisabled)
        .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
        .accessibilityLabel("Attach photo")
      }

      TextField("Message your coach...", text: $text)
        .textFieldStyle(.roundedBorder)
        .submitLabel(.send)
        .onSubmit { if canSend { onSend() } }

      // Voice input button (§5A)
      if text.trimmingCharacters(in: .whitespaces).isEmpty && !hasPhotoAttachment, let onVoiceTap {
        Button(action: onVoiceTap) {
          Image(systemName: "mic.fill")
            .font(.body)
            .foregroundStyle(.secondary)
        }
        .disabled(isDisabled)
        .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
        .accessibilityLabel("Voice input")
      }

      Button {
        onSend()
      } label: {
        Image(systemName: "arrow.up.circle.fill")
          .font(.title2)
      }
      .disabled(!canSend)
      .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
      .accessibilityLabel("Send message")
    }
    .padding()
  }
}

// MARK: - Continuity Signal

struct ContinuitySignalView: View {
  let text: String

  var body: some View {
    HStack(alignment: .top, spacing: 8) {
      Image(systemName: "arrow.triangle.turn.up.right.circle.fill")
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      Text(text)
        .font(.caption)
        .foregroundStyle(.secondary)
      Spacer(minLength: 0)
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
    .background(Color(.systemGray6))
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .accessibilityElement(children: .combine)
    .accessibilityLabel(text)
  }
}

// MARK: - Message Bubble

struct MessageBubble: View {
  let message: ChatHistoryMessage
  let onEvidenceTap: (EvidenceSource) -> Void
  var onFeedback: ((Int) -> Void)?
  var feedbackGiven: Bool = false
  @State private var showNegativeReasons = false
  @State private var negativeReasonGiven = false
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.colorScheme) private var colorScheme

  private var isUser: Bool { message.role == "user" }

  /// Authority hint text — uses specific institution name when available (§8.1)
  private var authorityHintText: String {
    if let institution = message.institutionShort, !institution.isEmpty {
      return "Based on \(institution)"
    }
    return "Based on research"
  }

  var body: some View {
    HStack {
      if isUser { Spacer(minLength: 60) }

      VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
        Text(message.content)
          .padding(12)
          .background(
            isUser
              ? YamadaTheme.Colors.userBubble
              : YamadaTheme.Colors.coachBubbleAdaptive(contrast: contrast, colorScheme: colorScheme)
          )
          .foregroundStyle(
            isUser ? YamadaTheme.Colors.userBubbleText : YamadaTheme.Colors.coachBubbleText
          )
          .clipShape(RoundedRectangle(cornerRadius: 16))
          .accessibilityLabel("\(isUser ? "You" : "Coach"): \(message.content)")

        // Authority hint for coach messages (Layer 1, §8.1)
        if !isUser, let exposureId = message.exposureId, !exposureId.isEmpty {
          Button {
            let source = EvidenceSource(
              sourceId: exposureId,
              institution: message.institution,
              institutionShort: message.institutionShort,
              claimSummary: message.claimSummary,
              evidenceLevel: message.evidenceLevel,
              sourceUrl: message.sourceUrl
            )
            onEvidenceTap(source)
            HapticManager.evidenceTap()
          } label: {
            Text(authorityHintText)
              .font(.caption2)
              .foregroundStyle(.tertiary)
          }
          .accessibilityLabel("View research evidence")
          .accessibilityHint("Opens evidence card with scientific source")
        }

        // CSAT feedback (§5.6) — thumbs up/down for coach messages
        if !isUser, message.messageType != "error" {
          if feedbackGiven {
            if showNegativeReasons && !negativeReasonGiven {
              VStack(alignment: .leading, spacing: 4) {
                Text("What could be better?")
                  .font(.caption2)
                  .foregroundStyle(.tertiary)
                HStack(spacing: 6) {
                  ForEach(["Not relevant", "Inaccurate", "Too generic"], id: \.self) { reason in
                    Button(reason) {
                      negativeReasonGiven = true
                    }
                    .font(.caption2)
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                  }
                }
              }
            } else {
              Text("Thanks for the feedback!")
                .font(.caption2)
                .foregroundStyle(.tertiary)
            }
          } else if let onFeedback {
            HStack(spacing: 12) {
              Button {
                onFeedback(1)
              } label: {
                Image(systemName: "hand.thumbsup")
                  .font(.caption)
                  .foregroundStyle(.secondary)
              }
              .accessibilityLabel("Helpful")
              Button {
                onFeedback(-1)
                showNegativeReasons = true
              } label: {
                Image(systemName: "hand.thumbsdown")
                  .font(.caption)
                  .foregroundStyle(.secondary)
              }
              .accessibilityLabel("Not helpful")
            }
          }
        }
      }

      if !isUser { Spacer(minLength: 60) }
    }
  }
}

// MARK: - Chat Voice Input Sheet (§5A)

/// Voice input modal for Chat — records, transcribes, and passes text back.
/// Includes Jumpstart Prompts (§5A.1) and Say-it-then-confirm flow (§5A.2).
struct ChatVoiceInputSheet: View {
  @Bindable var voiceViewModel: VoiceInputViewModel
  let onConfirm: (String) -> Void
  let onCancel: () -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Jumpstart prompt examples for Chat voice input (§5A.1)
  private static let jumpstartPrompts = [
    "What should I eat for lunch?",
    "How am I doing this week?",
    "Give me a healthy snack idea",
    "What's my next habit to work on?"
  ]

  var body: some View {
    NavigationStack {
      VStack(spacing: 24) {
        Spacer()

        // Status icon
        Group {
          switch voiceViewModel.recordingState {
          case .idle, .requesting:
            Image(systemName: "mic.circle.fill")
              .font(.system(size: 64))
              .foregroundStyle(.tint)
          case .recording:
            Image(systemName: "waveform.circle.fill")
              .font(.system(size: 64))
              .foregroundStyle(.red)
              .symbolEffect(.pulse, isActive: !reduceMotion)
          case .processing:
            ProgressView()
              .controlSize(.large)
          case .done:
            Image(systemName: "checkmark.circle.fill")
              .font(.system(size: 64))
              .foregroundStyle(.green)
          case .error:
            Image(systemName: "exclamationmark.circle.fill")
              .font(.system(size: 64))
              .foregroundStyle(.red)
          }
        }
        .accessibilityHidden(true)

        // Status text
        Group {
          switch voiceViewModel.recordingState {
          case .idle:
            Text("Tap to start speaking")
              .foregroundStyle(.secondary)
          case .requesting:
            Text("Requesting permission...")
              .foregroundStyle(.secondary)
          case .recording:
            Text("Listening...")
              .foregroundStyle(.red)
          case .processing:
            Text("Transcribing...")
              .foregroundStyle(.secondary)
          case .done(let text):
            Text(text)
              .multilineTextAlignment(.center)
              .padding(.horizontal)
          case .error(let msg):
            Text(msg)
              .foregroundStyle(.red)
              .font(.callout)
              .multilineTextAlignment(.center)
              .padding(.horizontal)
          }
        }
        .font(.body)

        // Jumpstart prompts — shown in idle/error states (§5A.1)
        if case .idle = voiceViewModel.recordingState {
          jumpstartPromptsView
        } else if case .error = voiceViewModel.recordingState {
          jumpstartPromptsView
        }

        Spacer()

        // Action buttons
        HStack(spacing: 20) {
          switch voiceViewModel.recordingState {
          case .idle, .error:
            Button {
              if voiceViewModel.isAuthorized {
                voiceViewModel.startRecording()
              } else {
                Task { await voiceViewModel.requestAuthorization() }
              }
            } label: {
              Label("Record", systemImage: "mic.fill")
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

          case .recording:
            Button {
              voiceViewModel.stopRecording()
            } label: {
              Label("Stop", systemImage: "stop.fill")
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .controlSize(.large)

          case .done(let text):
            Button {
              voiceViewModel.reset()
            } label: {
              Label("Retry", systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

            Button {
              onConfirm(text)
              voiceViewModel.reset()
            } label: {
              Label("Use this", systemImage: "checkmark")
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

          case .requesting, .processing:
            EmptyView()
          }
        }
        .padding(.horizontal)
        .padding(.bottom)
      }
      .navigationTitle("Voice Input")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") {
            voiceViewModel.reset()
            onCancel()
          }
        }
      }
      .onAppear {
        voiceViewModel.checkAuthorization()
      }
    }
  }

  /// Jumpstart prompt suggestions — tappable chips that send text directly
  private var jumpstartPromptsView: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Try saying:")
        .font(.caption)
        .foregroundStyle(.tertiary)
      FlowLayout(spacing: 8) {
        ForEach(Self.jumpstartPrompts, id: \.self) { prompt in
          Button {
            onConfirm(prompt)
            voiceViewModel.reset()
          } label: {
            Text(prompt)
              .font(.caption)
              .padding(.horizontal, 12)
              .padding(.vertical, 6)
              .background(.regularMaterial, in: Capsule())
          }
          .buttonStyle(.plain)
        }
      }
    }
    .padding(.horizontal)
  }
}

/// Simple flow layout for wrapping chips horizontally.
private struct FlowLayout: Layout {
  var spacing: CGFloat = 8

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let result = arrange(proposal: proposal, subviews: subviews)
    return result.size
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    let result = arrange(proposal: proposal, subviews: subviews)
    for (index, position) in result.positions.enumerated() {
      subviews[index].place(
        at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
        proposal: .unspecified
      )
    }
  }

  private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (
    size: CGSize, positions: [CGPoint]
  ) {
    let maxWidth = proposal.width ?? .infinity
    var positions: [CGPoint] = []
    var currentX: CGFloat = 0
    var currentY: CGFloat = 0
    var rowHeight: CGFloat = 0
    var maxX: CGFloat = 0

    for subview in subviews {
      let size = subview.sizeThatFits(.unspecified)
      if currentX + size.width > maxWidth && currentX > 0 {
        currentX = 0
        currentY += rowHeight + spacing
        rowHeight = 0
      }
      positions.append(CGPoint(x: currentX, y: currentY))
      rowHeight = max(rowHeight, size.height)
      currentX += size.width + spacing
      maxX = max(maxX, currentX - spacing)
    }

    return (CGSize(width: maxX, height: currentY + rowHeight), positions)
  }
}

// swiftlint:enable file_length
