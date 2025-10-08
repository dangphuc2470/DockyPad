# DockyPad - macOS Launchpad Clone

A simple smooth macOS Launchpad clone built with SwiftUI and Core Animation, featuring desktop capture, and smooth fade in/out animations.

## Features

- **F4 Key Support**: Press F4 to toggle the Launchpad (just like the real macOS Launchpad)
- **Desktop Capture**: Captures the current desktop and applies a blur effect as background
- **Smooth Animations**: Uses Core Animation for GPU-accelerated smooth fade in/out and zoom effects
- **Page Scrolling**: Horizontal scrolling between multiple pages of apps (just like real Launchpad)
- **Multiple Navigation Methods**:
  - Drag/swipe gestures to switch pages
  - Left/Right arrow keys for page navigation
  - Trackpad pinch gestures for page switching
- **Page Indicators**: Visual dots at the bottom showing current page
- **Grid Layout**: Displays app icons in a responsive 4x3 grid layout per page
- **Hover Effects**: Interactive hover effects on app icons
- **Fullscreen Overlay**: Launches as a fullscreen overlay window

# Screenshot
![DockyPad Screenshot](/Screenshot.png)

## How It Works

The app follows the same principles as Apple's Launchpad:

1. **Desktop Capture**: Uses `CGWindowListCreateImage` to capture the current desktop
2. **Background Blur**: Applies Core Image Gaussian blur to the captured desktop
3. **Animation**: Uses Core Animation layers for smooth GPU-accelerated animations
4. **Window Management**: Creates a borderless fullscreen window that overlays everything

## Usage

1. Build and run the app in Xcode
2. Press **Option + Space** to open the Launchpad
3. Press **Option + Space** again, or click on empty space to close it
4. Or use the "Toggle Launchpad" button in the main window

### Page Navigation

- **Drag/Swipe**: Drag left or right to switch between pages 
- **Arrow Keys**: Use Left/Right arrow keys to navigate pages (coming soon)
- **Scroll Wheel**: Scroll left/right with mouse wheel to switch pages (coming soon)
- **Trackpad**: Pinch in/out on trackpad to switch pages
- **Page Dots**: Click on the dots at the bottom to jump to specific pages

The Launchpad includes 3 pages of sample apps with smooth transitions between them.

## Technical Implementation

- **DesktopCapture.swift**: Handles desktop screenshot capture
- **ImageBlur.swift**: Applies blur effects using Core Image
- **LaunchpadWindow.swift**: Manages the fullscreen overlay window
- **LaunchpadAnimation.swift**: Core Animation utilities for smooth transitions
- **LaunchpadView.swift**: SwiftUI view with grid of app icons
- **KeyboardMonitor.swift**: Global F4 key monitoring

## Requirements

- macOS 12.0+
- Xcode 14.0+
- Swift 5.7+

## Building

1. Open `DockyPad.xcodeproj` in Xcode
2. Select your target device or simulator
3. Build and run (⌘+R)

The app will request accessibility permissions for global key monitoring when first launched.
