import SwiftUI
import AppKit

// MARK: - Main Entry Point

@main
struct HomeVaultApp: App {

    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var preferencesWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon - this is a menu bar only app
        NSApp.setActivationPolicy(.accessory)

        // Create status bar item
        setupStatusBar()

        // Create popover for quick status
        setupPopover()
    }

    // MARK: - Status Bar Setup

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            // Use SF Symbol for cloud icon
            button.image = NSImage(
                systemSymbolName: "cloud.fill",
                accessibilityDescription: "HomeVault"
            )
            button.action = #selector(statusBarButtonClicked)
            button.target = self
        }

        setupMenu()
    }

    private func setupMenu() {
        let menu = NSMenu()

        // Server Status
        let statusItem = NSMenuItem(
            title: "Server: Running",
            action: nil,
            keyEquivalent: ""
        )
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        menu.addItem(NSMenuItem.separator())

        // Quick Stats
        let statsItem = NSMenuItem(
            title: "Storage: 0 GB used",
            action: nil,
            keyEquivalent: ""
        )
        statsItem.isEnabled = false
        menu.addItem(statsItem)

        let devicesItem = NSMenuItem(
            title: "Devices: 1 connected",
            action: nil,
            keyEquivalent: ""
        )
        devicesItem.isEnabled = false
        menu.addItem(devicesItem)

        menu.addItem(NSMenuItem.separator())

        // Open Web Interface
        menu.addItem(NSMenuItem(
            title: "Open Web Interface",
            action: #selector(openWebInterface),
            keyEquivalent: "w"
        ))

        // Preferences
        menu.addItem(NSMenuItem(
            title: "Preferences...",
            action: #selector(openPreferences),
            keyEquivalent: ","
        ))

        menu.addItem(NSMenuItem.separator())

        // Start/Stop Server
        menu.addItem(NSMenuItem(
            title: "Stop Server",
            action: #selector(toggleServer),
            keyEquivalent: "s"
        ))

        menu.addItem(NSMenuItem.separator())

        // Quit
        menu.addItem(NSMenuItem(
            title: "Quit HomeVault",
            action: #selector(quitApp),
            keyEquivalent: "q"
        ))

        statusItem?.menu = menu
    }

    private func setupPopover() {
        popover = NSPopover()
        popover?.contentViewController = NSHostingController(
            rootView: QuickStatusView()
        )
        popover?.behavior = .transient
    }

    // MARK: - Actions

    @objc private func statusBarButtonClicked() {
        // Toggle popover on click
        guard let button = statusItem?.button,
              let popover = popover else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    @objc private func openWebInterface() {
        if let url = URL(string: "https://localhost:8443") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func openPreferences() {
        if preferencesWindow == nil {
            let preferencesView = PreferencesView()
            let hostingController = NSHostingController(rootView: preferencesView)

            preferencesWindow = NSWindow(contentViewController: hostingController)
            preferencesWindow?.title = "HomeVault Preferences"
            preferencesWindow?.styleMask = [.titled, .closable, .miniaturizable]
            preferencesWindow?.setContentSize(NSSize(width: 600, height: 500))
            preferencesWindow?.center()
        }

        preferencesWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func toggleServer() {
        // TODO: Implement server start/stop
        print("Toggle server")
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
