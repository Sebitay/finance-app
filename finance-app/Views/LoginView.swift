import SwiftUI

struct LoginView: View {
    @Environment(AuthViewModel.self) private var authViewModel

    @State private var rut = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    @FocusState private var focusedField: Field?

    private enum Field {
        case rut, password
    }

    private var canSubmit: Bool {
        RUTFormatter.isComplete(rut) && !password.isEmpty
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 80)

                    header.padding(.bottom, 48)
                    form.padding(.horizontal, 24)

                    Spacer(minLength: 80)
                }
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .animation(.easeInOut(duration: 0.2), value: errorMessage)
        .animation(.easeInOut(duration: 0.2), value: isLoading)
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.line.uptrend.xyaxis.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(.primary, Color.accentColor.opacity(0.85))
                .symbolRenderingMode(.palette)

            Text("Finance")
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(.primary)

        }
    }

    private var form: some View {
        VStack(spacing: 20) {
            if let errorMessage {
                errorBanner(message: errorMessage)
            }

            VStack(spacing: 12) {
                LoginField(
                    title: "RUT",
                    text: $rut,
                    icon: "person.fill",
                    isSecure: false
                )
                .focused($focusedField, equals: .rut)
                .textContentType(.username)
                .keyboardType(.asciiCapable)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.next)
                .onChange(of: rut) { _, newValue in
                    let formatted = RUTFormatter.format(newValue)
                    if formatted != newValue {
                        rut = formatted
                    }
                }
                .onSubmit { focusedField = .password }

                LoginField(
                    title: "Password",
                    text: $password,
                    icon: "lock.fill",
                    isSecure: true
                )
                .focused($focusedField, equals: .password)
                .textContentType(.password)
                .submitLabel(.go)
                .onSubmit { submitLogin() }
            }

            Button(action: submitLogin) {
                Group {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Login")
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
            }
            .buttonStyle(.plain)
            .background(canSubmit && !isLoading ? Color.accentColor : Color.accentColor.opacity(0.4))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(!canSubmit || isLoading)
        }
    }

    private func errorBanner(message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(.red)

            Text(message)
                .font(.footnote)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func submitLogin() {
        guard canSubmit, !isLoading else { return }

        focusedField = nil
        errorMessage = nil
        isLoading = true

        Task {
            do {
                try await authViewModel.login(
                    rut: RUTFormatter.plain(rut),
                    pass: password
                )
            } catch let error as AuthError {
                errorMessage = message(for: error)
            } catch {
                errorMessage = String(localized: "An unexpected error occurred")
            }
            isLoading = false
        }
    }

    private func message(for error: AuthError) -> String {
        switch error {
        case .invalidCredentials:
            return String(localized: "Invalid RUT or password")
        case .sessionExpired:
            return String(localized: "Your session has expired")
        case .noRefreshToken:
            return String(localized: "No valid session found")
        case .invalidURL, .decodingError:
            return String(localized: "Configuration error, Contact support")
        case .serverError:
            return String(localized: "Server error, Try again later")
        }
    }
}

private struct LoginField: View {
    let title: String
    @Binding var text: String
    let icon: String
    let isSecure: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(width: 20)

            Group {
                if isSecure {
                    SecureField(title, text: $text)
                } else {
                    TextField(title, text: $text)
                }
            }
            .font(.body)
            .textFieldStyle(.plain)
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .background(Color(.tertiarySystemFill))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

#Preview {
    LoginView()
        .environment(AuthViewModel())
}
