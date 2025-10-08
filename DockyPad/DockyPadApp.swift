//
//  DockyPadApp.swift
//  DockyPad
//
//  Created by HUNG HIEP PHAM DANG on 20/9/25.
//

import SwiftUI

@main
struct DockyPadApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        // Empty settings - we handle everything manually in AppDelegate
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var appVisibilitySettings: AppVisibilitySettings!
    private var appOrderManager: AppOrderManager!
    private var keyboardMonitor: KeyboardMonitor!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize state objects
        appVisibilitySettings = AppVisibilitySettings()
        appOrderManager = AppOrderManager()
        keyboardMonitor = KeyboardMonitor(appVisibilitySettings: appVisibilitySettings, appOrderManager: appOrderManager)
        
        // Hide the app from dock
        NSApp.setActivationPolicy(.accessory)
        
        // Create menu bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "app.dashed", accessibilityDescription: "DockyPad")
            button.action = #selector(menuBarButtonClicked)
        }
        
        // Create menu
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open DockyPad", action: #selector(openLaunchpad), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit DockyPad", action: #selector(quitApp), keyEquivalent: "q"))
        
        statusItem?.menu = menu
    }
    
    @objc func menuBarButtonClicked() {
        // Toggle launchpad when menu bar button is clicked
        NotificationCenter.default.post(name: NSNotification.Name("ToggleLaunchpad"), object: nil)
    }
    
    @objc func openLaunchpad() {
        NotificationCenter.default.post(name: NSNotification.Name("ToggleLaunchpad"), object: nil)
    }
    
    @objc func openSettings() {
        // Create settings window if it doesn't exist
        if settingsWindow == nil {
            let contentView = ContentView()
                .environmentObject(keyboardMonitor)
                .environmentObject(appVisibilitySettings)
            
            let hostingController = NSHostingController(rootView: contentView)
            
            settingsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 500, height: 750),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            
            settingsWindow?.title = "DockyPad Settings"
            settingsWindow?.contentViewController = hostingController
            settingsWindow?.center()
            settingsWindow?.isReleasedWhenClosed = false
            
            // Set minimum and maximum window size
            settingsWindow?.minSize = NSSize(width: 450, height: 500)
            settingsWindow?.maxSize = NSSize(width: 800, height: 1200)
            
            // Handle window close
            settingsWindow?.delegate = self
        }
        
        // Show and focus the settings window
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        // Keep window object alive for reuse, just hide it
    }
}

