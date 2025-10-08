import SwiftUI
import AppKit

struct LaunchpadView: View {
    @EnvironmentObject var appVisibilitySettings: AppVisibilitySettings
    @EnvironmentObject var appOrderManager: AppOrderManager
    @State private var backgroundImage: NSImage?
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0
    
    @State private var appIconsPages: [[AppInfo]] = []
    @State private var searchText = ""
    @State private var filteredApps: [AppInfo] = []
    @State private var isSearching = false
    
    // Reordering states
    @State private var draggedItem: LaunchpadItem?
    @State private var isReorderMode = false
    
    struct AppInfo: Identifiable {
        let id = UUID()
        let name: String
        let bundleIdentifier: String
        let icon: NSImage?
        let systemIcon: String?
    }
    
    // New folder/item types
    struct FolderInfo: Identifiable {
        let id = UUID()
        var name: String
        var items: [AppInfo]
    }
    
    enum LaunchpadItem: Identifiable {
        case app(AppInfo)
        case folder(FolderInfo)
        
        var id: UUID {
            switch self {
            case .app(let app): return app.id
            case .folder(let folder): return folder.id
            }
        }
        
        var displayName: String {
            switch self {
            case .app(let app): return app.name
            case .folder(let folder): return folder.name
            }
        }
    }
    
    @State private var itemPages: [[LaunchpadItem]] = []
    @State private var openedFolder: FolderInfo?
    @State private var openedFolderSourceRect: CGRect?
    @State private var folderIconFrames: [UUID: CGRect] = [:]
    
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 20), count: 4)
    private let rows = Array(repeating: GridItem(.flexible(), spacing: 30), count: 3)
    
    var body: some View {
        ZStack {
            // Background with blurred desktop
            if let backgroundImage = backgroundImage {
                Image(nsImage: backgroundImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .ignoresSafeArea()
            } else {
                Color.black.opacity(0.8)
                    .ignoresSafeArea()
            }
            
            // Overlay to ensure visibility
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Search bar
                if isSearching {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.white.opacity(0.7))
                        
                        TextField("Search apps...", text: $searchText)
                            .textFieldStyle(PlainTextFieldStyle())
                            .foregroundColor(.white)
                            .font(.system(size: 18))
                            .onSubmit {
                                if !filteredApps.isEmpty {
                                    launchFirstApp()
                                }
                            }
                            .onChange(of: searchText) { newValue in
                                filterApps()
                            }
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                                isSearching = false
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white.opacity(0.7))
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 40)
                    .padding(.vertical, 20)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.black.opacity(0.3))
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.ultraThinMaterial)
                            )
                    )
                    .padding(.horizontal, 60)
                    .padding(.top, 40)
                }
                
                // Main content area with horizontal scrolling
                GeometryReader { geometry in
                    if isSearching && !searchText.isEmpty {
                        // Search results view
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 30) {
                                ForEach(Array(filteredApps.enumerated()), id: \.offset) { index, app in
                                    AppIconView(
                                        appInfo: app
                                    )
                                    .scaleEffect(1.0)
                                    .animation(.easeInOut(duration: 0.3).delay(Double(index) * 0.05), value: backgroundImage != nil)
                                }
                            }
                            .padding(.horizontal, 60)
                            .padding(.vertical, 50)
                        }
                        .frame(width: geometry.size.width)
                    } else {
                        // Normal grid view
                        HStack(spacing: 0) {
                            ForEach(0..<itemPages.count, id: \.self) { pageIndex in
                                ScrollView {
                                    LazyVGrid(columns: columns, spacing: 30) {
                                        ForEach(Array(itemPages[pageIndex].enumerated()), id: \.offset) { index, item in
                                            ReorderableItemView(
                                                item: item,
                                                pageIndex: pageIndex,
                                                itemIndex: index,
                                                onReorder: { fromPage, fromIndex, toPage, toIndex in
                                                    reorderItem(fromPage: fromPage, fromIndex: fromIndex, toPage: toPage, toIndex: toIndex)
                                                },
                                                onDropOnApp: { targetAppId, draggedId in
                                                    createFolderOrAdd(toAppId: targetAppId, draggedItemId: draggedId)
                                                },
                                                onDropOnFolder: { folderId, draggedId in
                                                    moveItemToFolder(folderId: folderId, draggedItemId: draggedId)
                                                },
                                                onOpenFolder: { folder in
                                                    openedFolder = folder
                                                    openedFolderSourceRect = folderIconFrames[folder.id]
                                                },
                                                onMeasure: { id, rect in
                                                    folderIconFrames[id] = rect
                                                }
                                            )
                                            .scaleEffect(1.0)
                                            .animation(.easeInOut(duration: 0.3).delay(Double(index) * 0.05), value: backgroundImage != nil)
                                        }
                                    }
                                    .padding(.horizontal, 60)
                                    .padding(.vertical, 50)
                                }
                                .frame(width: geometry.size.width)
                            }
                        }
                        .offset(x: -CGFloat(currentPage) * geometry.size.width + dragOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    print("Drag changed: \(value.translation.width)")
                                    dragOffset = value.translation.width
                                }
                                .onEnded { value in
                                    print("Drag ended: \(value.translation.width), velocity: \(value.predictedEndTranslation.width - value.translation.width)")
                                    let threshold: CGFloat = 50
                                    let velocity = value.predictedEndTranslation.width - value.translation.width
                                    
                                    withAnimation(.easeOut(duration: 0.3)) {
                                        if abs(velocity) > 500 || abs(value.translation.width) > threshold {
                                            if value.translation.width > 0 && currentPage > 0 {
                                                print("Moving to previous page")
                                                currentPage -= 1
                                            } else if value.translation.width < 0 && currentPage < itemPages.count - 1 {
                                                print("Moving to next page")
                                                currentPage += 1
                                            }
                                        }
                                        dragOffset = 0
                                    }
                                }
                        )
                        .gesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    print("Magnification changed: \(value)")
                                    // Handle trackpad pinch gestures for page switching
                                    if value > 1.1 && currentPage > 0 {
                                        withAnimation(.easeOut(duration: 0.3)) {
                                            currentPage -= 1
                                        }
                                    } else if value < 0.9 && currentPage < itemPages.count - 1 {
                                        withAnimation(.easeOut(duration: 0.3)) {
                                            currentPage += 1
                                        }
                                    }
                                }
                        )
                        .background(
                            ScrollWheelHandler { deltaX, deltaY in
                                print("Scroll wheel: deltaX=\(deltaX), deltaY=\(deltaY)")
                                
                                // Use horizontal scroll (deltaX) for page navigation
                                if abs(deltaX) > abs(deltaY) {
                                    // Horizontal scrolling
                                    if deltaX > 0 && currentPage > 0 {
                                        withAnimation(.easeOut(duration: 0.3)) {
                                            currentPage -= 1
                                        }
                                    } else if deltaX < 0 && currentPage < itemPages.count - 1 {
                                        withAnimation(.easeOut(duration: 0.3)) {
                                            currentPage += 1
                                        }
                                    }
                                } else {
                                    // Vertical scrolling (fallback)
                                    if deltaY > 0 && currentPage > 0 {
                                        withAnimation(.easeOut(duration: 0.3)) {
                                            currentPage -= 1
                                        }
                                    } else if deltaY < 0 && currentPage < itemPages.count - 1 {
                                        withAnimation(.easeOut(duration: 0.3)) {
                                            currentPage += 1
                                        }
                                    }
                                }
                            }
                        )
                        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("NavigatePage"))) { notification in
                            if let direction = notification.userInfo?["direction"] as? Int {
                                withAnimation(.easeOut(duration: 0.3)) {
                                    if direction < 0 && currentPage > 0 {
                                        currentPage -= 1
                                    } else if direction > 0 && currentPage < itemPages.count - 1 {
                                        currentPage += 1
                                    }
                                }
                            }
                        }
                    }
                }

                // Page indicators at the bottom
                HStack(spacing: 8) {
                    ForEach(0..<itemPages.count, id: \.self) { index in
                        Circle()
                            .fill(index == currentPage ? Color.white : Color.white.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .scaleEffect(index == currentPage ? 1.2 : 1.0)
                            .animation(.easeInOut(duration: 0.2), value: currentPage)
                    }
                }
                .padding(.bottom, 40)
            }
            
            // Folder overlay (animated from source rect)
            if let folder = openedFolder, let source = openedFolderSourceRect {
                AnimatedFolderOverlay(
                    folder: folder,
                    sourceRect: source,
                    onClose: { openedFolder = nil; openedFolderSourceRect = nil },
                    onLaunch: { app in
                        guard !app.bundleIdentifier.isEmpty else { return }
                        let task = Process()
                        task.launchPath = "/usr/bin/open"
                        task.arguments = ["-b", app.bundleIdentifier]
                        do { try task.run() } catch {}
                        NotificationCenter.default.post(
                            name: NSNotification.Name("CloseLaunchpad"),
                            object: nil
                        )
                    }
                )
                .zIndex(1)
            }
        }
        .coordinateSpace(name: "launchpadSpace")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onTapGesture {
            // Close launchpad when clicking on empty space
            NotificationCenter.default.post(
                name: NSNotification.Name("CloseLaunchpad"),
                object: nil
            )
        }
        .onAppear {
            loadApplications()
        }
        .onKeyPress { keyPress in
            handleKeyPress(keyPress)
        }
    }
    
    func setBackgroundImage(_ image: NSImage) {
        print("Setting background image, size: \(image.size)")
        self.backgroundImage = image
    }
    
    private func loadApplications() {
        print("Loading applications...")
        
        // Get applications from /Applications directory
        let applicationsPath = "/Applications"
        let fileManager = FileManager.default
        
        do {
            let appURLs = try fileManager.contentsOfDirectory(at: URL(fileURLWithPath: applicationsPath), 
                                                            includingPropertiesForKeys: [.isApplicationKey], 
                                                            options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants])
            
            var apps: [AppInfo] = []
            
            for appURL in appURLs {
                if appURL.pathExtension == "app" {
                    let bundle = Bundle(url: appURL)
                    let displayName = bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? 
                                    bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String ?? 
                                    appURL.deletingPathExtension().lastPathComponent
                    
                    let bundleIdentifier = bundle?.bundleIdentifier ?? ""
                    
                    // Best method: Use NSWorkspace to get the app icon
                    // This automatically finds and loads the correct icon from the app bundle
                    let appIcon = NSWorkspace.shared.icon(forFile: appURL.path)
                    
                    let appInfo = AppInfo(
                        name: displayName,
                        bundleIdentifier: bundleIdentifier,
                        icon: appIcon,
                        systemIcon: nil
                    )
                    
                    apps.append(appInfo)
                }
            }
            
            // Sort apps alphabetically
            apps.sort { $0.name < $1.name }
            
            // Filter apps based on visibility settings
            apps = apps.filter { app in
                appVisibilitySettings.isAppVisible(bundleIdentifier: app.bundleIdentifier)
            }
            
            // Split into pages (28 apps per page)
            let appsPerPage = 28
            var pages: [[AppInfo]] = []
            
            for i in stride(from: 0, to: apps.count, by: appsPerPage) {
                let endIndex = min(i + appsPerPage, apps.count)
                let page = Array(apps[i..<endIndex])
                pages.append(page)
            }
            
            // If no apps found, create empty pages
            if pages.isEmpty {
                pages = [[]]
            }
            
            self.appIconsPages = pages
            // Initialize item pages from apps (no folders yet)
            self.itemPages = pages.map { $0.map { LaunchpadItem.app($0) } }
            print("Loaded \(apps.count) applications in \(pages.count) pages")
            
        } catch {
            print("Error loading applications: \(error)")
            // Fallback to empty pages
            self.appIconsPages = [[]]
            self.itemPages = [[]]
        }
    }
    
    private func getSystemIconForApp(_ appName: String) -> String? {
        let iconMap: [String: String] = [
            "Safari": "safari",
            "Mail": "mail",
            "Messages": "message",
            "Calendar": "calendar",
            "Photos": "photo",
            "Music": "music.note",
            "TV": "tv",
            "App Store": "appstore",
            "System Preferences": "gear",
            "System Settings": "gear",
            "Finder": "folder",
            "Books": "book",
            "Maps": "map",
            "Camera": "camera",
            "FaceTime": "video",
            "Game Center": "gamecontroller",
            "Keynote": "keyboard",
            "Pages": "doc.text",
            "Numbers": "tablecells",
            "Photo Booth": "camera.macro",
            "Shortcuts": "brain.head.profile",
            "Siri": "brain",
            "Voice Memos": "waveform",
            "Notes": "note.text",
            "Reminders": "list.bullet",
            "Clock": "clock",
            "Weather": "cloud.sun",
            "Find My": "location",
            "Contacts": "person.crop.circle",
            "TextEdit": "doc.text",
            "Preview": "eye",
            "Calculator": "plus.forwardslash.minus",
            "Chess": "gamecontroller",
            "Dictionary": "book.closed",
            "Font Book": "textformat",
            "Grapher": "function",
            "Image Capture": "camera",
            "QuickTime Player": "play.rectangle",
            "Stickies": "note",
            "System Information": "info.circle",
            "Time Machine": "clock.arrow.circlepath",
            "Utilities": "wrench.and.screwdriver",
            "Activity Monitor": "chart.bar",
            "AirPort Utility": "wifi",
            "Audio MIDI Setup": "music.note",
            "Bluetooth File Exchange": "bluetooth",
            "Boot Camp Assistant": "externaldrive",
            "ColorSync Utility": "paintpalette",
            "Console": "terminal",
            "Digital Color Meter": "eyedropper",
            "Disk Utility": "externaldrive",
            "Grab": "camera",
            "Keychain Access": "key",
            "Migration Assistant": "arrow.triangle.2.circlepath",
            "Network Utility": "network",
            "Script Editor": "script",
            "VoiceOver Utility": "speaker.wave.2"
        ]
        
        return iconMap[appName] ?? "app"
    }
    
    private func handleKeyPress(_ keyPress: KeyPress) -> KeyPress.Result {
        // Handle ESC to close search or folder overlay
        if keyPress.key == .escape {
            if openedFolder != nil {
                openedFolder = nil
                openedFolderSourceRect = nil
                return .handled
            }
            if isSearching {
                searchText = ""
                isSearching = false
                return .handled
            } else {
                // Close launchpad
                NotificationCenter.default.post(
                    name: NSNotification.Name("CloseLaunchpad"),
                    object: nil
                )
                return .handled
            }
        }
        
        // Handle Enter to launch first app
        if keyPress.key == .return {
            if isSearching && !filteredApps.isEmpty {
                launchFirstApp()
                return .handled
            }
        }
        
        // Disable typing search when folder is open
        if openedFolder != nil {
            return .ignored
        }
        
        // Handle typing to start search
        if !isSearching && keyPress.characters.count == 1 {
            // Start search mode
            isSearching = true
            searchText = keyPress.characters
            filterApps()
            return .handled
        }
        
        // Handle typing while searching
        if isSearching {
            if keyPress.characters.count == 1 {
                searchText += keyPress.characters
                filterApps()
                return .handled
            } else if keyPress.key == .delete {
                if !searchText.isEmpty {
                    searchText.removeLast()
                    filterApps()
                } else {
                    isSearching = false
                }
                return .handled
            }
        }
        
        return .ignored
    }
    
    private func filterApps() {
        if searchText.isEmpty {
            filteredApps = []
            return
        }
        
        // Get all apps from all pages, including inside folders
        let allApps: [AppInfo] = itemPages.flatMap { page in
            page.flatMap { item in
                switch item {
                case .app(let app):
                    return [app]
                case .folder(let folder):
                    return folder.items
                }
            }
        }
        
        // Filter apps by name (case insensitive) and visibility settings
        filteredApps = allApps.filter { app in
            app.name.lowercased().contains(searchText.lowercased()) &&
            appVisibilitySettings.isAppVisible(bundleIdentifier: app.bundleIdentifier)
        }
        
        // Sort by relevance (exact matches first, then partial matches)
        filteredApps.sort { app1, app2 in
            let name1 = app1.name.lowercased()
            let name2 = app2.name.lowercased()
            let search = searchText.lowercased()
            
            // Exact match first
            if name1 == search && name2 != search {
                return true
            } else if name2 == search && name1 != search {
                return false
            }
            
            // Then starts with
            if name1.hasPrefix(search) && !name2.hasPrefix(search) {
                return true
            } else if name2.hasPrefix(search) && !name1.hasPrefix(search) {
                return false
            }
            
            // Then alphabetical
            return name1 < name2
        }
        
        print("Filtered \(filteredApps.count) apps for search: '\(searchText)'")
    }
    
    private func launchFirstApp() {
        guard !filteredApps.isEmpty else { return }
        
        let firstApp = filteredApps[0]
        print("Launching first filtered app: \(firstApp.name)")
        
        // Launch the app
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = ["-b", firstApp.bundleIdentifier]
        
        do {
            try task.run()
            print("Launched app with bundle ID: \(firstApp.bundleIdentifier)")
        } catch {
            print("Failed to launch app: \(error)")
        }
        
        // Close launchpad
        NotificationCenter.default.post(
            name: NSNotification.Name("CloseLaunchpad"),
            object: nil
        )
    }
    
    // MARK: - Drag & Drop helpers
    private func findItemLocation(by id: UUID) -> (pageIndex: Int, itemIndex: Int)? {
        for (pIndex, page) in itemPages.enumerated() {
            if let iIndex = page.firstIndex(where: { $0.id == id }) {
                return (pIndex, iIndex)
            }
        }
        return nil
    }
    
    private func createFolderOrAdd(toAppId targetAppId: UUID, draggedItemId: UUID) {
        guard let sourceLoc = findItemLocation(by: draggedItemId) else { return }
        guard let targetLoc = findItemLocation(by: targetAppId) else { return }
        
        var pages = itemPages
        let draggedItem = pages[sourceLoc.pageIndex][sourceLoc.itemIndex]
        let targetItem = pages[targetLoc.pageIndex][targetLoc.itemIndex]
        
        // Prevent dropping onto itself
        guard draggedItem.id != targetItem.id else { return }
        
        // Remove dragged item from its location first
        pages[sourceLoc.pageIndex].remove(at: sourceLoc.itemIndex)
        
        switch targetItem {
        case .app(let targetApp):
            // Create a new folder with target app and dragged item (if dragged item is app)
            var folderItems: [AppInfo] = [targetApp]
            if case .app(let draggedApp) = draggedItem {
                folderItems.append(draggedApp)
            } else if case .folder(let draggedFolder) = draggedItem {
                folderItems.append(contentsOf: draggedFolder.items)
            }
            let newFolder = FolderInfo(name: "Folder", items: folderItems)
            pages[targetLoc.pageIndex][targetLoc.itemIndex] = .folder(newFolder)
        case .folder(var folder):
            // Add into existing folder
            if case .app(let draggedApp) = draggedItem {
                folder.items.append(draggedApp)
            } else if case .folder(let draggedFolder) = draggedItem {
                folder.items.append(contentsOf: draggedFolder.items)
            }
            pages[targetLoc.pageIndex][targetLoc.itemIndex] = .folder(folder)
        }
        
        itemPages = pages
    }
    
    private func reorderItem(fromPage: Int, fromIndex: Int, toPage: Int, toIndex: Int) {
        guard fromPage < itemPages.count && toPage < itemPages.count else { return }
        guard fromIndex < itemPages[fromPage].count && toIndex <= itemPages[toPage].count else { return }
        
        var pages = itemPages
        
        // Remove item from source
        let item = pages[fromPage].remove(at: fromIndex)
        
        // Insert at destination
        if fromPage == toPage {
            // Same page - adjust index if needed
            let adjustedToIndex = fromIndex < toIndex ? toIndex - 1 : toIndex
            pages[toPage].insert(item, at: adjustedToIndex)
        } else {
            // Different pages
            pages[toPage].insert(item, at: min(toIndex, pages[toPage].count))
        }
        
        itemPages = pages
        saveCustomOrder()
    }
    
    private func saveCustomOrder() {
        // Flatten all items and save their bundle identifiers in order
        let allBundleIds = itemPages.flatMap { page in
            page.compactMap { item -> String? in
                if case .app(let app) = item {
                    return app.bundleIdentifier
                }
                return nil
            }
        }
        appOrderManager.setOrder(allBundleIds)
    }
    
    private func moveItemToFolder(folderId: UUID, draggedItemId: UUID) {
        guard let sourceLoc = findItemLocation(by: draggedItemId) else { return }
        guard let targetLoc = findItemLocation(by: folderId) else { return }
        
        var pages = itemPages
        let draggedItem = pages[sourceLoc.pageIndex][sourceLoc.itemIndex]
        
        // Remove dragged
        pages[sourceLoc.pageIndex].remove(at: sourceLoc.itemIndex)
        
        // Insert into folder
        if case .folder(var folder) = pages[targetLoc.pageIndex][targetLoc.itemIndex] {
            if case .app(let draggedApp) = draggedItem {
                folder.items.append(draggedApp)
            } else if case .folder(let draggedFolder) = draggedItem {
                folder.items.append(contentsOf: draggedFolder.items)
            }
            pages[targetLoc.pageIndex][targetLoc.itemIndex] = .folder(folder)
        }
        
        itemPages = pages
    }
}

struct AppIconView: View {
    let appInfo: LaunchpadView.AppInfo
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 8) {
            Group {
                if let appIcon = appInfo.icon {
                    Image(nsImage: appIcon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else if let systemIcon = appInfo.systemIcon {
                    Image(systemName: systemIcon)
                        .font(.system(size: 60))
                        .foregroundColor(.white)
                } else {
                    Image(systemName: "app")
                        .font(.system(size: 60))
                        .foregroundColor(.white)
                }
            }
            .frame(width: 80, height: 80)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.2))
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.ultraThinMaterial)
                    )
            )
            .scaleEffect(isHovered ? 1.1 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isHovered)
            
            Text(appInfo.name)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            // Handle app launch
            print("Launching \(appInfo.name)")
            launchApplication(appInfo.bundleIdentifier)
            // Close launchpad after launching app
            NotificationCenter.default.post(
                name: NSNotification.Name("CloseLaunchpad"),
                object: nil
            )
        }
    }
    
    private func launchApplication(_ bundleIdentifier: String) {
        guard !bundleIdentifier.isEmpty else { return }
        
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = ["-b", bundleIdentifier]
        
        do {
            try task.run()
            print("Launched app with bundle ID: \(bundleIdentifier)")
        } catch {
            print("Failed to launch app: \(error)")
        }
    }
}

// New composite item view with drag/drop and frame reporting
struct ItemView: View {
    let item: LaunchpadView.LaunchpadItem
    let onDropOnApp: (_ targetAppId: UUID, _ draggedId: UUID) -> Void
    let onDropOnFolder: (_ folderId: UUID, _ draggedId: UUID) -> Void
    let onOpenFolder: (_ folder: LaunchpadView.FolderInfo) -> Void
    let onMeasure: (_ id: UUID, _ rect: CGRect) -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        switch item {
        case .app(let app):
            AppIconView(appInfo: app)
                .background(FrameReader { rect in onMeasure(app.id, rect) })
                .onDrag { NSItemProvider(object: NSString(string: app.id.uuidString)) }
                .onDrop(of: ["public.text"], isTargeted: nil) { providers in
                    readDraggedId(from: providers) { draggedId in
                        onDropOnApp(app.id, draggedId)
                    }
                }
        case .folder(let folder):
            FolderView(folder: folder)
                .background(FrameReader { rect in onMeasure(folder.id, rect) })
                .onTapGesture { onOpenFolder(folder) }
                .onDrag { NSItemProvider(object: NSString(string: folder.id.uuidString)) }
                .onDrop(of: ["public.text"], isTargeted: nil) { providers in
                    readDraggedId(from: providers) { draggedId in
                        onDropOnFolder(folder.id, draggedId)
                    }
                }
        }
    }
    
    private func readDraggedId(from providers: [NSItemProvider], handle: @escaping (UUID) -> Void) -> Bool {
        guard let provider = providers.first(where: { $0.canLoadObject(ofClass: NSString.self) }) else { return false }
        provider.loadObject(ofClass: NSString.self) { object, _ in
            if let nsString = object as? NSString,
               let id = UUID(uuidString: nsString as String) {
                DispatchQueue.main.async {
                    handle(id)
                }
            }
        }
        return true
    }
}

// Reorderable item view with long-press support
struct ReorderableItemView: View {
    let item: LaunchpadView.LaunchpadItem
    let pageIndex: Int
    let itemIndex: Int
    let onReorder: (_ fromPage: Int, _ fromIndex: Int, _ toPage: Int, _ toIndex: Int) -> Void
    let onDropOnApp: (_ targetAppId: UUID, _ draggedId: UUID) -> Void
    let onDropOnFolder: (_ folderId: UUID, _ draggedId: UUID) -> Void
    let onOpenFolder: (_ folder: LaunchpadView.FolderInfo) -> Void
    let onMeasure: (_ id: UUID, _ rect: CGRect) -> Void
    
    @State private var isLongPressing = false
    @State private var isDragging = false
    @State private var draggedOffset: CGSize = .zero
    @GestureState private var isDetectingLongPress = false
    
    var body: some View {
        ZStack {
            // The actual icon content
            switch item {
            case .app(let app):
                AppIconView(appInfo: app)
                    .background(FrameReader { rect in onMeasure(app.id, rect) })
                    .scaleEffect(isLongPressing ? 1.05 : 1.0)
                    .animation(.easeInOut(duration: 0.15), value: isLongPressing)
            case .folder(let folder):
                FolderView(folder: folder)
                    .background(FrameReader { rect in onMeasure(folder.id, rect) })
                    .scaleEffect(isLongPressing ? 1.05 : 1.0)
                    .animation(.easeInOut(duration: 0.15), value: isLongPressing)
                    .onTapGesture {
                        if !isLongPressing {
                            onOpenFolder(folder)
                        }
                    }
            }
        }
        .gesture(
            // Only active when long-press is detected
            isLongPressing ? 
            AnyGesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { value in
                        isDragging = true
                        draggedOffset = value.translation
                    }
                    .onEnded { value in
                        if isDragging {
                            // Calculate drop position based on drag distance
                            let horizontalMove = Int(round(value.translation.width / 100))
                            let verticalMove = Int(round(value.translation.height / 100))
                            
                            // Calculate new index (4 columns per row)
                            let columnsPerRow = 4
                            let newIndex = itemIndex + horizontalMove + (verticalMove * columnsPerRow)
                            
                            if newIndex >= 0 && newIndex != itemIndex {
                                onReorder(pageIndex, itemIndex, pageIndex, newIndex)
                            }
                        }
                        
                        // Reset states
                        isLongPressing = false
                        isDragging = false
                        draggedOffset = .zero
                    }
            ) : nil
        )
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.5)
                .updating($isDetectingLongPress) { currentState, gestureState, transaction in
                    gestureState = currentState
                }
                .onEnded { _ in
                    isLongPressing = true
                    // Haptic feedback
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
                }
        )
        .offset(isDragging ? draggedOffset : .zero)
        .zIndex(isDragging ? 1 : 0)
        .opacity(isDragging ? 0.8 : 1.0)
    }
}

struct FolderView: View {
    var folder: LaunchpadView.FolderInfo
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.2))
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.ultraThinMaterial)
                    )
                    .frame(width: 80, height: 80)
                // Simple grid preview of up to 4 app icons
                let previews = Array(folder.items.prefix(4))
                VStack(spacing: 2) {
                    HStack(spacing: 2) {
                        icon(for: previews.indices.contains(0) ? previews[0] : nil)
                        icon(for: previews.indices.contains(1) ? previews[1] : nil)
                    }
                    HStack(spacing: 2) {
                        icon(for: previews.indices.contains(2) ? previews[2] : nil)
                        icon(for: previews.indices.contains(3) ? previews[3] : nil)
                    }
                }
                .frame(width: 70, height: 70)
            }
            .scaleEffect(isHovered ? 1.05 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isHovered)
            
            Text(folder.name)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
        }
        .onHover { hovering in
            isHovered = hovering
        }
    }
    
    @ViewBuilder
    private func icon(for app: LaunchpadView.AppInfo?) -> some View {
        Group {
            if let app = app {
                if let img = app.icon {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else if let sys = app.systemIcon {
                    Image(systemName: sys)
                        .resizable()
                        .scaledToFit()
                        .foregroundColor(.white)
                } else {
                    Image(systemName: "app")
                        .resizable()
                        .scaledToFit()
                        .foregroundColor(.white)
                }
            } else {
                Color.clear
            }
        }
        .frame(width: 32, height: 32)
        .background(Color.black.opacity(0.2))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct FolderOverlayView: View {
    let folder: LaunchpadView.FolderInfo
    let onClose: () -> Void
    let onLaunch: (_ app: LaunchpadView.AppInfo) -> Void
    
    private let grid = Array(repeating: GridItem(.flexible(), spacing: 16), count: 5)
    
    var body: some View {
        ZStack {
            // dim background (captures taps to close)
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture { onClose() }
            
            VStack(spacing: 12) {
                HStack {
                    Text(folder.name)
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                
                ScrollView {
                    LazyVGrid(columns: grid, spacing: 16) {
                        ForEach(folder.items) { app in
                            Button(action: { onLaunch(app) }) {
                                VStack(spacing: 6) {
                                    Group {
                                        if let icon = app.icon {
                                            Image(nsImage: icon)
                                                .resizable()
                                                .aspectRatio(contentMode: .fit)
                                        } else if let sys = app.systemIcon {
                                            Image(systemName: sys)
                                                .font(.system(size: 44))
                                                .foregroundColor(.white)
                                        } else {
                                            Image(systemName: "app")
                                                .font(.system(size: 44))
                                                .foregroundColor(.white)
                                        }
                                    }
                                    .frame(width: 56, height: 56)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.white.opacity(0.15))
                                            .background(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(.ultraThinMaterial)
                                            )
                                    )
                                    
                                    Text(app.name)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(.white)
                                        .multilineTextAlignment(.center)
                                        .lineLimit(2)
                                        .frame(maxWidth: 80)
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(16)
                }
            }
            .frame(maxWidth: 560)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.black.opacity(0.35))
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(.ultraThinMaterial)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 40)
        }
    }
}

// Animated overlay that zooms from source rect to center
struct AnimatedFolderOverlay: View {
    let folder: LaunchpadView.FolderInfo
    let sourceRect: CGRect
    let onClose: () -> Void
    let onLaunch: (_ app: LaunchpadView.AppInfo) -> Void
    
    @State private var isExpanded = false
    
    private let targetSize = CGSize(width: 560, height: 420)
    
    var body: some View {
        GeometryReader { proxy in
            let containerSize = proxy.size
            let targetCenter = CGPoint(x: containerSize.width / 2, y: containerSize.height / 2)
            let startCenter = CGPoint(x: sourceRect.midX, y: sourceRect.midY)
            let startScaleX = max(sourceRect.width, 1) / targetSize.width
            let startScaleY = max(sourceRect.height, 1) / targetSize.height
            let startScale = min(startScaleX, startScaleY)
            
            ZStack {
                // dim layer
                Color.black.opacity(isExpanded ? 0.5 : 0.0)
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 0.2), value: isExpanded)
                    .onTapGesture { closeAnimated() }
                
                // Panel content
                VStack(spacing: 12) {
                    HStack {
                        Text(folder.name)
                            .font(.headline)
                            .foregroundColor(.white)
                        Spacer()
                        Button(action: { closeAnimated() }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    
                    ScrollView {
                        let grid = Array(repeating: GridItem(.flexible(), spacing: 16), count: 5)
                        LazyVGrid(columns: grid, spacing: 16) {
                            ForEach(folder.items) { app in
                                Button(action: { onLaunch(app) }) {
                                    VStack(spacing: 6) {
                                         Group {
                                            if let icon = app.icon {
                                                Image(nsImage: icon)
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fit)
                                            } else if let sys = app.systemIcon {
                                                Image(systemName: sys)
                                                    .font(.system(size: 44))
                                                    .foregroundColor(.white)
                                            } else {
                                                Image(systemName: "app")
                                                    .font(.system(size: 44))
                                                    .foregroundColor(.white)
                                            }
                                        }
                                        .frame(width: 56, height: 56)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(Color.white.opacity(0.15))
                                                .background(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .fill(.ultraThinMaterial)
                                                )
                                        )
                                        
                                        Text(app.name)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(.white)
                                            .multilineTextAlignment(.center)
                                            .lineLimit(2)
                                            .frame(maxWidth: 80)
                                    }
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(16)
                    }
                }
                .frame(width: targetSize.width, height: targetSize.height)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color.black.opacity(0.35))
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(.ultraThinMaterial)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
                // Animate position and scale
                .scaleEffect(isExpanded ? 1.0 : startScale)
                .position(isExpanded ? targetCenter : startCenter)
                .animation(.spring(response: 0.32, dampingFraction: 0.86, blendDuration: 0.2), value: isExpanded)
                .onAppear {
                    // Start zoom-in after appear
                    DispatchQueue.main.async {
                        isExpanded = true
                    }
                }
            }
        }
    }
    
    private func closeAnimated() {
        isExpanded = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            onClose()
        }
    }
}

// Utility to read a view's frame in the named coordinate space
struct FrameReader: View {
    var onChange: (CGRect) -> Void
    
    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .preference(key: RectPreferenceKey.self, value: proxy.frame(in: .named("launchpadSpace")))
        }
        .onPreferenceChange(RectPreferenceKey.self) { rect in
            onChange(rect)
        }
    }
}

private struct RectPreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}

// MARK: - ScrollWheelHandler for capturing scroll wheel events in SwiftUI
import AppKit
struct ScrollWheelHandler: NSViewRepresentable {
    let onScroll: (CGFloat, CGFloat) -> Void
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = false
        view.postsFrameChangedNotifications = false
        view.addSubview(ScrollInterceptingView(onScroll: onScroll))
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {}
    
    private class ScrollInterceptingView: NSView {
        let onScroll: (CGFloat, CGFloat) -> Void
        init(onScroll: @escaping (CGFloat, CGFloat) -> Void) {
            self.onScroll = onScroll
            super.init(frame: .zero)
            self.postsFrameChangedNotifications = false
        }
        required init?(coder: NSCoder) { fatalError() }
        override func scrollWheel(with event: NSEvent) {
            onScroll(event.scrollingDeltaX, event.scrollingDeltaY)
        }
        override func hitTest(_ point: NSPoint) -> NSView? { nil } // pass-through for clicks
        func acceptsFirstResponder() -> Bool { false }
    }
}

#Preview {
    LaunchpadView()
        .environmentObject(AppVisibilitySettings())
        .environmentObject(AppOrderManager())
} 
