import Foundation

// MARK: - Process Scanner

/// Scans for running processes matching the given names using `pgrep -x`.
public enum ProcessScanner {

    /// Returns a mapping of `processName → set of PIDs` for all currently running
    /// processes whose names exactly match one of the provided names.
    public static func scan(names: [String]) -> [String: Set<Int32>] {
        var result: [String: Set<Int32>] = [:]
        for name in names {
            let pids = pgrep(name: name)
            if !pids.isEmpty {
                result[name] = pids
            }
        }
        return result
    }

    // MARK: - Private

    /// Runs `pgrep -x <name>` and returns the set of matching PIDs.
    private static func pgrep(name: String) -> Set<Int32> {
        let proc = Process()
        let pipe = Pipe()

        proc.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        proc.arguments = ["-x", name]
        proc.standardOutput = pipe
        proc.standardError = Pipe() // suppress pgrep's stderr

        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            return []
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else { return [] }

        let pids = output
            .split(separator: "\n")
            .compactMap { Int32($0.trimmingCharacters(in: .whitespaces)) }

        return Set(pids)
    }
}
