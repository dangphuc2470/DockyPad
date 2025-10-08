//
//  KeyboardMonitor.swift
//  DockyPad
//
//  Created by HUNG HIEP PHAM DANG on 20/9/25.
//

import Foundation
import AppKit
import Combine
import ApplicationServices

class KeyboardMonitor: ObservableObject {
    private var eventMonitor: Any?
    private var launchpadWindow: LaunchpadWindow?
    private var appVisibilitySettings: AppVisibilitySettings
    private var appOrderManager: AppOrderManager
    @Published var isLaunchpadVisible = false
    
    init(appVisibilitySettings: AppVisibilitySettings = AppVisibilitySettings(), appOrderManager: AppOrderManager = AppOrderManager()) {
        self.appVisibilitySettings = appVisibilitySettings
        self.appOrderManager = appOrderManager
        checkAccessibilityPermissions()
        setupKeyboardMonitoring()
        setupCloseNotification()
    }
    
    deinit {
        stopKeyboardMonitoring()
        NotificationCenter.default.removeObserver(self)
    }
    
    private func setupKeyboardMonitoring() {
        print("Setting up keyboard monitoring...")
        
        // Global monitor for when app is not in focus
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            print("Global key detected: keyCode=\(event.keyCode), modifiers=\(event.modifierFlags.rawValue)")
            self?.handleKeyEvent(event)
        }
        
        // Local monitor for when app is in focus
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            print("Local key detected: keyCode=\(event.keyCode), modifiers=\(event.modifierFlags.rawValue)")
            self?.handleKeyEvent(event)
            return event // Return the event to allow normal processing
        }
        
        if eventMonitor == nil {
            print("❌ Failed to create global keyboard monitor - accessibility permissions required!")
        } else {
            print("✅ Keyboard monitors created successfully")
        }
    }
    
    private func handleKeyEvent(_ event: NSEvent) {
        DispatchQueue.main.async {
            // Check for F4 key (keyCode 98)
            if event.keyCode == 98 {
                print("F4 key pressed")
                self.toggleLaunchpad()
            }
            // Check for Option+Space (keyCode 49 with option modifier)
            else if event.keyCode == 49 && event.modifierFlags.contains(.option) {
                print("Option+Space pressed")
                self.toggleLaunchpad()
            }
            // Check for Command+Space (keyCode 49 with command modifier)
            else if event.keyCode == 49 && event.modifierFlags.contains(.command) {
                print("Command+Space pressed")
                self.toggleLaunchpad()
            }
            // Check for Control+Space (keyCode 49 with control modifier)
            else if event.keyCode == 49 && event.modifierFlags.contains(.control) {
                print("Control+Space pressed")
                self.toggleLaunchpad()
            }
            // Check for ESC key (keyCode 53) to close launchpad
            else if event.keyCode == 53 && self.isLaunchpadVisible == true {
                print("ESC key pressed")
                self.hideLaunchpad()
            }
            // Check for arrow keys when launchpad is visible
            else if self.isLaunchpadVisible == true {
                switch event.keyCode {
                case 123: // Left arrow
                    print("Left arrow pressed")
                    self.navigatePage(direction: -1)
                case 124: // Right arrow
                    print("Right arrow pressed")
                    self.navigatePage(direction: 1)
                default:
                    break
                }
            }
        }
    }
    
    private func stopKeyboardMonitoring() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
    
    private func setupCloseNotification() {
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("CloseLaunchpad"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.hideLaunchpad()
        }
        
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("ToggleLaunchpad"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.toggleLaunchpad()
        }
    }
    
    private func checkAccessibilityPermissions() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options as CFDictionary)
        
        if !accessEnabled {
            print("⚠️ Accessibility permissions required!")
            print("Please grant accessibility permissions in System Settings > Privacy & Security > Accessibility")
            print("Then restart the app.")
            
            // Show an alert to the user
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.messageText = "Accessibility Permissions Required"
                alert.informativeText = "DockyPad needs accessibility permissions to monitor keyboard events.\n\nPlease go to System Settings > Privacy & Security > Accessibility and add DockyPad.app, then restart the app."
                alert.alertStyle = .warning
                alert.addButton(withTitle: "Open System Settings")
                alert.addButton(withTitle: "Cancel")
                
                let response = alert.runModal()
                if response == .alertFirstButtonReturn {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                }
            }
        } else {
            print("✅ Accessibility permissions granted")
        }
    }
    
    func toggleLaunchpad() {
        if isLaunchpadVisible {
            hideLaunchpad()
        } else {
            showLaunchpad()
        }
    }
    
    private func showLaunchpad() {
        if launchpadWindow == nil {
            launchpadWindow = LaunchpadWindow(appVisibilitySettings: appVisibilitySettings, appOrderManager: appOrderManager)
        }
        launchpadWindow?.showLaunchpad()
        isLaunchpadVisible = true
    }
    
    private func hideLaunchpad() {
        launchpadWindow?.hideLaunchpad()
        isLaunchpadVisible = false
    }
    
    private func navigatePage(direction: Int) {
        // This would need to be implemented to communicate with the LaunchpadView
        // For now, we'll add a simple notification approach
        NotificationCenter.default.post(
            name: NSNotification.Name("NavigatePage"),
            object: nil,
            userInfo: ["direction": direction]
        )
    }
}
