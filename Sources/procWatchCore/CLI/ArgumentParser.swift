import Foundation

// MARK: - Parsed Args

public struct ParsedArgs {
    public let processNames: [String]
    public let interval: Double

    public init(processNames: [String], interval: Double) {
        self.processNames = processNames
        self.interval = interval
    }
}

// MARK: - Argument Parser

public enum ArgumentParser {

    private static let version = "1.0.0"

    private static let usage = """
    Usage: procWatch [--interval <seconds>] [--version] [--help] <ProcessName> [ProcessName ...]

    Monitor processes and log start/stop events to stdout.

    Arguments:
      <ProcessName>           One or more process names to watch (exact match)

    Options:
      --interval <seconds>    Poll interval in seconds (default: 1.0, e.g. 0.5)
      --version               Print version and exit
      --help                  Print this help and exit

    Examples:
      procWatch Xcode Safari
      procWatch --interval 0.5 Xcode
      procWatch --interval 2 Xcode Safari Terminal

    Config file fallback:
      If no process names are given on the command line, procWatch reads from
      ~/.config/procwatch/config (one process name per line, # comments ignored).
    """

    /// Parse the given argument array (defaults to CommandLine.arguments minus argv[0]).
    /// Returns nil if the caller should exit 0 (--help / --version / parse error).
    public static func parse(_ args: [String] = Array(CommandLine.arguments.dropFirst())) -> ParsedArgs? {
        var names: [String] = []
        var interval: Double = 1.0
        var i = 0

        while i < args.count {
            let arg = args[i]
            switch arg {
            case "--help", "-h":
                print(usage)
                return nil
            case "--version", "-v":
                print("procWatch \(version)")
                return nil
            case "--interval", "-i":
                i += 1
                guard i < args.count else {
                    fputs("[procWatch] error: --interval requires a value (e.g. --interval 0.5)\n", stderr)
                    return nil
                }
                guard let parsed = Double(args[i]), parsed > 0 else {
                    fputs("[procWatch] error: --interval value '\(args[i])' is not a valid positive number\n", stderr)
                    return nil
                }
                interval = parsed
            default:
                if arg.hasPrefix("-") {
                    fputs("[procWatch] error: unknown option '\(arg)'. Use --help for usage.\n", stderr)
                    return nil
                }
                names.append(arg)
            }
            i += 1
        }

        return ParsedArgs(processNames: names, interval: interval)
    }
}
