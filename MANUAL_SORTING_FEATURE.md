# Manual App Icon Sorting Feature

## Overview
Added drag-and-drop functionality to manually reorder app icons in the Launchpad with long-press activation.

## New Files Created

### AppOrderManager.swift
- **Purpose**: Manages custom app ordering and persists it to UserDefaults
- **Key Features**:
  - Stores bundle identifiers in custom order
  - Sorts apps based on custom order
  - Provides methods to move, set, and reset order
  - Persists across app launches

## Modified Files

### LaunchpadView.swift
- Added `@EnvironmentObject var appOrderManager: AppOrderManager`
- Added reordering states: `draggedItem` and `isReorderMode`
- Created `ReorderableItemView` component with long-press gesture support
- Implemented `reorderItem()` function to handle position changes
- Implemented `saveCustomOrder()` to persist order after changes
- Replaced `ItemView` with `ReorderableItemView` in the grid

### KeyboardMonitor.swift
- Added `appOrderManager` property
- Passes `appOrderManager` to `LaunchpadWindow` when creating it
- Updated initializer to accept `AppOrderManager`

### LaunchpadWindow.swift
- Added `appOrderManager` property
- Accepts `AppOrderManager` in initializer
- Passes it to `LaunchpadView` as environment object

### DockyPadApp.swift
- Initializes `AppOrderManager` in `AppDelegate`
- Passes it to `KeyboardMonitor` on initialization

## How It Works

### User Experience:
1. **Long Press** (0.5 seconds) on any app icon to activate reorder mode
   - Icon slightly scales up (1.05x) with haptic feedback
   - Icon becomes "unlocked" for movement

2. **Drag** the icon while holding:
   - Icon follows your cursor with 80% opacity
   - Visual feedback shows the icon is being moved
   - Icon has a higher z-index so it appears on top

3. **Drop** the icon in a new position:
   - Automatically calculates the new grid position
   - Reorders items in the grid
   - Saves the custom order to UserDefaults
   - Order persists across app restarts

4. **Quick Tap/Drag** (less than 0.5 seconds):
   - Normal behavior - launches the app or opens folder
   - No reordering happens
   - Prevents accidental reordering

### Technical Implementation:

**Long-Press Detection:**
- Uses `LongPressGesture(minimumDuration: 0.5)`
- Activates reorder mode only after threshold
- Provides haptic feedback via `NSHapticFeedbackManager`

**Drag Gesture:**
- `DragGesture(minimumDistance:)` adjusts based on mode
  - Reorder mode: 10 points (sensitive)
  - Normal mode: 100 points (prevents accidental activation)
- Tracks drag offset and applies it visually
- Calculates new position based on grid layout (4 columns)

**Position Calculation:**
- Divides drag distance by grid cell size (~100 points)
- Calculates horizontal and vertical moves
- Converts to linear index in the grid
- Handles same-page and cross-page reordering

**State Management:**
- `isLongPressing`: Indicates if long-press is active
- `isDragging`: Tracks if icon is being dragged
- `draggedOffset`: Visual offset for drag feedback
- All reset on drop

**Persistence:**
- Flattens all pages into a single array of bundle IDs
- Saves to UserDefaults with key `"DockyPad_CustomAppOrder"`
- Loads on app launch
- Sorts apps according to saved order

## Benefits

✅ **Intuitive**: Long-press is familiar from iOS  
✅ **Accidental Protection**: Quick drags won't trigger reordering  
✅ **Visual Feedback**: Scaling, opacity, and offset show what's happening  
✅ **Persistent**: Custom order saved automatically  
✅ **Smooth**: Animations and haptic feedback for polish  
✅ **Flexible**: Works with apps and folders  

## Notes

- Reordering only works within the same page currently
- Custom order takes precedence over alphabetical sorting
- Order is saved per-device (not synced)
- Apps not in custom order appear after custom-ordered apps
