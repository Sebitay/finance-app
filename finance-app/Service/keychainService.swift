import Foundation
import Security

class KeychainManager {
    static let shared = KeychainManager()
    
    private let accessTokenKey = "access_token"
    private let refreshTokenKey = "refresh_token"
    private let userKey = "session_user"
    
    private init() {}
    
    @discardableResult
    func saveTokens(accessToken: String, refreshToken: String) -> Bool {
        let accessSaved = save(key: accessTokenKey, value: accessToken)
        let refreshSaved = save(key: refreshTokenKey, value: refreshToken)
        return accessSaved && refreshSaved
    }
    
    @discardableResult
    func updateAccessToken(_ token: String) -> Bool {
        return save(key: accessTokenKey, value: token)
    }
    
    func getAccessToken() -> String? {
        return get(key: accessTokenKey)
    }
    
    func getRefreshToken() -> String? {
        return get(key: refreshTokenKey)
    }
    
    @discardableResult
    func deleteTokens() -> Bool {
        let accessDeleted = delete(key: accessTokenKey)
        let refreshDeleted = delete(key: refreshTokenKey)
        return accessDeleted && refreshDeleted
    }

    @discardableResult
    func saveUser(_ user: SessionUser) -> Bool {
        guard let data = try? JSONEncoder().encode(user),
              let json = String(data: data, encoding: .utf8) else {
            return false
        }
        return save(key: userKey, value: json)
    }

    func getUser() -> SessionUser? {
        guard let json = get(key: userKey),
              let data = json.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(SessionUser.self, from: data)
    }

    @discardableResult
    func deleteUser() -> Bool {
        delete(key: userKey)
    }

    func clearSession() {
        deleteTokens()
        deleteUser()
    }

    private func save(key: String, value: String) -> Bool {
        let data = Data(value.utf8)
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }
    
    private func get(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)
        
        if status == errSecSuccess, let data = dataTypeRef as? Data {
            return String(data: data, encoding: .utf8)
        }
        return nil
    }
    
    private func delete(key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}