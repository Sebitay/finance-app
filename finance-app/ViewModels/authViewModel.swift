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
    var currentUser: SessionUser?

    private var isAuthenticating = false

    var resolvedUser: SessionUser? {
        if let currentUser {
            return currentUser
        }
        if let stored = KeychainManager.shared.getUser() {
            currentUser = stored
            return stored
        }
        return nil
    }

    init() {
        Task {
            await bootstrap()
            await unlock()
        }
    }

    func bootstrap() async {
        state = .bootstrapping

        guard await validateSession() else {
            invalidateSession()
            return
        }

        guard await loadUser() else {
            invalidateSession()
            return
        }
    }

    func unlock() async {
        guard state == .bootstrapping else { return }

        guard await validateSession() else {
            invalidateSession()
            return
        }

        guard resolvedUser != nil else {
            invalidateSession()
            return
        }

        await authenticateBiometrics()
    }

    func login(rut: String, pass: String) async throws {
        let user = try await AuthService.shared.login(rut: rut, password: pass)
        currentUser = user
        state = .authenticated
    }

    func logout() {
        if let token = KeychainManager.shared.getAccessToken() {
            Task {
                try? await AuthService.shared.logout(token: token)
            }
        }
        invalidateSession()
    }

    func lock() {
        guard state == .authenticated else { return }
        state = .bootstrapping
    }

    private func loadUser() async -> Bool {
        if let stored = KeychainManager.shared.getUser() {
            currentUser = stored
            return true
        }

        do {
            let user = try await AuthService.shared.fetchCurrentUser()
            KeychainManager.shared.saveUser(user)
            currentUser = user
            return true
        } catch {
            return false
        }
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
                return false
            }
        }

        return true
    }

    private func invalidateSession() {
        KeychainManager.shared.clearSession()
        currentUser = nil
        state = .unauthenticated
    }

    private func authenticateBiometrics() async {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }

        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            if resolvedUser != nil {
                state = .authenticated
            } else {
                invalidateSession()
            }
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

        if success, resolvedUser != nil {
            state = .authenticated
        }
    }
}
