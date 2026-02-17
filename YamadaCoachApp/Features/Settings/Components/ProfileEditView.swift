import SwiftUI

/// Profile editing — basic user info and goals.
///
/// Per SSOT §9.1.
struct ProfileEditView: View {
    @State private var name = ""
    @State private var age = ""
    @State private var heightCm = ""
    @State private var weightLbs = ""
    @State private var goalWeight = ""
    @State private var activityLevel = "moderate"

    private let activityLevels = ["sedentary", "light", "moderate", "active", "very_active"]

    var body: some View {
        Form {
            Section("Personal Info") {
                TextField("Name", text: $name)
                TextField("Age", text: $age)
                    .keyboardType(.numberPad)
                TextField("Height (cm)", text: $heightCm)
                    .keyboardType(.decimalPad)
                TextField("Weight (lbs)", text: $weightLbs)
                    .keyboardType(.decimalPad)
            }

            Section("Goals") {
                TextField("Target weight (lbs)", text: $goalWeight)
                    .keyboardType(.decimalPad)
                Picker("Activity level", selection: $activityLevel) {
                    ForEach(activityLevels, id: \.self) { level in
                        Text(level.replacingOccurrences(of: "_", with: " ").capitalized)
                            .tag(level)
                    }
                }
            }

            Section {
                Button("Save Changes") {
                    // TODO: Save to backend
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: YamadaTheme.minTouchTarget)
            }
        }
        .navigationTitle("Edit Profile")
    }
}
