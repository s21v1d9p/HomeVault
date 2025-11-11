# HomeVault Quick Start Guide

## Prerequisites

### Required
- **macOS 13.0 (Ventura) or later**
- **Xcode 15.0+** (download from Mac App Store)
- **Swift 5.9+** (included with Xcode)

### Check Your Mac
```bash
# Check macOS version
sw_vers

# Check Swift version
swift --version
```

## Installation Steps

### 1. Get the Code on Your Mac

**Option A: Clone from GitHub**
```bash
git clone https://github.com/s21v1d9p/HomeVault.git
cd HomeVault
git checkout claude/homevault-initial-setup-011CUzw2fy2cNf54Y8hR1Zq2
```

**Option B: Download ZIP**
1. Go to https://github.com/s21v1d9p/HomeVault
2. Switch to branch: `claude/homevault-initial-setup-011CUzw2fy2cNf54Y8hR1Zq2`
3. Click "Code" → "Download ZIP"
4. Extract and open Terminal in that folder

### 2. Open in Xcode (Recommended for First Run)

```bash
cd HomeVault
open Package.swift
```

Xcode will:
1. Open the project
2. Automatically download dependencies (Vapor, Fluent, etc.)
3. Index the code
4. Be ready to build and run

### 3. Build and Run

**In Xcode:**
1. Wait for indexing to complete (progress bar at top)
2. Select "Client" scheme from the dropdown (top left)
3. Click the Play button (▶️) or press `Cmd+R`
4. The app will build and launch

**Expected Result:**
- A cloud icon ☁️ appears in your menu bar
- Click it to see the quick status menu
- Click "Open Web Interface" or visit `https://localhost:8443`

## Alternative: Command Line

### Build Only
```bash
cd HomeVault
swift build
```

### Run Tests
```bash
swift test
```

Expected output:
```
Test Suite 'All tests' passed at ...
Executed 17 tests, with 0 failures
```

### Run the Client App
```bash
swift run Client
```

**Note:** Running from command line may have limitations vs. Xcode (e.g., menu bar integration).

## First-Time Setup

### 1. Launch HomeVault
- Menu bar icon should appear
- Click the cloud icon ☁️

### 2. Access Web Interface
- Click "Open Web Interface" from menu
- Or visit: `https://localhost:8443`
- **You'll see a certificate warning** (self-signed cert) - click "Advanced" → "Proceed"

### 3. Initial Setup
On first visit, you'll see the setup screen:

1. **Create Admin Account**
   - Username: Choose your admin username
   - Password: Minimum 8 characters
   - Device Name: Will auto-detect (e.g., "MacBook Pro")

2. **Click "Complete Setup"**
   - Credentials will be securely stored
   - You'll be automatically logged in

### 4. Start Using HomeVault

**Upload Files:**
1. Click "Upload" button
2. Select files
3. Files are automatically encrypted before storage

**View Files:**
- All files appear in the main browser
- Click to download (auto-decrypts)

**Configure Sync Folders:**
1. Click menu bar icon → "Preferences"
2. Go to "Sync Folders" tab
3. Click "Add Folder" to select directories to sync
4. *(Note: Phase 2 will add automatic sync)*

## Troubleshooting

### "Swift command not found"
**Solution:** Install Xcode from the Mac App Store, then install command line tools:
```bash
xcode-select --install
```

### "Build failed: Unable to resolve dependencies"
**Solution:** Clear package cache and try again:
```bash
rm -rf .build
swift package clean
swift package resolve
swift build
```

### "Port 8443 already in use"
**Solution:** Stop any other service using that port:
```bash
# Find what's using port 8443
lsof -i :8443

# Kill that process
kill -9 <PID>

# Or change the port in preferences
```

### "Cannot verify server identity" (Web Browser)
This is normal for self-signed certificates in development:
1. Click "Show Details" or "Advanced"
2. Click "Visit this website" or "Proceed to localhost"
3. The warning only appears once per browser session

### "Keychain Access Denied"
First run will ask for Keychain access:
1. Click "Always Allow" when prompted
2. Enter your Mac password
3. This allows HomeVault to securely store encryption keys

### Menu Bar Icon Doesn't Appear
Try running from Xcode instead of command line:
```bash
open Package.swift
# Then press Cmd+R in Xcode
```

## What Can You Do? (Phase 1 MVP)

✅ **Available Now:**
- ✅ Upload files via web interface
- ✅ Download files (automatically decrypted)
- ✅ Delete files
- ✅ View storage statistics
- ✅ Manage connected devices
- ✅ Configure server settings
- ✅ Local network access (https://localhost:8443)

⏳ **Coming in Phase 2:**
- ⏳ Automatic folder synchronization
- ⏳ Real-time file watching
- ⏳ Conflict resolution
- ⏳ Version history
- ⏳ Bandwidth management

⏳ **Coming in Phase 3:**
- ⏳ Remote access (Dynamic DNS)
- ⏳ WAN connectivity
- ⏳ Mobile apps

## Architecture Overview

```
┌─────────────────┐
│   Menu Bar App  │  ← SwiftUI native macOS app
│   (Client)      │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Vapor Server   │  ← HTTP server (localhost:8443)
│  (Backend)      │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│   Encrypted     │  ← ~/.homevault/storage/
│   File Storage  │
└─────────────────┘
```

## File Locations

- **Configuration:** `~/.homevault/credentials.json`
- **Database:** `~/.homevault/homevault.db`
- **Encrypted Files:** `~/.homevault/storage/`
- **Logs:** `~/.homevault/logs/`

## Security Note

🔒 **Your master password is NEVER stored anywhere.**

It's only used to derive encryption keys. If you forget it, your files cannot be recovered (by design for security).

## Next Steps

1. ✅ Launch HomeVault
2. ✅ Complete initial setup
3. ✅ Upload test files
4. ✅ Explore preferences
5. 📖 Read full documentation: [README.md](README.md)
6. 🏗️ Check roadmap for Phase 2 features

## Need Help?

- 📖 **Documentation:** See `README.md` and `Docs/` folder
- 🐛 **Report Issues:** https://github.com/s21v1d9p/HomeVault/issues
- 💡 **Feature Requests:** https://github.com/s21v1d9p/HomeVault/discussions

---

**Enjoy your personal secure cloud!** 🎉
