import XCTest
import CryptoKit
@testable import Shared

final class CryptoUtilitiesTests: XCTestCase {

    // MARK: - Key Derivation Tests

    func testKeyDerivationFromPassword() throws {
        let password = "MySecurePassword123!"
        let salt = CryptoUtilities.generateSalt()

        let key = try CryptoUtilities.deriveKey(from: password, salt: salt)

        // Verify key has correct size (256 bits = 32 bytes)
        key.withUnsafeBytes { bytes in
            XCTAssertEqual(bytes.count, 32, "Key should be 256 bits (32 bytes)")
        }
    }

    func testKeyDerivationDeterministic() throws {
        let password = "TestPassword"
        let salt = Data([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16])

        let key1 = try CryptoUtilities.deriveKey(from: password, salt: salt)
        let key2 = try CryptoUtilities.deriveKey(from: password, salt: salt)

        // Same password and salt should produce identical keys
        let key1Data = key1.withUnsafeBytes { Data($0) }
        let key2Data = key2.withUnsafeBytes { Data($0) }

        XCTAssertEqual(key1Data, key2Data, "Key derivation should be deterministic")
    }

    func testDifferentSaltsProduceDifferentKeys() throws {
        let password = "TestPassword"
        let salt1 = CryptoUtilities.generateSalt()
        let salt2 = CryptoUtilities.generateSalt()

        let key1 = try CryptoUtilities.deriveKey(from: password, salt: salt1)
        let key2 = try CryptoUtilities.deriveKey(from: password, salt: salt2)

        let key1Data = key1.withUnsafeBytes { Data($0) }
        let key2Data = key2.withUnsafeBytes { Data($0) }

        XCTAssertNotEqual(key1Data, key2Data, "Different salts should produce different keys")
    }

    // MARK: - Data Encryption/Decryption Tests

    func testDataEncryptionDecryption() throws {
        let plaintext = "Hello, HomeVault! This is secret data.".data(using: .utf8)!
        let password = "StrongPassword"
        let salt = CryptoUtilities.generateSalt()
        let key = try CryptoUtilities.deriveKey(from: password, salt: salt)

        // Encrypt
        let encrypted = try CryptoUtilities.encrypt(data: plaintext, using: key)

        // Verify encrypted data is different from plaintext
        XCTAssertNotEqual(encrypted, plaintext, "Encrypted data should differ from plaintext")

        // Verify encrypted data includes nonce + ciphertext + tag
        // AES-GCM: 12 bytes nonce + ciphertext + 16 bytes tag
        XCTAssertGreaterThan(encrypted.count, plaintext.count, "Encrypted data should be larger")

        // Decrypt
        let decrypted = try CryptoUtilities.decrypt(encryptedData: encrypted, using: key)

        // Verify decrypted matches original
        XCTAssertEqual(decrypted, plaintext, "Decrypted data should match original plaintext")
    }

    func testEncryptionWithDifferentKeys() throws {
        let plaintext = "Secret message".data(using: .utf8)!
        let password1 = "Password1"
        let password2 = "Password2"
        let salt1 = CryptoUtilities.generateSalt()
        let salt2 = CryptoUtilities.generateSalt()

        let key1 = try CryptoUtilities.deriveKey(from: password1, salt: salt1)
        let key2 = try CryptoUtilities.deriveKey(from: password2, salt: salt2)

        let encrypted = try CryptoUtilities.encrypt(data: plaintext, using: key1)

        // Attempting to decrypt with wrong key should fail
        XCTAssertThrowsError(try CryptoUtilities.decrypt(encryptedData: encrypted, using: key2)) {
            error in
            XCTAssertTrue(error is HomeVaultError, "Should throw HomeVaultError")
        }
    }

    func testEncryptionOfLargeData() throws {
        // Test with 5MB of data
        let largeData = Data(repeating: 0x42, count: 5 * 1024 * 1024)
        let password = "TestPassword"
        let salt = CryptoUtilities.generateSalt()
        let key = try CryptoUtilities.deriveKey(from: password, salt: salt)

        let encrypted = try CryptoUtilities.encrypt(data: largeData, using: key)
        let decrypted = try CryptoUtilities.decrypt(encryptedData: encrypted, using: key)

        XCTAssertEqual(decrypted, largeData, "Large data should encrypt and decrypt correctly")
    }

    func testEncryptionOfEmptyData() throws {
        let emptyData = Data()
        let password = "TestPassword"
        let salt = CryptoUtilities.generateSalt()
        let key = try CryptoUtilities.deriveKey(from: password, salt: salt)

        let encrypted = try CryptoUtilities.encrypt(data: emptyData, using: key)
        let decrypted = try CryptoUtilities.decrypt(encryptedData: encrypted, using: key)

        XCTAssertEqual(decrypted, emptyData, "Empty data should encrypt and decrypt correctly")
    }

    // MARK: - File Encryption Tests

    func testFileEncryptionDecryption() throws {
        let tempDir = FileManager.default.temporaryDirectory
        let plainFile = tempDir.appendingPathComponent("plain_\(UUID().uuidString).txt")
        let encryptedFile = tempDir.appendingPathComponent("encrypted_\(UUID().uuidString).enc")
        let decryptedFile = tempDir.appendingPathComponent("decrypted_\(UUID().uuidString).txt")

        // Create test file
        let testContent = "This is a test file for encryption.\nIt has multiple lines.\n🔐"
        try testContent.write(to: plainFile, atomically: true, encoding: .utf8)

        // Encrypt file
        let password = "FilePassword"
        let salt = CryptoUtilities.generateSalt()
        let key = try CryptoUtilities.deriveKey(from: password, salt: salt)

        try CryptoUtilities.encryptFile(at: plainFile, to: encryptedFile, using: key)

        // Verify encrypted file exists and is different
        XCTAssertTrue(FileManager.default.fileExists(atPath: encryptedFile.path))
        let encryptedData = try Data(contentsOf: encryptedFile)
        let plainData = try Data(contentsOf: plainFile)
        XCTAssertNotEqual(encryptedData, plainData)

        // Decrypt file
        try CryptoUtilities.decryptFile(at: encryptedFile, to: decryptedFile, using: key)

        // Verify decrypted content matches original
        let decryptedContent = try String(contentsOf: decryptedFile, encoding: .utf8)
        XCTAssertEqual(decryptedContent, testContent)

        // Cleanup
        try? FileManager.default.removeItem(at: plainFile)
        try? FileManager.default.removeItem(at: encryptedFile)
        try? FileManager.default.removeItem(at: decryptedFile)
    }

    // MARK: - Hash Tests

    func testSHA256HashOfData() {
        let data = "Hello, World!".data(using: .utf8)!
        let hash = CryptoUtilities.sha256Hash(of: data)

        // SHA-256 produces 64 hex characters (256 bits)
        XCTAssertEqual(hash.count, 64, "SHA-256 hash should be 64 hex characters")

        // Known hash for "Hello, World!"
        let expectedHash = "dffd6021bb2bd5b0af676290809ec3a53191dd81c7f70a4b28688a362182986f"
        XCTAssertEqual(hash, expectedHash, "Hash should match known value")
    }

    func testSHA256HashDeterministic() {
        let data = "Test data".data(using: .utf8)!

        let hash1 = CryptoUtilities.sha256Hash(of: data)
        let hash2 = CryptoUtilities.sha256Hash(of: data)

        XCTAssertEqual(hash1, hash2, "Hashing should be deterministic")
    }

    func testSHA256HashOfFile() throws {
        let tempDir = FileManager.default.temporaryDirectory
        let testFile = tempDir.appendingPathComponent("hashtest_\(UUID().uuidString).txt")

        let content = "File content for hashing"
        try content.write(to: testFile, atomically: true, encoding: .utf8)

        let fileHash = try CryptoUtilities.sha256Hash(of: testFile)
        let dataHash = CryptoUtilities.sha256Hash(of: content.data(using: .utf8)!)

        XCTAssertEqual(fileHash, dataHash, "File hash should match data hash")

        // Cleanup
        try? FileManager.default.removeItem(at: testFile)
    }

    // MARK: - Random Generation Tests

    func testSaltGeneration() {
        let salt1 = CryptoUtilities.generateSalt()
        let salt2 = CryptoUtilities.generateSalt()

        // Salts should be 16 bytes by default
        XCTAssertEqual(salt1.count, 16)
        XCTAssertEqual(salt2.count, 16)

        // Salts should be unique
        XCTAssertNotEqual(salt1, salt2, "Generated salts should be unique")
    }

    func testCustomSaltSize() {
        let salt = CryptoUtilities.generateSalt(size: 32)
        XCTAssertEqual(salt.count, 32, "Should generate salt of custom size")
    }

    func testTokenGeneration() {
        let token1 = CryptoUtilities.generateToken()
        let token2 = CryptoUtilities.generateToken()

        // Tokens should be non-empty strings
        XCTAssertFalse(token1.isEmpty)
        XCTAssertFalse(token2.isEmpty)

        // Tokens should be unique
        XCTAssertNotEqual(token1, token2, "Generated tokens should be unique")

        // Tokens should be URL-safe (no +, /, or =)
        XCTAssertFalse(token1.contains("+"))
        XCTAssertFalse(token1.contains("/"))
        XCTAssertFalse(token1.contains("="))
    }

    // MARK: - Password Hashing Tests

    func testPasswordHashing() throws {
        let password = "SecurePassword123"
        let salt = CryptoUtilities.generateSalt()

        let hash = try CryptoUtilities.hashPassword(password, salt: salt)

        // Hash should be 64 hex characters (256 bits)
        XCTAssertEqual(hash.count, 64)
    }

    func testPasswordHashingDeterministic() throws {
        let password = "TestPassword"
        let salt = Data([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16])

        let hash1 = try CryptoUtilities.hashPassword(password, salt: salt)
        let hash2 = try CryptoUtilities.hashPassword(password, salt: salt)

        XCTAssertEqual(hash1, hash2, "Password hashing should be deterministic")
    }

    func testPasswordVerification() throws {
        let password = "CorrectPassword"
        let wrongPassword = "WrongPassword"
        let salt = CryptoUtilities.generateSalt()

        let hash = try CryptoUtilities.hashPassword(password, salt: salt)

        // Correct password should verify
        let correctVerification = CryptoUtilities.verifyPassword(
            password,
            against: hash,
            salt: salt
        )
        XCTAssertTrue(correctVerification, "Correct password should verify")

        // Wrong password should not verify
        let wrongVerification = CryptoUtilities.verifyPassword(
            wrongPassword,
            against: hash,
            salt: salt
        )
        XCTAssertFalse(wrongVerification, "Wrong password should not verify")
    }

    // MARK: - Security Tests

    func testAuthenticationTagValidation() throws {
        let plaintext = "Secret data".data(using: .utf8)!
        let password = "Password"
        let salt = CryptoUtilities.generateSalt()
        let key = try CryptoUtilities.deriveKey(from: password, salt: salt)

        var encrypted = try CryptoUtilities.encrypt(data: plaintext, using: key)

        // Tamper with the encrypted data (flip a bit in the ciphertext)
        if encrypted.count > 20 {
            encrypted[15] ^= 0xFF
        }

        // Decryption should fail due to authentication tag mismatch
        XCTAssertThrowsError(try CryptoUtilities.decrypt(encryptedData: encrypted, using: key)) {
            error in
            XCTAssertTrue(error is HomeVaultError, "Should throw HomeVaultError for tampered data")
        }
    }

    func testNonceUniqueness() throws {
        let plaintext = "Same message".data(using: .utf8)!
        let password = "Password"
        let salt = CryptoUtilities.generateSalt()
        let key = try CryptoUtilities.deriveKey(from: password, salt: salt)

        // Encrypt same message twice
        let encrypted1 = try CryptoUtilities.encrypt(data: plaintext, using: key)
        let encrypted2 = try CryptoUtilities.encrypt(data: plaintext, using: key)

        // Even with same plaintext and key, ciphertexts should differ due to random nonce
        XCTAssertNotEqual(encrypted1, encrypted2, "Encrypting same data twice should produce different ciphertexts")

        // Both should decrypt to same plaintext
        let decrypted1 = try CryptoUtilities.decrypt(encryptedData: encrypted1, using: key)
        let decrypted2 = try CryptoUtilities.decrypt(encryptedData: encrypted2, using: key)

        XCTAssertEqual(decrypted1, plaintext)
        XCTAssertEqual(decrypted2, plaintext)
    }
}
