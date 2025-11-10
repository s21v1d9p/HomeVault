# HomeVault Architecture

## Overview

HomeVault is designed with a modular, security-first architecture following the principle of zero-knowledge encryption. The system consists of three main layers: Shared (encryption & models), Server (backend API), and Client (native macOS app + web interface).

## System Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                          CLIENT LAYER                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────────┐         ┌─────────────────────────┐      │
│  │  macOS Menu Bar  │         │   Web Interface (PWA)   │      │
│  │   Application    │         │                         │      │
│  │   (SwiftUI)      │         │  HTML + CSS + JS        │      │
│  └────────┬─────────┘         └────────┬────────────────┘      │
│           │                            │                        │
│           └────────────┬───────────────┘                        │
│                        │                                        │
└────────────────────────┼────────────────────────────────────────┘
                         │
                    HTTPS/WSS (Encrypted)
                         │
┌────────────────────────┼────────────────────────────────────────┐
│                        │          SERVER LAYER                   │
├────────────────────────┼────────────────────────────────────────┤
│                        ▼                                        │
│              ┌──────────────────┐                              │
│              │  Vapor Framework │                              │
│              │   HTTP Server    │                              │
│              └────────┬─────────┘                              │
│                       │                                        │
│         ┌─────────────┴──────────────┐                        │
│         │                            │                        │
│    ┌────▼────┐                  ┌───▼────┐                   │
│    │  Auth   │                  │  File  │                   │
│    │  API    │                  │  API   │                   │
│    └────┬────┘                  └───┬────┘                   │
│         │                           │                        │
│         └──────────┬────────────────┘                        │
│                    │                                         │
│           ┌────────▼─────────┐                              │
│           │  Authentication  │                              │
│           │    Middleware    │                              │
│           └────────┬─────────┘                              │
│                    │                                        │
│         ┌──────────┴───────────┐                           │
│         │                      │                           │
│    ┌────▼─────┐         ┌─────▼──────┐                    │
│    │ SQLite   │         │   File     │                    │
│    │ Database │         │  Storage   │                    │
│    │          │         │ (Encrypted)│                    │
│    └──────────┘         └────────────┘                    │
│                                                            │
└────────────────────────────────────────────────────────────┘
                         │
┌────────────────────────┼────────────────────────────────────────┐
│                        │         SHARED LAYER                    │
├────────────────────────┼────────────────────────────────────────┤
│                        ▼                                        │
│     ┌─────────────────────────────────────────────┐           │
│     │          CryptoKit (AES-256-GCM)            │           │
│     │                                             │           │
│     │  • Key Derivation (PBKDF2)                 │           │
│     │  • File Encryption/Decryption              │           │
│     │  • Password Hashing                        │           │
│     │  • SHA-256 File Integrity                  │           │
│     └─────────────────────────────────────────────┘           │
│                                                                │
│     ┌─────────────────────────────────────────────┐           │
│     │         macOS Keychain Manager              │           │
│     │                                             │           │
│     │  • Secure Key Storage                      │           │
│     │  • Token Persistence                       │           │
│     │  • Device ID Management                    │           │
│     └─────────────────────────────────────────────┘           │
│                                                                │
└────────────────────────────────────────────────────────────────┘
```

## Data Flow

### File Upload Flow

```
1. User selects file in Web/Native UI
   ↓
2. Client reads file data
   ↓
3. Calculate SHA-256 hash for integrity
   ↓
4. Encrypt file with AES-256-GCM using derived key
   ↓
5. Send encrypted data + metadata to server via HTTPS
   ↓
6. Server validates authentication token
   ↓
7. Server stores encrypted file in ~/.homevault/storage/
   ↓
8. Server saves metadata to SQLite database
   ↓
9. Server returns success response
   ↓
10. Client updates UI
```

### File Download Flow

```
1. User clicks download in Web/Native UI
   ↓
2. Client requests file from server with auth token
   ↓
3. Server validates token
   ↓
4. Server retrieves encrypted file from storage
   ↓
5. Server streams encrypted data to client
   ↓
6. Client receives encrypted data
   ↓
7. Client decrypts file using encryption key
   ↓
8. Client saves decrypted file to disk
```

### Authentication Flow

```
1. User enters username + password (+ optional 2FA)
   ↓
2. Client derives key from password using PBKDF2
   ↓
3. Client sends credentials to server
   ↓
4. Server retrieves stored password hash + salt
   ↓
5. Server verifies password using constant-time comparison
   ↓
6. Server checks 2FA code if enabled
   ↓
7. Server generates authentication token (32-byte random)
   ↓
8. Server stores token in database with expiration
   ↓
9. Server returns token to client
   ↓
10. Client stores token in localStorage (web) or Keychain (native)
   ↓
11. Client includes token in Authorization header for all requests
```

## Security Architecture

### Encryption Key Hierarchy

```
Master Password (user input, never stored)
    ↓
    PBKDF2 (100,000 iterations, unique salt)
    ↓
Encryption Key (256 bits, stored in Keychain)
    ↓
    ┌─────────────┬──────────────┐
    ▼             ▼              ▼
File Key 1    File Key 2    File Key 3
    ↓             ↓              ↓
Encrypted     Encrypted      Encrypted
File 1        File 2         File 3
```

### Zero-Knowledge Implementation

HomeVault implements **true zero-knowledge architecture**:

1. **Client-Side Encryption**
   - All encryption/decryption happens on the client
   - Server only stores encrypted blobs
   - Server cannot decrypt files without master password

2. **Key Derivation**
   - Master password → PBKDF2 → Encryption key
   - Salt is unique per user
   - High iteration count (100,000) prevents brute force

3. **Authentication**
   - Password hash stored separately from encryption key
   - Server can verify identity without accessing file keys
   - Token-based auth prevents password transmission on each request

4. **Data at Rest**
   - All files encrypted with AES-256-GCM
   - Authenticated encryption prevents tampering
   - Metadata stored in encrypted SQLite database (TODO)

5. **Data in Transit**
   - HTTPS for all communication
   - TLS 1.3 preferred
   - Certificate pinning ready for remote access

## Database Schema

### SQLite Tables

#### `auth_tokens`
```sql
CREATE TABLE auth_tokens (
    id UUID PRIMARY KEY,
    token TEXT NOT NULL UNIQUE,
    device_id UUID NOT NULL,
    expires_at DATETIME NOT NULL,
    created_at DATETIME NOT NULL,
    last_used DATETIME NOT NULL
);
```

#### `file_metadata`
```sql
CREATE TABLE file_metadata (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    path TEXT NOT NULL UNIQUE,
    size INTEGER NOT NULL,
    sha256_hash TEXT NOT NULL,
    is_directory BOOLEAN NOT NULL,
    created_at DATETIME NOT NULL,
    modified_at DATETIME NOT NULL,
    parent_path TEXT
);
```

#### `connected_devices`
```sql
CREATE TABLE connected_devices (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    device_type TEXT NOT NULL,
    public_key TEXT NOT NULL,
    is_active BOOLEAN NOT NULL,
    last_seen DATETIME NOT NULL,
    created_at DATETIME NOT NULL
);
```

## File Storage Structure

```
~/.homevault/
├── credentials.json          # Encrypted user credentials
├── homevault.db             # SQLite database (metadata)
├── storage/                 # Encrypted file storage
│   ├── documents/
│   │   └── report.pdf.enc   # Encrypted files
│   ├── photos/
│   │   └── vacation.jpg.enc
│   └── ...
└── logs/                    # Application logs
    └── server.log
```

## API Design

### RESTful Principles

- **Resource-based URLs**: `/api/v1/files`, `/api/v1/devices`
- **HTTP verbs**: GET (read), POST (create), DELETE (remove)
- **Stateless**: All state in auth token
- **JSON responses**: Consistent structure

### Authentication

All protected endpoints require:
```
Authorization: Bearer <token>
```

### Error Handling

Standard HTTP status codes:
- `200 OK` - Success
- `201 Created` - Resource created
- `204 No Content` - Success with no response body
- `400 Bad Request` - Invalid input
- `401 Unauthorized` - Missing/invalid token
- `404 Not Found` - Resource doesn't exist
- `500 Internal Server Error` - Server error

Error response format:
```json
{
  "error": true,
  "reason": "Human-readable error message"
}
```

## Performance Considerations

### File Encryption

- **Current (MVP)**: Full file encryption in memory
- **Future**: Streaming encryption for files >100MB
  - Chunk size: 1MB
  - Independent chunk encryption with index
  - Enables partial file streaming

### Database Queries

- Indexes on frequently queried fields:
  - `auth_tokens.token`
  - `file_metadata.path`
  - `connected_devices.id`

### Caching Strategy

- Client-side caching of file list
- Conditional requests with ETags
- Cache invalidation on modification

## Scalability

### Current Limitations (MVP)

- Single-threaded server
- In-memory file processing
- Local SQLite database

### Future Improvements

- Multi-threaded request handling
- Streaming file processing
- Database connection pooling
- CDN for static assets (web interface)

## Monitoring & Logging

### Server Logs

Location: `~/.homevault/logs/server.log`

Logged events:
- Authentication attempts (success/failure)
- File operations (upload/download/delete)
- Device connections/disconnections
- Errors and exceptions

### Audit Trail

Security-sensitive events logged:
- Login attempts with IP address
- Password changes
- Device authorizations/revocations
- File deletions

## Deployment

### Development
```bash
swift run
```

### Production
```bash
swift build -c release
.build/release/HomeVault
```

### macOS App Bundle

Structure:
```
HomeVault.app/
├── Contents/
│   ├── Info.plist
│   ├── MacOS/
│   │   └── HomeVault
│   ├── Resources/
│   │   ├── Assets.car
│   │   └── WebInterface/
│   └── Frameworks/
```

## Future Architecture Changes

### Phase 2 - Sync Engine

```
┌──────────────────────┐
│   FSEvents Monitor   │
│  (File System Watch) │
└──────────┬───────────┘
           │
           ▼
    ┌──────────────┐
    │ Change Queue │
    └──────┬───────┘
           │
           ▼
    ┌──────────────┐
    │ Sync Engine  │
    │              │
    │ • Conflict   │
    │   Detection  │
    │ • Resolution │
    │ • Throttling │
    └──────────────┘
```

### Phase 3 - Remote Access

```
┌────────────────────────────────┐
│      Dynamic DNS Client        │
│  (DuckDNS / No-IP / Custom)   │
└──────────────┬─────────────────┘
               │
               ▼
        ┌─────────────┐
        │ Port Forward│
        │  Detection  │
        └──────┬──────┘
               │
               ▼
        ┌─────────────┐
        │   Tunnel    │
        │ (Optional:  │
        │  Tailscale/ │
        │  WireGuard) │
        └─────────────┘
```

## Security Considerations

### Threat Model

**Trusted:**
- User's Mac (server)
- User's devices (clients)
- Local network

**Untrusted:**
- Internet (when remote access enabled)
- Any third-party service
- Backup storage (encrypted)

### Attack Vectors & Mitigations

1. **Man-in-the-Middle**
   - ✅ HTTPS with TLS 1.3
   - ✅ Certificate pinning (planned)

2. **Brute Force**
   - ✅ PBKDF2 with high iteration count
   - ✅ Rate limiting on auth endpoints
   - ✅ Account lockout (TODO)

3. **Data Breach**
   - ✅ Zero-knowledge encryption
   - ✅ Files encrypted at rest
   - ✅ No plaintext passwords stored

4. **Session Hijacking**
   - ✅ Token expiration (30 days)
   - ✅ Secure token generation
   - ✅ Revocation support

5. **Malicious Client**
   - ✅ Device authentication
   - ✅ Per-device tokens
   - ✅ Revocation mechanism

## Compliance Considerations

While HomeVault is self-hosted and primarily for personal use, security best practices align with:

- **GDPR**: Data sovereignty, user control
- **HIPAA**: Encryption at rest and in transit (if used for medical data)
- **SOC 2**: Audit logging, access controls

**Note**: Compliance is user's responsibility when self-hosting.

---

**Last Updated**: 2025-01-10
**Version**: 1.0.0 (MVP Phase 1)
