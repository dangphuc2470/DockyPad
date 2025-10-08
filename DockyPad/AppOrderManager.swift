//
//  AppOrderManager.swift
//  DockyPad
//
//  Created on 8/10/25.
//

import Foundation
import Combine

class AppOrderManager: ObservableObject {
    @Published var customOrder: [String] = [] // Array of bundle identifiers in custom order
    
    private let userDefaultsKey = "DockyPad_CustomAppOrder"
    
    init() {
        loadOrder()
    }
    
    func sortApps<T>(_ apps: [T], byBundleIdentifier: (T) -> String) -> [T] {
        guard !customOrder.isEmpty else {
            return apps
        }
        
        return apps.sorted { app1, app2 in
            let bundleId1 = byBundleIdentifier(app1)
            let bundleId2 = byBundleIdentifier(app2)
            
            let index1 = customOrder.firstIndex(of: bundleId1)
            let index2 = customOrder.firstIndex(of: bundleId2)
            
            // If both have custom positions, sort by custom order
            if let idx1 = index1, let idx2 = index2 {
                return idx1 < idx2
            }
            
            // If only one has custom position, it comes first
            if index1 != nil {
                return true
            }
            if index2 != nil {
                return false
            }
            
            // Neither has custom position, maintain original order
            return false
        }
    }
    
    func moveApp(from sourceIndex: Int, to destinationIndex: Int, in apps: [String]) {
        var newOrder = apps
        let movedApp = newOrder.remove(at: sourceIndex)
        newOrder.insert(movedApp, at: destinationIndex)
        customOrder = newOrder
        saveOrder()
    }
    
    func setOrder(_ order: [String]) {
        customOrder = order
        saveOrder()
    }
    
    func resetOrder() {
        customOrder = []
        saveOrder()
    }
    
    private func saveOrder() {
        UserDefaults.standard.set(customOrder, forKey: userDefaultsKey)
    }
    
    private func loadOrder() {
        if let savedOrder = UserDefaults.standard.array(forKey: userDefaultsKey) as? [String] {
            customOrder = savedOrder
        }
    }
}
