//
//  LaunchpadWindow.swift
//  DockyPad
//
//  Created by HUNG HIEP PHAM DANG on 20/9/25.
//

import Foundation
import AppKit
import SwiftUI

class LaunchpadWindow: NSWindow {
    private var launchpadView: LaunchpadView
    private var appVisibilitySettings: AppVisibilitySettings
    private var appOrderManager: AppOrderManager
    
    init(appVisibilitySettings: AppVisibilitySettings = AppVisibilitySettings(), appOrderManager: AppOrderManager = AppOrderManager()) {
        // Initialize dependencies first
        self.appVisibilitySettings = appVisibilitySettings
        self.appOrderManager = appOrderManager
        self.launchpadView = LaunchpadView()
        
        let screenSize = NSScreen.main!.frame
        super.init(contentRect: screenSize,
                   styleMask: [.borderless],
                   backing: .buffered,
                   defer: false)
        
        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .mainMenu + 1 // Always on top
        self.ignoresMouseEvents = false
        
        // Create the hosting view with environment objects
        let hostingView = NSHostingView(rootView: self.launchpadView
            .environmentObject(self.appVisibilitySettings)
            .environmentObject(self.appOrderManager))
        self.contentView = hostingView
    }
    
    func showLaunchpad() {
        // Capture desktop and set as background
        if let desktopImage = DesktopCapture.captureDesktop() {
            print("Desktop captured, applying blur...")
            let blurredImage = ImageBlur.blurImage(desktopImage, radius: 50.0) // Increased blur radius
            print("Blur applied, setting background image...")
            launchpadView.setBackgroundImage(blurredImage)
        } else {
            print("Failed to capture desktop")
        }
        
        // Show window and animate
        self.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        // Animate in
        if let view = self.contentView {
            LaunchpadAnimation.animateLaunchpad(open: true, view: view)
        }
        
        // Try ScreenCaptureKit if available
        if #available(macOS 12.3, *) {
            Task {
                if let desktopImage = await DesktopCapture.captureDesktopWithScreenCaptureKit() {
                    let blurredImage = ImageBlur.blurImage(desktopImage, radius: 20.0)
                    await MainActor.run {
                        launchpadView.setBackgroundImage(blurredImage)
                    }
                }
            }
        }
    }
    
    func hideLaunchpad() {
        // Animate out
        if let view = self.contentView {
            LaunchpadAnimation.animateLaunchpad(open: false, view: view) {
                self.orderOut(nil)
            }
        } else {
            self.orderOut(nil)
        }
    }
}
