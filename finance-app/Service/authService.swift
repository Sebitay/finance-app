import Foundation

enum AuthError: Error {
    case invalidURL
    case invalidCredentials
    case serverError(Int)
    case decodingError
    case noRefreshToken
    case sessionExpired
}

struct TokenResponse: Codable {
    let access_token: String
    let refresh_token: String
    let token_type: String?
    let expires_in: Int?
    let user: UserPublicResponse?
}

class AuthService {
    static let shared = AuthService()
    private let baseURL = "https://finance-api.sebitay.cl"

    private init() {}

    func login(rut: String, password: String) async throws -> SessionUser {
        guard let url = URL(string: "\(baseURL)/auth/token") else {
            throw AuthError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let bodyString = "username=\(rut)&password=\(password)"
        request.httpBody = bodyString.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.serverError(0)
        }

        if httpResponse.statusCode == 401 {
            throw AuthError.invalidCredentials
        }

        guard httpResponse.statusCode == 200 else {
            throw AuthError.serverError(httpResponse.statusCode)
        }

        do {
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)

            KeychainManager.shared.saveTokens(
                accessToken: tokenResponse.access_token,
                refreshToken: tokenResponse.refresh_token
            )

            let user: SessionUser
            if let apiUser = tokenResponse.user {
                user = apiUser.asSessionUser
            } else {
                user = try await fetchCurrentUser()
            }

            KeychainManager.shared.saveUser(user)
            return user
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.decodingError
        }
    }

    func fetchCurrentUser() async throws -> SessionUser {
        guard let token = KeychainManager.shared.getAccessToken() else {
            throw AuthError.sessionExpired
        }

        guard let url = URL(string: "\(baseURL)/auth/me") else {
            throw AuthError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.serverError(0)
        }

        if httpResponse.statusCode == 401 {
            throw AuthError.sessionExpired
        }

        guard httpResponse.statusCode == 200 else {
            throw AuthError.serverError(httpResponse.statusCode)
        }

        do {
            let userResponse = try JSONDecoder().decode(UserPublicResponse.self, from: data)
            return userResponse.asSessionUser
        } catch {
            throw AuthError.decodingError
        }
    }

    func refresh() async throws -> String {
        guard let refreshToken = KeychainManager.shared.getRefreshToken() else {
            throw AuthError.noRefreshToken
        }

        guard let url = URL(string: "\(baseURL)/auth/refresh") else {
            throw AuthError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = ["refresh_token": refreshToken]
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.serverError(0)
        }

        if httpResponse.statusCode == 401 {
            KeychainManager.shared.clearSession()
            throw AuthError.sessionExpired
        }

        guard httpResponse.statusCode == 200 else {
            throw AuthError.serverError(httpResponse.statusCode)
        }

        do {
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)

            KeychainManager.shared.saveTokens(
                accessToken: tokenResponse.access_token,
                refreshToken: tokenResponse.refresh_token
            )

            return tokenResponse.access_token
        } catch {
            throw AuthError.decodingError
        }
    }

    func logout(token: String) async throws {
        guard let url = URL(string: "\(baseURL)/auth/logout") else {
            throw AuthError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.serverError(0)
        }

        guard httpResponse.statusCode == 204 else {
            throw AuthError.serverError(httpResponse.statusCode)
        }
    }
}
