import AppKit

/// Overview: the start page. Which build of the rice this is (version, commit, build time, macOS)
/// and which of its command-line parts are installed in ~/bin.
/// The commit and build time are written into the app's Info.plist by install.sh and build.sh.
final class OverviewPage: NSView {
    private let updateLabel = NSTextField(wrappingLabelWithString: "Not checked yet.")
    private let checkButton = NSButton(title: "Check", target: nil, action: nil)
    private let updateButton = NSButton(title: "Update", target: nil, action: nil)
    private let status = NSTextField(wrappingLabelWithString: "")
    /// The checkout install.sh was run from (it writes the path into this file).
    private static let repoFile = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".local/state/monochrome-macos-rice/repo")
    private var checked = false
    private var checking = false

    /// The parts installed into ~/bin, in the order of the installer's steps, with an icon each.
    private static let parts: [(name: String, symbol: String)] = [
        ("cberry", "square.grid.2x2"),
        ("musicplayer", "music.note"),
        ("sysviz", "waveform"),
        ("wallpicker", "photo.on.rectangle"),
        ("on-desktop", "desktopcomputer"),
        ("rice-wm", "arrow.left.arrow.right"),
    ]

    init() {
        super.init(frame: .zero)
        build()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private func build() {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "unknown"
        let commit = info["RiceBuildCommit"] as? String ?? "unknown"
        let built = info["RiceBuildDate"] as? String ?? "unknown"

        let buildCard = CardView(rows: [
            Self.infoRow("Version", version, symbol: "tag"),
            Self.infoRow("Commit", commit, symbol: "number"),
            Self.infoRow("Built", built, symbol: "clock"),
            Self.infoRow("macOS", ProcessInfo.processInfo.operatingSystemVersionString, symbol: "laptopcomputer"),
        ])

        let home = FileManager.default.homeDirectoryForCurrentUser
        let installedCard = CardView(rows: Self.parts.map { part -> NSView in
            let present = FileManager.default.fileExists(atPath: home.appendingPathComponent("bin/\(part.name)").path)
            let state = NSTextField(labelWithString: present ? "Installed" : "Missing")
            state.font = .systemFont(ofSize: 13, weight: .medium)
            state.textColor = present ? .labelColor : .secondaryLabelColor
            return PageKit.settingRow(part.name, "~/bin/\(part.name)", [state], symbol: part.symbol)
        })

        checkButton.target = self
        checkButton.action = #selector(checkForUpdates(_:))
        checkButton.bezelStyle = .rounded
        updateButton.target = self
        updateButton.action = #selector(runUpdate(_:))
        updateButton.bezelStyle = .rounded
        updateButton.isEnabled = false
        updateLabel.font = .systemFont(ofSize: 12)
        updateLabel.textColor = .secondaryLabelColor
        let repoLabel = NSTextField(labelWithString: Self.repoDir()?.path ?? "unknown: run install.sh once")
        repoLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        repoLabel.textColor = .secondaryLabelColor
        repoLabel.lineBreakMode = .byTruncatingMiddle
        repoLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let updatesCard = CardView(rows: [
            PageKit.settingRow("Checkout", "", [repoLabel], symbol: "folder"),
            PageKit.settingRow("GitHub", "", [checkButton, updateButton], detailLabel: updateLabel,
                               symbol: "arrow.triangle.2.circlepath"),
        ])

        let tabs = [
            PageTab(name: "Overview",
                    subtitle: "What this build is and which parts are installed",
                    sections: [
                        PageKit.section("Build",
                                        "Written when the app is built: install.sh or setup --build.",
                                        [buildCard]),
                        PageKit.section("Updates",
                                        "Checked when the app opens: new commits on GitHub, and commits the installed build "
                                            + "does not have yet. Update runs install.sh --update in kitty: it pulls what is "
                                            + "new, rebuilds what changed and opens this app again.",
                                        [updatesCard]),
                        PageKit.section("Installed",
                                        "Files in ~/bin. A missing part was not built; the installer prints a warning for it.",
                                        [installedCard]),
                    ]),
        ]
        PageKit.embed(TabbedPageView(title: "Overview", tabs: tabs, status: status, kicker: "Rice Settings"), in: self)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // Once per launch, when the page is first shown.
        if window != nil && !checked { checkForUpdates(nil) }
    }

    // MARK: - Updates

    private static func repoDir() -> URL? {
        guard let text = try? String(contentsOf: repoFile, encoding: .utf8) else { return nil }
        let path = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty, FileManager.default.fileExists(atPath: path + "/install.sh") else { return nil }
        return URL(fileURLWithPath: path)
    }

    /// Runs git in the checkout; returns the exit code and the trimmed output (stdout and stderr).
    private static func git(_ repo: URL, _ args: [String]) -> (code: Int32, out: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git", "-C", repo.path] + args
        var env = ProcessInfo.processInfo.environment
        env["GIT_TERMINAL_PROMPT"] = "0"
        // Apps opened from the Dock get a short PATH; Homebrew's git comes first when it is there.
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:" + (env["PATH"] ?? "/usr/bin:/bin")
        process.environment = env
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            return (-1, error.localizedDescription)
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let out = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return (process.terminationStatus, out)
    }

    /// Fetches the checkout's upstream and counts the commits it does not have yet. In the background.
    @objc private func checkForUpdates(_ sender: Any?) {
        guard !checking else { return }
        checked = true
        guard let repo = Self.repoDir() else {
            updateLabel.stringValue = "The checkout is not known: run ./install.sh from it once."
            return
        }
        checking = true
        checkButton.isEnabled = false
        updateButton.isEnabled = false
        updateLabel.stringValue = "Checking GitHub…"
        // The commit this app was built from (install.sh writes it into Info.plist). The checkout can be
        // newer than the installed build, e.g. after a git pull without ./install.sh.
        let built = Bundle.main.infoDictionary?["RiceBuildCommit"] as? String ?? ""
        DispatchQueue.global(qos: .userInitiated).async {
            let fetch = OverviewPage.git(repo, ["fetch", "--quiet"])
            let count = OverviewPage.git(repo, ["rev-list", "--count", "HEAD..@{u}"])
            let log = OverviewPage.git(repo, ["log", "--oneline", "--no-decorate", "-n", "5", "HEAD..@{u}"])
            let dirty = OverviewPage.git(repo, ["status", "--porcelain", "--untracked-files=no"])
            // Commits on GitHub that the installed build does not have; -1 when the build commit is unknown.
            var behind = -1
            var behindLog = ""
            if !built.isEmpty, built != "unknown",
               OverviewPage.git(repo, ["cat-file", "-e", built + "^{commit}"]).code == 0 {
                behind = Int(OverviewPage.git(repo, ["rev-list", "--count", built + "..@{u}"]).out) ?? -1
                behindLog = OverviewPage.git(repo, ["log", "--oneline", "--no-decorate", "-n", "5",
                                                    built + "..@{u}"]).out
            }
            DispatchQueue.main.async {
                self.checking = false
                self.checkButton.isEnabled = true
                if fetch.code != 0 {
                    self.updateLabel.stringValue = "Could not reach GitHub: \(fetch.out)"
                    return
                }
                guard count.code == 0, let n = Int(count.out) else {
                    self.updateLabel.stringValue = "Could not compare with GitHub: \(count.out)"
                    return
                }
                if n == 0 {
                    if behind > 0 {
                        // Nothing to pull, but the checkout holds commits that were never installed.
                        self.updateLabel.stringValue = "The installed build (\(built)) is \(behind) commit"
                            + "\(behind == 1 ? "" : "s") behind GitHub; the checkout already has them:\n\(behindLog)"
                        self.updateButton.isEnabled = true
                    } else {
                        self.updateLabel.stringValue = behind == 0
                            ? "Up to date: the installed build is the newest commit on GitHub."
                            : "The checkout is up to date with GitHub."
                    }
                    return
                }
                var text = "\(n) new commit\(n == 1 ? "" : "s") on GitHub:\n\(log.out)"
                if !dirty.out.isEmpty {
                    text += "\nThe checkout has local changes; the update stops if they clash with the new commits."
                }
                self.updateLabel.stringValue = text
                self.updateButton.isEnabled = true
            }
        }
    }

    /// Opens kitty running install.sh --update in the checkout, then quits: the installer rebuilds
    /// this app and opens it again when it is done.
    @objc private func runUpdate(_ sender: Any?) {
        guard let repo = Self.repoDir() else { return }
        let script = "cd \"$1\" && ./install.sh --update; echo; echo 'Press Return to close.'; read -r"
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        // A login zsh, so Homebrew is on PATH (install.sh puts brew shellenv into ~/.zprofile).
        process.arguments = ["-na", "kitty", "--args", "/bin/zsh", "-l", "-c", script, "zsh", repo.path]
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                status.stringValue = "Could not open kitty (open exited with \(process.terminationStatus))."
                return
            }
            NSApp.terminate(nil)
        } catch {
            status.stringValue = "Could not open kitty: \(error.localizedDescription)"
        }
    }

    /// A card row with a value on the right; the value is cut at the tail when the window is narrow.
    private static func infoRow(_ title: String, _ value: String, symbol: String) -> NSView {
        let label = NSTextField(labelWithString: value)
        label.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        label.textColor = .secondaryLabelColor
        label.alignment = .right
        label.lineBreakMode = .byTruncatingTail
        label.maximumNumberOfLines = 1
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return PageKit.settingRow(title, "", [label], symbol: symbol)
    }
}
