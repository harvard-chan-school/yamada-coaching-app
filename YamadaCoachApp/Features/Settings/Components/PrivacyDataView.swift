import SwiftUI

/// Privacy & Data settings — export, delete, policy.
///
/// Per SSOT §9.5: user data sovereignty.
struct PrivacyDataView: View {
    @Environment(AppState.self) private var appState
    @State private var showDeleteConfirmation = false
    @State private var showExportConfirmation = false

    var body: some View {
        List {
            Section("Your Data") {
                Button {
                    showExportConfirmation = true
                } label: {
                    Label("Export My Data", systemImage: "square.and.arrow.up")
                }
                .frame(minHeight: YamadaTheme.minTouchTarget)
                .alert("Export Data", isPresented: $showExportConfirmation) {
                    Button("Export", role: .none) {
                        // TODO: Call /account/export API
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("We'll prepare a downloadable copy of all your data. This may take a few minutes.")
                }
            }

            Section("Account") {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label("Delete Account", systemImage: "trash")
                        .foregroundStyle(.red)
                }
                .frame(minHeight: YamadaTheme.minTouchTarget)
                .alert("Delete Account", isPresented: $showDeleteConfirmation) {
                    Button("Delete Everything", role: .destructive) {
                        // TODO: Call DELETE /account API
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This will permanently delete your account and all data. This cannot be undone.")
                }
            }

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

            Section {
                Text("Your data is encrypted in transit and at rest. We never sell your personal information.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Privacy & Data")
    }
}
