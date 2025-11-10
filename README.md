# HomeVault

🔐 Transform your Mac into a personal encrypted cloud server. Zero subscriptions, complete privacy. Secure file sync across devices with military-grade encryption. Your data, your control.

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![Swift](https://img.shields.io/badge/swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Overview

**HomeVault** is a native macOS application that turns your Mac into a personal cloud server with military-grade end-to-end encryption. No monthly fees, no third-party storage, no data collection — just secure, private file synchronization between your devices.

### Key Features

- ✨ **Zero Monthly Fees** - One-time purchase, unlimited storage (limited only by your Mac's drive)
- 🔒 **Military-Grade Encryption** - AES-256-GCM with zero-knowledge architecture
- 🚀 **Native macOS App** - Menu bar interface following Apple Human Interface Guidelines
- 🌐 **Web Interface** - Access your files from any browser
- 📱 **Multi-Device Sync** - Seamless sync across Mac, iOS, and web
- 🏠 **Local & Remote Access** - Fast LAN speeds at home, secure remote access when away
- 🔐 **Complete Privacy** - Your files never leave your control
- ⚡ **Smart Bandwidth Management** - Optimized for both local and remote connections

## Architecture

HomeVault consists of three main components:

### 1. **Shared Library** (`Sources/Shared/`)
Core encryption, models, and utilities used by both client and server:
- **CryptoUtilities.swift** - AES-256-GCM encryption/decryption with CryptoKit
- **KeychainManager.swift** - Secure key storage in macOS Keychain
- **Models.swift** - Data models for files, devices, auth tokens, etc.

### 2. **Server** (`Sources/Server/`)
Backend built with Vapor framework:
- **VaultServer.swift** - Main server orchestration
- **Controllers/** - API endpoints for auth, files, devices, server info
- **Database** - SQLite for metadata and sync state
- **Storage** - Encrypted file storage at `~/.homevault/storage/`

### 3. **Client** (`Sources/Client/`)
Native macOS menu bar application built with SwiftUI:
- **main.swift** - App delegate and menu bar setup
- **Views/** - SwiftUI views for quick status and preferences
- **Preferences** - Comprehensive settings with 5 tabs (General, Sync, Security, Network, Advanced)

### 4. **Web Interface** (`Resources/WebInterface/`)
Progressive web app for browser access:
- **index.html** - Single-page application
- **css/styles.css** - Modern, responsive design
- **js/app.js** - Client-side logic and API communication

## Security Architecture

### Zero-Knowledge Design

HomeVault implements a **zero-knowledge architecture** where the server cannot read your files:

1. **Master Password** → Never stored, only used to derive encryption keys
2. **Key Derivation** → PBKDF2-HMAC-SHA256 with 100,000 iterations
3. **File Encryption** → AES-256-GCM with authenticated encryption
4. **Key Storage** → Secure storage in macOS Keychain
5. **Transport Security** → HTTPS with optional certificate pinning

### Encryption Flow

```
[Plain File] → [AES-256-GCM Encryption] → [Encrypted Storage]
     ↓                                           ↓
[Master Password] → [PBKDF2] → [Encryption Key]
```

### Authentication

- Password hashing with PBKDF2 (100,000 iterations)
- Optional 2FA with TOTP
- Token-based authentication with automatic expiration
- Constant-time comparison to prevent timing attacks
- Rate limiting on authentication endpoints

## Getting Started

### Prerequisites

- macOS 13.0 (Ventura) or later
- Xcode 15.0+
- Swift 5.9+

### Building from Source

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/HomeVault.git
   cd HomeVault
   ```

2. **Build with Swift Package Manager**
   ```bash
   swift build -c release
   ```

3. **Run tests**
   ```bash
   swift test
   ```

4. **Open in Xcode** (recommended for development)
   ```bash
   open Package.swift
   ```

### First-Time Setup

1. Launch HomeVault - it will appear in your menu bar
2. Click the cloud icon and select "Preferences"
3. Complete initial setup:
   - Create admin username and password (min 8 characters)
   - Configure server port (default: 8443)
   - Enable "Launch at login" for always-on access

4. Add folders to sync:
   - Go to "Sync Folders" tab
   - Click "Add Folder" and select directories to sync

5. Access web interface:
   - Click "Open Web Interface" from menu bar
   - Login with your credentials
   - Start uploading files!

## API Documentation

### Base URL
```
https://localhost:8443/api/v1
```

### Authentication Endpoints

#### POST `/auth/setup`
Initial setup - creates admin user (only works once)
```json
{
  "username": "admin",
  "password": "securepassword",
  "deviceName": "MacBook Pro",
  "deviceId": "uuid"
}
```

#### POST `/auth/login`
Authenticate and receive token
```json
{
  "username": "admin",
  "password": "securepassword",
  "totpCode": "123456",  // Optional, if 2FA enabled
  "deviceId": "uuid",
  "deviceName": "MacBook Pro"
}
```

Response:
```json
{
  "success": true,
  "token": "auth_token_here",
  "message": "Login successful",
  "requires2FA": false
}
```

#### POST `/auth/logout`
Invalidate current token
```
Headers: Authorization: Bearer <token>
```

### File Endpoints

All file endpoints require authentication header:
```
Authorization: Bearer <your_token>
```

#### GET `/files`
List all files
```json
{
  "files": [
    {
      "id": "uuid",
      "name": "document.pdf",
      "path": "documents/document.pdf",
      "size": 1048576,
      "createdAt": "2025-01-01T00:00:00Z",
      "modifiedAt": "2025-01-01T00:00:00Z",
      "sha256Hash": "abc123...",
      "isDirectory": false
    }
  ],
  "totalCount": 1
}
```

#### POST `/files`
Upload a file
```json
{
  "name": "document.pdf",
  "path": "documents/document.pdf",
  "data": [/* byte array */],
  "sha256Hash": "abc123...",
  "isDirectory": false
}
```

#### GET `/files/{path}`
Download a file (returns binary data)

#### DELETE `/files/{path}`
Delete a file (returns 204 No Content)

### Server Endpoints

#### GET `/server/info`
Server information
```json
{
  "version": "1.0.0",
  "port": 8443,
  "localIPs": ["192.168.1.100"],
  "remoteAccessEnabled": false,
  "dynamicDNSHostname": null
}
```

#### GET `/server/status`
Current server status
```json
{
  "isRunning": true,
  "uptime": 3600.0,
  "connectedDevices": 2,
  "totalFiles": 42,
  "storageUsedBytes": 1073741824,
  "storageTotalBytes": 1099511627776,
  "networkMode": "local"
}
```

### Device Endpoints

#### GET `/devices`
List connected devices
```json
{
  "devices": [
    {
      "id": "uuid",
      "name": "MacBook Pro",
      "deviceType": "mac",
      "lastSeen": "2025-01-01T00:00:00Z",
      "publicKey": "...",
      "isActive": true
    }
  ]
}
```

#### DELETE `/devices/{deviceId}`
Revoke device access (returns 204 No Content)

## Project Structure

```
HomeVault/
├── Package.swift              # Swift Package Manager configuration
├── Sources/
│   ├── Shared/                # Shared code between client and server
│   │   ├── Models.swift       # Data models
│   │   ├── CryptoUtilities.swift  # Encryption engine
│   │   └── KeychainManager.swift  # Secure key storage
│   ├── Server/                # Backend server
│   │   ├── VaultServer.swift  # Main server
│   │   └── Controllers/       # API endpoints
│   │       ├── AuthController.swift
│   │       ├── FileController.swift
│   │       ├── ServerController.swift
│   │       └── DeviceController.swift
│   └── Client/                # macOS native app
│       ├── main.swift         # App entry point
│       └── Views/             # SwiftUI views
│           ├── QuickStatusView.swift
│           └── PreferencesView.swift
├── Tests/                     # Unit tests
│   ├── SharedTests/
│   ├── ServerTests/
│   └── ClientTests/
├── Resources/
│   └── WebInterface/          # Web UI
│       ├── index.html
│       ├── css/styles.css
│       └── js/app.js
└── Docs/                      # Additional documentation
```

## Development

### Running Tests

```bash
# Run all tests
swift test

# Run specific test suite
swift test --filter SharedTests

# Run with verbose output
swift test --verbose
```

### Code Style

- Follow Swift API Design Guidelines
- Use SwiftLint for consistent formatting
- Write comprehensive inline documentation
- Include unit tests for all critical functionality

### Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Roadmap

### Phase 1 - Foundation (MVP) ✅
- [x] Core encryption layer
- [x] Local HTTPS server
- [x] Authentication system
- [x] Menu bar application
- [x] Basic web interface
- [x] File upload/download

### Phase 2 - Sync Engine (Next)
- [ ] Real-time file watching (FSEvents)
- [ ] Bidirectional sync
- [ ] Conflict resolution
- [ ] Selective folder sync
- [ ] Bandwidth management
- [ ] Version control (last 5 versions)

### Phase 3 - Remote Access
- [ ] Dynamic DNS integration
- [ ] Port forwarding detection
- [ ] Secure tunnel (Tailscale/WireGuard)
- [ ] Remote authentication
- [ ] Network type detection

### Phase 4 - Polish
- [ ] iOS companion app
- [ ] File sharing with secure links
- [ ] Photo/video streaming
- [ ] Push notifications
- [ ] Activity logs
- [ ] Storage analytics

## Security Considerations

### Best Practices Implemented

✅ Master password never stored
✅ Encrypted local databases
✅ Secure random number generation (SecRandomCopyBytes)
✅ Certificate pinning ready
✅ Rate limiting on auth endpoints
✅ Constant-time password comparison
✅ Automatic session expiration
✅ Audit logging
✅ Perfect forward secrecy ready

### Security Audits

HomeVault is designed to be transparent and auditable. We welcome security researchers to review the code. Please report vulnerabilities responsibly.

## FAQ

**Q: Is HomeVault really free?**
A: Yes! It's open-source under MIT license. No subscriptions, no hidden fees.

**Q: How is this different from iCloud/Dropbox?**
A: Your files stay on YOUR Mac. No third-party servers, no monthly fees, unlimited storage (limited by your drive).

**Q: Can the server read my files?**
A: No! Zero-knowledge architecture means files are encrypted client-side before upload.

**Q: What if I forget my master password?**
A: Files cannot be recovered without the master password. This is by design for security.

**Q: Can I access files remotely?**
A: Yes! Phase 3 will add Dynamic DNS and secure remote access.

**Q: Is this production-ready?**
A: Currently in MVP/Phase 1. Use at your own risk. Always maintain backups.

## License

MIT License - see [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built with [Vapor](https://vapor.codes) - Swift server framework
- Encryption powered by Apple's CryptoKit
- Inspired by the need for privacy-focused, self-hosted solutions

## Support

- 📖 [Documentation](Docs/)
- 🐛 [Report Bug](https://github.com/yourusername/HomeVault/issues)
- 💡 [Request Feature](https://github.com/yourusername/HomeVault/issues)
- 💬 [Discussions](https://github.com/yourusername/HomeVault/discussions)

---

**Made with ❤️ for privacy-conscious users who believe in data sovereignty**
