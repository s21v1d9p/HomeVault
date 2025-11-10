# HomeVault Development Guide

## Getting Started

This guide will help you set up your development environment and start contributing to HomeVault.

## Prerequisites

### Required

- **macOS 13.0 (Ventura)** or later
- **Xcode 15.0+** with command line tools
- **Swift 5.9+**
- **Git**

### Optional

- **SwiftLint** for code style enforcement
- **Instruments** for performance profiling
- **Charles Proxy** or **Proxyman** for debugging network requests

## Environment Setup

### 1. Clone Repository

```bash
git clone https://github.com/yourusername/HomeVault.git
cd HomeVault
```

### 2. Install Dependencies

Dependencies are managed via Swift Package Manager and will be automatically resolved:

```bash
swift package resolve
```

### 3. Open in Xcode

```bash
open Package.swift
```

Xcode will automatically download and build dependencies.

### 4. Alternative: Command Line

Build without Xcode:

```bash
swift build
```

Run tests:

```bash
swift test
```

Run the application:

```bash
swift run
```

## Project Structure

```
HomeVault/
├── Package.swift              # SPM configuration
├── Sources/
│   ├── Shared/                # Shared library
│   │   ├── Models.swift       # Data models
│   │   ├── CryptoUtilities.swift  # Encryption
│   │   └── KeychainManager.swift  # Secure storage
│   ├── Server/                # Backend
│   │   ├── VaultServer.swift
│   │   └── Controllers/
│   └── Client/                # macOS app
│       ├── main.swift
│       └── Views/
├── Tests/                     # Unit tests
├── Resources/                 # Assets, web UI
└── Docs/                      # Documentation
```

## Development Workflow

### 1. Create a Feature Branch

```bash
git checkout -b feature/your-feature-name
```

### 2. Make Changes

Follow coding standards (see below).

### 3. Run Tests

```bash
swift test
```

Ensure all tests pass before committing.

### 4. Commit Changes

```bash
git add .
git commit -m "Add feature: description"
```

Use conventional commit messages:
- `feat:` New feature
- `fix:` Bug fix
- `docs:` Documentation
- `test:` Tests
- `refactor:` Code refactoring
- `perf:` Performance improvement
- `chore:` Maintenance

### 5. Push and Create PR

```bash
git push origin feature/your-feature-name
```

Then create a Pull Request on GitHub.

## Coding Standards

### Swift Style Guide

Follow [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/):

#### Naming

```swift
// Good
func fetchUserProfile(for userId: UUID) async throws -> UserProfile

// Bad
func get_user(id: UUID) -> UserProfile?
```

#### Documentation

All public APIs must have documentation:

```swift
/// Encrypts data using AES-256-GCM
/// - Parameters:
///   - data: Plain data to encrypt
///   - key: 256-bit symmetric encryption key
/// - Returns: Sealed box containing encrypted data
/// - Throws: HomeVaultError.encryptionFailed
public static func encrypt(data: Data, using key: SymmetricKey) throws -> Data {
    // Implementation
}
```

#### Error Handling

Prefer throwing functions over optionals:

```swift
// Good
func processFile() throws -> Result

// Acceptable
func processFile() -> Result?

// Bad
func processFile() -> Result!
```

#### Async/Await

Use modern concurrency:

```swift
// Good
func fetchData() async throws -> Data {
    try await URLSession.shared.data(from: url).0
}

// Avoid
func fetchData(completion: @escaping (Data?, Error?) -> Void)
```

### SwiftUI Views

```swift
struct MyView: View {
    // MARK: - Properties

    @State private var isLoading = false
    @ObservedObject var viewModel: MyViewModel

    // MARK: - Body

    var body: some View {
        VStack {
            // UI code
        }
        .onAppear {
            viewModel.load()
        }
    }

    // MARK: - Helpers

    private func handleAction() {
        // Helper method
    }
}
```

## Testing

### Unit Tests

Located in `Tests/` directory:

```swift
import XCTest
@testable import Shared

final class CryptoUtilitiesTests: XCTestCase {
    func testEncryptionDecryption() throws {
        // Arrange
        let plaintext = "Secret".data(using: .utf8)!
        let key = CryptoUtilities.deriveKey(...)

        // Act
        let encrypted = try CryptoUtilities.encrypt(data: plaintext, using: key)
        let decrypted = try CryptoUtilities.decrypt(encryptedData: encrypted, using: key)

        // Assert
        XCTAssertEqual(decrypted, plaintext)
    }
}
```

### Running Tests

```bash
# All tests
swift test

# Specific test suite
swift test --filter SharedTests

# Specific test
swift test --filter CryptoUtilitiesTests/testEncryptionDecryption

# With coverage (Xcode)
# Product > Test (Cmd+U)
# Then: View > Navigators > Show Report Navigator
```

### Test Coverage Goals

- **Shared library**: 90%+ coverage
- **Server controllers**: 80%+ coverage
- **Client UI**: Manual testing + snapshot tests

## Debugging

### Print Debugging

```swift
print("Debug: \(value)")
dump(complexObject)
```

### LLDB Breakpoints

Set breakpoints in Xcode or:

```bash
lldb .build/debug/HomeVault
(lldb) breakpoint set --name encrypt
(lldb) run
```

### Network Debugging

Use Charles Proxy or Proxyman to inspect HTTPS traffic:

1. Install proxy tool
2. Install SSL certificate
3. Configure system proxy
4. Filter `localhost:8443`

### Instruments

Profile performance:

1. Product > Profile (Cmd+I)
2. Choose template:
   - **Time Profiler**: CPU usage
   - **Allocations**: Memory leaks
   - **Network**: Request analysis

## Common Tasks

### Adding a New API Endpoint

1. **Define route** in `VaultServer.swift`:
   ```swift
   protected.get("my-endpoint", use: MyController.handle)
   ```

2. **Create controller** in `Sources/Server/Controllers/MyController.swift`:
   ```swift
   struct MyController {
       static func handle(_ req: Request) async throws -> Response {
           // Implementation
       }
   }
   ```

3. **Add tests** in `Tests/ServerTests/MyControllerTests.swift`

4. **Document** in API docs

### Adding a New UI View

1. **Create SwiftUI view** in `Sources/Client/Views/MyView.swift`:
   ```swift
   struct MyView: View {
       var body: some View {
           Text("Hello")
       }
   }
   ```

2. **Add to navigation** in parent view

3. **Create preview**:
   ```swift
   #Preview {
       MyView()
   }
   ```

### Adding Encryption Feature

1. **Implement** in `Sources/Shared/CryptoUtilities.swift`

2. **Write tests** in `Tests/SharedTests/CryptoUtilitiesTests.swift`

3. **Document** with inline comments

4. **Security review** before merging

## Dependency Management

### Adding a Dependency

Edit `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/org/package.git", from: "1.0.0"),
]

targets: [
    .target(
        name: "Server",
        dependencies: [
            .product(name: "PackageName", package: "package"),
        ]
    ),
]
```

Then:

```bash
swift package update
```

### Updating Dependencies

```bash
# Update all
swift package update

# Update specific package
swift package update <package-name>
```

## Database Migrations

### Creating a Migration

Add to `VaultServer.swift`:

```swift
struct CreateMyTable: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema("my_table")
            .id()
            .field("name", .string, .required)
            .create()
    }

    func revert(on database: Database) async throws {
        try await database.schema("my_table").delete()
    }
}

// Register
app.migrations.add(CreateMyTable())
```

### Running Migrations

Migrations run automatically on server start:

```swift
try await app.autoMigrate()
```

Manual migration:

```bash
swift run Server migrate
```

## Performance Optimization

### Profiling

1. Build for release:
   ```bash
   swift build -c release
   ```

2. Profile with Instruments

3. Look for:
   - Hot paths (Time Profiler)
   - Memory leaks (Allocations)
   - Excessive allocations

### Optimization Tips

1. **Avoid copying large data**:
   ```swift
   // Good
   func process(_ data: borrowing Data)

   // Bad
   func process(_ data: Data)  // Creates copy
   ```

2. **Use async/await efficiently**:
   ```swift
   // Good - parallel
   async let a = fetchA()
   async let b = fetchB()
   return await (a, b)

   // Bad - sequential
   let a = await fetchA()
   let b = await fetchB()
   ```

3. **Lazy loading**:
   ```swift
   lazy var expensiveComputation = {
       // Computed once
   }()
   ```

## Security Best Practices

### Code Review Checklist

- [ ] No hardcoded credentials
- [ ] Input validation on all endpoints
- [ ] SQL injection prevention (use parameterized queries)
- [ ] XSS prevention (escape HTML)
- [ ] CSRF protection (token-based auth)
- [ ] Rate limiting on sensitive endpoints
- [ ] Audit logging for security events
- [ ] Secure random generation
- [ ] Constant-time comparisons for auth
- [ ] No sensitive data in logs

### Cryptography Rules

1. **Never roll your own crypto**
   - Use CryptoKit (Apple) or OpenSSL

2. **Key management**
   - Never hardcode keys
   - Use Keychain for storage
   - Rotate keys periodically

3. **Random numbers**
   - Use `SecRandomCopyBytes`
   - Never use `arc4random` for crypto

4. **Hashing**
   - Passwords: PBKDF2/Argon2
   - Files: SHA-256
   - Never MD5 or SHA-1

## Troubleshooting

### Build Errors

**Problem**: Dependency resolution fails

```bash
# Solution
rm -rf .build
swift package clean
swift package resolve
```

**Problem**: Xcode doesn't find modules

```
File > Packages > Reset Package Caches
```

### Runtime Errors

**Problem**: Server won't start

Check:
- Port 8443 not already in use: `lsof -i :8443`
- Permissions: `~/.homevault/` writable
- Logs: `~/.homevault/logs/server.log`

**Problem**: Keychain access denied

Grant Keychain access:
1. Keychain Access.app
2. Find HomeVault items
3. Get Info > Access Control
4. Add HomeVault to "Always allow"

### Test Failures

**Problem**: Encryption tests fail

- Check CryptoKit availability (macOS 13+)
- Verify CommonCrypto bridging header

**Problem**: File tests fail

- Ensure temp directory is writable
- Clean up test artifacts

## Contributing Guidelines

### Before Submitting PR

- [ ] Code follows style guide
- [ ] All tests pass
- [ ] New features have tests
- [ ] Documentation updated
- [ ] No compiler warnings
- [ ] SwiftLint passes (if configured)
- [ ] Commit messages are clear

### PR Template

```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation

## Testing
How to test these changes

## Checklist
- [ ] Tests pass
- [ ] Documentation updated
- [ ] No warnings
```

## Resources

### Official Documentation

- [Swift.org](https://swift.org/documentation/)
- [Vapor Docs](https://docs.vapor.codes/)
- [Apple CryptoKit](https://developer.apple.com/documentation/cryptokit)
- [SwiftUI](https://developer.apple.com/documentation/swiftui)

### Community

- [Swift Forums](https://forums.swift.org/)
- [Vapor Discord](https://discord.gg/vapor)
- [r/swift](https://reddit.com/r/swift)

### Tools

- [SwiftLint](https://github.com/realm/SwiftLint)
- [Swift Format](https://github.com/apple/swift-format)
- [Proxyman](https://proxyman.io/)

## FAQ

**Q: How do I reset the database?**
```bash
rm ~/.homevault/homevault.db
```

**Q: How do I change the server port?**

Edit configuration or environment variable:
```bash
PORT=9000 swift run
```

**Q: How do I enable debug logging?**

Set environment variable:
```bash
LOG_LEVEL=debug swift run
```

**Q: Can I run multiple instances?**

Yes, use different ports and data directories:
```bash
PORT=8443 DATA_DIR=~/.homevault1 swift run &
PORT=8444 DATA_DIR=~/.homevault2 swift run &
```

---

**Happy Coding!** 🚀

If you have questions, open an issue or start a discussion.
