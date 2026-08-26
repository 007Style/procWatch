# procWatch 👁

> **Real-time process start/stop monitoring for macOS — with color.**

[![Swift](https://img.shields.io/badge/Swift-5.9+-orange?logo=swift)](https://swift.org)
[![macOS](https://img.shields.io/badge/macOS-13%2B-blue?logo=apple)](https://www.apple.com/macos)
[![SPM](https://img.shields.io/badge/Swift_Package_Manager-compatible-brightgreen)](https://swift.org/package-manager)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

---

`procWatch` is a zero-dependency macOS CLI tool that watches a list of process names and logs a timestamped line to stdout whenever a watched process **starts** or **stops**. It runs as a foreground daemon until you hit Ctrl-C.

Color output works in the terminal and disappears cleanly when you pipe to a file or another tool.

```
[procWatch] 2025-08-11 14:31:58  watching: Xcode, Safari  (interval: 1s)
[procWatch] 2025-08-11 14:31:58  RUNNING   Xcode                 PID 4821
[procWatch] 2025-08-11 14:32:01  STARTED   Safari                PID 8834
[procWatch] 2025-08-11 14:33:45  STOPPED   Safari                PID 8834
[procWatch] 2025-08-11 14:35:12  STARTED   Xcode                 PID 9102
```

---

## Features

- 🟡 **RUNNING** — shows processes already alive when you attach the watcher (yellow)
- 🟢 **STARTED** — fires the moment a new process appears (green)
- 🔴 **STOPPED** — fires the moment a process disappears (red)
- 🎨 **Smart color** — ANSI color in the terminal, plain text when piped
- ⏱ **Configurable poll interval** — default 1s, supports sub-second (e.g. `--interval 0.5`)
- 📋 **Config file fallback** — put your watch list in `~/.config/procwatch/config`
- 🔗 **Pipeable** — pure stdout, one line per event, pipe to `grep`, `tee`, `logger`, anything
- ⚡ **Zero dependencies** — pure Swift stdlib + Darwin, no package bloat
- 🧪 **22 unit tests** — XCTest suite covering all core logic

---

## Installation

### Download (macOS 13+)

Grab the latest DMG from the [Releases](https://github.com/daneyand/procWatch/releases) page, open it, and copy `procWatch` to `/usr/local/bin`.

### Build from source

```bash
git clone https://github.com/daneyand/procWatch.git
cd procWatch
swift build --configuration release
cp .build/release/procWatch /usr/local/bin/procWatch
```

### Using the build script

```bash
./scripts/build.sh
cp .build/release/procWatch /usr/local/bin/procWatch
```

---

## Usage

```
procWatch [--interval <seconds>] [--version] [--help] <ProcessName> [ProcessName ...]
```

| Argument | Description |
|---|---|
| `<ProcessName>` | One or more exact process names to watch |
| `--interval <n>` | Poll interval in seconds (default: `1.0`, e.g. `0.5`) |
| `--version` | Print version and exit |
| `--help` | Print usage and exit |

### Examples

```bash
# Watch Xcode and Safari at default 1-second interval
procWatch Xcode Safari

# Watch at 500ms for snappier response
procWatch --interval 0.5 Xcode

# Watch multiple processes, fast interval
procWatch --interval 0.5 Xcode Safari Terminal Slack

# Pipe to a log file (color is suppressed automatically)
procWatch Xcode >> ~/procwatch.log

# Run in background, log to file
nohup procWatch Xcode Safari > ~/procwatch.log 2>&1 &
```

---

## Config file

If no process names are given on the command line, `procWatch` reads from:

```
~/.config/procwatch/config
```

Format — one process name per line, `#` comments and blank lines ignored:

```
# Processes I care about
Xcode
Safari
Slack

# Uncomment to also watch Terminal
# Terminal
```

CLI arguments always take precedence over the config file.

---

## Output format

```
[procWatch] YYYY-MM-DD HH:MM:SS  VERB      ProcessName           PID ####
```

| Verb | Color | Meaning |
|------|-------|---------|
| `RUNNING` | 🟡 Yellow | Process was already running when procWatch started |
| `STARTED` | 🟢 Green | Process appeared during the watch session |
| `STOPPED` | 🔴 Red | Process disappeared during the watch session |

Color is controlled via `isatty()` — automatically disabled when stdout is not a terminal.

---

## Project structure

```
procWatch/
├── Package.swift                         # SPM manifest
├── Sources/
│   ├── procWatch/
│   │   └── main.swift                    # Entry point, SIGINT handler
│   └── procWatchCore/                    # Shared library (testable)
│       ├── CLI/
│       │   └── ArgumentParser.swift      # --interval, --help, --version
│       ├── Models/
│       │   ├── ConfigLoader.swift        # ~/.config/procwatch/config
│       │   ├── ProcessScanner.swift      # pgrep -x wrapper
│       │   └── ProcessWatcher.swift      # Polling loop + diff engine
│       └── Output/
│           ├── ANSIColor.swift           # TTY-gated ANSI colors
│           └── Logger.swift              # Timestamped, column-aligned output
├── Tests/
│   └── procWatchTests/
│       ├── ArgumentParserTests.swift     # 11 tests
│       ├── ConfigLoaderTests.swift       # 4 tests
│       └── ProcessWatcherTests.swift     # 6 tests
└── scripts/
    ├── build.sh                          # Release build + tests
    └── release.sh                        # DMG + GitHub Release
```

---

## Running tests

```bash
swift test

# Run a single test
swift test --filter procWatchTests/testNamesOnly
```

---

## Contributing

1. Fork the repo
2. Create a feature branch: `git checkout -b feature/my-feature`
3. Run `swift test` — all 22 tests must pass
4. Open a pull request

---

## Requirements

- macOS 13 (Ventura) or later
- Swift 5.9+ (included with Xcode 15+)

---

## License

MIT — see [LICENSE](LICENSE) for details.

---

*From the minds of IBM Bob & Daneyand*
