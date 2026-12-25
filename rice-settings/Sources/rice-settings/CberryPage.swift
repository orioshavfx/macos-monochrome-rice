import AppKit

/// cberry (cranberry): settings from ~/.config/cranberry/cberryrc and the key combos of its binds.
/// Each change replaces the value in the existing `cberry config <key> ...` line (or only the combo of a
/// `cberry bind '...'` line), then runs `cberry reload`.
final class CberryPage: NSView {
    private static let modifiers = ["alt", "cmd", "ctrl", "shift", "fn", "off"]
    /// Values of mouse_insert_split (needs patches/cranberry-insert-axis.patch) and their labels.
    private static let insertSplits = ["auto", "rows", "columns"]
    private static let insertSplitLabels = ["Nearest edge", "Top / bottom", "Left / right"]
    /// Spellings of on/off that cberry accepts; the one already in the file is kept.
    private static let onOffWords: [(on: String, off: String)] = [
        ("on", "off"), ("true", "false"), ("yes", "no"), ("1", "0"),
    ]

    private let gapField = NSTextField(string: "")
    private let paddingField = NSTextField(string: "")
    private let splitSlider = NSSlider(value: 0.5, minValue: 0.1, maxValue: 0.9, target: nil, action: nil)
    private let splitValue = PageKit.valueLabel()
    private let stepSlider = NSSlider(value: 0.05, minValue: 0.01, maxValue: 0.5, target: nil, action: nil)
    private let stepValue = PageKit.valueLabel()
    private let borderControl = ToggleView()
    private let borderWell = ColorWell()
    private let borderHex = PageKit.valueLabel(width: 80)
    private let focusControl = ToggleView()
    private let modifierControl = CapsuleSegments(labels: CberryPage.modifiers)
    private let insertModifierControl = CapsuleSegments(labels: CberryPage.modifiers)
    private let insertSplitControl = CapsuleSegments(labels: CberryPage.insertSplitLabels)
    private let bindCard = CardView()
    private let status = NSTextField(wrappingLabelWithString: "")

    /// Values as they are written in the file now; a key without an active line is absent.
    private var values: [String: String] = [:]
    /// Single-quoted bind lines; index i belongs to bindFields[i] and bindButtons[i].
    private var bindEntries: [CberryBind] = []
    /// Bind lines in any other form, shown read only.
    private var otherBinds: [String] = []
    private var bindFields: [NSTextField] = []
    private var bindButtons: [NSButton] = []
    /// The "Add a bind" row. Its Record button records into newComboField (index newBindIndex).
    private let newComboField = NSTextField(string: "")
    private let newCommandField = NSTextField(string: "")
    private let newRecordButton = NSButton(title: "Record", target: nil, action: nil)
    private let addBindButton = NSButton(title: "Add", target: nil, action: nil)
    private static let newBindIndex = -1
    /// The local key-down monitor while a combo is being recorded, and the bind it is for.
    private var keyMonitor: Any?
    private var recordingIndex: Int?
    private var readError: String?
    /// The cberry / paneru switch, shown on top of the Layout tab.
    private let choice: WMSwitch

    init(choice: WMSwitch) {
        self.choice = choice
        super.init(frame: .zero)
        load()
        build()
        apply()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: - Layout

    private func build() {
        for field in [gapField, paddingField] {
            field.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
            field.target = self
            field.action = #selector(valueChanged(_:))
            field.cell?.sendsActionOnEndEditing = true
        }
        gapField.placeholderString = "10"
        gapField.widthAnchor.constraint(equalToConstant: 80).isActive = true
        paddingField.placeholderString = "10 10 10 10"
        paddingField.widthAnchor.constraint(equalToConstant: 160).isActive = true

        for slider in [splitSlider, stepSlider] {
            slider.target = self
            slider.action = #selector(valueChanged(_:))
            // One write and one reload when the slider is released, not on every step of a drag.
            slider.isContinuous = false
            slider.widthAnchor.constraint(equalToConstant: 200).isActive = true
        }

        for control in [borderControl, focusControl] {
            control.target = self
            control.action = #selector(valueChanged(_:))
        }
        for control in [modifierControl, insertModifierControl, insertSplitControl] {
            control.target = self
            control.action = #selector(valueChanged(_:))
        }
        borderWell.onChange = { [weak self] in self?.colorChanged() }
        borderWell.widthAnchor.constraint(equalToConstant: 44).isActive = true
        borderWell.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let spacingCard = CardView(rows: [
            row("Gap between windows", "gap", "gap", [gapField], symbol: "square.grid.2x2"),
            row("Padding from screen edges",
                "padding: 1, 2 (vertical horizontal) or 4 (top right bottom left) numbers",
                "padding", [paddingField], symbol: "rectangle.dashed"),
            row("First window share on split", "split_ratio", "split_ratio", [splitSlider, splitValue],
                symbol: "rectangle.split.2x1"),
            row("Resize step", "resize_step", "resize_step", [stepSlider, stepValue],
                symbol: "arrow.up.left.and.arrow.down.right"),
        ])
        let borderCard = CardView(rows: [
            row("Border around the active window", "border", "border", [borderControl], symbol: "square"),
            row("Border colour", "border_color", "border_color", [borderWell, borderHex], symbol: "paintpalette"),
        ])
        let mouseCard = CardView(rows: [
            row("Focus follows mouse", "focus_follows_mouse", "focus_follows_mouse", [focusControl],
                symbol: "cursorarrow"),
            row("Mouse modifier key", "mouse_modifier", "mouse_modifier", [modifierControl], symbol: "option"),
            row("Split-on-drop key", "mouse_insert_modifier: held while dropping a window splits the one under it",
                "mouse_insert_modifier", [insertModifierControl], symbol: "rectangle.split.1x2"),
            row("Split-on-drop direction", "mouse_insert_split: which half the dropped window takes",
                "mouse_insert_split", [insertSplitControl], symbol: "square.split.1x2"),
        ])
        buildBindRows()

        let tabs = [
            PageTab(name: "Layout",
                    subtitle: "~/.config/cranberry/cberryrc (cberry config lines)",
                    sections: [
                        choice.section,
                        PageKit.section("Spacing",
                                        "Only the value in an existing cberry config line is changed; if there is no line, "
                                            + "the setting is not set and is not appended. After saving, cberry reload is run.",
                                        [spacingCard]),
                        PageKit.section("Border", "The frame around the focused window.", [borderCard]),
                        PageKit.section("Mouse", "Focus, the modifier key for mouse actions, and splitting a "
                                            + "window by dropping another on it.", [mouseCard]),
                    ]),
            PageTab(name: "Keys",
                    subtitle: "~/.config/cranberry/cberryrc (cberry bind lines)",
                    sections: [
                        PageKit.section("Key bindings",
                                        "Type a combo and press Return, or click Record and press the keys (Escape "
                                            + "cancels). Example: shift + alt - h. Edit changes the command, Delete removes "
                                            + "the bind. Every change runs cberry reload.",
                                        [bindCard]),
                        PageKit.section("Add a bind",
                                        "A combo and a command: a cberry command (cberry focus left) or any shell command "
                                            + "(open -a Safari). Written after the last bind line.",
                                        [makeAddBindCard()]),
                    ]),
        ]
        PageKit.embed(TabbedPageView(title: "WM (cberry)", tabs: tabs, status: status, kicker: "Cranberry · cberry"),
                      in: self)
    }

    /// One row per bind: the description and the command on the left, the combo field and Record on the right.
    /// Binds in another form are listed read only. The rows are put into bindCard.
    private func buildBindRows() {
        bindFields = []
        bindButtons = []
        var views: [NSView] = []
        if readError != nil {
            views.append(PageKit.settingRow("—", "", []))
        }
        for (index, bind) in bindEntries.enumerated() {
            let field = NSTextField(string: bind.keys)
            field.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            field.tag = index
            field.target = self
            field.action = #selector(bindFieldChanged(_:))
            field.cell?.sendsActionOnEndEditing = true
            field.widthAnchor.constraint(equalToConstant: 150).isActive = true
            let button = NSButton(title: "Record", target: self, action: #selector(recordBind(_:)))
            button.tag = index
            button.widthAnchor.constraint(equalToConstant: 90).isActive = true
            let editButton = NSButton(title: "Edit", target: self, action: #selector(editBindCommand(_:)))
            editButton.tag = index
            editButton.toolTip = "Change the command"
            let deleteButton = NSButton(title: "Delete", target: self, action: #selector(deleteBind(_:)))
            deleteButton.tag = index
            bindFields.append(field)
            bindButtons.append(button)
            let detail = NSTextField(wrappingLabelWithString: bind.command
                + (bind.passthrough ? "   (the key also reaches the app)" : ""))
            let row = PageKit.settingRow(Self.describe(bind.command), "", [field, button, editButton, deleteButton],
                                         detailLabel: detail, symbol: "keyboard")
            detail.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            views.append(row)
        }
        for other in otherBinds {
            let detail = NSTextField(wrappingLabelWithString: other)
            let row = PageKit.settingRow("Not editable", "", [], detailLabel: detail, symbol: "lock")
            detail.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            views.append(row)
        }
        if views.isEmpty {
            views.append(PageKit.settingRow("No key bindings found", "", []))
        }
        bindCard.setRows(views)
    }

    /// A plain description of a bind command; the command itself when it is not in the table.
    static func describe(_ command: String) -> String {
        let words = command.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        // ~/bin/on-desktop COMMAND: the command, run only while the desktop has focus.
        if let first = words.first, first.hasSuffix("/on-desktop") || first == "on-desktop", words.count > 1 {
            return describe(words.dropFirst().joined(separator: " "))
        }
        let directions: Set<String> = ["left", "right", "up", "down"]
        if words.count == 3, words[0] == "cberry", directions.contains(words[2]) {
            let dir = words[2]
            switch words[1] {
            case "focus": return "Focus window \(dir)"
            case "swap": return "Swap window \(dir)"
            case "warp": return "Move window \(dir) in layout"
            case "resize": return "Resize window \(dir)"
            default: break
            }
        }
        // Spaces: cberry space N, cberry send N, cberry send N && cberry space N.
        if words.count == 3, words[0] == "cberry", Int(words[2]) != nil {
            switch words[1] {
            case "space": return "Go to desktop \(words[2])"
            case "send": return "Send window to desktop \(words[2])"
            default: break
            }
        }
        if words.count == 7, words[0] == "cberry", words[1] == "send", words[3] == "&&",
           words[4] == "cberry", words[5] == "space", words[2] == words[6], Int(words[2]) != nil {
            return "Send window to desktop \(words[2]) and follow"
        }
        let fixed: [String: String] = [
            "cberry space recent": "Go to last desktop",
            "cberry send next": "Send window to next desktop",
            "cberry send prev": "Send window to previous desktop",
            "cberry space next": "Go to next desktop",
            "cberry space prev": "Go to previous desktop",
            "cberry rotate": "Rotate layout",
            "cberry toggle-split": "Toggle split direction",
            "cberry balance": "Balance window sizes",
            "cberry zoom": "Zoom window",
            "cberry reload": "Reload cranberry",
            "cberry scratchpad toggle files": "Toggle Finder scratchpad",
            "~/bin/wallpicker": "Open wallpicker",
            "open ~/Applications/rice-settings.app": "Open Rice Settings",
            "open -n ~/Applications/rice-settings.app --args --page keybinds": "Keybind cheatsheet",
            "open -a Finder": "Open Finder",
            "open -na kitty": "Open new kitty window",
        ]
        return fixed[words.joined(separator: " ")] ?? command
    }

    /// A settings row with an SF Symbol tile; when the key has no active line in the file the controls are
    /// replaced with "not set".
    private func row(_ title: String, _ detail: String, _ key: String, _ controls: [NSView],
                     symbol: String? = nil) -> NSView {
        if values[key] == nil {
            return PageKit.settingRow(title, detail, [PageKit.placeholder(readError == nil ? "not set" : "—")],
                                      symbol: symbol)
        }
        return PageKit.settingRow(title, detail, controls, symbol: symbol)
    }

    // MARK: - Reading

    private func load() {
        values = [:]
        bindEntries = []
        otherBinds = []
        readError = nil
        do {
            let lines = try CberryRc.file.readLines()
            for key in CberryRc.keys {
                if let v = CberryRc.read(key, in: lines) { values[key] = v }
            }
            bindEntries = CberryRc.bindEntries(in: lines)
            otherBinds = CberryRc.otherBinds(in: lines)
        } catch {
            readError = error.localizedDescription
        }
    }

    private func apply() {
        if let v = values["gap"] { gapField.stringValue = v }
        if let v = values["padding"] { paddingField.stringValue = v }
        if let v = values["split_ratio"] {
            if let n = Double(v) { splitSlider.doubleValue = n }
            splitValue.stringValue = v
        }
        if let v = values["resize_step"] {
            if let n = Double(v) { stepSlider.doubleValue = n }
            stepValue.stringValue = v
        }
        var unknown: [String] = []
        if let v = values["border"], !select(borderControl, onOff: v) { unknown.append("border \(v)") }
        if let v = values["border_color"] {
            borderWell.color = NSColor(hex: String(v.prefix(6))) ?? .white
            borderHex.stringValue = v
        }
        if let v = values["focus_follows_mouse"], !select(focusControl, onOff: v) {
            unknown.append("focus_follows_mouse \(v)")
        }
        if let v = values["mouse_modifier"] {
            let word = v == "none" ? "off" : v
            modifierControl.selectedSegment = Self.modifiers.firstIndex(of: word) ?? -1
        }
        if let v = values["mouse_insert_modifier"] {
            let word = v == "none" ? "off" : v
            insertModifierControl.selectedSegment = Self.modifiers.firstIndex(of: word) ?? -1
        }
        if let v = values["mouse_insert_split"] {
            let word = v == "horizontal" ? "rows" : v == "vertical" ? "columns" : v
            insertSplitControl.selectedSegment = Self.insertSplits.firstIndex(of: word) ?? -1
        }

        if let e = readError {
            status.stringValue = "Could not read cberryrc: \(e)"
            return
        }
        var problems: [String] = []
        let missing = CberryRc.keys.filter { values[$0] == nil }
        if !missing.isEmpty {
            problems.append("Not set in cberryrc: \(missing.joined(separator: ", ")). These lines are not appended.")
        }
        if !unknown.isEmpty {
            problems.append("Not an on/off value in cberryrc: \(unknown.joined(separator: ", ")). The switch shows Off "
                + "until it is changed.")
        }
        status.stringValue = problems.joined(separator: "\n")
    }

    /// Sets the switch from an on/off word; returns false (switch off) when the word is not one cberry knows.
    private func select(_ control: ToggleView, onOff value: String) -> Bool {
        if Self.onOffWords.contains(where: { $0.on == value }) {
            control.state = .on
            return true
        }
        control.state = .off
        return Self.onOffWords.contains(where: { $0.off == value })
    }

    // MARK: - Writing

    /// Two decimals at most, no trailing zeros: 0.5, 0.05, 0.55.
    private static func format(_ v: Double) -> String {
        var s = String(format: "%.2f", v)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    /// The on/off word in the same spelling as the current value (on/off, true/false, yes/no, 1/0).
    private static func onOffWord(_ on: Bool, like current: String?) -> String {
        let pair = onOffWords.first { $0.on == current || $0.off == current } ?? onOffWords[0]
        return on ? pair.on : pair.off
    }

    @objc private func valueChanged(_ sender: Any?) {
        let key: String
        let value: String
        if let f = sender as? NSTextField, f === gapField {
            let v = f.stringValue.trimmingCharacters(in: .whitespaces)
            guard let n = Int(v), n >= 0 else {
                status.stringValue = "gap: needs a whole number of 0 or more. Not saved."
                gapField.stringValue = values["gap"] ?? ""
                return
            }
            key = "gap"
            value = String(n)
        } else if let f = sender as? NSTextField, f === paddingField {
            let parts = f.stringValue.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
            let numbers = parts.compactMap { Int($0) }
            guard [1, 2, 4].contains(parts.count), numbers.count == parts.count, numbers.allSatisfy({ $0 >= 0 }) else {
                status.stringValue = "padding: needs 1, 2 or 4 whole numbers of 0 or more, separated by spaces. Not saved."
                paddingField.stringValue = values["padding"] ?? ""
                return
            }
            key = "padding"
            value = numbers.map(String.init).joined(separator: " ")
        } else if let s = sender as? NSSlider, s === splitSlider {
            let v = (s.doubleValue * 20).rounded() / 20
            key = "split_ratio"
            value = Self.format(v)
            splitValue.stringValue = value
        } else if let s = sender as? NSSlider, s === stepSlider {
            let v = (s.doubleValue * 100).rounded() / 100
            key = "resize_step"
            value = Self.format(v)
            stepValue.stringValue = value
        } else if let c = sender as? ToggleView, c === borderControl {
            key = "border"
            value = Self.onOffWord(c.state == .on, like: values[key])
        } else if let c = sender as? ToggleView, c === focusControl {
            key = "focus_follows_mouse"
            value = Self.onOffWord(c.state == .on, like: values[key])
        } else if let c = sender as? CapsuleSegments, c === modifierControl {
            guard Self.modifiers.indices.contains(c.selectedSegment) else { return }
            let word = Self.modifiers[c.selectedSegment]
            key = "mouse_modifier"
            value = (word == "off" && values[key] == "none") ? "none" : word
        } else if let c = sender as? CapsuleSegments, c === insertModifierControl {
            guard Self.modifiers.indices.contains(c.selectedSegment) else { return }
            let word = Self.modifiers[c.selectedSegment]
            key = "mouse_insert_modifier"
            value = (word == "off" && values[key] == "none") ? "none" : word
        } else if let c = sender as? CapsuleSegments, c === insertSplitControl {
            guard Self.insertSplits.indices.contains(c.selectedSegment) else { return }
            key = "mouse_insert_split"
            value = Self.insertSplits[c.selectedSegment]
        } else {
            return
        }
        save(key, value)
    }

    private func colorChanged() {
        guard let current = values["border_color"] else { return }
        // hexString gives "#rrggbb"; cberryrc keeps it without "#", in the file's letter case,
        // with the alpha byte (RRGGBBAA) kept as it was.
        var hex = String(borderWell.color.hexString.dropFirst())
        if current == current.uppercased() { hex = hex.uppercased() }
        if current.count == 8 { hex += String(current.suffix(2)) }
        borderHex.stringValue = hex
        save("border_color", hex)
    }

    private func save(_ key: String, _ value: String) {
        do {
            if try CberryRc.write(key, value) {
                values[key] = value
                status.stringValue = "Saved: cberry config \(key) \(value). Running cberry reload…"
                reload(after: "cberry config \(key) \(value)")
            }
        } catch {
            status.stringValue = "Could not save \(key): \(error.localizedDescription)"
        }
    }

    // MARK: - Key combos

    @objc private func bindFieldChanged(_ sender: NSTextField) {
        saveBind(sender.tag, sender.stringValue)
    }

    /// Checks the combo and writes it into the bind's line; on any problem the field goes back to the
    /// combo in the file and the reason is shown. Nothing is written when the combo did not change.
    private func saveBind(_ index: Int, _ text: String) {
        guard bindEntries.indices.contains(index), bindFields.indices.contains(index) else { return }
        let bind = bindEntries[index]
        let field = bindFields[index]
        if text.trimmingCharacters(in: .whitespaces) == bind.keys {
            field.stringValue = bind.keys
            return
        }
        do {
            let combo = try CberryRc.checkCombo(text, forLine: bind.line, in: bindEntries)
            if combo == bind.keys {
                field.stringValue = bind.keys
                return
            }
            if try CberryRc.setBindCombo(line: bind.line, from: bind.combo, to: combo) {
                let written = combo + (bind.passthrough ? " ->" : "")
                bindEntries[index] = CberryBind(line: bind.line, combo: written, command: bind.command)
                field.stringValue = combo
                status.stringValue = "Saved: \(combo). Running cberry reload…"
                reload(after: "cberry bind '\(written) : \(bind.command)'", bindChange: true)
            }
        } catch {
            field.stringValue = bind.keys
            status.stringValue = "Not saved: \(error.localizedDescription)"
        }
    }

    /// Record: the next key down in the app becomes the combo of that bind. Pressing Record again cancels.
    @objc private func recordBind(_ sender: NSButton) {
        let index = sender.tag
        if recordingIndex == index {
            stopRecording()
            status.stringValue = "Recording cancelled."
            return
        }
        stopRecording()
        guard bindEntries.indices.contains(index) || index == Self.newBindIndex else { return }
        // End editing in any field first, so the key press is not typed into it.
        window?.makeFirstResponder(nil)
        recordingIndex = index
        sender.title = "Press keys…"
        status.stringValue = index == Self.newBindIndex
            ? "Press the combo for the new bind. Escape cancels."
            : "Press the new combo for \"\(Self.describe(bindEntries[index].command))\". Escape cancels."
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, let i = self.recordingIndex else { return event }
            self.finishRecording(i, event)
            return nil
        }
    }

    private func finishRecording(_ index: Int, _ event: NSEvent) {
        stopRecording()
        if event.keyCode == 53 {  // Escape
            status.stringValue = "Recording cancelled."
            return
        }
        do {
            let combo = try Self.combo(from: event)
            if index == Self.newBindIndex {
                newComboField.stringValue = combo
                status.stringValue = "Combo \(combo). Now type the command and press Add."
                window?.makeFirstResponder(newCommandField)
                return
            }
            if bindFields.indices.contains(index) { bindFields[index].stringValue = combo }
            saveBind(index, combo)
        } catch {
            status.stringValue = "Not saved: \(error.localizedDescription)"
        }
    }

    /// Removes the key monitor (if any) and puts the Record button back.
    private func stopRecording() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
        if let i = recordingIndex, bindButtons.indices.contains(i) {
            bindButtons[i].title = "Record"
        }
        if recordingIndex == Self.newBindIndex { newRecordButton.title = "Record" }
        recordingIndex = nil
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        // Leaving the page (another sidebar item) ends a recording that is still waiting for a key.
        if newWindow == nil { stopRecording() }
    }

    /// Key codes cranberry knows by name.
    private static let namedKeys: [UInt16: String] = [
        36: "return", 48: "tab", 49: "space", 51: "backspace", 117: "delete",
        115: "home", 119: "end", 116: "pageup", 121: "pagedown",
        123: "left", 124: "right", 125: "down", 126: "up",
        122: "f1", 120: "f2", 99: "f3", 118: "f4", 96: "f5", 97: "f6", 98: "f7", 100: "f8",
        101: "f9", 109: "f10", 103: "f11", 111: "f12", 105: "f13", 107: "f14", 113: "f15",
        106: "f16", 64: "f17", 79: "f18", 80: "f19", 90: "f20",
    ]
    /// Keys macOS reports with the fn flag set whether or not fn is held.
    private static let fnKeys: Set<UInt16> = [
        115, 119, 116, 121, 117, 123, 124, 125, 126,
        122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90,
    ]

    /// The cranberry spelling of a key press: modifiers (alt + shift + ctrl = meh, all four = hyper), " - ", the key.
    private static func combo(from event: NSEvent) throws -> String {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let key: String
        if let name = namedKeys[event.keyCode] {
            key = name
        } else {
            let typed = event.characters(byApplyingModifiers: [])?.lowercased() ?? ""
            if typed.range(of: "^[a-z0-9]$", options: .regularExpression) != nil {
                key = typed
            } else {
                // Any other key (punctuation, a non-Latin letter) by its key code, which does not
                // depend on the keyboard layout: / is 0x2c.
                key = String(format: "0x%02x", event.keyCode)
            }
        }
        let cmd = flags.contains(.command)
        let alt = flags.contains(.option)
        let ctrl = flags.contains(.control)
        let shift = flags.contains(.shift)
        // macOS sets the fn flag on every arrow, function and navigation key press; cranberry ignores it there.
        let fn = flags.contains(.function) && !fnKeys.contains(event.keyCode)
        var mods: [String] = []
        if cmd && alt && shift && ctrl {
            mods = ["hyper"]
        } else if alt && shift && ctrl {
            mods = ["meh"]
        } else {
            if cmd { mods.append("cmd") }
            if ctrl { mods.append("ctrl") }
            if shift { mods.append("shift") }
            if alt { mods.append("alt") }
        }
        if fn { mods.append("fn") }
        guard !mods.isEmpty else {
            throw ConfigFileError.rejected("Hold at least one modifier (alt, cmd, ctrl, shift or fn) with the key.")
        }
        return mods.joined(separator: " + ") + " - " + key
    }

    // MARK: - Adding, editing and deleting binds

    /// The "Add a bind" card: combo field, Record, command field and Add.
    private func makeAddBindCard() -> NSView {
        newComboField.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        newComboField.placeholderString = "alt - g"
        newComboField.widthAnchor.constraint(equalToConstant: 150).isActive = true
        newRecordButton.target = self
        newRecordButton.action = #selector(recordBind(_:))
        newRecordButton.tag = Self.newBindIndex
        newRecordButton.widthAnchor.constraint(equalToConstant: 90).isActive = true
        newCommandField.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        newCommandField.placeholderString = "command, e.g. open -a Safari"
        newCommandField.target = self
        newCommandField.action = #selector(addBind(_:))
        // Return adds; leaving the field does not.
        newCommandField.cell?.sendsActionOnEndEditing = false
        newCommandField.widthAnchor.constraint(greaterThanOrEqualToConstant: 200).isActive = true
        newCommandField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        addBindButton.target = self
        addBindButton.action = #selector(addBind(_:))
        addBindButton.bezelStyle = .rounded
        let fields = NSStackView()
        fields.orientation = .horizontal
        fields.alignment = .centerY
        fields.spacing = 10
        fields.distribution = .fill
        fields.setViews([newComboField, newRecordButton, newCommandField], in: .leading)
        return CardView(rows: [PageKit.row(left: fields, controls: [addBindButton])])
    }

    /// Reads the binds from cberryrc again and rebuilds their rows.
    private func refreshBinds() {
        stopRecording()
        do {
            let lines = try CberryRc.file.readLines()
            bindEntries = CberryRc.bindEntries(in: lines)
            otherBinds = CberryRc.otherBinds(in: lines)
            readError = nil
        } catch {
            bindEntries = []
            otherBinds = []
            readError = error.localizedDescription
        }
        buildBindRows()
    }

    @objc private func addBind(_ sender: Any?) {
        stopRecording()
        do {
            let combo = try CberryRc.addBind(combo: newComboField.stringValue, command: newCommandField.stringValue)
            let command = newCommandField.stringValue.trimmingCharacters(in: .whitespaces)
            newComboField.stringValue = ""
            newCommandField.stringValue = ""
            refreshBinds()
            status.stringValue = "Added \(combo). Running cberry reload…"
            reload(after: "cberry bind '\(combo) : \(command)'", bindChange: true)
        } catch {
            status.stringValue = "Not added: \(error.localizedDescription)"
        }
    }

    /// Edit: asks for the new command in a sheet and writes it into that bind's line.
    @objc private func editBindCommand(_ sender: NSButton) {
        let index = sender.tag
        guard bindEntries.indices.contains(index), let window = window else { return }
        stopRecording()
        let bind = bindEntries[index]
        let alert = NSAlert()
        alert.messageText = "Command for \(bind.keys)"
        alert.informativeText = "A cberry command (cberry focus left) or a shell command. No single quotes."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        let field = NSTextField(string: bind.command)
        field.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        field.frame = NSRect(x: 0, y: 0, width: 360, height: 24)
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        alert.beginSheetModal(for: window) { [weak self] response in
            guard let self = self, response == .alertFirstButtonReturn else { return }
            do {
                if try CberryRc.setBindCommand(line: bind.line, combo: bind.combo, from: bind.command,
                                               to: field.stringValue) {
                    self.refreshBinds()
                    self.status.stringValue = "Saved. Running cberry reload…"
                    self.reload(after: "cberry bind '\(bind.combo) : \(field.stringValue)'", bindChange: true)
                }
            } catch {
                self.refreshBinds()
                self.status.stringValue = "Not saved: \(error.localizedDescription)"
            }
        }
    }

    @objc private func deleteBind(_ sender: NSButton) {
        let index = sender.tag
        guard bindEntries.indices.contains(index) else { return }
        let bind = bindEntries[index]
        do {
            try CberryRc.deleteBind(line: bind.line, combo: bind.combo, command: bind.command)
            refreshBinds()
            status.stringValue = "Deleted \(bind.keys) (\(bind.command)). Running cberry reload…"
            reload(after: "deleted \(bind.keys)", bindChange: true)
        } catch {
            refreshBinds()
            status.stringValue = "Not deleted: \(error.localizedDescription)"
        }
    }

    // MARK: - cberry reload

    /// Runs `cberry reload` (CberryRc.reload) and shows the result in the status line.
    /// `bindChange`: the success message is the short "Saved. Reloaded cranberry." used for key combos.
    private func reload(after saved: String, bindChange: Bool = false) {
        CberryRc.reload { [weak self] result in
            let message: String
            switch result {
            case .done:
                message = bindChange ? "Saved. Reloaded cranberry." : "Saved: \(saved). cberry reload done."
            case .failed(let code, let output):
                let detail = output.isEmpty ? "" : ": \(output)"
                message = "Saved: \(saved). cberry reload exited with code \(code)\(detail)"
            case .notStarted(let reason):
                message = "Saved: \(saved). cberry reload could not be started: \(reason)"
            case .notInUse:
                message = "Saved: \(saved). cberry uses it once you switch back to it."
            }
            self?.status.stringValue = message
        }
    }
}
