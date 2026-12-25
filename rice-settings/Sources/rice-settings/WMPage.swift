import AppKit

/// The WM page: the page of the window manager in use, each with the cberry / paneru switch on top.
/// Rebuilt when the other one takes over, from here or with `rice-wm` in a terminal.
final class WMPage: NSView {
    private var shown: WindowManager?

    init() {
        super.init(frame: .zero)
        show(WindowManager.current)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { show(WindowManager.current) }
    }

    private func show(_ wm: WindowManager) {
        guard wm != shown else { return }
        shown = wm
        subviews.forEach { $0.removeFromSuperview() }
        let choice = WMSwitch(current: wm)
        choice.onSwitched = { [weak self] in self?.show($0) }
        PageKit.embed(wm == .cberry ? CberryPage(choice: choice) : PaneruPage(choice: choice), in: self)
    }
}

/// The "Window manager" section: cberry or paneru. A click runs rice-wm.
final class WMSwitch: NSObject {
    /// Called with the new one after it has started.
    var onSwitched: ((WindowManager) -> Void)?
    private let current: WindowManager
    private let control = CapsuleSegments(labels: WindowManager.allCases.map { $0.rawValue })
    private let detail = NSTextField(wrappingLabelWithString: "")
    private(set) lazy var section: NSView = makeSection()

    init(current: WindowManager) {
        self.current = current
        super.init()
    }

    private func makeSection() -> NSView {
        select(current)
        control.target = self
        control.action = #selector(changed(_:))
        detail.stringValue = Self.describe(current)
        return PageKit.section("Window manager",
                               "One runs at a time, now and after a restart. The other one is only switched off: "
                                   + "its program, config and permissions stay.",
                               [CardView(rows: [
                                   PageKit.settingRow("Window manager", "", [control], detailLabel: detail,
                                                      symbol: "macwindow.on.rectangle"),
                               ])])
    }

    private static func describe(_ wm: WindowManager) -> String {
        switch wm {
        case .cberry: return "cberry: windows share the screen, a new one splits a tile."
        case .paneru: return "paneru: windows stand side by side on a strip that scrolls."
        }
    }

    private func select(_ wm: WindowManager) {
        control.selectedSegment = WindowManager.allCases.firstIndex(of: wm) ?? 0
    }

    @objc private func changed(_ sender: Any?) {
        guard WindowManager.allCases.indices.contains(control.selectedSegment) else { return }
        let wm = WindowManager.allCases[control.selectedSegment]
        guard wm != current else { return }
        if wm == .paneru && WindowManager.paneruPath == nil {
            select(current)
            detail.stringValue = "paneru is not installed. Run brew install paneru in a terminal, then switch."
            return
        }
        control.isEnabled = false
        detail.stringValue = "Starting \(wm.rawValue)…"
        WindowManager.use(wm) { [weak self] problem in
            guard let self = self else { return }
            self.control.isEnabled = true
            if let problem = problem {
                self.select(self.current)
                self.detail.stringValue = "Not switched: \(problem)"
            } else {
                self.onSwitched?(wm)
            }
        }
    }
}

/// paneru: its config file and its binds. The settings themselves are changed in init.lua.
final class PaneruPage: NSView {
    private let choice: WMSwitch
    private let bindCard = CardView()
    private let status = NSTextField(wrappingLabelWithString: "")

    init(choice: WMSwitch) {
        self.choice = choice
        super.init(frame: .zero)
        build()
        loadBinds()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // init.lua may have been edited since the page was last shown.
        if window != nil { loadBinds() }
    }

    private func build() {
        let openButton = NSButton(title: "Open", target: self, action: #selector(openConfig(_:)))
        openButton.bezelStyle = .rounded
        let configCard = CardView(rows: [
            PageKit.settingRow("init.lua", "Gaps, border, widths and binds. paneru reads it again on every save.",
                               [openButton], symbol: "doc.text"),
            PageKit.settingRow("Permission",
                               "paneru asks for it on its first start: Privacy & Security > Device Control and Data "
                                   + "Access (Accessibility before macOS 27). It starts by itself once it is allowed.",
                               [], symbol: "lock.shield"),
        ])
        let tabs = [
            PageTab(name: "Layout",
                    subtitle: "~/.config/paneru/init.lua",
                    sections: [
                        choice.section,
                        PageKit.section("paneru", "Changed in its config file, not in this app.", [configCard]),
                    ]),
            PageTab(name: "Keys",
                    subtitle: "~/.config/paneru/init.lua (bind lines)",
                    sections: [
                        PageKit.section("Key bindings", "Change them in init.lua.", [bindCard]),
                    ]),
        ]
        PageKit.embed(TabbedPageView(title: "WM (paneru)", tabs: tabs, status: status, kicker: "paneru"), in: self)
    }

    private func loadBinds() {
        do {
            let binds = PaneruConf.binds(in: try PaneruConf.file.readLines())
            bindCard.setRows(binds.isEmpty ? [PageKit.settingRow("No key bindings found", "", [])] : binds.map(KeybindsPage.bindRow))
            status.stringValue = ""
        } catch {
            bindCard.setRows([PageKit.settingRow("—", "", [])])
            status.stringValue = "Could not read init.lua: \(error.localizedDescription)"
        }
    }

    /// Opens init.lua in the app set for .lua files, or in TextEdit when there is none.
    @objc private func openConfig(_ sender: Any?) {
        let url = PaneruConf.file.url
        guard FileManager.default.fileExists(atPath: url.path) else {
            status.stringValue = "init.lua is missing: run install.sh."
            return
        }
        if !NSWorkspace.shared.open(url) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            process.arguments = ["-t", url.path]
            try? process.run()
        }
    }
}
