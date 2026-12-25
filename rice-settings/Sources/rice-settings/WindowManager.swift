import Foundation

/// The two window managers of the rice and the script that switches between them (~/bin/rice-wm).
enum WindowManager: String, CaseIterable {
    case cberry
    case paneru

    private static let script = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("bin/rice-wm")

    /// The one in use, as rice-wm reports it; cberry when the script is missing or fails.
    static var current: WindowManager {
        guard let result = try? run([]), result.code == 0 else { return .cberry }
        return WindowManager(rawValue: result.output) ?? .cberry
    }

    static var paneruPath: String? {
        // The same order as rice-wm: the patched build of the rice first.
        [FileManager.default.homeDirectoryForCurrentUser.path + "/bin/paneru",
         "/opt/homebrew/bin/paneru", "/usr/local/bin/paneru"]
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// Stops the other one and starts `wm`, off the main thread. `completion` gets nil when it worked,
    /// otherwise what rice-wm printed; it is called on the main thread.
    static func use(_ wm: WindowManager, completion: @escaping (String?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let problem: String?
            do {
                let result = try run([wm.rawValue])
                if result.code == 0 {
                    problem = nil
                } else {
                    // The reason is the last "rice-wm: ..." line; the tools print their own lines around it.
                    let lines = result.output.components(separatedBy: "\n")
                    problem = lines.last { $0.hasPrefix("rice-wm: ") }.map { String($0.dropFirst(9)) }
                        ?? "rice-wm exited with code \(result.code): \(result.output)"
                }
            } catch {
                problem = "~/bin/rice-wm could not be started (\(error.localizedDescription)). Run install.sh."
            }
            DispatchQueue.main.async { completion(problem) }
        }
    }

    private static func run(_ arguments: [String]) throws -> (code: Int32, output: String) {
        let process = Process()
        process.executableURL = script
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return (process.terminationStatus, output)
    }
}

/// One `bind("KEYS", ACTION)  -- DESCRIPTION` line of init.lua.
struct PaneruBind {
    let keys: String
    let action: String
    let description: String
}

/// ~/.config/paneru/init.lua, read only: the binds to list.
enum PaneruConf {
    static let file = ConfigFile(".config/paneru/init.lua")

    /// Groups: 1 the keys, 2 the action (a quoted paneru command or a Lua call), 3 the description.
    private static let bindPattern = try! NSRegularExpression(
        pattern: #"^\s*bind\(\s*"([^"]+)"\s*,\s*(.+?)\s*\)\s*(?:--\s*(.*\S))?\s*$"#)

    static func binds(in lines: [String]) -> [PaneruBind] {
        lines.compactMap { line in
            let ns = line as NSString
            guard let m = bindPattern.firstMatch(in: line, range: NSRange(location: 0, length: ns.length)) else {
                return nil
            }
            var action = ns.substring(with: m.range(at: 2))
            if action.count >= 2, action.hasPrefix("\""), action.hasSuffix("\"") {
                action = String(action.dropFirst().dropLast())
            }
            let description = m.range(at: 3).location == NSNotFound ? action : ns.substring(with: m.range(at: 3))
            return PaneruBind(keys: ns.substring(with: m.range(at: 1)), action: action, description: description)
        }
    }
}
