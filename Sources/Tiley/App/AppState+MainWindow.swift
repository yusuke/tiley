import AppKit
import Carbon

extension AppState {

    // MARK: - Hide / Quit

    func hideMainWindow() {
        hideAllMainWindows()
    }

    func quitApp() {
        // "Quit Tiley" lives inside the settings sheet; persist its draft
        // before the process goes away.
        commitPendingSettingsDraft()
        NSApp.terminate(nil)
    }

    func reopenMainWindowFromDock() {
        refreshAccessibilityState()
        guard accessibilityGranted else {
            showPermissionsOnly()
            return
        }

        // If the settings window is already open, just bring it back.
        if isEditingSettings {
            settingsWindowController?.show()
            return
        }

        // A reopen event can also arrive right after a menu bar icon click
        // (the click activates the app, and AppKit may then deliver
        // kAEReopenApplication). The grid is already on screen, anchored to
        // the menu bar icon; re-running the Dock-anchored open here would
        // move the window next to the Dock. Just bring it forward instead.
        if isShowingLayoutGrid, mainWindowControllers.values.contains(where: { $0.isVisible }) {
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        // The sidebar is about to be populated from the cache; mark the list
        // as non-authoritative until the deferred refresh lands so a shortcut
        // or preset click fired in the meantime waits for it.
        pendingWindowListRefreshActions.removeAll()
        isWindowListRefreshInFlight = true

        if showNearIcon, dockIconVisible {
            let mousePos = NSEvent.mouseLocation
            if let screen = NSScreen.screens.first(where: { $0.frame.contains(mousePos) }) {
                let sf = screen.frame
                let vf = screen.visibleFrame
                let dockOnBottom = vf.minY - sf.minY > 1
                let dockOnLeft = vf.minX - sf.minX > 1
                let dockOnRight = sf.maxX - vf.maxX > 1
                // Anchor to the Dock only when the pointer is actually over
                // the Dock area (e.g. not when relaunched from Finder or
                // Spotlight, or when the reopen came from a menu bar click).
                var anchor: (point: NSPoint, edge: BubbleArrowEdge)?
                if dockOnBottom, mousePos.y < vf.minY {
                    anchor = (NSPoint(x: mousePos.x, y: vf.minY), .bottom)
                } else if dockOnRight, mousePos.x > vf.maxX {
                    anchor = (NSPoint(x: vf.maxX, y: mousePos.y), .trailing)
                } else if dockOnLeft, mousePos.x < vf.minX {
                    anchor = (NSPoint(x: vf.minX, y: mousePos.y), .leading)
                }
                if let anchor {
                    triggerIconCenter = anchor.point
                    triggerIconEdge = anchor.edge
                    triggerIconDisplayID = screen.displayID
                }
            }
        }
        if !isShowingLayoutGrid {
            activeLayoutTarget = initialLayoutTarget()
            // Show the grid when a target is known, or when the last target
            // app is at least still running (its AX window resolves later).
            if activeLayoutTarget != nil {
                isShowingLayoutGrid = true
            } else if let lastTargetPID,
                      NSRunningApplication(processIdentifier: lastTargetPID)?.localizedName != nil {
                isShowingLayoutGrid = true
            }
        }
        openMainWindow()

        // Populate the sidebar window list — same pattern as toggleOverlay().
        if hasWindowListCache {
            // Realign the cache against the current CG z-order so the sidebar
            // renders the correct order immediately.  See `realignCacheWithLiveZOrder`.
            realignCacheWithLiveZOrder()
            availableWindowTargets = cachedWindowTargets
            spaceList = cachedSpaceList
            activeSpaceIDs = cachedActiveSpaceIDs
            windowTargetListVersion += 1
            windowSelectionVersion += 1
            if let current = activeLayoutTarget {
                activeTargetIndex = availableWindowTargets.firstIndex(where: {
                    $0.processIdentifier == current.processIdentifier
                    && $0.windowElement == current.windowElement
                }) ?? availableWindowTargets.firstIndex(where: {
                    $0.processIdentifier == current.processIdentifier
                    && $0.windowTitle == current.windowTitle
                }) ?? 0
            } else {
                activeTargetIndex = 0
            }
            selectedWindowIndices = [activeTargetIndex]
            selectionOrder = [activeTargetIndex]
            isLoadingWindowList = false
        } else {
            isLoadingWindowList = true
        }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            // snapToFreshTop: trust the authoritative z-order from CGWindowList
            // over any stale target Phase 1 may have picked via async APIs.
            //
            // Note: `refreshAvailableWindows` is asynchronous.  Clearing
            // `isLoadingWindowList` is handled by `applyRefreshedWindowList`
            // when the capture lands, so the spinner stays visible until
            // real data is populated.
            self.refreshAvailableWindows(snapToFreshTop: true)
            self.revalidateActiveTarget()
        }
        windowTargetListVersion += 1
        windowSelectionVersion += 1
    }

    @objc func quit() {
        quitApp()
    }

    // MARK: - Window Target Resolution

    func resolveWindowTarget() -> WindowTarget? {
        if let frontmostApp = NSWorkspace.shared.frontmostApplication,
           frontmostApp.processIdentifier == getpid(),
           lastTargetPID == nil {
            return nil
        }

        // Get all real standard windows. Prefer the list we already have —
        // `availableWindowTargets` (authoritative, or cache realigned against
        // the live CG z-order at open time) or the realigned cache — over a
        // fresh full AX sweep, which runs synchronously on the main thread
        // and can stall it 100 ms+ with many windows. The authoritative
        // background refresh reconciles the target moments later. Only fall
        // back to a synchronous capture when no list exists at all.
        // `availableWindowTargets` goes stale once the overlay closes, so
        // global hotkeys must not read it.
        var allTargets: [WindowTarget]
        var usesCache = false
        if isShowingLayoutGrid, !availableWindowTargets.isEmpty {
            allTargets = availableWindowTargets
        } else if hasWindowListCache, !cachedWindowTargets.isEmpty {
            realignCacheWithLiveZOrder()
            allTargets = cachedWindowTargets
            usesCache = true
        } else {
            allTargets = windowManager?.captureAllWindows().targets ?? []
        }

        // Validate the focused window exists in the real window list.
        // Finder's desktop is returned by AX but excluded from CGWindowList,
        // so it won't match here.
        let tolerance: CGFloat = 5
        func isListed(_ window: WindowTarget) -> Bool {
            allTargets.contains {
                $0.processIdentifier == window.processIdentifier
                && abs($0.frame.origin.x - window.frame.origin.x) < tolerance
                && abs($0.frame.origin.y - window.frame.origin.y) < tolerance
                && abs($0.frame.width - window.frame.width) < tolerance
                && abs($0.frame.height - window.frame.height) < tolerance
            }
        }

        let focused = windowManager?.captureFocusedWindow(preferredPID: lastTargetPID)
        if let focused, isListed(focused) {
            return focused
        }
        // The cache lacks windows opened since its last refresh. Recapture
        // before settling on a window other than the focused one.
        if usesCache {
            allTargets = windowManager?.captureAllWindows().targets ?? []
        }

        if let focused {
            if usesCache, isListed(focused) {
                return focused
            }
            // The focused window is not a real window (e.g. Finder's desktop).
            // Try to find a real window from the same app instead.
            if let sameApp = allTargets.first(where: { $0.processIdentifier == focused.processIdentifier }) {
                debugLog("resolveWindowTarget: focused window is desktop/non-standard, using real window from \(sameApp.appName)")
                return sameApp
            }
            debugLog("resolveWindowTarget: focused window (\(focused.appName)) is desktop/non-standard with no real windows")
        }

        // Frontmost app may have no windows (menu bar app, Finder with no windows, etc.).
        // Fall back to the topmost visible window on screen.
        if let fallback = allTargets.first {
            debugLog("resolveWindowTarget: falling back to topmost visible window: \(fallback.appName)")
            return fallback
        }

        hidePreviewOverlay()
        return nil
    }

    func initialLayoutTarget() -> WindowTarget? {
        guard accessibilityGranted else { return nil }
        let target: WindowTarget?
        if hasWindowListCache {
            // Prefer the AX system-wide focused application over both
            // `lastTargetPID` and `NSWorkspace.frontmostApplication`.  See
            // the equivalent block in `toggleOverlay` for the full rationale.
            let liveFrontmostPID: pid_t? = {
                if let pid = AccessibilityService.focusedApplicationPID(), pid != getpid() {
                    return pid
                }
                if let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
                   pid != getpid() {
                    return pid
                }
                return nil
            }()
            if let liveFrontmostPID {
                lastTargetPID = liveFrontmostPID
            }
            // Realign the cache against the current CG z-order (fast, ~1–5 ms)
            // so the sidebar renders the correct order immediately.
            realignCacheWithLiveZOrder()
            let preferredPID = liveFrontmostPID ?? lastTargetPID
            target = preferredPID.flatMap { pid in
                cachedWindowTargets.first { $0.processIdentifier == pid }
            } ?? cachedWindowTargets.first
        } else {
            target = resolveWindowTarget()
        }
        guard let target else {
            hidePreviewOverlay()
            return nil
        }
        ensureLayoutPreviewController(for: target)
        return target
    }

    // MARK: - Accessibility

    func refreshAccessibilityState() {
        let wasGranted = accessibilityGranted
        let granted = accessibilityService.checkAccess(prompt: false)
        // `@Observable` notifies on every set; this runs on every app
        // activation, so only write on an actual transition.
        if granted != wasGranted {
            accessibilityGranted = granted
        }
        // Install group observation lazily once accessibility is granted.
        // Doing this earlier creates a CGEventTap before the user has
        // approved Accessibility, which causes macOS to show a "key event
        // reception" (Input Monitoring) prompt on first launch even though
        // Tiley only taps mouse events.
        if accessibilityGranted, windowObservationService == nil {
            installGroupObservation()
        }
        // On the false→true transition, kick off a cache refresh so the
        // sidebar has real data ready by the time the user returns to Tiley.
        // (While accessibility was missing, scheduleWindowListCacheRefresh
        // was a no-op so the cache is empty.)
        if accessibilityGranted, !wasGranted {
            scheduleWindowListCacheRefresh()
        }
    }

    // MARK: - Target App Reactivation

    @discardableResult
    func reactivateLastTargetApp(clearingState: Bool) -> Bool {
        guard let lastTargetPID else { return false }
        let activated = NSRunningApplication(processIdentifier: lastTargetPID)?.activate() ?? false
        if clearingState {
            self.lastTargetPID = nil
        }
        return activated
    }

    func refocusLastTargetApp() {
        guard let lastTargetPID else { return }
        NSRunningApplication(processIdentifier: lastTargetPID)?.activate()
    }

    // MARK: - Overlay activation robustness

    /// Verifies that Tiley actually became the active app after the overlay
    /// was shown, retrying activation a couple of times if not.
    ///
    /// On macOS 14+ `NSApp.activate(ignoringOtherApps:)` behaves like the
    /// cooperative `activate()` and can be *denied* — typically when the user
    /// is interacting with another app, e.g. the hotkey is pressed right
    /// after clicking another window to dismiss the previous overlay. When
    /// that happens the overlay is on screen but Tiley is not active, so a
    /// later click elsewhere produces no deactivation and the overlay never
    /// hides (see `dismissOverlayOnOutsideClickIfInactive` for the fallback).
    func ensureOverlayActivation(attempt: Int = 0) {
        guard isShowingLayoutGrid, !isEditingSettings else { return }
        guard !isSwitchingActivationPolicy, !isRecreatingWindows else { return }
        if NSApp.isActive {
            if attempt > 0 { debugLog("overlay activation succeeded on retry \(attempt)") }
            return
        }
        let frontmost = NSWorkspace.shared.frontmostApplication?.localizedName ?? "?"
        debugLog("overlay shown but Tiley is not active (attempt \(attempt), frontmost=\(frontmost)) — re-activating")
        NSApp.activate(ignoringOtherApps: true)
        targetWindowController?.window?.makeKeyAndOrderFront(nil)
        guard attempt < 2 else {
            debugLog("overlay activation still denied after retries — outside clicks will hide via the event tap")
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.ensureOverlayActivation(attempt: attempt + 1)
        }
    }

    /// Mouse-down fallback (fed by the group click event tap): while the
    /// overlay is showing and Tiley is *not* the active app, a click outside
    /// every Tiley main window hides the overlay — the same outcome a click
    /// on another app produces through `handleAppDidResignActive` when
    /// Tiley is active. A click on a Tiley window is left alone (it will
    /// activate Tiley normally).
    func dismissOverlayOnOutsideClickIfInactive(cgLocation: CGPoint) {
        guard isShowingLayoutGrid, !isEditingSettings else { return }
        guard !NSApp.isActive else { return }
        guard !isSwitchingActivationPolicy, !isRecreatingWindows else { return }
        guard permissionsWindowController == nil, settingsWindowController == nil else { return }
        // CGEvent locations are top-left based on the primary screen.
        let primaryMaxY = NSScreen.screens.first?.frame.maxY ?? 0
        let point = CGPoint(x: cgLocation.x, y: primaryMaxY - cgLocation.y)
        let insideTiley = mainWindowControllers.values.contains { controller in
            guard controller.isVisible, let frame = controller.window?.frame else { return false }
            return frame.contains(point)
        }
        guard !insideTiley else { return }
        debugLog("outside click while overlay shown and Tiley inactive — hiding overlay")
        hidePreviewOverlay()
        hideMainWindow()
    }

    // MARK: - Main Window Lifecycle

    func handleMainWindowHidden(displayID: CGDirectDisplayID) {
        // During an activation-policy switch the window is temporarily hidden
        // by macOS. Don't reset UI state — the window will be restored shortly.
        guard !isSwitchingActivationPolicy else {
            debugLog("handleMainWindowHidden skipped: isSwitchingActivationPolicy")
            return
        }
        // During window controller recreation the old windows are dismissed.
        // Don't reset UI state — new windows are about to be shown.
        guard !isRecreatingWindows else {
            debugLog("handleMainWindowHidden skipped: isRecreatingWindows")
            return
        }
        // Settings editing hides main windows but needs activeLayoutTarget to
        // remain set so the grid preview overlay can be shown on hover.
        guard !isEditingSettings else { return }
        // If any Tiley window is still visible, don't reset state.
        let anyVisible = mainWindowControllers.values.contains { $0.isVisible }
        if anyVisible { return }
        debugLog("handleMainWindowHidden: overlay session ended (displayID=\(displayID))")
        // A layout application is parked on the pending window-list refresh
        // (its windows were hidden up front) — keep the target and selection
        // state intact until it runs.
        guard pendingWindowListRefreshActions.isEmpty else { return }
        removeModifierReleaseMonitor()
        releasePreviewOverlay()
        isShowingLayoutGrid = false
        activeLayoutTarget = nil
        clearResizabilityCache()
        clearWindowCyclingState()
        registerAllHotKeys()
        bubbleArrowEdge = nil
        bubbleArrowDisplayID = nil
        // Don't refocus while a programmatic move/raise sequence is in
        // flight: the fade can complete mid-sequence now that the main
        // thread stays free, and `lastTargetPID` may transiently hold one
        // of the apps the sequence itself activated (the workspace observer
        // updates it on every activation, including our own). The sequence's
        // tail re-activates the correct primary app itself.
        if !NSApp.isActive, !isApplyingGroupTransform, !isApplyingGroupRaise {
            refocusLastTargetApp()
        }
        // Pre-cache the window list for next overlay open.
        scheduleWindowListCacheRefresh()
        // Release the overlay's retained SwiftUI graph once it stays idle.
        scheduleMainWindowRelease()
    }

    func handleMainWindowEscape() -> Bool {
        if isEditingLayoutPresets {
            isEditingLayoutPresets = false
            return true
        }
        if isShowingLayoutGrid {
            cancelLayoutGrid()
            return true
        }
        return false
    }

    var targetWindowController: MainWindowController? {
        guard let id = targetScreenDisplayID else { return nil }
        return mainWindowControllers[id]
    }

    func windowControllerForScreen(frame screenFrame: CGRect) -> MainWindowController? {
        guard let screen = NSScreen.screens.first(where: { $0.frame == screenFrame }) else { return nil }
        return mainWindowControllers[screen.displayID]
    }

    func openMainWindow() {
        debugLog("openMainWindow start (isShowingLayoutGrid=\(isShowingLayoutGrid ? 1 : 0))")
        // The Dock contents may have changed while Tiley's UI was closed.
        // Re-read them once per open; body evaluations then hit the cache.
        DockReader.invalidate()
        // Reset any stale bubble arrow state from a previous open cycle.
        // If this open was triggered by an icon click, triggerIconCenter is set
        // and MainWindowController.positionWindow() will set bubbleArrowEdge again.
        // Otherwise (global shortcut, settings close, etc.), no arrow should appear.
        if triggerIconCenter == nil {
            bubbleArrowEdge = nil
            bubbleArrowDisplayID = nil
        }
        if isShowingLayoutGrid {
            NSApp.activate(ignoringOtherApps: true)
            openAllScreenWindows()
        } else {
            openTargetScreenWindow()
        }
    }

    func openTargetScreenWindow() {
        openTargetScreenWindow(on: targetScreenForWindow())
    }

    func openTargetScreenWindow(on targetScreen: NSScreen) {
        cancelMainWindowRelease()
        let displayID = targetScreen.displayID
        targetScreenDisplayID = displayID

        // Use dismissSilently() to avoid triggering handleMainWindowHidden
        // which would re-register preset global hotkeys and reset state.
        // Set isRecreatingWindows to suppress windowDidResignKey state resets
        // that occur when the old key window is ordered out during recreation.
        isRecreatingWindows = true
        for controller in mainWindowControllers.values {
            controller.dismissSilently()
        }

        if let existingCtrl = mainWindowControllers[displayID] {
            // Reuse existing controller — just update state and show.
            // Fully remove secondary controllers that are no longer needed.
            for (id, ctrl) in mainWindowControllers where id != displayID {
                ctrl.teardown()
            }
            mainWindowControllers = mainWindowControllers.filter { $0.key == displayID }
            existingCtrl.prepareForReuse(screenRole: .target, targetScreen: targetScreen)
            NSApp.activate(ignoringOtherApps: true)
            selectedLayoutPresetID = nil
            existingCtrl.show()
        } else {
            for controller in mainWindowControllers.values {
                controller.teardown()
            }
            mainWindowControllers.removeAll()
            mainWindowControllers[displayID] = createWindowController(for: targetScreen, isTarget: true)
            NSApp.activate(ignoringOtherApps: true)
            selectedLayoutPresetID = nil
            mainWindowControllers[displayID]?.show()
        }
        isRecreatingWindows = false
        applyWindowLevel()
    }

    func openAllScreenWindows() {
        cancelMainWindowRelease()
        let perfStart = CFAbsoluteTimeGetCurrent()
        func perfLog(_ label: String) {
            let elapsed = (CFAbsoluteTimeGetCurrent() - perfStart) * 1000
            debugLog("openAllScreenWindows: \(label) (t=\(String(format: "%.1f", elapsed))ms)")
        }
        let screens = NSScreen.screens
        perfLog("start (screens=\(screens.count))")
        guard !screens.isEmpty else { return }

        let targetScreen: NSScreen
        if let screenFrame = activeLayoutTarget?.screenFrame,
           let screen = NSScreen.screen(containing: screenFrame) {
            targetScreen = screen
        } else {
            targetScreen = NSScreen.main ?? screens.first!
        }
        targetScreenDisplayID = targetScreen.displayID

        let currentDisplayIDs = Set(screens.map { $0.displayID })
        let cachedDisplayIDs = Set(mainWindowControllers.keys)
        let canReuse = currentDisplayIDs == cachedDisplayIDs && !cachedDisplayIDs.isEmpty

        // Use dismissSilently() to avoid triggering handleMainWindowHidden
        // which would re-register preset global hotkeys and reset state.
        // Set isRecreatingWindows to suppress windowDidResignKey state resets
        // that occur when the old key window is ordered out during recreation.
        isRecreatingWindows = true
        for controller in mainWindowControllers.values {
            controller.dismissSilently()
        }

        if canReuse {
            // --- Reuse path: same screens, just update state and show ---
            perfLog("reusing controllers")
            selectedLayoutPresetID = nil

            let targetCtrl = mainWindowControllers[targetScreen.displayID]!
            targetCtrl.prepareForReuse(screenRole: .target, targetScreen: targetScreen)
            targetCtrl.show(asKey: true)
            perfLog("target window shown (reused)")

            let secondaryScreens = screens.filter { $0.displayID != targetScreen.displayID }
            if secondaryScreens.isEmpty {
                perfLog("all windows shown (single screen, reused)")
                isRecreatingWindows = false
                applyWindowLevel()
            } else {
                // Show the secondaries on the next turn, as the recreate path
                // does: each `show` lays out and orders a window, and doing
                // them serially here delayed the target window's first frame
                // by one show per extra display.
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    for screen in secondaryScreens {
                        if let ctrl = self.mainWindowControllers[screen.displayID] {
                            ctrl.prepareForReuse(
                                screenRole: .secondary(screen: screen),
                                targetScreen: screen
                            )
                            ctrl.show(asKey: false)
                        }
                    }
                    perfLog("secondary windows shown (deferred, reused)")
                    self.isRecreatingWindows = false
                    self.applyWindowLevel()
                }
            }
        } else {
            // --- Recreate path: screen configuration changed ---
            // Fully remove old windows from screen since controllers will be discarded.
            for controller in mainWindowControllers.values {
                controller.teardown()
            }
            mainWindowControllers.removeAll()
            perfLog("dismissed old controllers (recreate)")

            selectedLayoutPresetID = nil
            mainWindowControllers[targetScreen.displayID] = createWindowController(for: targetScreen, isTarget: true)
            mainWindowControllers[targetScreen.displayID]?.show(asKey: true)
            perfLog("target window shown (new)")

            let secondaryScreens = screens.filter { $0.displayID != targetScreen.displayID }
            if secondaryScreens.isEmpty {
                perfLog("all windows shown (single screen, new)")
                isRecreatingWindows = false
                applyWindowLevel()
            } else {
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    for screen in secondaryScreens {
                        let displayID = screen.displayID
                        self.mainWindowControllers[displayID] = self.createWindowController(for: screen, isTarget: false)
                        self.mainWindowControllers[displayID]?.show(asKey: false)
                    }
                    perfLog("secondary windows shown (deferred, new)")
                    self.isRecreatingWindows = false
                    self.applyWindowLevel()
                }
            }
        }
    }

    func hideAllMainWindows() {
        // Commit any in-progress preset layout edits before the window disappears.
        if isEditingLayoutPresets {
            isEditingLayoutPresets = false
        }
        for controller in mainWindowControllers.values {
            controller.hide()
        }
    }

    /// Fully remove all main windows from screen (orderOut) so they don't
    /// interfere visually during window resize operations. Unlike `hide()`
    /// which keeps windows at alphaValue=0 for instant re-show, this method
    /// removes them from the window server entirely and flushes the
    /// transaction so the visual change is committed before returning.
    func orderOutAllMainWindows() {
        for controller in mainWindowControllers.values {
            controller.window?.orderOut(nil)
        }
        CATransaction.flush()
    }

    func targetScreenForWindow() -> NSScreen {
        if let screenFrame = activeLayoutTarget?.screenFrame,
           let screen = NSScreen.screen(containing: screenFrame) {
            return screen
        }
        return NSScreen.main ?? NSScreen.screens.first!
    }

    func createWindowController(for screen: NSScreen, isTarget: Bool) -> MainWindowController {
        let perfStart = CFAbsoluteTimeGetCurrent()
        let displayID = screen.displayID
        let role: ScreenRole = isTarget ? .target : .secondary(screen: screen)

        let controller = MainWindowController(
            appState: self,
            screenRole: role,
            targetScreen: screen,
            onHide: { [weak self] in
                Task { @MainActor in
                    self?.handleMainWindowHidden(displayID: displayID)
                }
            },
            onEscape: { [weak self] in
                guard let self else { return false }
                return self.handleMainWindowEscape()
            },
            onLocalShortcut: { [weak self] shortcut in
                guard let self else { return false }
                return self.handleLocalShortcut(shortcut)
            },
            onKeyCommand: { [weak self] event in
                guard let self else { return false }
                return self.handleMainWindowKeyCommand(event)
            }
        )
        let elapsed = (CFAbsoluteTimeGetCurrent() - perfStart) * 1000
        debugLog("createWindowController displayID=\(displayID) isTarget=\(isTarget ? 1 : 0) (\(String(format: "%.1f", elapsed))ms)")
        return controller
    }

    // MARK: - Idle overlay teardown

    /// How long the overlay stays hidden before its window controllers are
    /// released. Keeps rapid re-opens instant while reclaiming memory once the
    /// overlay is genuinely idle.
    private static let mainWindowReleaseDelay: Duration = .seconds(30)

    /// Schedule release of the (hidden) overlay window controllers after an
    /// idle grace period. Called from `handleMainWindowHidden`.
    func scheduleMainWindowRelease() {
        mainWindowReleaseTask?.cancel()
        mainWindowReleaseTask = Task { [weak self] in
            try? await Task.sleep(for: Self.mainWindowReleaseDelay)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.releaseIdleMainWindowsIfPossible()
            }
        }
    }

    /// Cancel a pending release (e.g. because the overlay is being opened).
    func cancelMainWindowRelease() {
        mainWindowReleaseTask?.cancel()
        mainWindowReleaseTask = nil
    }

    /// Release all overlay window controllers if the overlay is still idle.
    /// Dropping the `mainWindowControllers` references deallocates each window,
    /// its `NSHostingView`, and the retained SwiftUI graph. The overlay is
    /// recreated lazily by `openTargetScreenWindow`/`openAllScreenWindows`.
    private func releaseIdleMainWindowsIfPossible() {
        mainWindowReleaseTask = nil
        guard !isShowingLayoutGrid,
              !isEditingSettings,
              !isEditingLayoutPresets,
              !isRecreatingWindows,
              !isSwitchingActivationPolicy,
              !mainWindowControllers.values.contains(where: { $0.isVisible })
        else { return }
        guard !mainWindowControllers.isEmpty else { return }
        for controller in mainWindowControllers.values {
            controller.releaseForTeardown()
        }
        mainWindowControllers.removeAll()
        // The overlay is the only consumer of the downsampled wallpaper image.
        // Drop it too so its backing surface is reclaimed while idle; it is
        // cheap to re-decode (ImageIO thumbnail) on the next open.
        invalidateWallpaperCache()
    }

    // MARK: - Key Commands

    /// Returns true if `eventShortcut` matches `expected`, also considering
    /// modifier-held mode where the toggle modifiers may be held alongside
    /// the expected shortcut's modifiers.
    private func matchesShortcut(_ eventShortcut: HotKeyShortcut, _ expected: HotKeyShortcut) -> Bool {
        if eventShortcut == expected { return true }
        if let stripped = strippedShortcut(eventShortcut) {
            return stripped == expected
        }
        return false
    }

    func handleMainWindowKeyCommand(_ event: NSEvent) -> Bool {
        guard !isEditingSettings else { return false }

        // Check configurable window cycling shortcuts.
        let eventShortcut = HotKeyShortcut.from(event: event, requireModifiers: false)
        if let shortcut = eventShortcut {
            if displayShortcutSettings.selectNextWindow.localEnabled,
               let s = displayShortcutSettings.selectNextWindow.local, matchesShortcut(shortcut, s) {
                cycleTargetWindow(forward: true)
                return true
            }
            if displayShortcutSettings.selectPreviousWindow.localEnabled,
               let s = displayShortcutSettings.selectPreviousWindow.local, matchesShortcut(shortcut, s) {
                cycleTargetWindow(forward: false)
                return true
            }
            if displayShortcutSettings.bringToFront.localEnabled,
               let s = displayShortcutSettings.bringToFront.local, matchesShortcut(shortcut, s) {
                if selectedWindowIndices.count > 1 {
                    raiseSelectedWindows()
                } else {
                    raiseCurrentTargetWindow()
                }
                return true
            }
            if displayShortcutSettings.closeOrQuit.localEnabled,
               let s = displayShortcutSettings.closeOrQuit.local, matchesShortcut(shortcut, s) {
                if selectedWindowIndices.count > 1 {
                    closeSelectedWindows()
                } else {
                    let idx = activeTargetIndex
                    if idx >= 0, idx < availableWindowTargets.count {
                        let target = availableWindowTargets[idx]
                        let isFinder = NSRunningApplication(processIdentifier: target.processIdentifier)?.bundleIdentifier == "com.apple.finder"
                        let windowCount = availableWindowTargets.filter { $0.processIdentifier == target.processIdentifier }.count
                        if isFinder || windowCount > 1 {
                            closeWindowTarget(at: idx)
                        } else {
                            quitApp(at: idx)
                        }
                    }
                }
                return true
            }
        }

        switch Int(event.keyCode) {
        case kVK_ANSI_Slash where event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty:
            if selectedWindowIndices.count > 1 {
                closeSelectedWindows()
            } else {
                let idx = activeTargetIndex
                if idx >= 0, idx < availableWindowTargets.count {
                    let target = availableWindowTargets[idx]
                    let isFinder = NSRunningApplication(processIdentifier: target.processIdentifier)?.bundleIdentifier == "com.apple.finder"
                    let windowCount = availableWindowTargets.filter { $0.processIdentifier == target.processIdentifier }.count
                    if isFinder || windowCount > 1 {
                        closeWindowTarget(at: idx)
                    } else {
                        quitApp(at: idx)
                    }
                }
            }
            return true
        case kVK_ANSI_A where event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command:
            selectAllWindows()
            return true
        case kVK_ANSI_F where event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command:
            // Handled in MainWindowController.performKeyEquivalent which checks first responder.
            return false
        default:
            return false
        }
    }

    // MARK: - Layout Preview

    /// Returns the preview overlay controller for `target`'s screen, reusing
    /// the existing one (content cleared, window kept alive) when its screen
    /// and visible frame already match. Every Tab / arrow / sidebar click
    /// used to discard the controller and allocate a fresh full-screen
    /// `NSWindow` + hosting view — a WindowServer round-trip per keystroke —
    /// although the target almost always stays on the same screen.
    @discardableResult
    func ensureLayoutPreviewController(for target: WindowTarget) -> LayoutPreviewOverlayController {
        if let existing = layoutPreviewController,
           existing.screenFrame == target.screenFrame,
           existing.visibleFrame == target.visibleFrame {
            existing.hide()
            return existing
        }
        layoutPreviewController?.hide()
        let controller = LayoutPreviewOverlayController(
            screenFrame: target.screenFrame,
            visibleFrame: target.visibleFrame
        )
        layoutPreviewController = controller
        return controller
    }
}
