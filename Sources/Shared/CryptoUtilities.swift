import Foundation
import CryptoKit

// MARK: - Encryption Utilities

/// Main encryption engine using AES-256-GCM with CryptoKit
/// Implements zero-knowledge architecture - master password never stored
public final class CryptoUtilities {

    // MARK: - Constants

    /// AES-256 requires 256-bit (32 byte) keys
    private static let keySize = 32

    /// Salt size for key derivation (128 bits recommended)
    private static let saltSize = 16

    /// PBKDF2 iteration count (100,000+ recommended for passwords)
    private static let pbkdf2Iterations = 100_000

    /// Chunk size for streaming large file encryption (1 MB)
    private static let encryptionChunkSize = 1024 * 1024

    // MARK: - Key Derivation

    /// Derives a 256-bit encryption key from a password using PBKDF2-HMAC-SHA256
    /// - Parameters:
    ///   - password: Master password provided by user
    ///   - salt: Cryptographic salt (should be unique per user)
    /// - Returns: 32-byte symmetric encryption key
    /// - Throws: HomeVaultError.keyDerivationFailed if derivation fails
    public static func deriveKey(from password: String, salt: Data) throws -> SymmetricKey {
        guard let passwordData = password.data(using: .utf8) else {
            throw HomeVaultError.keyDerivationFailed
        }

        // Use PBKDF2 with HMAC-SHA256
        let derivedKey = try deriveKeyPBKDF2(
            password: passwordData,
            salt: salt,
            iterations: pbkdf2Iterations,
            keyLength: keySize
        )

        return SymmetricKey(data: derivedKey)
    }

    /// Internal PBKDF2 implementation using CryptoKit
    private static func deriveKeyPBKDF2(
        password: Data,
        salt: Data,
        iterations: Int,
        keyLength: Int
    ) throws -> Data {
        var derivedKeyData = Data(count: keyLength)

        let result = derivedKeyData.withUnsafeMutableBytes { derivedKeyBytes in
            salt.withUnsafeBytes { saltBytes in
                password.withUnsafeBytes { passwordBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.baseAddress?.assumingMemoryBound(to: Int8.self),
                        password.count,
                        saltBytes.baseAddress?.assumingMemoryBound(to: UInt8.self),
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(iterations),
                        derivedKeyBytes.baseAddress?.assumingMemoryBound(to: UInt8.self),
                        keyLength
                    )
                }
            }
        }

        guard result == kCCSuccess else {
            throw HomeVaultError.keyDerivationFailed
        }

        return derivedKeyData
    }

    // MARK: - Data Encryption/Decryption

    /// Encrypts data using AES-256-GCM with authentication
    /// - Parameters:
    ///   - data: Plain data to encrypt
    ///   - key: 256-bit symmetric encryption key
    /// - Returns: Sealed box containing encrypted data, nonce, and auth tag
    /// - Throws: HomeVaultError.encryptionFailed
    public static func encrypt(data: Data, using key: SymmetricKey) throws -> Data {
        do {
            let sealedBox = try AES.GCM.seal(data, using: key)

            // Combine nonce + ciphertext + tag into single data blob
            // Format: [12 bytes nonce][variable ciphertext][16 bytes tag]
            guard let combined = sealedBox.combined else {
                throw HomeVaultError.encryptionFailed("Failed to create combined representation")
            }

            return combined
        } catch {
            throw HomeVaultError.encryptionFailed(error.localizedDescription)
        }
    }

    /// Decrypts data encrypted with AES-256-GCM
    /// - Parameters:
    ///   - encryptedData: Combined sealed box data (nonce + ciphertext + tag)
    ///   - key: 256-bit symmetric decryption key
    /// - Returns: Decrypted plain data
    /// - Throws: HomeVaultError.decryptionFailed
    public static func decrypt(encryptedData: Data, using key: SymmetricKey) throws -> Data {
        do {
            let sealedBox = try AES.GCM.SealedBox(combined: encryptedData)
            let decryptedData = try AES.GCM.open(sealedBox, using: key)
            return decryptedData
        } catch {
            throw HomeVaultError.decryptionFailed(error.localizedDescription)
        }
    }

    // MARK: - File Encryption/Decryption

    /// Encrypts a file with chunked streaming for large files
    /// - Parameters:
    ///   - sourceURL: URL of plain file to encrypt
    ///   - destinationURL: URL where encrypted file will be written
    ///   - key: Encryption key
    /// - Throws: HomeVaultError on encryption or I/O failure
    public static func encryptFile(
        at sourceURL: URL,
        to destinationURL: URL,
        using key: SymmetricKey
    ) throws {
        // For simplicity in MVP, encrypt entire file at once
        // TODO: Implement chunked streaming for files > 100MB
        let fileData = try Data(contentsOf: sourceURL)
        let encryptedData = try encrypt(data: fileData, using: key)
        try encryptedData.write(to: destinationURL)
    }

    /// Decrypts a file with chunked streaming for large files
    /// - Parameters:
    ///   - sourceURL: URL of encrypted file
    ///   - destinationURL: URL where decrypted file will be written
    ///   - key: Decryption key
    /// - Throws: HomeVaultError on decryption or I/O failure
    public static func decryptFile(
        at sourceURL: URL,
        to destinationURL: URL,
        using key: SymmetricKey
    ) throws {
        // For simplicity in MVP, decrypt entire file at once
        // TODO: Implement chunked streaming for files > 100MB
        let encryptedData = try Data(contentsOf: sourceURL)
        let decryptedData = try decrypt(encryptedData: encryptedData, using: key)
        try decryptedData.write(to: destinationURL)
    }

    // MARK: - Hashing

    /// Computes SHA-256 hash of data for integrity verification
    /// - Parameter data: Data to hash
    /// - Returns: Hex-encoded hash string
    public static func sha256Hash(of data: Data) -> String {
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }

    /// Computes SHA-256 hash of a file
    /// - Parameter url: File URL
    /// - Returns: Hex-encoded hash string
    /// - Throws: Error if file cannot be read
    public static func sha256Hash(of url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        return sha256Hash(of: data)
    }

    // MARK: - Random Generation

    /// Generates cryptographically secure random salt
    /// - Parameter size: Number of bytes (default 16)
    /// - Returns: Random salt data
    public static func generateSalt(size: Int = saltSize) -> Data {
        var bytes = [UInt8](repeating: 0, count: size)
        let result = SecRandomCopyBytes(kSecRandomDefault, size, &bytes)

        // SecRandomCopyBytes should never fail on modern systems
        precondition(result == errSecSuccess, "Failed to generate random bytes")

        return Data(bytes)
    }

    /// Generates a random authentication token
    /// - Returns: URL-safe base64 encoded token string
    public static func generateToken() -> String {
        let tokenData = generateSalt(size: 32)
        return tokenData.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    // MARK: - Password Hashing

    /// Hashes a password using PBKDF2 for storage
    /// - Parameters:
    ///   - password: Plain password
    ///   - salt: Unique salt for this password
    /// - Returns: Hex-encoded hash string
    /// - Throws: HomeVaultError.keyDerivationFailed
    public static func hashPassword(_ password: String, salt: Data) throws -> String {
        guard let passwordData = password.data(using: .utf8) else {
            throw HomeVaultError.keyDerivationFailed
        }

        let hash = try deriveKeyPBKDF2(
            password: passwordData,
            salt: salt,
            iterations: pbkdf2Iterations,
            keyLength: keySize
        )

        return hash.map { String(format: "%02x", $0) }.joined()
    }

    /// Verifies a password against a stored hash
    /// - Parameters:
    ///   - password: Plain password to verify
    ///   - hash: Stored password hash
    ///   - salt: Salt used during hashing
    /// - Returns: True if password matches
    public static func verifyPassword(
        _ password: String,
        against hash: String,
        salt: Data
    ) -> Bool {
        do {
            let computedHash = try hashPassword(password, salt: salt)
            // Constant-time comparison to prevent timing attacks
            return constantTimeCompare(computedHash, hash)
        } catch {
            return false
        }
    }

    /// Constant-time string comparison to prevent timing attacks
    private static func constantTimeCompare(_ a: String, _ b: String) -> Bool {
        guard a.count == b.count else { return false }

        let aBytes = Array(a.utf8)
        let bBytes = Array(b.utf8)

        var result = 0
        for i in 0..<aBytes.count {
            result |= Int(aBytes[i] ^ bBytes[i])
        }

        return result == 0
    }
}

// MARK: - CommonCrypto Bridge

// Import CommonCrypto for PBKDF2
#if canImport(CommonCrypto)
import CommonCrypto
#else
// Fallback function declarations if CommonCrypto not available
@_silgen_name("CCKeyDerivationPBKDF")
func CCKeyDerivationPBKDF(
    _ algorithm: UInt32,
    _ password: UnsafePointer<Int8>?,
    _ passwordLen: Int,
    _ salt: UnsafePointer<UInt8>?,
    _ saltLen: Int,
    _ prf: UInt32,
    _ rounds: UInt32,
    _ derivedKey: UnsafeMutablePointer<UInt8>?,
    _ derivedKeyLen: Int
) -> Int32

let kCCPBKDF2: UInt32 = 2
let kCCPRFHmacAlgSHA256: UInt32 = 3
let kCCSuccess: Int32 = 0
#endif
