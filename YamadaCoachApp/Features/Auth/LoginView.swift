import SwiftUI

/// Login screen with user ID authentication.
///
/// Displayed when the user has no valid session (tokens expired or first launch).
/// Authenticates against the backend's `POST /auth/token` endpoint using
/// `{user_id, token}` format (HMAC legacy auth).
struct LoginView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = AuthViewModel()
    @FocusState private var isUserIdFocused: Bool

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.xl) {
            Spacer()

            // App logo & title
            VStack(spacing: YamadaTheme.Spacing.md) {
                Image(systemName: "leaf.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.green.gradient)
                    .accessibilityHidden(true)

                Text("Yamada Coach")
                    .font(.largeTitle.bold())

                Text("Your AI health companion")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, YamadaTheme.Spacing.xl)

            // Form
            VStack(spacing: YamadaTheme.Spacing.md) {
                TextField("User ID", text: $viewModel.userId)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding()
                    .background(YamadaTheme.Colors.backgroundSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
                    .focused($isUserIdFocused)
                    .accessibilityLabel("User ID")
                    .submitLabel(.go)
                    .onSubmit { Task { await viewModel.signIn(appState: appState) } }
            }
            .padding(.horizontal, YamadaTheme.Spacing.lg)

            // Error
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .accessibilityLabel("Error: \(error)")
            }

            // Sign In Button
            Button {
                isUserIdFocused = false
                Task { await viewModel.signIn(appState: appState) }
            } label: {
                Group {
                    if viewModel.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Sign In")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!viewModel.isFormValid || viewModel.isLoading)
            .padding(.horizontal, YamadaTheme.Spacing.lg)
            .accessibilityLabel("Sign in")

            // New user → onboarding
            Button {
                appState.showOnboarding = true
            } label: {
                Text("New here? **Get started**")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel("Create new account")

            Spacer()
        }
    }
}
