import Foundation

public enum ConfigLoader {
    public static let defaultPath = "~/.config/procwatch/config"

    /// Loads process names from a plain-text config file.
    /// - Lines beginning with `#` and blank lines are ignored.
    /// - Returns `[]` if the file does not exist (not an error).
    /// - Whitespace is trimmed from every line.
    public static func load(from path: String = defaultPath) -> [String] {
        let expanded = (path as NSString).expandingTildeInPath
        guard let contents = try? String(contentsOfFile: expanded, encoding: .utf8) else {
            return []
        }
        return contents
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    }
}
