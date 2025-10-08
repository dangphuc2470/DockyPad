//
//  LaunchpadAnimation.swift
//  DockyPad
//
//  Created by HUNG HIEP PHAM DANG on 20/9/25.
//

import Foundation
import AppKit
import QuartzCore

class LaunchpadAnimation {
    static func animateLaunchpad(open: Bool, view: NSView, completion: (() -> Void)? = nil) {
        // Ensure the view has a layer
        view.wantsLayer = true
        guard let layer = view.layer else { return }
        
        // Set initial state
        if open {
            layer.opacity = 0
            layer.transform = CATransform3DMakeScale(1.2, 1.2, 1.0)
        }
        
        // Create fade animation
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = open ? 0 : 1
        fade.toValue = open ? 1 : 0
        
        // Create zoom animation
        let zoom = CABasicAnimation(keyPath: "transform.scale")
        zoom.fromValue = open ? 1.2 : 1.0
        zoom.toValue = open ? 1.0 : 1.2
        
        // Create animation group
        let group = CAAnimationGroup()
        group.animations = [fade, zoom]
        group.duration = 0.25
        group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        
        // Set completion handler
        if let completion = completion {
            group.delegate = AnimationDelegate(completion: completion)
        }
        
        // Apply animations
        layer.add(group, forKey: "launchpadAnimation")
        
        // Set final values
        layer.opacity = open ? 1 : 0
        layer.transform = open ? CATransform3DIdentity : CATransform3DMakeScale(1.2, 1.2, 1.0)
    }
}

// Helper class for animation completion
class AnimationDelegate: NSObject, CAAnimationDelegate {
    private let completion: () -> Void
    
    init(completion: @escaping () -> Void) {
        self.completion = completion
    }
    
    func animationDidStop(_ anim: CAAnimation, finished flag: Bool) {
        if flag {
            completion()
        }
    }
}
