import Foundation

// MARK: - Process Watcher

/// Polls for process start/stop events and logs them to stdout.
public class ProcessWatcher {

    // MARK: - State

    private let names: [String]
    private let interval: Double
    private var previousSnapshot: [String: Set<Int32>] = [:]
    private var isFirstTick = true
    private var timer: DispatchSourceTimer?

    // MARK: - Init

    public init(names: [String], interval: Double) {
        self.names = names
        self.interval = interval
    }

    // MARK: - Start

    /// Begin polling. Blocks via `dispatchMain()` in caller — call this once.
    public func start() {
        let queue = DispatchQueue(label: "com.procwatch.poller", qos: .userInitiated)
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now(), repeating: interval)
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
    }

    // MARK: - Tick (internal, also used by tests via injected snapshot)

    /// One poll cycle. Exposed as `internal` so tests can call it with injected data.
    func tick() {
        let current = ProcessScanner.scan(names: names)
        processDiff(current: current)
        previousSnapshot = current
        isFirstTick = false
    }

    /// Diff two snapshots and emit log events. Separated for testability.
    func processDiff(current: [String: Set<Int32>]) {
        if isFirstTick {
            // Emit RUNNING (yellow) for everything alive at startup
            for name in names.sorted() {
                guard let pids = current[name] else { continue }
                for pid in pids.sorted() {
                    Logger.event("RUNNING", color: .yellow, name: name, pid: pid)
                }
            }
            return
        }

        // Detect new PIDs (STARTED)
        for name in names.sorted() {
            let prev = previousSnapshot[name] ?? []
            let curr = current[name] ?? []
            for pid in curr.subtracting(prev).sorted() {
                Logger.event("STARTED", color: .green, name: name, pid: pid)
            }
        }

        // Detect gone PIDs (STOPPED)
        for name in names.sorted() {
            let prev = previousSnapshot[name] ?? []
            let curr = current[name] ?? []
            for pid in prev.subtracting(curr).sorted() {
                Logger.event("STOPPED", color: .red, name: name, pid: pid)
            }
        }
    }
}
