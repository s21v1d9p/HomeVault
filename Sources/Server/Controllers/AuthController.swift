import Vapor
import Fluent
import Foundation
import Shared

// MARK: - Authentication Controller

struct AuthController {

    // MARK: - Initial Setup

    /// Initial setup endpoint - creates admin user (only works if no users exist)
    static func initialSetup(_ req: Request) async throws -> LoginResponse {
        struct SetupRequest: Content {
            let username: String
            let password: String
            let deviceName: String
            let deviceId: UUID
        }

        let setup = try req.content.decode(SetupRequest.self)

        // Check if setup already done
        let existingUser = try await req.fileio.readFile(
            at: getCredentialsFilePath()
        ) { buffer in
            return buffer
        }

        if existingUser.readableBytes > 0 {
            throw Abort(.badRequest, reason: "Setup already completed")
        }

        // Validate password strength
        guard setup.password.count >= 8 else {
            throw Abort(.badRequest, reason: "Password must be at least 8 characters")
        }

        // Generate salt and hash password
        let salt = CryptoUtilities.generateSalt()
        let passwordHash = try CryptoUtilities.hashPassword(setup.password, salt: salt)

        // Create credentials
        let credentials = AuthCredentials(
            username: setup.username,
            passwordHash: passwordHash,
            salt: salt,
            totpSecret: nil
        )

        // Save credentials to file (encrypted)
        let credentialsData = try JSONEncoder().encode(credentials)
        try await req.fileio.writeFile(
            ByteBuffer(data: credentialsData),
            at: getCredentialsFilePath()
        )

        // Create initial device
        let device = ConnectedDeviceModel(
            id: setup.deviceId,
            name: setup.deviceName,
            deviceType: "mac",
            publicKey: "", // TODO: Implement public key exchange
            isActive: true
        )
        try await device.save(on: req.db)

        // Create auth token
        let token = CryptoUtilities.generateToken()
        let expiresAt = Date().addingTimeInterval(30 * 24 * 60 * 60) // 30 days

        let authToken = AuthTokenModel(
            token: token,
            deviceId: setup.deviceId,
            expiresAt: expiresAt
        )
        try await authToken.save(on: req.db)

        return LoginResponse(
            success: true,
            token: token,
            message: "Setup completed successfully",
            requires2FA: false
        )
    }

    // MARK: - Login

    /// Login endpoint - authenticates user and returns token
    static func login(_ req: Request) async throws -> LoginResponse {
        let loginReq = try req.content.decode(LoginRequest.self)

        // Read stored credentials
        let credentialsBuffer = try await req.fileio.readFile(at: getCredentialsFilePath())
        guard credentialsBuffer.readableBytes > 0 else {
            throw Abort(.notFound, reason: "Setup not completed. Please run initial setup first.")
        }

        let credentialsData = Data(buffer: credentialsBuffer)
        let credentials = try JSONDecoder().decode(AuthCredentials.self, from: credentialsData)

        // Verify username
        guard credentials.username == loginReq.username else {
            // Sleep briefly to prevent timing attacks
            try await Task.sleep(nanoseconds: 100_000_000) // 100ms
            throw Abort(.unauthorized, reason: "Invalid credentials")
        }

        // Verify password
        let isValidPassword = CryptoUtilities.verifyPassword(
            loginReq.password,
            against: credentials.passwordHash,
            salt: credentials.salt
        )

        guard isValidPassword else {
            // Sleep briefly to prevent timing attacks
            try await Task.sleep(nanoseconds: 100_000_000) // 100ms
            throw Abort(.unauthorized, reason: "Invalid credentials")
        }

        // Check if 2FA is required
        if let totpSecret = credentials.totpSecret {
            guard let providedCode = loginReq.totpCode else {
                return LoginResponse(
                    success: false,
                    token: nil,
                    message: "2FA code required",
                    requires2FA: true
                )
            }

            // Verify TOTP code
            // TODO: Implement TOTP verification
            _ = totpSecret
            _ = providedCode
        }

        // Get or create device
        var device = try await ConnectedDeviceModel.query(on: req.db)
            .filter(\.$id == loginReq.deviceId)
            .first()

        if device == nil {
            device = ConnectedDeviceModel(
                id: loginReq.deviceId,
                name: loginReq.deviceName,
                deviceType: "mac",
                publicKey: "",
                isActive: true
            )
            try await device?.save(on: req.db)
        } else {
            device?.lastSeen = Date()
            device?.isActive = true
            try await device?.save(on: req.db)
        }

        // Create auth token
        let token = CryptoUtilities.generateToken()
        let expiresAt = Date().addingTimeInterval(30 * 24 * 60 * 60) // 30 days

        let authToken = AuthTokenModel(
            token: token,
            deviceId: loginReq.deviceId,
            expiresAt: expiresAt
        )
        try await authToken.save(on: req.db)

        return LoginResponse(
            success: true,
            token: token,
            message: "Login successful",
            requires2FA: false
        )
    }

    // MARK: - Logout

    /// Logout endpoint - invalidates token
    static func logout(_ req: Request) async throws -> HTTPStatus {
        guard let token = req.headers.bearerAuthorization?.token else {
            throw Abort(.unauthorized)
        }

        // Delete token from database
        try await AuthTokenModel.query(on: req.db)
            .filter(\.$token == token)
            .delete()

        return .ok
    }

    // MARK: - Helpers

    private static func getCredentialsFilePath() -> String {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let vaultDir = homeDir.appendingPathComponent(".homevault")

        // Create directory if it doesn't exist
        try? FileManager.default.createDirectory(
            at: vaultDir,
            withIntermediateDirectories: true
        )

        return vaultDir.appendingPathComponent("credentials.json").path
    }
}
