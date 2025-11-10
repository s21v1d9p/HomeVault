import SwiftUI

// MARK: - Preferences View

struct PreferencesView: View {

    @StateObject private var viewModel = PreferencesViewModel()
    @State private var selectedTab: Tab = .general

    enum Tab: String, CaseIterable {
        case general = "General"
        case syncFolders = "Sync Folders"
        case security = "Security"
        case network = "Network"
        case advanced = "Advanced"

        var icon: String {
            switch self {
            case .general: return "gear"
            case .syncFolders: return "folder.fill"
            case .security: return "lock.fill"
            case .network: return "network"
            case .advanced: return "slider.horizontal.3"
            }
        }
    }

    var body: some View {
        HSplitView {
            // Sidebar
            List(Tab.allCases, id: \.self, selection: $selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .frame(minWidth: 150, maxWidth: 200)

            // Content
            Group {
                switch selectedTab {
                case .general:
                    GeneralTab(viewModel: viewModel)
                case .syncFolders:
                    SyncFoldersTab(viewModel: viewModel)
                case .security:
                    SecurityTab(viewModel: viewModel)
                case .network:
                    NetworkTab(viewModel: viewModel)
                case .advanced:
                    AdvancedTab(viewModel: viewModel)
                }
            }
            .frame(minWidth: 400)
        }
        .frame(minWidth: 600, minHeight: 500)
    }
}

// MARK: - General Tab

struct GeneralTab: View {
    @ObservedObject var viewModel: PreferencesViewModel

    var body: some View {
        Form {
            Section("Server Status") {
                HStack {
                    Image(systemName: "circle.fill")
                        .foregroundColor(viewModel.isServerRunning ? .green : .red)
                    Text(viewModel.isServerRunning ? "Server is running" : "Server is stopped")
                        .font(.headline)

                    Spacer()

                    Button(viewModel.isServerRunning ? "Stop Server" : "Start Server") {
                        viewModel.toggleServer()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(viewModel.isServerRunning ? .red : .green)
                }
            }

            Section("Startup") {
                Toggle("Launch at login", isOn: $viewModel.launchAtLogin)
            }

            Section("Server Configuration") {
                LabeledContent("Port") {
                    TextField("Port", value: $viewModel.serverPort, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 100)
                }

                LabeledContent("Local Access URL") {
                    Text("https://localhost:\(viewModel.serverPort)")
                        .textSelection(.enabled)
                        .font(.system(.body, design: .monospaced))
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Sync Folders Tab

struct SyncFoldersTab: View {
    @ObservedObject var viewModel: PreferencesViewModel
    @State private var showingFolderPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Select folders to sync with HomeVault")
                .font(.headline)

            // Folders List
            List {
                ForEach(viewModel.syncFolders, id: \.self) { folder in
                    HStack {
                        Image(systemName: "folder.fill")
                            .foregroundColor(.blue)

                        Text(folder)
                            .font(.system(.body, design: .monospaced))

                        Spacer()

                        Button(action: {
                            viewModel.removeSyncFolder(folder)
                        }) {
                            Image(systemName: "minus.circle.fill")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Add Folder Button
            Button(action: {
                viewModel.addSyncFolder()
            }) {
                Label("Add Folder", systemImage: "plus.circle.fill")
            }

            Divider()

            // Exclude Patterns
            VStack(alignment: .leading, spacing: 8) {
                Text("Exclude Patterns")
                    .font(.headline)

                Text("Files matching these patterns will not be synced (one per line)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                TextEditor(text: $viewModel.excludePatterns)
                    .font(.system(.body, design: .monospaced))
                    .frame(height: 100)
                    .border(Color.gray.opacity(0.3))
            }
        }
        .padding()
    }
}

// MARK: - Security Tab

struct SecurityTab: View {
    @ObservedObject var viewModel: PreferencesViewModel
    @State private var showingPasswordChange = false

    var body: some View {
        Form {
            Section("Authentication") {
                Button("Change Master Password") {
                    showingPasswordChange = true
                }

                Toggle("Enable 2FA (TOTP)", isOn: $viewModel.twoFactorEnabled)

                if viewModel.twoFactorEnabled {
                    LabeledContent("2FA Status") {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Configured")
                        }
                    }
                }
            }

            Section("Connected Devices") {
                Text("\(viewModel.connectedDevices.count) device(s) connected")
                    .font(.caption)
                    .foregroundColor(.secondary)

                ForEach(viewModel.connectedDevices) { device in
                    HStack {
                        Image(systemName: deviceIcon(for: device.deviceType))
                        VStack(alignment: .leading) {
                            Text(device.name)
                                .font(.headline)
                            Text("Last seen: \(device.lastSeen, style: .relative)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button("Revoke") {
                            viewModel.revokeDevice(device)
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    }
                }
            }

            Section("Audit Logs") {
                Button("View Audit Logs") {
                    viewModel.openAuditLogs()
                }

                Button("Export Logs") {
                    viewModel.exportAuditLogs()
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .sheet(isPresented: $showingPasswordChange) {
            PasswordChangeSheet(isPresented: $showingPasswordChange)
        }
    }

    private func deviceIcon(for type: Shared.ConnectedDevice.DeviceType) -> String {
        switch type {
        case .mac: return "laptopcomputer"
        case .iphone: return "iphone"
        case .ipad: return "ipad"
        case .web: return "globe"
        }
    }
}

// MARK: - Network Tab

struct NetworkTab: View {
    @ObservedObject var viewModel: PreferencesViewModel

    var body: some View {
        Form {
            Section("Local Network") {
                LabeledContent("Local IP Address") {
                    Text(viewModel.localIPAddress)
                        .textSelection(.enabled)
                        .font(.system(.body, design: .monospaced))
                }
            }

            Section("Remote Access") {
                Toggle("Enable Remote Access", isOn: $viewModel.remoteAccessEnabled)

                if viewModel.remoteAccessEnabled {
                    LabeledContent("Dynamic DNS Hostname") {
                        TextField("yourname.duckdns.org", text: $viewModel.dynamicDNSHostname)
                            .textFieldStyle(.roundedBorder)
                    }

                    LabeledContent("Port Forwarding Status") {
                        HStack {
                            Image(systemName: viewModel.portForwardingConfigured ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(viewModel.portForwardingConfigured ? .green : .red)

                            Text(viewModel.portForwardingConfigured ? "Configured" : "Not configured")
                        }
                    }

                    Button("Test Port Forwarding") {
                        viewModel.testPortForwarding()
                    }
                }
            }

            Section("Bandwidth Limits") {
                Toggle("Limit Upload Speed", isOn: $viewModel.limitUploadSpeed)

                if viewModel.limitUploadSpeed {
                    LabeledContent("Max Upload (KB/s)") {
                        TextField("", value: $viewModel.maxUploadKBps, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                    }
                }

                Toggle("Limit Download Speed", isOn: $viewModel.limitDownloadSpeed)

                if viewModel.limitDownloadSpeed {
                    LabeledContent("Max Download (KB/s)") {
                        TextField("", value: $viewModel.maxDownloadKBps, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Advanced Tab

struct AdvancedTab: View {
    @ObservedObject var viewModel: PreferencesViewModel

    var body: some View {
        Form {
            Section("Encryption") {
                Button("Rotate Encryption Keys") {
                    viewModel.rotateEncryptionKeys()
                }
                .disabled(true) // TODO: Implement

                Text("Last rotated: Never")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Storage") {
                Button("Optimize Storage") {
                    viewModel.optimizeStorage()
                }

                Toggle("Compress old files (>30 days)", isOn: $viewModel.compressOldFiles)
            }

            Section("Debug") {
                Toggle("Enable Debug Mode", isOn: $viewModel.debugMode)

                Button("View Logs") {
                    viewModel.openLogs()
                }
            }

            Section("Configuration") {
                Button("Export Configuration") {
                    viewModel.exportConfiguration()
                }

                Button("Import Configuration") {
                    viewModel.importConfiguration()
                }
            }

            Section("Danger Zone") {
                Button("Reset All Settings") {
                    viewModel.resetAllSettings()
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Password Change Sheet

struct PasswordChangeSheet: View {
    @Binding var isPresented: Bool
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var errorMessage = ""

    var body: some View {
        VStack(spacing: 20) {
            Text("Change Master Password")
                .font(.title2)
                .fontWeight(.bold)

            Form {
                SecureField("Current Password", text: $currentPassword)
                SecureField("New Password", text: $newPassword)
                SecureField("Confirm New Password", text: $confirmPassword)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                }
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .buttonStyle(.bordered)

                Button("Change Password") {
                    changePassword()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isValid)
            }
        }
        .padding()
        .frame(width: 400, height: 300)
    }

    private var isValid: Bool {
        !currentPassword.isEmpty &&
        !newPassword.isEmpty &&
        newPassword == confirmPassword &&
        newPassword.count >= 8
    }

    private func changePassword() {
        // TODO: Implement password change
        isPresented = false
    }
}

// MARK: - View Model

@MainActor
class PreferencesViewModel: ObservableObject {

    // General
    @Published var isServerRunning = true
    @Published var launchAtLogin = true
    @Published var serverPort = 8443

    // Sync Folders
    @Published var syncFolders: [String] = []
    @Published var excludePatterns = ".git\n.DS_Store\nnode_modules"

    // Security
    @Published var twoFactorEnabled = false
    @Published var connectedDevices: [Shared.ConnectedDevice] = []

    // Network
    @Published var localIPAddress = "192.168.1.100"
    @Published var remoteAccessEnabled = false
    @Published var dynamicDNSHostname = ""
    @Published var portForwardingConfigured = false
    @Published var limitUploadSpeed = false
    @Published var maxUploadKBps = 1000
    @Published var limitDownloadSpeed = false
    @Published var maxDownloadKBps = 1000

    // Advanced
    @Published var debugMode = false
    @Published var compressOldFiles = false

    init() {
        loadSettings()
    }

    // MARK: - General

    func toggleServer() {
        isServerRunning.toggle()
        // TODO: Actually start/stop server
    }

    // MARK: - Sync Folders

    func addSyncFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            syncFolders.append(url.path)
            saveSettings()
        }
    }

    func removeSyncFolder(_ folder: String) {
        syncFolders.removeAll { $0 == folder }
        saveSettings()
    }

    // MARK: - Security

    func revokeDevice(_ device: Shared.ConnectedDevice) {
        // TODO: Implement device revocation
        connectedDevices.removeAll { $0.id == device.id }
    }

    func openAuditLogs() {
        // TODO: Implement
    }

    func exportAuditLogs() {
        // TODO: Implement
    }

    // MARK: - Network

    func testPortForwarding() {
        // TODO: Implement port forwarding test
        Task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            portForwardingConfigured = true
        }
    }

    // MARK: - Advanced

    func rotateEncryptionKeys() {
        // TODO: Implement key rotation
    }

    func optimizeStorage() {
        // TODO: Implement storage optimization
    }

    func openLogs() {
        // TODO: Open logs directory
    }

    func exportConfiguration() {
        // TODO: Implement config export
    }

    func importConfiguration() {
        // TODO: Implement config import
    }

    func resetAllSettings() {
        // TODO: Implement reset with confirmation
    }

    // MARK: - Persistence

    private func loadSettings() {
        // TODO: Load from UserDefaults or config file
        syncFolders = [
            NSHomeDirectory() + "/Documents",
            NSHomeDirectory() + "/Pictures"
        ]

        connectedDevices = [
            Shared.ConnectedDevice(
                name: "MacBook Pro",
                deviceType: .mac,
                lastSeen: Date(),
                publicKey: "..."
            )
        ]
    }

    private func saveSettings() {
        // TODO: Save to UserDefaults or config file
    }
}

// MARK: - Preview

#Preview {
    PreferencesView()
        .frame(width: 600, height: 500)
}
