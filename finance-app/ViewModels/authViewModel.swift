import Foundation
import SwiftUI
import LocalAuthentication

enum AuthState {
    case bootstrapping
    case unauthenticated
    case authenticated
}

@MainActor
@Observable
class AuthViewModel {
    var state: AuthState = .bootstrapping

    private var isAuthenticating = false

    init() {
        Task {
            await bootstrap()
            await unlock()
        }
    }

    func bootstrap() async {
        state = .bootstrapping

        guard await validateSession() else {
            state = .unauthenticated
            return
        }
    }

    func unlock() async {
        guard state == .bootstrapping else { return }

        guard await validateSession() else {
            state = .unauthenticated
            return
        }

        await authenticateBiometrics()
    }

    func login(rut: String, pass: String) async throws {
        _ = try await AuthService.shared.login(rut: rut, password: pass)
        state = .authenticated
    }

    func logout() {
        if let token = KeychainManager.shared.getAccessToken() {
            Task {
                try? await AuthService.shared.logout(token: token)
            }
        }
        KeychainManager.shared.deleteTokens()
        state = .unauthenticated
    }

    func lock() {
        guard state == .authenticated else { return }
        state = .bootstrapping
    }

    private func validateSession() async -> Bool {
        guard let token = KeychainManager.shared.getAccessToken() else {
            return false
        }

        if JWTDecoder.isExpired(token: token) {
            do {
                _ = try await AuthService.shared.refresh()
                return true
            } catch {
                KeychainManager.shared.deleteTokens()
                return false
            }
        }

        return true
    }

    private func authenticateBiometrics() async {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }

        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            state = .authenticated
            return
        }

        let success = await withCheckedContinuation { continuation in
            context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Desbloquea la aplicación"
            ) { success, _ in
                continuation.resume(returning: success)
            }
        }

        if success {
            state = .authenticated
        }
    }
}
