import Vapor
import Fluent
import Foundation
import Shared

// MARK: - File Controller

struct FileController {

    // MARK: - Constants

    private static let storageDirectory: URL = {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let vaultDir = homeDir.appendingPathComponent(".homevault/storage")

        // Create directory if it doesn't exist
        try? FileManager.default.createDirectory(
            at: vaultDir,
            withIntermediateDirectories: true
        )

        return vaultDir
    }()

    // MARK: - List Files

    /// Lists all files in the vault
    static func list(_ req: Request) async throws -> FileListResponse {
        let files = try await FileMetadataModel.query(on: req.db)
            .all()
            .map { metadata in
                VaultFile(
                    id: metadata.id ?? UUID(),
                    name: metadata.name,
                    path: metadata.path,
                    size: metadata.size,
                    createdAt: metadata.createdAt,
                    modifiedAt: metadata.modifiedAt,
                    sha256Hash: metadata.sha256Hash,
                    isDirectory: metadata.isDirectory,
                    parentPath: metadata.parentPath
                )
            }

        return FileListResponse(
            files: files,
            totalCount: files.count
        )
    }

    // MARK: - Upload File

    /// Uploads an encrypted file to the vault
    static func upload(_ req: Request) async throws -> VaultFile {
        struct UploadRequest: Content {
            let name: String
            let path: String
            let data: Data
            let sha256Hash: String
            let isDirectory: Bool
        }

        let upload = try req.content.decode(UploadRequest.self)

        // Validate path
        guard !upload.path.contains("..") else {
            throw Abort(.badRequest, reason: "Invalid path")
        }

        // Create storage path
        let storageURL = storageDirectory
            .appendingPathComponent(upload.path)

        // Create parent directory if needed
        let parentURL = storageURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: parentURL,
            withIntermediateDirectories: true
        )

        // Write encrypted file
        try upload.data.write(to: storageURL)

        // Create or update metadata
        let existingMetadata = try await FileMetadataModel.query(on: req.db)
            .filter(\.$path == upload.path)
            .first()

        let metadata: FileMetadataModel
        if let existing = existingMetadata {
            existing.name = upload.name
            existing.size = Int64(upload.data.count)
            existing.sha256Hash = upload.sha256Hash
            existing.modifiedAt = Date()
            metadata = existing
        } else {
            metadata = FileMetadataModel(
                name: upload.name,
                path: upload.path,
                size: Int64(upload.data.count),
                sha256Hash: upload.sha256Hash,
                isDirectory: upload.isDirectory,
                createdAt: Date(),
                modifiedAt: Date(),
                parentPath: parentURL.lastPathComponent
            )
        }

        try await metadata.save(on: req.db)

        return VaultFile(
            id: metadata.id ?? UUID(),
            name: metadata.name,
            path: metadata.path,
            size: metadata.size,
            createdAt: metadata.createdAt,
            modifiedAt: metadata.modifiedAt,
            sha256Hash: metadata.sha256Hash,
            isDirectory: metadata.isDirectory,
            parentPath: metadata.parentPath
        )
    }

    // MARK: - Download File

    /// Downloads an encrypted file from the vault
    static func download(_ req: Request) async throws -> Response {
        // Get file path from URL
        let pathComponents = req.url.path
            .split(separator: "/")
            .dropFirst(3) // Remove "/api/v1/files"
            .joined(separator: "/")

        guard !pathComponents.isEmpty else {
            throw Abort(.badRequest, reason: "File path required")
        }

        // Validate path
        guard !pathComponents.contains("..") else {
            throw Abort(.badRequest, reason: "Invalid path")
        }

        // Get metadata
        guard let metadata = try await FileMetadataModel.query(on: req.db)
            .filter(\.$path == pathComponents)
            .first() else {
            throw Abort(.notFound, reason: "File not found")
        }

        // Get file from storage
        let storageURL = storageDirectory.appendingPathComponent(pathComponents)

        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            throw Abort(.notFound, reason: "File not found in storage")
        }

        // Stream file
        let fileSize = try FileManager.default.attributesOfItem(
            atPath: storageURL.path
        )[.size] as? Int ?? 0

        let response = req.fileio.streamFile(at: storageURL.path)

        response.headers.replaceOrAdd(
            name: .contentDisposition,
            value: "attachment; filename=\"\(metadata.name)\""
        )
        response.headers.replaceOrAdd(
            name: .contentType,
            value: "application/octet-stream"
        )
        response.headers.replaceOrAdd(
            name: .contentLength,
            value: String(fileSize)
        )

        return response
    }

    // MARK: - Delete File

    /// Deletes a file from the vault
    static func delete(_ req: Request) async throws -> HTTPStatus {
        // Get file path from URL
        let pathComponents = req.url.path
            .split(separator: "/")
            .dropFirst(3) // Remove "/api/v1/files"
            .joined(separator: "/")

        guard !pathComponents.isEmpty else {
            throw Abort(.badRequest, reason: "File path required")
        }

        // Validate path
        guard !pathComponents.contains("..") else {
            throw Abort(.badRequest, reason: "Invalid path")
        }

        // Get metadata
        guard let metadata = try await FileMetadataModel.query(on: req.db)
            .filter(\.$path == pathComponents)
            .first() else {
            throw Abort(.notFound, reason: "File not found")
        }

        // Delete from storage
        let storageURL = storageDirectory.appendingPathComponent(pathComponents)
        try? FileManager.default.removeItem(at: storageURL)

        // Delete metadata
        try await metadata.delete(on: req.db)

        return .noContent
    }
}
