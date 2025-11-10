import Vapor
import Fluent
import Foundation
import Shared

// MARK: - Device Controller

struct DeviceController {

    // MARK: - List Devices

    /// Lists all connected devices
    static func list(_ req: Request) async throws -> DeviceListResponse {
        let devices = try await ConnectedDeviceModel.query(on: req.db)
            .all()
            .map { device in
                ConnectedDevice(
                    id: device.id ?? UUID(),
                    name: device.name,
                    deviceType: ConnectedDevice.DeviceType(rawValue: device.deviceType) ?? .mac,
                    lastSeen: device.lastSeen,
                    publicKey: device.publicKey,
                    isActive: device.isActive
                )
            }

        return DeviceListResponse(devices: devices)
    }

    // MARK: - Revoke Device

    /// Revokes access for a specific device
    static func revoke(_ req: Request) async throws -> HTTPStatus {
        guard let deviceIdString = req.parameters.get("deviceId"),
              let deviceId = UUID(uuidString: deviceIdString) else {
            throw Abort(.badRequest, reason: "Invalid device ID")
        }

        // Get device
        guard let device = try await ConnectedDeviceModel.query(on: req.db)
            .filter(\.$id == deviceId)
            .first() else {
            throw Abort(.notFound, reason: "Device not found")
        }

        // Mark as inactive
        device.isActive = false
        try await device.save(on: req.db)

        // Delete all tokens for this device
        try await AuthTokenModel.query(on: req.db)
            .filter(\.$deviceId == deviceId)
            .delete()

        return .noContent
    }
}

// MARK: - Response Models

struct DeviceListResponse: Content {
    let devices: [ConnectedDevice]
}
