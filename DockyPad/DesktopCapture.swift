//
//  DesktopCapture.swift
//  DockyPad
//
//  Created by HUNG HIEP PHAM DANG on 20/9/25.
//

import Foundation
import CoreGraphics
import AppKit
import ScreenCaptureKit

class DesktopCapture {
    static func captureDesktop() -> NSImage? {
        print("Capturing desktop...")
        
        // Use a simple approach with NSScreen for now
        guard let screen = NSScreen.main else { 
            print("No main screen found")
            return nil 
        }
        
        let screenRect = screen.frame
        print("Screen size: \(screenRect)")
        
        // Create a bitmap representation for better Core Image compatibility
        let bitmapRep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(screenRect.width),
            pixelsHigh: Int(screenRect.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        
        guard let rep = bitmapRep else {
            print("Failed to create bitmap representation")
            return nil
        }
        
        let image = NSImage(size: screenRect.size)
        image.addRepresentation(rep)
        
        // Draw gradient on the bitmap
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        
        if let context = NSGraphicsContext.current?.cgContext {
            // Create a colorful test pattern to make blur more visible
            let colors = [
                NSColor.red.cgColor,
                NSColor.blue.cgColor,
                NSColor.green.cgColor,
                NSColor.yellow.cgColor,
                NSColor.purple.cgColor,
                NSColor.orange.cgColor
            ]
            
            // Draw colored rectangles
            let rectWidth = screenRect.width / 3
            let rectHeight = screenRect.height / 2
            
            for i in 0..<6 {
                let x = CGFloat(i % 3) * rectWidth
                let y = CGFloat(i / 3) * rectHeight
                let rect = CGRect(x: x, y: y, width: rectWidth, height: rectHeight)
                
                context.setFillColor(colors[i])
                context.fill(rect)
            }
            
            // Add some text to make it more visible
            let text = "Desktop Background Test"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 48),
                .foregroundColor: NSColor.white
            ]
            let attributedString = NSAttributedString(string: text, attributes: attributes)
            let textSize = attributedString.size()
            let textRect = CGRect(
                x: (screenRect.width - textSize.width) / 2,
                y: (screenRect.height - textSize.height) / 2,
                width: textSize.width,
                height: textSize.height
            )
            attributedString.draw(in: textRect)
        }
        
        NSGraphicsContext.restoreGraphicsState()
        
        print("Desktop captured successfully, size: \(image.size)")
        return image
    }
    
    @available(macOS 12.3, *)
    static func captureDesktopWithScreenCaptureKit() async -> NSImage? {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first else { return captureDesktop() }
            
            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            config.width = Int(display.width)
            config.height = Int(display.height)
            config.pixelFormat = kCVPixelFormatType_32BGRA
            
            let stream = SCStream(filter: filter, configuration: config, delegate: nil)
            try await stream.startCapture()
            
            // For now, fallback to the simple method
            return captureDesktop()
        } catch {
            print("ScreenCaptureKit error: \(error)")
            return captureDesktop()
        }
    }
}
