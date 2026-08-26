import Foundation

// MARK: - Logger

/// Formats and prints procWatch event log lines to stdout.
public enum Logger {

    // MARK: - Constants

    private static let verbWidth  = 7  // "RUNNING" is longest verb
    private static let nameWidth  = 20 // column width for process name

    // MARK: - Timestamp

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    // MARK: - Event

    /// Print a single event line, e.g.:
    ///   [procWatch] 2025-08-11 14:32:01 STARTED  Xcode                PID 8821
    public static func event(_ verb: String, color: ANSIColor, name: String, pid: Int32) {
        let timestamp = formatter.string(from: Date())
        let paddedVerb = verb.padding(toLength: verbWidth, withPad: " ", startingAt: 0)
        let paddedName = name.padding(toLength: nameWidth, withPad: " ", startingAt: 0)
        let coloredVerb = color.apply(paddedVerb)
        let line = "[procWatch] \(timestamp) \(coloredVerb)  \(paddedName)  PID \(pid)"
        print(line)
    }

    // MARK: - Banner

    /// Print the yellow startup watching banner.
    public static func banner(names: [String], interval: Double) {
        let nameList = names.joined(separator: ", ")
        let intervalStr = interval.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(interval)) + "s"
            : String(interval) + "s"
        let text = "[procWatch] watching: \(nameList)  (interval: \(intervalStr))"
        print(ANSIColor.yellow.apply(text))
    }

    // MARK: - Stopped

    /// Print the yellow exit message.
    public static func stopped() {
        print(ANSIColor.yellow.apply("[procWatch] stopped."))
    }
}
