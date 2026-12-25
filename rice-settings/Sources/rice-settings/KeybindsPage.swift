import AppKit

/// Keybinds: a read-only cheatsheet of every shortcut of the rice, read each time the page is shown from
/// the config of the window manager in use (cberryrc or paneru's init.lua), plus the mouse actions.
/// Opened from the sidebar or with cmd+opt+/ on the desktop (`rice-settings --page keybinds`).
/// cberry's binds are changed on the Keys tab of the WM page.
final class KeybindsPage: NSView {
    private let windowsCard = CardView()
    private let desktopsCard = CardView()
    private let appsCard = CardView()
    private let mouseCard = CardView()
    private let status = NSTextField(wrappingLabelWithString: "")
    /// The window manager the page was built for.
    private var shown: WindowManager?

    init() {
        super.init(frame: .zero)
        reload()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // Shown again from the sidebar or by the bind: binds may have changed since.
        if window != nil { reload() }
    }

    private func build(_ wm: WindowManager) {
        guard wm != shown else { return }
        shown = wm
        subviews.forEach { $0.removeFromSuperview() }
        let cberry = wm == .cberry
        let tabs = [
            PageTab(name: "Keybinds",
                    subtitle: cberry ? "~/.config/cranberry/cberryrc. Change them on WM > Keys."
                        : "~/.config/paneru/init.lua. Change them in that file.",
                    sections: [
                        PageKit.section("Windows", "Focus, move and size tiled windows.", [windowsCard]),
                        PageKit.section(cberry ? "Desktops" : "Virtual workspaces",
                                        cberry ? "Spaces, numbered as in Mission Control."
                                            : "Rows of windows inside one macOS desktop.", [desktopsCard]),
                        PageKit.section("Apps and tools", "Launchers and the rest.", [appsCard]),
                        PageKit.section("Mouse", cberry ? "Set on WM > Layout > Mouse." : "Set in init.lua.", [mouseCard]),
                    ]),
        ]
        PageKit.embed(TabbedPageView(title: "Keybinds", tabs: tabs, status: status, kicker: "Cheatsheet"), in: self)
    }

    private func reload() {
        let wm = WindowManager.current
        build(wm)
        let lines: [String]
        do {
            lines = try (wm == .cberry ? CberryRc.file : PaneruConf.file).readLines()
            status.stringValue = ""
        } catch {
            status.stringValue = "Could not read \(wm == .cberry ? "cberryrc" : "init.lua"): \(error.localizedDescription)"
            lines = []
        }
        var windows: [NSView] = []
        var desktops: [NSView] = []
        var apps: [NSView] = []
        func add(_ row: NSView, to group: Group) {
            switch group {
            case .windows: windows.append(row)
            case .desktops: desktops.append(row)
            case .apps: apps.append(row)
            }
        }
        switch wm {
        case .cberry:
            for bind in CberryRc.bindEntries(in: lines) { add(Self.bindRow(bind), to: Self.group(of: bind.command)) }
            for other in CberryRc.otherBinds(in: lines) {
                apps.append(PageKit.settingRow(other, "", [], symbol: "keyboard"))
            }
            mouseCard.setRows(Self.mouseRows(lines))
        case .paneru:
            for bind in PaneruConf.binds(in: lines) { add(Self.bindRow(bind), to: Self.group(ofPaneru: bind)) }
            mouseCard.setRows([
                Self.mouseRow("Slide the strip", "three-finger swipe"),
                Self.mouseRow("Go to the workspace above or below", "⌥⇧ + scroll up or down"),
            ])
        }
        windowsCard.setRows(windows.isEmpty ? [PageKit.settingRow("No binds", "", [])] : windows)
        desktopsCard.setRows(desktops.isEmpty ? [PageKit.settingRow("No binds", "", [])] : desktops)
        appsCard.setRows(apps.isEmpty ? [PageKit.settingRow("No binds", "", [])] : apps)
    }

    private enum Group { case windows, desktops, apps }

    private static func group(of command: String) -> Group {
        let words = command.split(separator: " ").map(String.init)
        guard words.first == "cberry", words.count >= 2 else { return .apps }
        switch words[1] {
        case "focus", "swap", "warp", "resize", "rotate", "toggle-split", "balance", "zoom":
            return .windows
        case "space", "send":
            return .desktops
        default:
            return .apps
        }
    }

    private static func group(ofPaneru bind: PaneruBind) -> Group {
        if bind.action.hasPrefix("window virtual") || bind.action.hasPrefix("send_step") || bind.action == "overview" {
            return .desktops
        }
        return bind.action.hasPrefix("window ") ? .windows : .apps
    }

    /// The combo in symbols, as the right side of a row.
    private static func keysLabel(_ keys: String, toolTip: String) -> NSTextField {
        let label = NSTextField(labelWithString: symbols(keys))
        label.font = .monospacedSystemFont(ofSize: 15, weight: .medium)
        label.textColor = .labelColor
        label.alignment = .right
        label.toolTip = toolTip
        return label
    }

    static func bindRow(_ bind: PaneruBind) -> NSView {
        return PageKit.settingRow(bind.description, bind.action, [keysLabel(bind.keys, toolTip: bind.keys)])
    }

    private static func bindRow(_ bind: CberryBind) -> NSView {
        let keys = keysLabel(bind.keys, toolTip: bind.combo)
        let note = bind.passthrough && bind.command.contains("on-desktop") ? "  (only on the desktop)" : ""
        return PageKit.settingRow(CberryPage.describe(bind.command) + note, bind.command, [keys])
    }

    /// The mouse actions, with the keys set in cberryrc.
    private static func mouseRows(_ lines: [String]) -> [NSView] {
        let mod = CberryRc.read("mouse_modifier", in: lines) ?? "alt"
        let insert = CberryRc.read("mouse_insert_modifier", in: lines)
        let split = CberryRc.read("mouse_insert_split", in: lines) ?? "auto"
        let half: String
        switch split {
        case "rows", "horizontal": half = "top or bottom half"
        case "columns", "vertical": half = "left or right half"
        default: half = "half at the nearest edge"
        }
        var rows: [NSView] = []
        let modName = modifierSymbol(mod)
        if mod != "off" && mod != "none" {
            rows.append(mouseRow("Move a window (drop on another to swap)", "\(modName) + drag"))
            rows.append(mouseRow("Resize a window from the nearest corner", "\(modName) + right drag"))
        }
        rows.append(mouseRow("Swap two windows", "drag a title bar onto a window"))
        if let insert = insert, insert != "off", insert != "none" {
            rows.append(mouseRow("Split a window, taking its \(half)",
                                 "\(modifierSymbol(insert)) + drag a title bar onto it"))
        }
        return rows
    }

    private static func mouseRow(_ title: String, _ keys: String) -> NSView {
        let label = NSTextField(labelWithString: keys)
        label.font = .monospacedSystemFont(ofSize: 13, weight: .medium)
        label.textColor = .labelColor
        label.alignment = .right
        return PageKit.settingRow(title, "", [label], symbol: "cursorarrow")
    }

    private static func modifierSymbol(_ name: String) -> String {
        switch name {
        case "alt", "opt", "option": return "⌥"
        case "cmd", "command": return "⌘"
        case "ctrl", "control": return "⌃"
        case "shift": return "⇧"
        case "fn": return "fn"
        case "meh": return "⌃⌥⇧"
        case "hyper": return "⌃⌥⇧⌘"
        default: return name
        }
    }

    /// `shift + alt - h` as ⇧⌥H; `cmd + alt + shift - 0x2c` as ⌘⌥?.
    static func symbols(_ combo: String) -> String {
        let t = combo.lowercased().trimmingCharacters(in: .whitespaces)
        guard let dash = t.range(of: " - ", options: .backwards) else { return combo }
        let mods = t[..<dash.lowerBound].components(separatedBy: "+").map { $0.trimmingCharacters(in: .whitespaces) }
        var key = String(t[dash.upperBound...]).trimmingCharacters(in: .whitespaces)
        let shift = mods.contains("shift") || mods.contains("meh") || mods.contains("hyper")
        let named: [String: String] = [
            "return": "↩", "tab": "⇥", "space": "Space", "backspace": "⌫", "delete": "⌦",
            "left": "←", "right": "→", "up": "↑", "down": "↓",
            "home": "↖", "end": "↘", "pageup": "⇞", "pagedown": "⇟",
        ]
        // Key codes of the punctuation keys (US layout), with what they type with shift.
        let codes: [String: (plain: String, shifted: String)] = [
            "0x2c": ("/", "?"), "0x2b": (",", "<"), "0x2f": (".", ">"), "0x29": (";", ":"),
            "0x27": ("'", "\""), "0x21": ("[", "{"), "0x1e": ("]", "}"), "0x18": ("=", "+"),
            "0x1b": ("-", "_"), "0x32": ("`", "~"), "0x2a": ("\\", "|"),
            // paneru's names for them
            "slash": ("/", "?"), "leftbracket": ("[", "{"), "rightbracket": ("]", "}"),
            "comma": (",", "<"), "period": (".", ">"),
        ]
        var shown = mods
        if let c = codes[key] {
            if shift {
                key = c.shifted
                shown.removeAll { $0 == "shift" }
            } else {
                key = c.plain
            }
        } else if let n = named[key] {
            key = n
        } else {
            key = key.uppercased()
        }
        // The usual macOS order: ⌃ ⌥ ⇧ ⌘, fn first.
        let order = ["fn", "ctrl", "meh", "hyper", "alt", "shift", "cmd"]
        let sorted = shown.sorted { (order.firstIndex(of: $0) ?? 9) < (order.firstIndex(of: $1) ?? 9) }
        return sorted.map { modifierSymbol($0) }.joined() + key
    }
}
