# App Visibility Toggle Feature

## Overview
Added functionality to toggle individual app visibility in the Launchpad through the Settings UI.

## New Files Created

### AppVisibilitySettings.swift
- **Purpose**: Manages app visibility state using UserDefaults
- **Key Features**:
  - Stores hidden app bundle identifiers
  - Provides methods to toggle, show, and hide apps
  - Persists settings across app launches
  - Observable object for SwiftUI integration

## Modified Files

### ContentView.swift
- Added app visibility management section with:
  - List of all installed apps with icons
  - Toggle switches for each app to control visibility
  - Refresh button to reload the app list
  - Auto-loads apps on view appearance
- Shows loading state while scanning for apps
- Scans `/Applications`, `/System/Applications`, and user's `~/Applications` directories

### DockyPadApp.swift
- Integrated `AppVisibilitySettings` as a shared state object
- Passes settings to both `ContentView` and `KeyboardMonitor`
- Ensures single source of truth for visibility settings

### KeyboardMonitor.swift
- Accepts `AppVisibilitySettings` in initializer
- Passes settings to `LaunchpadWindow` when creating it

### LaunchpadWindow.swift
- Accepts `AppVisibilitySettings` in initializer
- Passes settings to `LaunchpadView` as environment object

### LaunchpadView.swift
- Added `@EnvironmentObject` for `AppVisibilitySettings`
- Filters apps in `loadApplications()` based on visibility settings
- Filters search results to exclude hidden apps in `filterApps()`
- Hidden apps won't appear in the Launchpad grid or search results

## How It Works

1. **Settings UI**: Users open the DockyPad settings and see a scrollable list of all installed apps
2. **Toggle Control**: Each app has a toggle switch (on = visible, off = hidden)
3. **Persistent Storage**: Settings are saved to UserDefaults automatically
4. **Real-time Filtering**: When Launchpad opens, it only shows apps that are marked as visible
5. **Search Integration**: Hidden apps are excluded from search results

## User Experience

- Toggle apps OFF to hide them from Launchpad
- Toggle apps ON to show them in Launchpad
- Changes take effect immediately the next time Launchpad opens
- Settings persist across app restarts
- Hidden apps are completely filtered out (not just visually hidden)

## Technical Details

- Uses `Set<String>` to efficiently store hidden app bundle identifiers
- Bundle identifiers are used instead of app names for accuracy
- Thread-safe operations for loading apps asynchronously
- SwiftUI reactive updates when settings change
