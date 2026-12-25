import AppKit
import ApplicationServices

/// Command-line modes of the rice-settings binary, handled before the app starts.
///
/// - `--if-desktop COMMAND...`: runs COMMAND with the login shell only while the desktop has focus,
///   then exits (used by ~/bin/on-desktop for the opt+w and cmd+opt+/ binds).
/// - `--toggle-app BUNDLE_ID`: hides the app when it is in front, otherwise shows it (opt+t in paneru).
/// - `--page NAME`: opens the app on that page. When the app is already running, it is told to show
///   the page (a distributed notification) and brought to the front, and this copy exits.
enum Launch {
    static let bundleID = "com.oriosha.rice-settings"
    static let showPageNotification = Notification.Name("com.oriosha.rice-settings.showPage")

    /// The page asked for with `--page NAME`, if any.
    static var requestedPage: String? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--page"), args.indices.contains(i + 1) else { return nil }
        return args[i + 1]
    }

    /// Handles the command-line modes that do not start the app. Returns only when the app should start.
    static func handleCommandLine() {
        let args = CommandLine.arguments
        if args.count >= 2, args[1] == "--if-desktop" {
            let command = args.dropFirst(2).joined(separator: " ")
            if !command.isEmpty, desktopHasFocus() {
                run(command)
            }
            exit(0)
        }
        if args.count == 3, args[1] == "--toggle-app" {
            toggleApp(args[2])
            exit(0)
        }
        if let page = requestedPage {
            let me = ProcessInfo.processInfo.processIdentifier
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
                .filter { $0.processIdentifier != me && !$0.isTerminated }
            if let running = others.first {
                DistributedNotificationCenter.default().postNotificationName(
                    showPageNotification, object: page, userInfo: nil, deliverImmediately: true)
                running.activate(options: [])
                exit(0)
            }
        }
    }

    /// Hides the app when it is in front, otherwise shows it (started, or with a new window, if needed).
    /// Finder is also in front while the desktop has focus; that counts as not in front.
    private static func toggleApp(_ bundleID: String) {
        let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
        if let app = app, app.isActive, !app.isHidden, !(bundleID == "com.apple.finder" && desktopHasFocus()) {
            app.hide()
            // Give the request time to leave before this process exits.
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
            return
        }
        app?.unhide()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-b", bundleID]
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            FileHandle.standardError.write("rice-settings: could not open \(bundleID): \(error)\n".data(using: .utf8)!)
        }
    }

    /// Starts `command` with the user's shell and does not wait for it.
    private static func run(_ command: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/sh")
        process.arguments = ["-c", command]
        do {
            try process.run()
        } catch {
            FileHandle.standardError.write("rice-settings: could not run \(command): \(error)\n".data(using: .utf8)!)
        }
    }

    /// True while the desktop has focus: Finder is the frontmost app and none of its windows is focused
    /// (clicking the desktop leaves Finder in front without a focused window).
    static func desktopHasFocus() -> Bool {
        guard let front = NSWorkspace.shared.frontmostApplication,
              front.bundleIdentifier == "com.apple.finder" else { return false }
        let pid = front.processIdentifier
        if AXIsProcessTrusted() {
            let app = AXUIElementCreateApplication(pid)
            var value: CFTypeRef?
            let err = AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &value)
            guard err == .success, let focused = value, CFGetTypeID(focused) == AXUIElementGetTypeID() else {
                return true  // no focused window: the desktop
            }
            let window = focused as! AXUIElement
            var subrole: CFTypeRef?
            AXUIElementCopyAttributeValue(window, kAXSubroleAttribute as CFString, &subrole)
            // Real Finder windows are standard windows, dialogs or panels; anything else is the desktop.
            let windowRoles: Set<String> = [kAXStandardWindowSubrole, kAXDialogSubrole, kAXFloatingWindowSubrole,
                                            kAXSystemDialogSubrole, kAXSystemFloatingWindowSubrole]
            return !windowRoles.contains(subrole as? String ?? "")
        }
        // Without Accessibility: the desktop counts as focused when no Finder window is on screen.
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        return !list.contains { info in
            (info[kCGWindowOwnerPID as String] as? Int32) == pid && (info[kCGWindowLayer as String] as? Int) == 0
        }
    }
}
