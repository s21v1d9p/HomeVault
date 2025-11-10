import Vapor
import Fluent
import FluentSQLiteDriver
import Foundation
import Shared

// MARK: - HomeVault Server

/// Main server component for HomeVault
/// Handles file storage, encryption, authentication, and API endpoints
public final class VaultServer {

    // MARK: - Properties

    private let app: Application
    private let configuration: ServerConfig
    private var isRunning = false

    // MARK: - Initialization

    public init(configuration: ServerConfig = ServerConfig()) throws {
        self.configuration = configuration

        // Create Vapor application
        var env = Environment.production
        env.arguments = ["vapor"]

        self.app = Application(env)

        // Configure the server
        try configure(app)
    }

    // MARK: - Configuration

    private func configure(_ app: Application) throws {
        // Configure SQLite database
        app.databases.use(.sqlite(.file("homevault.db")), as: .sqlite)

        // Configure server port
        app.http.server.configuration.port = configuration.port

        // Configure HTTPS (self-signed certificate for local use)
        // TODO: Generate self-signed certificate on first run
        // app.http.server.configuration.tlsConfiguration = ...

        // Run migrations
        app.migrations.add(CreateAuthToken())
        app.migrations.add(CreateFileMetadata())
        app.migrations.add(CreateConnectedDevice())

        // Configure routes
        try routes(app)
    }

    // MARK: - Routes Configuration

    private func routes(_ app: Application) throws {
        // Health check endpoint
        app.get("health") { req in
            return [
                "status": "healthy",
                "version": "1.0.0",
                "timestamp": ISO8601DateFormatter().string(from: Date())
            ]
        }

        // API v1 routes
        let api = app.grouped("api", "v1")

        // Authentication routes (public)
        let auth = api.grouped("auth")
        auth.post("login", use: AuthController.login)
        auth.post("logout", use: AuthController.logout)
        auth.post("setup", use: AuthController.initialSetup)

        // Protected routes (require authentication)
        let protected = api.grouped(AuthMiddleware())

        // File operations
        let files = protected.grouped("files")
        files.get(use: FileController.list)
        files.get("**", use: FileController.download)
        files.post(use: FileController.upload)
        files.delete("**", use: FileController.delete)

        // Server info
        protected.get("server", "info", use: ServerController.info)
        protected.get("server", "status", use: ServerController.status)

        // Device management
        let devices = protected.grouped("devices")
        devices.get(use: DeviceController.list)
        devices.delete(":deviceId", use: DeviceController.revoke)

        // Serve web interface
        app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))
    }

    // MARK: - Server Control

    /// Starts the server
    public func start() async throws {
        guard !isRunning else {
            print("Server is already running")
            return
        }

        print("🚀 Starting HomeVault Server on port \(configuration.port)")

        // Run migrations
        try await app.autoMigrate()

        isRunning = true

        // Start the server
        try await app.execute()
    }

    /// Stops the server
    public func stop() async {
        guard isRunning else {
            print("Server is not running")
            return
        }

        print("🛑 Stopping HomeVault Server")

        await app.asyncShutdown()
        isRunning = false
    }

    /// Checks if server is running
    public var running: Bool {
        return isRunning
    }

    // MARK: - Cleanup

    deinit {
        app.shutdown()
    }
}

// MARK: - Authentication Middleware

struct AuthMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: AsyncResponder) async throws -> Response {
        // Get authorization header
        guard let authHeader = request.headers.bearerAuthorization else {
            throw Abort(.unauthorized, reason: "Missing authorization token")
        }

        let token = authHeader.token

        // Verify token in database
        guard let authToken = try await AuthTokenModel.query(on: request.db)
            .filter(\.$token == token)
            .first() else {
            throw Abort(.unauthorized, reason: "Invalid token")
        }

        // Check expiration
        if authToken.expiresAt < Date() {
            throw Abort(.unauthorized, reason: "Token expired")
        }

        // Update last seen
        authToken.lastUsed = Date()
        try await authToken.save(on: request.db)

        // Store device ID in request for controllers to use
        request.auth.login(authToken)

        return try await next.respond(to: request)
    }
}

// MARK: - Database Models

final class AuthTokenModel: Model {
    static let schema = "auth_tokens"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "token")
    var token: String

    @Field(key: "device_id")
    var deviceId: UUID

    @Field(key: "expires_at")
    var expiresAt: Date

    @Field(key: "created_at")
    var createdAt: Date

    @Field(key: "last_used")
    var lastUsed: Date

    init() {}

    init(id: UUID? = nil, token: String, deviceId: UUID, expiresAt: Date) {
        self.id = id
        self.token = token
        self.deviceId = deviceId
        self.expiresAt = expiresAt
        self.createdAt = Date()
        self.lastUsed = Date()
    }
}

final class FileMetadataModel: Model {
    static let schema = "file_metadata"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "name")
    var name: String

    @Field(key: "path")
    var path: String

    @Field(key: "size")
    var size: Int64

    @Field(key: "sha256_hash")
    var sha256Hash: String

    @Field(key: "is_directory")
    var isDirectory: Bool

    @Field(key: "created_at")
    var createdAt: Date

    @Field(key: "modified_at")
    var modifiedAt: Date

    @Field(key: "parent_path")
    var parentPath: String?

    init() {}

    init(id: UUID? = nil, name: String, path: String, size: Int64, sha256Hash: String, isDirectory: Bool, createdAt: Date, modifiedAt: Date, parentPath: String? = nil) {
        self.id = id
        self.name = name
        self.path = path
        self.size = size
        self.sha256Hash = sha256Hash
        self.isDirectory = isDirectory
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.parentPath = parentPath
    }
}

final class ConnectedDeviceModel: Model {
    static let schema = "connected_devices"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "name")
    var name: String

    @Field(key: "device_type")
    var deviceType: String

    @Field(key: "public_key")
    var publicKey: String

    @Field(key: "is_active")
    var isActive: Bool

    @Field(key: "last_seen")
    var lastSeen: Date

    @Field(key: "created_at")
    var createdAt: Date

    init() {}

    init(id: UUID? = nil, name: String, deviceType: String, publicKey: String, isActive: Bool = true, lastSeen: Date = Date()) {
        self.id = id
        self.name = name
        self.deviceType = deviceType
        self.publicKey = publicKey
        self.isActive = isActive
        self.lastSeen = lastSeen
        self.createdAt = Date()
    }
}

// MARK: - Migrations

struct CreateAuthToken: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema(AuthTokenModel.schema)
            .id()
            .field("token", .string, .required)
            .field("device_id", .uuid, .required)
            .field("expires_at", .datetime, .required)
            .field("created_at", .datetime, .required)
            .field("last_used", .datetime, .required)
            .unique(on: "token")
            .create()
    }

    func revert(on database: Database) async throws {
        try await database.schema(AuthTokenModel.schema).delete()
    }
}

struct CreateFileMetadata: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema(FileMetadataModel.schema)
            .id()
            .field("name", .string, .required)
            .field("path", .string, .required)
            .field("size", .int64, .required)
            .field("sha256_hash", .string, .required)
            .field("is_directory", .bool, .required)
            .field("created_at", .datetime, .required)
            .field("modified_at", .datetime, .required)
            .field("parent_path", .string)
            .unique(on: "path")
            .create()
    }

    func revert(on database: Database) async throws {
        try await database.schema(FileMetadataModel.schema).delete()
    }
}

struct CreateConnectedDevice: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema(ConnectedDeviceModel.schema)
            .id()
            .field("name", .string, .required)
            .field("device_type", .string, .required)
            .field("public_key", .string, .required)
            .field("is_active", .bool, .required)
            .field("last_seen", .datetime, .required)
            .field("created_at", .datetime, .required)
            .create()
    }

    func revert(on database: Database) async throws {
        try await database.schema(ConnectedDeviceModel.schema).delete()
    }
}
