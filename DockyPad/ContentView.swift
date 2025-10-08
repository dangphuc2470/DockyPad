//
//  ContentView.swift
//  DockyPad
//
//  Created by HUNG HIEP PHAM DANG on 20/9/25.
//

import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var keyboardMonitor: KeyboardMonitor
    @EnvironmentObject var appVisibilitySettings: AppVisibilitySettings
    @State private var installedApps: [AppInfo] = []
    @State private var isLoadingApps = false
    
    struct AppInfo: Identifiable {
        let id = UUID()
        let name: String
        let bundleIdentifier: String
        let icon: NSImage?
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                Image(systemName: "app.dashed")
                    .font(.system(size: 24))
                    .foregroundStyle(.blue)
                
                Text("DockyPad Settings")
                    .font(.title2)
                    .fontWeight(.bold)
            }
            
            Divider()
            
            // Keyboard Shortcuts Section
            VStack(alignment: .leading, spacing: 12) {
                Text("Keyboard Shortcuts")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Open Launchpad:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("F4, Option+Space, Command+Space, Control+Space")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.primary)
                    }
                    
                    HStack {
                        Text("Close Launchpad:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("ESC, Click empty space")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.primary)
                    }
                    
                    HStack {
                        Text("Navigate Pages:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Left/Right Arrow Keys")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.primary)
                    }
                }
                .padding(.leading, 8)
            }
            
            Divider()
            
            // Status Section
            VStack(alignment: .leading, spacing: 12) {
                Text("Status")
                    .font(.headline)
                
                HStack {
                    Text("Launchpad:")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(keyboardMonitor.isLaunchpadVisible ? "Visible" : "Hidden")
                        .foregroundColor(keyboardMonitor.isLaunchpadVisible ? .green : .orange)
                        .fontWeight(.medium)
                }
                
                HStack {
                    Text("Menu Bar:")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("Active")
                        .foregroundColor(.green)
                        .fontWeight(.medium)
                }
            }
            
            Divider()
            
            // App Visibility Section
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("App Visibility")
                        .font(.headline)
                    
                    Spacer()
                    
                    Button(action: {
                        loadInstalledApps()
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Refresh")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(isLoadingApps)
                }
                
                if isLoadingApps {
                    HStack {
                        ProgressView()
                            .scaleEffect(0.7)
                            .controlSize(.small)
                        Text("Loading apps...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
                } else if installedApps.isEmpty {
                    Text("Click Refresh to load installed apps")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 20)
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(installedApps) { app in
                                HStack(spacing: 12) {
                                    // App Icon
                                    if let icon = app.icon {
                                        Image(nsImage: icon)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(width: 24, height: 24)
                                    } else {
                                        Image(systemName: "app")
                                            .frame(width: 24, height: 24)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    // App Name
                                    Text(app.name)
                                        .font(.system(size: 13))
                                        .lineLimit(1)
                                    
                                    Spacer()
                                    
                                    // Toggle Switch
                                    Toggle("", isOn: Binding(
                                        get: { appVisibilitySettings.isAppVisible(bundleIdentifier: app.bundleIdentifier) },
                                        set: { _ in
                                            appVisibilitySettings.toggleAppVisibility(bundleIdentifier: app.bundleIdentifier)
                                        }
                                    ))
                                    .toggleStyle(.switch)
                                    .controlSize(.small)
                                    .labelsHidden()
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.gray.opacity(0.1))
                                )
                            }
                        }
                    }
                    .frame(maxHeight: 200)
                }
            }
            
            Divider()
            
            // Instructions
            VStack(alignment: .leading, spacing: 8) {
                Text("Instructions")
                    .font(.headline)
                
                Text("• DockyPad runs in the menu bar (top-right)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("• Use keyboard shortcuts to open Launchpad from anywhere")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("• Click the menu bar icon for quick access")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("• Toggle apps off to hide them from Launchpad")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Test Button
            Button("Test Launchpad") {
                keyboardMonitor.toggleLaunchpad()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
        }
        .padding()
        .frame(minWidth: 450, minHeight: 700)
        .onAppear {
            // Auto-load apps when view appears
            if installedApps.isEmpty {
                loadInstalledApps()
            }
        }
    }
    
    // MARK: - Load Installed Apps
    private func loadInstalledApps() {
        isLoadingApps = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            var apps: [AppInfo] = []
            let fileManager = FileManager.default
            
            // Application directories to scan
            let appDirectories = [
                "/Applications",
                "/System/Applications",
                "\(NSHomeDirectory())/Applications"
            ]
            
            for directory in appDirectories {
                guard let contents = try? fileManager.contentsOfDirectory(atPath: directory) else { continue }
                
                for item in contents {
                    guard item.hasSuffix(".app") else { continue }
                    
                    let appPath = "\(directory)/\(item)"
                    let appURL = URL(fileURLWithPath: appPath)
                    
                    guard let bundle = Bundle(url: appURL),
                          let bundleIdentifier = bundle.bundleIdentifier else {
                        continue
                    }
                    
                    let appName = item.replacingOccurrences(of: ".app", with: "")
                    let icon = NSWorkspace.shared.icon(forFile: appPath)
                    
                    apps.append(AppInfo(
                        name: appName,
                        bundleIdentifier: bundleIdentifier,
                        icon: icon
                    ))
                }
            }
            
            // Sort apps alphabetically
            apps.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            
            DispatchQueue.main.async {
                self.installedApps = apps
                self.isLoadingApps = false
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(KeyboardMonitor())
        .environmentObject(AppVisibilitySettings())
}

