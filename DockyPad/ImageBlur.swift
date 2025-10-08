//
//  ImageBlur.swift
//  DockyPad
//
//  Created by HUNG HIEP PHAM DANG on 20/9/25.
//

import Foundation
import CoreImage
import AppKit

class ImageBlur {
    static func blurImage(_ image: NSImage, radius: Double) -> NSImage {
        print("Blurring image with radius: \(radius)")
        
        // Try multiple approaches to get CIImage
        var ciImage: CIImage?
        
        // Method 1: From TIFF data
        if let tiffData = image.tiffRepresentation {
            ciImage = CIImage(data: tiffData)
        }
        
        // Method 2: From CGImage
        if ciImage == nil, let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            ciImage = CIImage(cgImage: cgImage)
        }
        
        // Method 3: From NSBitmapImageRep
        if ciImage == nil, let bitmapRep = image.representations.first as? NSBitmapImageRep {
            ciImage = CIImage(bitmapImageRep: bitmapRep)
        }
        
        guard let inputImage = ciImage else {
            print("Failed to create CIImage from NSImage")
            return image
        }
        
        print("Successfully created CIImage, applying blur...")
        
        let filter = CIFilter(name: "CIGaussianBlur")
        filter?.setValue(inputImage, forKey: kCIInputImageKey)
        filter?.setValue(radius, forKey: kCIInputRadiusKey)

        let context = CIContext()
        if let output = filter?.outputImage,
           let cgImage = context.createCGImage(output, from: inputImage.extent) {
            print("Blur applied successfully")
            return NSImage(cgImage: cgImage, size: image.size)
        }
        
        print("Failed to apply blur, returning original image")
        return image
    }
}
