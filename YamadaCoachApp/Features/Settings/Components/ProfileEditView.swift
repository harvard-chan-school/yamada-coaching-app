import SwiftUI

/// Profile editing — basic user info and goals.
///
/// Per SSOT §9.1: transparent, editable user profile.
struct ProfileEditView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = ProfileEditViewModel()

    var body: some View {
        Form {
            if viewModel.isLoading {
                Section {
                    HStack {
                        Spacer()
                        ProgressView("Loading profile...")
                        Spacer()
                    }
                }
            } else {
                personalInfoSection
                goalsSection
                dietaryPreferencesSection
                saveSection
            }
        }
        .navigationTitle("Edit Profile")
        .task {
            await viewModel.loadProfile(appState: appState)
        }
        .overlay {
            if viewModel.saveSuccess {
                saveSuccessBanner
            }
        }
    }

    // MARK: - Personal Info

    private var personalInfoSection: some View {
        Section("Personal Info") {
            profileField("Name", text: $viewModel.name, keyboard: .default, field: "name")
            profileField("Age", text: $viewModel.age, keyboard: .numberPad, field: "age")
            profileField("Height (cm)", text: $viewModel.heightCm, keyboard: .decimalPad, field: "heightCm")
            profileField("Weight (lbs)", text: $viewModel.weightLbs, keyboard: .decimalPad, field: "weightLbs")
        }
    }

    // MARK: - Goals

    private var goalsSection: some View {
        Section("Goals") {
            profileField("Target weight (lbs)", text: $viewModel.goalWeightLbs, keyboard: .decimalPad, field: "goalWeightLbs")
            Picker("Activity level", selection: $viewModel.activityLevel) {
                ForEach(ActivityLevel.allCases) { level in
                    Text(level.title).tag(level)
                }
            }
            .frame(minHeight: YamadaTheme.minTouchTarget)
        }
    }

    // MARK: - Dietary Preferences (§9.1)

    private var dietaryPreferencesSection: some View {
        Section("Dietary Preferences") {
            ForEach(DietaryPreference.allCases) { pref in
                Toggle(isOn: Binding(
                    get: { viewModel.dietaryPreferences.contains(pref) },
                    set: { enabled in
                        if enabled {
                            viewModel.dietaryPreferences.insert(pref)
                        } else {
                            viewModel.dietaryPreferences.remove(pref)
                        }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(pref.title)
                            .font(.subheadline)
                        Text(pref.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(minHeight: YamadaTheme.minTouchTarget)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Allergies & Other")
                    .font(.subheadline)
                Text("Any food allergies, restrictions, or preferences not listed above")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("e.g., shellfish allergy, low sodium", text: $viewModel.customDietaryNote)
                    .textFieldStyle(.roundedBorder)
                    .font(.subheadline)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Save

    private var saveSection: some View {
        Section {
            if let error = viewModel.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Button {
                Task { await viewModel.save(appState: appState) }
            } label: {
                if viewModel.isSaving {
                    HStack {
                        Spacer()
                        ProgressView()
                            .padding(.trailing, 8)
                        Text("Saving...")
                        Spacer()
                    }
                } else {
                    Text("Save Changes")
                        .frame(maxWidth: .infinity)
                }
            }
            .disabled(viewModel.isSaving || !viewModel.hasChanges)
            .frame(minHeight: YamadaTheme.minTouchTarget)
        }
    }

    // MARK: - Save Success Banner

    private var saveSuccessBanner: some View {
        VStack {
            Spacer()
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Profile saved")
                    .font(.subheadline.weight(.medium))
            }
            .padding(YamadaTheme.Spacing.cardPadding)
            .background(.regularMaterial)
            .clipShape(Capsule())
            .padding(.bottom, YamadaTheme.Spacing.lg)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                withAnimation { viewModel.dismissSaveSuccess() }
            }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func profileField(
        _ title: String,
        text: Binding<String>,
        keyboard: UIKeyboardType,
        field: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            TextField(title, text: text)
                .keyboardType(keyboard)
            if let error = viewModel.validationError(for: field) {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
        .frame(minHeight: YamadaTheme.minTouchTarget)
    }
}
