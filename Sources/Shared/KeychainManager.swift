import Foundation
import Security

// MARK: - Keychain Manager

/// Manages secure storage of sensitive data in macOS Keychain
/// All encryption keys, tokens, and credentials are stored securely
public final class KeychainManager {

    // MARK: - Constants

    private static let serviceName = "com.homevault.secure"

    // Keychain item keys
    public enum KeychainKey: String {
        case masterKey = "master_encryption_key"
        case authToken = "auth_token"
        case deviceId = "device_id"
        case salt = "password_salt"
    }

    // MARK: - Save

    /// Saves data securely to the Keychain
    /// - Parameters:
    ///   - data: Data to store
    ///   - key: Unique identifier for this keychain item
    /// - Throws: HomeVaultError.storageError if save fails
    public static func save(_ data: Data, for key: KeychainKey) throws {
        // Delete existing item first (if any)
        try? delete(key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key.rawValue,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw HomeVaultError.storageError("Keychain save failed with status: \(status)")
        }
    }

    /// Saves a string securely to the Keychain
    /// - Parameters:
    ///   - string: String to store
    ///   - key: Unique identifier
    /// - Throws: HomeVaultError.storageError
    public static func save(_ string: String, for key: KeychainKey) throws {
        guard let data = string.data(using: .utf8) else {
            throw HomeVaultError.storageError("Failed to encode string")
        }
        try save(data, for: key)
    }

    // MARK: - Retrieve

    /// Retrieves data from the Keychain
    /// - Parameter key: Unique identifier
    /// - Returns: Stored data, or nil if not found
    /// - Throws: HomeVaultError.storageError on retrieval error (not including "not found")
    public static func retrieve(_ key: KeychainKey) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess else {
            throw HomeVaultError.storageError("Keychain retrieval failed with status: \(status)")
        }

        return result as? Data
    }

    /// Retrieves a string from the Keychain
    /// - Parameter key: Unique identifier
    /// - Returns: Stored string, or nil if not found
    /// - Throws: HomeVaultError.storageError
    public static func retrieveString(_ key: KeychainKey) throws -> String? {
        guard let data = try retrieve(key) else {
            return nil
        }

        guard let string = String(data: data, encoding: .utf8) else {
            throw HomeVaultError.storageError("Failed to decode string")
        }

        return string
    }

    // MARK: - Delete

    /// Deletes an item from the Keychain
    /// - Parameter key: Unique identifier
    /// - Throws: HomeVaultError.storageError if deletion fails (ignores "not found")
    public static func delete(_ key: KeychainKey) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key.rawValue
        ]

        let status = SecItemDelete(query as CFDictionary)

        // It's OK if item doesn't exist
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw HomeVaultError.storageError("Keychain deletion failed with status: \(status)")
        }
    }

    // MARK: - Clear All

    /// Deletes all HomeVault items from the Keychain
    /// Use with caution - this will require user to re-authenticate
    /// - Throws: HomeVaultError.storageError
    public static func clearAll() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName
        ]

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw HomeVaultError.storageError("Keychain clear failed with status: \(status)")
        }
    }

    // MARK: - Symmetric Key Storage

    /// Saves a CryptoKit SymmetricKey to the Keychain
    /// - Parameters:
    ///   - key: Symmetric encryption key
    ///   - identifier: Unique identifier
    /// - Throws: HomeVaultError.storageError
    public static func saveKey(_ key: CryptoKit.SymmetricKey, for identifier: KeychainKey) throws {
        let keyData = key.withUnsafeBytes { Data($0) }
        try save(keyData, for: identifier)
    }

    /// Retrieves a CryptoKit SymmetricKey from the Keychain
    /// - Parameter identifier: Unique identifier
    /// - Returns: Symmetric key, or nil if not found
    /// - Throws: HomeVaultError.storageError
    public static func retrieveKey(_ identifier: KeychainKey) throws -> CryptoKit.SymmetricKey? {
        guard let keyData = try retrieve(identifier) else {
            return nil
        }
        return CryptoKit.SymmetricKey(data: keyData)
    }
}

// MARK: - Keychain Extensions

extension KeychainManager {

    /// Checks if a master encryption key exists in Keychain
    /// - Returns: True if key exists
    public static func hasMasterKey() -> Bool {
        return (try? retrieve(.masterKey)) != nil
    }

    /// Checks if an authentication token exists
    /// - Returns: True if token exists
    public static func hasAuthToken() -> Bool {
        return (try? retrieve(.authToken)) != nil
    }

    /// Retrieves the device ID, creating one if it doesn't exist
    /// - Returns: UUID identifying this device
    /// - Throws: HomeVaultError.storageError
    public static func getOrCreateDeviceId() throws -> UUID {
        if let existingId = try retrieveString(.deviceId),
           let uuid = UUID(uuidString: existingId) {
            return uuid
        }

        // Create new device ID
        let newId = UUID()
        try save(newId.uuidString, for: .deviceId)
        return newId
    }
}
