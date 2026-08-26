import Darwin

// MARK: - ANSI Color

/// ANSI terminal color codes. Color is automatically disabled when stdout is not a TTY.
public enum ANSIColor: String {
    case green  = "\u{001B}[32m"
    case red    = "\u{001B}[31m"
    case yellow = "\u{001B}[33m"
    case reset  = "\u{001B}[0m"

    // MARK: - TTY gate

    /// Set once at startup. True when stdout is an interactive terminal.
    public static var enabled: Bool = isatty(STDOUT_FILENO) != 0

    /// Wrap `text` in this color's escape codes if color is enabled, otherwise return plain text.
    public func apply(_ text: String) -> String {
        guard ANSIColor.enabled else { return text }
        return "\(self.rawValue)\(text)\(ANSIColor.reset.rawValue)"
    }
}
