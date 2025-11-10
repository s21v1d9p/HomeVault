import Vapor
import Foundation
import Shared

// MARK: - Server Controller

struct ServerController {

    // MARK: - Server Info

    /// Returns server information and configuration
    static func info(_ req: Request) async throws -> ServerInfoResponse {
        // Get local IP addresses
        let ipAddresses = getLocalIPAddresses()

        // Get server config
        // TODO: Load from persistent storage
        let config = ServerConfig()

        return ServerInfoResponse(
            version: "1.0.0",
            port: config.port,
            localIPs: ipAddresses,
            remoteAccessEnabled: config.enableRemoteAccess,
            dynamicDNSHostname: config.dynamicDNSHostname
        )
    }

    // MARK: - Server Status

    /// Returns current server status and statistics
    static func status(_ req: Request) async throws -> ServerStatusResponse {
        // Get storage info
        let storageInfo = try getStorageInfo()

        // Get connected devices count
        let activeDevices = try await ConnectedDeviceModel.query(on: req.db)
            .filter(\.$isActive == true)
            .count()

        // Get file count
        let fileCount = try await FileMetadataModel.query(on: req.db)
            .count()

        return ServerStatusResponse(
            isRunning: true,
            uptime: ProcessInfo.processInfo.systemUptime,
            connectedDevices: activeDevices,
            totalFiles: fileCount,
            storageUsedBytes: storageInfo.used,
            storageTotalBytes: storageInfo.total,
            networkMode: "local" // TODO: Detect if accessed remotely
        )
    }

    // MARK: - Helpers

    private static func getLocalIPAddresses() -> [String] {
        var addresses: [String] = []

        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0 else { return addresses }
        guard let firstAddr = ifaddr else { return addresses }

        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ptr.pointee
            let addrFamily = interface.ifa_addr.pointee.sa_family

            if addrFamily == UInt8(AF_INET) || addrFamily == UInt8(AF_INET6) {
                let name = String(cString: interface.ifa_name)

                // Skip loopback
                if name == "lo0" { continue }

                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(
                    interface.ifa_addr,
                    socklen_t(interface.ifa_addr.pointee.sa_len),
                    &hostname,
                    socklen_t(hostname.count),
                    nil,
                    socklen_t(0),
                    NI_NUMERICHOST
                ) == 0 {
                    let address = String(cString: hostname)

                    // Skip IPv6 link-local addresses
                    if !address.starts(with: "fe80:") {
                        addresses.append(address)
                    }
                }
            }
        }

        return addresses
    }

    private static func getStorageInfo() throws -> (used: Int64, total: Int64) {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let vaultDir = homeDir.appendingPathComponent(".homevault/storage")

        // Calculate used space
        var usedSpace: Int64 = 0

        if let enumerator = FileManager.default.enumerator(
            at: vaultDir,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) {
            for case let fileURL as URL in enumerator {
                if let attributes = try? FileManager.default.attributesOfItem(
                    atPath: fileURL.path
                ) {
                    if let fileSize = attributes[.size] as? Int64 {
                        usedSpace += fileSize
                    }
                }
            }
        }

        // Get total disk space
        if let attributes = try? FileManager.default.attributesOfFileSystem(
            forPath: homeDir.path
        ) {
            let totalSpace = attributes[.systemSize] as? Int64 ?? 0
            return (used: usedSpace, total: totalSpace)
        }

        return (used: usedSpace, total: 0)
    }
}

// MARK: - Response Models

struct ServerInfoResponse: Content {
    let version: String
    let port: Int
    let localIPs: [String]
    let remoteAccessEnabled: Bool
    let dynamicDNSHostname: String?
}

struct ServerStatusResponse: Content {
    let isRunning: Bool
    let uptime: TimeInterval
    let connectedDevices: Int
    let totalFiles: Int
    let storageUsedBytes: Int64
    let storageTotalBytes: Int64
    let networkMode: String
}

#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif
