# procWatch Plan

## Overview

`procWatch` is a pure macOS CLI tool (Swift, SPM) that monitors a list of process names and prints a timestamped log line to stdout whenever a watched process starts or stops. It runs as a foreground daemon until killed with Ctrl-C.

**Stack:** Swift 5.9+, SPM, macOS 13+, zero external dependencies.
**Distribution:** DMG + GitHub Release asset, following sibling-project conventions.

**Color output (TTY-only — no color when piped):**
- 🟢 Green — `STARTED`
- 🔴 Red — `STOPPED`
- 🟡 Yellow — startup banner and the `[procWatch] watching N processes…` status line

**Startup behavior:** Already-running watched processes emit a yellow `RUNNING` event at launch (not `STARTED`) — most useful for programmers: you immediately see what's alive when you attach the watcher, without it looking like those processes just started.

**Poll interval:** Default 1 second, configurable via `--interval <seconds>` (accepts decimals, e.g. `0.5`).

---

## Sub-Tasks

---

### 1. Scaffold the SPM project

**Intent**  
Create the bare project skeleton — `Package.swift`, source tree, `Tests/` directory, and `scripts/` — mirroring the conventions of sibling projects (beeMon, procNow).

**Expected Outcomes**
- `swift build` succeeds and produces a runnable binary that exits immediately.
- `swift test` runs (zero tests is fine at this stage).
- Directory layout matches the sibling-project template.

**Todo List**
1. Create `procWatch/Package.swift` — executable target + test target, macOS 13 platform, no external deps.
2. Create `Sources/procWatch/main.swift` — stub that prints `[procWatch] starting…` and exits.
3. Create `Tests/procWatchTests/procWatchTests.swift` — empty XCTest file.
4. Create `scripts/build.sh` — `swift build --configuration release`, following `beeMon/scripts/build.sh` colour-output pattern (`tput`, green ✓ / red ✗).
5. Create `scripts/release.sh` — stub (fills in Sub-Task 5).

**Relevant Context**
- [`beeMon/Package.swift`](../beeMon/Package.swift) — reference manifest structure.
- [`beeMon/scripts/build.sh`](../beeMon/scripts/build.sh) — colour-output script pattern.

**Status:** [ ] pending

---

### 2. Config file support

**Intent**  
Define a simple config format (`~/.config/procwatch/config`) that lists process names to watch, one per line. CLI args take precedence; config file is the fallback when no args are given.

**Expected Outcomes**
- `ConfigLoader.swift` parses the config file into `[String]`.
- Lines starting with `#` and blank lines are ignored.
- If the file does not exist, an empty array is returned (not an error).
- Unit test covers: happy path, missing file, comment lines, blank lines.

**Todo List**
1. Create `Sources/procWatch/Models/ConfigLoader.swift`.
   - `static func load(from path: String = defaultPath) -> [String]`
   - Default path: `~/.config/procwatch/config` (expand `~` via `NSString.expandingTildeInPath`).
2. Add unit tests in `Tests/procWatchTests/ConfigLoaderTests.swift` using a temp file path.

**Relevant Context**
- No sibling project has a config file loader — this is new territory, keep it minimal.

**Status:** [ ] pending

---

### 3. Argument parsing & startup

**Intent**
Wire up CLI argument parsing so that process names can be passed directly as arguments, with config-file fallback, `--interval`, and `--help` / `--version` flags.

**Expected Outcomes**
- `procWatch Xcode Safari` watches those two processes at default 1s interval.
- `procWatch --interval 0.5 Xcode` polls every 500ms.
- `procWatch` with no args reads from config file (or prints a helpful error if config is also empty).
- `procWatch --help` prints usage and exits 0.
- `procWatch --version` prints `procWatch 1.0.0` and exits 0.
- `[procWatch]` log prefix on all output.

**Todo List**
1. Create `Sources/procWatch/CLI/ArgumentParser.swift`.
   - Parse `CommandLine.arguments`, extract `--interval <n>` (default `1.0`), strip `--help`/`--version`, return process names as `[String]` and interval as `Double`.
   - No external `ArgumentParser` library — hand-rolled, consistent with zero-deps philosophy.
2. Update `Sources/procWatch/main.swift` to:
   - Call `ArgumentParser.parse()`.
   - Fall back to `ConfigLoader.load()` if process list is empty.
   - Exit with usage message if still empty.
3. Add unit tests for `ArgumentParser` covering: names only, `--interval` flag, mixed order, `--help`.

**Relevant Context**
- [`procNow/`](../procNow/) uses minimal hand-rolled arg parsing in shell — same spirit here.
- Log prefix: `[procWatch]` (matches user-specified format).

**Status:** [ ] pending

---

### 4. Process monitor core

**Intent**
Implement the polling loop that detects process start and stop events for the watched names, and emits colored log lines to stdout in the exact format the user specified. Color is suppressed automatically when stdout is not a TTY (i.e. when piped).

**Expected Outcomes**
- Log line format: `[procWatch] YYYY-MM-DD HH:MM:SS STARTED  ProcessName     PID 1234`
- Green for `STARTED`, red for `STOPPED`, yellow for `RUNNING` (initial snapshot) and startup banner.
- Color disabled automatically when stdout is piped (`isatty(STDOUT_FILENO) == 0`).
- Configurable poll interval (passed in from `ArgumentParser`).
- Handles multiple PIDs for the same process name (e.g. multiple Terminal windows).
- At startup: existing watched processes emit a yellow `RUNNING` line (not `STARTED`).
- Graceful Ctrl-C exit — prints yellow `[procWatch] stopped.` and exits 0.

**Todo List**
1. Create `Sources/procWatch/Output/ANSIColor.swift`.
   - `enum ANSIColor` with cases `.red`, `.green`, `.yellow`, `.reset`.
   - `static var enabled: Bool` — set once at startup via `isatty(STDOUT_FILENO) != 0`.
   - `func apply(_ text: String) -> String` — wraps text in ANSI escape codes if enabled, otherwise returns plain text.
2. Create `Sources/procWatch/Models/ProcessScanner.swift`.
   - `static func scan(names: [String]) -> [String: Set<Int32>]` — returns `processName → set of PIDs` for currently running watched processes.
   - Use `pgrep -x <name>` via `Process` — simpler and more robust than raw Darwin API.
3. Create `Sources/procWatch/Models/ProcessWatcher.swift`.
   - Init takes `names: [String]`, `interval: Double`.
   - First `tick()` call emits `RUNNING` (yellow) for any already-live processes, then sets baseline snapshot.
   - Subsequent `tick()` calls diff against previous snapshot, emit `STARTED` (green) / `STOPPED` (red).
   - Runs on a `DispatchQueue` repeating timer using the configured interval.
4. Create `Sources/procWatch/Output/Logger.swift`.
   - `static func event(_ verb: String, color: ANSIColor, name: String, pid: Int32)` — formats and `print()`s the log line.
   - Timestamp via `DateFormatter` with format `yyyy-MM-dd HH:mm:ss`.
   - Column-aligns `verb` and `name` fields (pad to fixed width) to match the user's example format.
5. Update `main.swift`:
   - Set `ANSIColor.enabled` from `isatty`.
   - Print yellow startup banner: `[procWatch] watching: Xcode, Safari …  (interval: 1.0s)`.
   - Start `ProcessWatcher`, then call `dispatchMain()` to block.
6. Wire `signal(SIGINT, ...)` for Ctrl-C clean exit (print yellow `[procWatch] stopped.`, exit 0).
7. Add unit tests for `ProcessWatcher.tick()` using injected snapshots (no real `pgrep` calls in tests).

**Relevant Context**
- `beeMon` uses `proc_listallpids` / `proc_pidpath` from `Darwin` — reference [`beeMon/Sources/beeMon/Models/ProcessMonitor.swift`](../beeMon/Sources/beeMon/Models/ProcessMonitor.swift) if it exists.
- Log format (exact): `[procWatch] 2025-08-11 14:32:01 STARTED  Xcode          PID 8821`

**Status:** [ ] pending

---

### 5. Build script, DMG, and GitHub release

**Intent**  
Produce a distributable DMG and publish a GitHub Release with the DMG as a downloadable asset, following the conventions of all sibling projects. Release notes must be verbose and beautiful and must end with the required tagline.

**Expected Outcomes**
- `./scripts/build.sh` produces `.build/release/procWatch`.
- `./scripts/release.sh <version>` builds, packages a DMG, creates a GitHub Release via `gh`, and uploads the DMG as an asset.
- GitHub Release description is verbose and beautiful (feature list, usage, example output).
- Release description and README both end with: *From the minds of IBM Bob & Daneyand*

**Todo List**
1. Flesh out `scripts/build.sh` — release build, coloured output.
2. Create `scripts/release.sh <version>`:
   - Run `swift test` (fail fast).
   - Run `build.sh`.
   - Create a minimal `.app`-style wrapper or plain binary DMG (binary is fine for a CLI tool — use a `scripts/make_dmg.sh` that wraps the binary and a README).
   - `gh release create v<version> dist/procWatch-<version>.dmg --title "procWatch v<version>" --notes "$(cat release_notes.md)"`.
3. Write `README.md` — verbose, with badges, usage examples (including exact log output), config file format, install instructions.
   - Final line: *From the minds of IBM Bob & Daneyand*

**Relevant Context**
- [`beeMon/scripts/release.sh`](../beeMon/scripts/release.sh) — canonical release script pattern.
- `gh` is always authenticated — no login step needed.
- DMG must appear in the GitHub Releases section as a downloadable asset.

**Status:** [ ] pending

---

## Design Decisions

| Decision | Choice | Reason |
|----------|--------|--------|
| Language | Swift 5.9+ / SPM | Matches all sibling proc-* tools |
| Output | stdout only, pipeable | User explicitly chose log-only |
| Alert mechanism | None — pure log line | Keeps it composable |
| Poll interval | Default 1s, `--interval <n>` flag | Configurable, sensible default |
| Color strategy | ANSI via `isatty()` gate | Color in terminal, clean when piped |
| Startup snapshot verb | `RUNNING` (yellow) not `STARTED` | Distinguishes pre-existing vs new processes |
| Process detection | `pgrep -x` via `Process` | Simpler than raw Darwin API, same accuracy |
| Config format | Plain text, one name per line, `#` comments | Minimal, zero parsing library needed |
| Daemon strategy | `dispatchMain()` | Standard Swift CLI blocking pattern |
| Signal handling | `signal(SIGINT, ...)` | Clean shutdown message on Ctrl-C |
