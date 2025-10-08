//
//  AppVisibilitySettings.swift
//  DockyPad
//
//  Created on 8/10/25.
//

import Foundation
import Combine

class AppVisibilitySettings: ObservableObject {
    @Published var hiddenAppBundleIdentifiers: Set<String> = []
    
    private let userDefaultsKey = "DockyPad_HiddenApps"
    
    init() {
        loadSettings()
    }
    
    func isAppVisible(bundleIdentifier: String) -> Bool {
        return !hiddenAppBundleIdentifiers.contains(bundleIdentifier)
    }
    
    func toggleAppVisibility(bundleIdentifier: String) {
        if hiddenAppBundleIdentifiers.contains(bundleIdentifier) {
            hiddenAppBundleIdentifiers.remove(bundleIdentifier)
        } else {
            hiddenAppBundleIdentifiers.insert(bundleIdentifier)
        }
        saveSettings()
    }
    
    func showApp(bundleIdentifier: String) {
        hiddenAppBundleIdentifiers.remove(bundleIdentifier)
        saveSettings()
    }
    
    func hideApp(bundleIdentifier: String) {
        hiddenAppBundleIdentifiers.insert(bundleIdentifier)
        saveSettings()
    }
    
    private func saveSettings() {
        let array = Array(hiddenAppBundleIdentifiers)
        UserDefaults.standard.set(array, forKey: userDefaultsKey)
    }
    
    private func loadSettings() {
        if let array = UserDefaults.standard.array(forKey: userDefaultsKey) as? [String] {
            hiddenAppBundleIdentifiers = Set(array)
        }
    }
}
