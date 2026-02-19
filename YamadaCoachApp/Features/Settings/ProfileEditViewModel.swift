import Foundation
import Observation

/// ViewModel for profile editing.
///
/// Loads current profile from API, validates input, and saves changes.
@MainActor
@Observable
final class ProfileEditViewModel {

    // MARK: - Form Fields

    var name = ""
    var age = ""
    var heightCm = ""
    var weightLbs = ""
    var goalWeightLbs = ""
    var activityLevel: ActivityLevel = .moderate
    var dietaryPreferences: Set<DietaryPreference> = []
    var customDietaryNote = ""

    // MARK: - UI State

    private(set) var isLoading = false
    private(set) var isSaving = false
    private(set) var saveSuccess = false
    private(set) var error: String?
    private(set) var validationErrors: [String: String] = [:]

    // MARK: - Tracking

    /// The original profile from the server, used for dirty checking.
    private var originalProfile: UserProfile?

    /// Whether the form has unsaved changes.
    var hasChanges: Bool {
        buildProfile() != originalProfile
    }

    /// Whether all fields pass validation.
    var isValid: Bool {
        validationErrors.isEmpty && !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Load

    func loadProfile(appState: AppState) async {
        isLoading = true
        error = nil

        #if DEBUG
        if appState.isMockDataActive {
            populateFromProfile(UserProfile(
                name: "Demo User",
                age: 28,
                heightCm: 175,
                weightLbs: 165,
                goalWeightLbs: 155,
                activityLevel: "moderate",
                goal: "eatHealthier"
            ))
            isLoading = false
            return
        }
        #endif

        do {
            let profile = try await appState.apiClient.fetchProfile()
            populateFromProfile(profile)
        } catch {
            self.error = "Failed to load profile"
        }
        isLoading = false
    }

    private func populateFromProfile(_ profile: UserProfile) {
        originalProfile = profile
        name = profile.name ?? ""
        age = profile.age.map(String.init) ?? ""
        heightCm = profile.heightCm.map { String(format: "%.0f", $0) } ?? ""
        weightLbs = profile.weightLbs.map { String(format: "%.1f", $0) } ?? ""
        goalWeightLbs = profile.goalWeightLbs.map { String(format: "%.1f", $0) } ?? ""
        activityLevel = ActivityLevel(rawValue: profile.activityLevel ?? "moderate") ?? .moderate
    }

    // MARK: - Validation

    func validate() {
        validationErrors = [:]

        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            validationErrors["name"] = "Name is required"
        }

        if !age.isEmpty {
            if let ageNum = Int(age) {
                if ageNum < 13 || ageNum > 120 {
                    validationErrors["age"] = "Must be 13–120"
                }
            } else {
                validationErrors["age"] = "Enter a valid number"
            }
        }

        if !heightCm.isEmpty {
            if let h = Double(heightCm) {
                if h < 50 || h > 300 {
                    validationErrors["heightCm"] = "Must be 50–300 cm"
                }
            } else {
                validationErrors["heightCm"] = "Enter a valid number"
            }
        }

        if !weightLbs.isEmpty {
            if let w = Double(weightLbs) {
                if w < 30 || w > 1000 {
                    validationErrors["weightLbs"] = "Must be 30–1000 lbs"
                }
            } else {
                validationErrors["weightLbs"] = "Enter a valid number"
            }
        }

        if !goalWeightLbs.isEmpty {
            if let gw = Double(goalWeightLbs) {
                if gw < 30 || gw > 1000 {
                    validationErrors["goalWeightLbs"] = "Must be 30–1000 lbs"
                }
            } else {
                validationErrors["goalWeightLbs"] = "Enter a valid number"
            }
        }
    }

    func validationError(for field: String) -> String? {
        validationErrors[field]
    }

    // MARK: - Save

    func save(appState: AppState) async {
        validate()
        guard isValid else { return }

        isSaving = true
        saveSuccess = false
        error = nil

        let profile = buildProfile()

        #if DEBUG
        if appState.isMockDataActive {
            originalProfile = profile
            isSaving = false
            saveSuccess = true
            return
        }
        #endif

        do {
            _ = try await appState.apiClient.updateProfile(profile)
            originalProfile = profile
            saveSuccess = true
        } catch {
            self.error = "Failed to save changes"
        }
        isSaving = false
    }

    func dismissSaveSuccess() {
        saveSuccess = false
    }

    // MARK: - Private

    private func buildProfile() -> UserProfile {
        UserProfile(
            name: name.trimmingCharacters(in: .whitespaces),
            age: Int(age),
            heightCm: Double(heightCm),
            weightLbs: Double(weightLbs),
            goalWeightLbs: Double(goalWeightLbs),
            activityLevel: activityLevel.rawValue,
            goal: originalProfile?.goal
        )
    }
}
