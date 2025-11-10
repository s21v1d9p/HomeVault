import Foundation

// MARK: - Core Data Models

/// Represents a file in the HomeVault system with metadata
public struct VaultFile: Codable, Identifiable {
    public let id: UUID
    public let name: String
    public let path: String
    public let size: Int64
    public let createdAt: Date
    public let modifiedAt: Date
    public let sha256Hash: String
    public let isDirectory: Bool
    public let parentPath: String?

    public init(
        id: UUID = UUID(),
        name: String,
        path: String,
        size: Int64,
        createdAt: Date,
        modifiedAt: Date,
        sha256Hash: String,
        isDirectory: Bool,
        parentPath: String? = nil
    ) {
        self.id = id
        self.name = name
        self.path = path
        self.size = size
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.sha256Hash = sha256Hash
        self.isDirectory = isDirectory
        self.parentPath = parentPath
    }
}

/// Represents a device connected to the HomeVault system
public struct ConnectedDevice: Codable, Identifiable {
    public let id: UUID
    public let name: String
    public let deviceType: DeviceType
    public let lastSeen: Date
    public let publicKey: String
    public let isActive: Bool

    public enum DeviceType: String, Codable {
        case mac
        case iphone
        case ipad
        case web
    }

    public init(
        id: UUID = UUID(),
        name: String,
        deviceType: DeviceType,
        lastSeen: Date,
        publicKey: String,
        isActive: Bool = true
    ) {
        self.id = id
        self.name = name
        self.deviceType = deviceType
        self.lastSeen = lastSeen
        self.publicKey = publicKey
        self.isActive = isActive
    }
}

/// Represents authentication credentials
public struct AuthCredentials: Codable {
    public let username: String
    public let passwordHash: String
    public let salt: Data
    public let totpSecret: String?

    public init(username: String, passwordHash: String, salt: Data, totpSecret: String? = nil) {
        self.username = username
        self.passwordHash = passwordHash
        self.salt = salt
        self.totpSecret = totpSecret
    }
}

/// Represents an authentication token
public struct AuthToken: Codable {
    public let token: String
    public let deviceId: UUID
    public let expiresAt: Date
    public let createdAt: Date

    public init(token: String, deviceId: UUID, expiresAt: Date, createdAt: Date = Date()) {
        self.token = token
        self.deviceId = deviceId
        self.expiresAt = expiresAt
        self.createdAt = createdAt
    }

    public var isExpired: Bool {
        return Date() > expiresAt
    }
}

/// Sync status for files
public enum SyncStatus: String, Codable {
    case synced
    case syncing
    case pendingUpload
    case pendingDownload
    case conflict
    case error
}

/// Conflict resolution strategy
public enum ConflictResolution: String, Codable {
    case keepLocal
    case keepRemote
    case keepBoth
    case manual
}

/// Server configuration
public struct ServerConfig: Codable {
    public var port: Int
    public var enableRemoteAccess: Bool
    public var dynamicDNSHostname: String?
    public var maxUploadBandwidthKBps: Int?
    public var maxDownloadBandwidthKBps: Int?
    public var syncFolders: [String]
    public var excludePatterns: [String]
    public var launchAtLogin: Bool

    public init(
        port: Int = 8443,
        enableRemoteAccess: Bool = false,
        dynamicDNSHostname: String? = nil,
        maxUploadBandwidthKBps: Int? = nil,
        maxDownloadBandwidthKBps: Int? = nil,
        syncFolders: [String] = [],
        excludePatterns: [String] = [".git", ".DS_Store", "node_modules"],
        launchAtLogin: Bool = true
    ) {
        self.port = port
        self.enableRemoteAccess = enableRemoteAccess
        self.dynamicDNSHostname = dynamicDNSHostname
        self.maxUploadBandwidthKBps = maxUploadBandwidthKBps
        self.maxDownloadBandwidthKBps = maxDownloadBandwidthKBps
        self.syncFolders = syncFolders
        self.excludePatterns = excludePatterns
        self.launchAtLogin = launchAtLogin
    }
}

// MARK: - API Request/Response Models

public struct LoginRequest: Codable {
    public let username: String
    public let password: String
    public let totpCode: String?
    public let deviceId: UUID
    public let deviceName: String

    public init(username: String, password: String, totpCode: String?, deviceId: UUID, deviceName: String) {
        self.username = username
        self.password = password
        self.totpCode = totpCode
        self.deviceId = deviceId
        self.deviceName = deviceName
    }
}

public struct LoginResponse: Codable {
    public let success: Bool
    public let token: String?
    public let message: String?
    public let requires2FA: Bool

    public init(success: Bool, token: String?, message: String?, requires2FA: Bool = false) {
        self.success = success
        self.token = token
        self.message = message
        self.requires2FA = requires2FA
    }
}

public struct FileListResponse: Codable {
    public let files: [VaultFile]
    public let totalCount: Int

    public init(files: [VaultFile], totalCount: Int) {
        self.files = files
        self.totalCount = totalCount
    }
}

// MARK: - Error Types

public enum HomeVaultError: Error, LocalizedError {
    case encryptionFailed(String)
    case decryptionFailed(String)
    case authenticationFailed(String)
    case invalidCredentials
    case tokenExpired
    case networkError(String)
    case fileNotFound(String)
    case permissionDenied
    case invalidConfiguration(String)
    case keyDerivationFailed
    case storageError(String)

    public var errorDescription: String? {
        switch self {
        case .encryptionFailed(let msg):
            return "Encryption failed: \(msg)"
        case .decryptionFailed(let msg):
            return "Decryption failed: \(msg)"
        case .authenticationFailed(let msg):
            return "Authentication failed: \(msg)"
        case .invalidCredentials:
            return "Invalid username or password"
        case .tokenExpired:
            return "Authentication token has expired"
        case .networkError(let msg):
            return "Network error: \(msg)"
        case .fileNotFound(let path):
            return "File not found: \(path)"
        case .permissionDenied:
            return "Permission denied"
        case .invalidConfiguration(let msg):
            return "Invalid configuration: \(msg)"
        case .keyDerivationFailed:
            return "Failed to derive encryption key"
        case .storageError(let msg):
            return "Storage error: \(msg)"
        }
    }
}
