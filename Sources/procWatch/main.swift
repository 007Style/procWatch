import Foundation
import Darwin
import procWatchCore

// MARK: - Color gate (must be set before any Logger calls)

ANSIColor.enabled = isatty(STDOUT_FILENO) != 0

// MARK: - Parse args

guard let parsed = ArgumentParser.parse() else {
    exit(0)
}

// MARK: - Resolve process list (args take precedence, config is fallback)

var processNames = parsed.processNames
if processNames.isEmpty {
    processNames = ConfigLoader.load()
}

guard !processNames.isEmpty else {
    fputs("[procWatch] error: no processes specified. Use --help for usage.\n", stderr)
    exit(1)
}

// MARK: - Startup banner

Logger.banner(names: processNames, interval: parsed.interval)

// MARK: - SIGINT handler (Ctrl-C)

signal(SIGINT) { _ in
    Logger.stopped()
    exit(0)
}

// MARK: - Start watcher

let watcher = ProcessWatcher(names: processNames, interval: parsed.interval)
watcher.start()

dispatchMain()
