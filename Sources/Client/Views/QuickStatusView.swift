import SwiftUI

// MARK: - Quick Status View

/// Popover view showing quick server status
struct QuickStatusView: View {

    @StateObject private var viewModel = QuickStatusViewModel()

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Image(systemName: "cloud.fill")
                    .font(.title)
                    .foregroundColor(.blue)

                VStack(alignment: .leading, spacing: 2) {
                    Text("HomeVault")
                        .font(.headline)
                    Text(viewModel.serverStatus)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }

            Divider()

            // Stats
            VStack(alignment: .leading, spacing: 12) {
                StatRow(
                    icon: "externaldrive.fill",
                    label: "Storage",
                    value: viewModel.storageUsed
                )

                StatRow(
                    icon: "laptopcomputer",
                    label: "Connected Devices",
                    value: "\(viewModel.connectedDevices)"
                )

                StatRow(
                    icon: "doc.fill",
                    label: "Total Files",
                    value: "\(viewModel.totalFiles)"
                )

                StatRow(
                    icon: "network",
                    label: "Network",
                    value: viewModel.networkMode
                )
            }

            Divider()

            // Sync Status
            HStack {
                Image(systemName: viewModel.syncIcon)
                    .foregroundColor(viewModel.syncColor)
                Text(viewModel.syncStatus)
                    .font(.caption)
                Spacer()
            }

            // Action Button
            Button(action: {
                if let url = URL(string: "https://localhost:8443") {
                    NSWorkspace.shared.open(url)
                }
            }) {
                Text("Open Web Interface")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(width: 280)
        .onAppear {
            viewModel.refresh()
        }
    }
}

// MARK: - Stat Row Component

struct StatRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .frame(width: 20)
                .foregroundColor(.secondary)

            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)

            Spacer()

            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }
}

// MARK: - View Model

@MainActor
class QuickStatusViewModel: ObservableObject {

    @Published var serverStatus = "Running"
    @Published var storageUsed = "0 GB"
    @Published var connectedDevices = 1
    @Published var totalFiles = 0
    @Published var networkMode = "Local"
    @Published var syncStatus = "All files synced"
    @Published var syncIcon = "checkmark.circle.fill"
    @Published var syncColor = Color.green

    func refresh() {
        // TODO: Fetch actual server status
        Task {
            // Simulate API call
            try? await Task.sleep(nanoseconds: 100_000_000)

            serverStatus = "Running"
            storageUsed = formatBytes(1_500_000_000) // 1.5 GB example
            connectedDevices = 1
            totalFiles = 42
            networkMode = "Local (192.168.1.100)"
            syncStatus = "All files synced"
            syncIcon = "checkmark.circle.fill"
            syncColor = .green
        }
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

// MARK: - Preview

#Preview {
    QuickStatusView()
}
