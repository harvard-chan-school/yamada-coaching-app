import SwiftUI

/// Privacy & Data settings — export, delete, policy.
///
/// Per SSOT §9.5: user data sovereignty.
struct PrivacyDataView: View {
  @Environment(AppState.self) private var appState
  @State private var viewModel = PrivacyDataViewModel()
  @State private var showDeleteConfirmation = false
  @State private var showExportConfirmation = false

  var body: some View {
    List {
      voiceDataSection
      dataSection
      accountSection
      legalSection
      infoSection
    }
    .navigationTitle("Privacy & Data")
    .task {
      await viewModel.loadVoiceSettings(appState: appState)
    }
  }

  // MARK: - Voice Data

  private var voiceDataSection: some View {
    Section("Voice Data") {
      Toggle(
        "Enable Voice Input",
        isOn: Binding(
          get: { viewModel.voiceSettings.voiceDataEnabled },
          set: { newValue in
            Task {
              await viewModel.updateVoiceSettings(
                appState: appState,
                voiceDataEnabled: newValue
              )
            }
          }
        )
      )
      .frame(minHeight: YamadaTheme.minTouchTarget)

      Toggle(
        "Store Voice Metadata",
        isOn: Binding(
          get: { viewModel.voiceSettings.voiceMetaEnabled },
          set: { newValue in
            Task {
              await viewModel.updateVoiceSettings(
                appState: appState,
                voiceMetaEnabled: newValue
              )
            }
          }
        )
      )
      .disabled(!viewModel.voiceSettings.voiceDataEnabled || viewModel.isVoiceSettingsSaving)
      .frame(minHeight: YamadaTheme.minTouchTarget)

      if viewModel.isVoiceSettingsLoading || viewModel.isVoiceSettingsSaving {
        HStack {
          ProgressView()
          Text("Syncing voice privacy settings...")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }

      Text(
        "Voice audio stays on-device. You can disable voice input and metadata logging at any time."
      )
      .font(.caption)
      .foregroundStyle(.secondary)
    }
  }

  // MARK: - Data Export

  private var dataSection: some View {
    Section("Your Data") {
      Button {
        showExportConfirmation = true
      } label: {
        HStack {
          Label("Export My Data", systemImage: "square.and.arrow.up")
          Spacer()
          if viewModel.isExporting {
            ProgressView()
          }
        }
      }
      .disabled(viewModel.isExporting)
      .frame(minHeight: YamadaTheme.minTouchTarget)
      .alert("Export Data", isPresented: $showExportConfirmation) {
        Button("Export", role: .none) {
          Task { await viewModel.exportData(appState: appState) }
        }
        Button("Cancel", role: .cancel) {}
      } message: {
        Text(
          "Your data will be exported as a JSON file containing meals, habits, chat history, and coach memories. The download link will be available for 24 hours."
        )
      }

      if viewModel.exportSuccess {
        Label("Export ready!", systemImage: "checkmark.circle.fill")
          .foregroundStyle(.green)
          .font(.subheadline)
      }
    }
  }

  // MARK: - Account Deletion

  private var accountSection: some View {
    Section("Account") {
      Button(role: .destructive) {
        showDeleteConfirmation = true
      } label: {
        HStack {
          Label("Delete Account", systemImage: "trash")
            .foregroundStyle(.red)
          Spacer()
          if viewModel.isDeleting {
            ProgressView()
          }
        }
      }
      .disabled(viewModel.isDeleting)
      .frame(minHeight: YamadaTheme.minTouchTarget)
      .alert("Delete Account", isPresented: $showDeleteConfirmation) {
        Button("Delete Everything", role: .destructive) {
          Task { await viewModel.deleteAccount(appState: appState) }
        }
        Button("Cancel", role: .cancel) {}
      } message: {
        Text("This will permanently delete your account and all data. This cannot be undone.")
      }

      if let error = viewModel.error {
        Text(error)
          .font(.caption)
          .foregroundStyle(.red)
      }
    }
  }

  // MARK: - Legal

  private var legalSection: some View {
    Section("Legal") {
      Link(destination: URL(string: "https://yamadacoach.app/privacy")!) {
        Label("Privacy Policy", systemImage: "doc.text")
      }
      .frame(minHeight: YamadaTheme.minTouchTarget)

      Link(destination: URL(string: "https://yamadacoach.app/terms")!) {
        Label("Terms of Service", systemImage: "doc.text")
      }
      .frame(minHeight: YamadaTheme.minTouchTarget)
    }
  }

  // MARK: - Info

  private var infoSection: some View {
    Section {
      Text(
        "Your data is encrypted in transit and at rest. We never sell your personal information."
      )
      .font(.caption)
      .foregroundStyle(.secondary)
    }
  }
}
