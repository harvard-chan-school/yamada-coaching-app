import Foundation
import Observation

/// ViewModel for Privacy & Data settings.
///
/// Handles data export, account deletion, and related UI state.
@MainActor
@Observable
final class PrivacyDataViewModel {

    // MARK: - UI State

    private(set) var isExporting = false
    private(set) var exportSuccess = false
    private(set) var exportDownloadUrl: String?

    private(set) var isDeleting = false
    private(set) var deleteCompleted = false

    private(set) var error: String?

    // MARK: - Export

    /// Requests a data export from the backend.
    func exportData(appState: AppState) async {
        isExporting = true
        error = nil
        exportSuccess = false

        #if DEBUG
        if appState.isMockDataActive {
            exportDownloadUrl = "https://yamadacoach.app/exports/mock_export.zip"
            exportSuccess = true
            isExporting = false
            return
        }
        #endif

        do {
            let response = try await appState.apiClient.exportAccountData()
            exportDownloadUrl = response.downloadUrl
            exportSuccess = true
            appState.eventLogger.logPrivacyAction(action: "export", userId: appState.apiConfiguration.userId)
        } catch {
            self.error = "Failed to export data. Please try again."
        }
        isExporting = false
    }

    // MARK: - Delete Account

    /// Permanently deletes the user's account.
    func deleteAccount(appState: AppState) async {
        isDeleting = true
        error = nil

        #if DEBUG
        if appState.isMockDataActive {
            isDeleting = false
            deleteCompleted = true
            appState.handleSessionExpired()
            return
        }
        #endif

        do {
            _ = try await appState.apiClient.deleteAccount()
            deleteCompleted = true
            appState.eventLogger.logPrivacyAction(action: "delete_account", userId: appState.apiConfiguration.userId)
            appState.handleSessionExpired()
        } catch {
            self.error = "Failed to delete account. Please try again."
        }
        isDeleting = false
    }

    // MARK: - Helpers

    func clearError() {
        error = nil
    }

    func clearExportSuccess() {
        exportSuccess = false
    }
}
