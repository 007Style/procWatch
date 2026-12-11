#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# release.sh  —  Build, bundle, and publish procWatch for distribution
#
# Produces:
#   dist/procWatch-v<ver>.dmg    — drag-to-install DMG with binary + README
#
# Usage:  ./scripts/release.sh <version>
#   e.g.  ./scripts/release.sh 1.0.0
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

# ── Colors ───────────────────────────────────────────────────────────────────
BOLD=$(tput bold 2>/dev/null || true)
RESET=$(tput sgr0 2>/dev/null || true)
GREEN=$(tput setaf 2 2>/dev/null || true)
RED=$(tput setaf 1 2>/dev/null || true)
CYAN=$(tput setaf 6 2>/dev/null || true)
YELLOW=$(tput setaf 3 2>/dev/null || true)

info()  { echo "${CYAN}${BOLD}▶ $*${RESET}"; }
ok()    { echo "${GREEN}${BOLD}✓ $*${RESET}"; }
fail()  { echo "${RED}${BOLD}✗ $*${RESET}" >&2; exit 1; }
warn()  { echo "${YELLOW}${BOLD}⚠ $*${RESET}"; }

# ── Version arg ───────────────────────────────────────────────────────────────
if [[ $# -lt 1 ]]; then
    echo "Usage: ./scripts/release.sh <version>  (e.g. 1.0.0)" >&2
    exit 1
fi

VERSION="$1"
APP_NAME="procWatch"
DIST="$ROOT/dist"
BINARY=""   # resolved after the universal build (path differs between SwiftPM versions)
DMG_STAGING="$DIST/dmg-staging"
DMG_FILE="$DIST/$APP_NAME-$VERSION.dmg"

echo "${CYAN}${BOLD}🔧  procWatch — release build v$VERSION${RESET}"
echo ""

# ── 1. Tests ─────────────────────────────────────────────────────────────────
info "Running tests…"
swift test --quiet || fail "Tests failed — aborting release."
ok "All tests passed."

# ── 2. Release build ─────────────────────────────────────────────────────────
info "Building release binary…"
swift build --configuration release --arch arm64 --arch x86_64 --quiet || fail "Build failed."
BINARY="$(swift build --configuration release --arch arm64 --arch x86_64 --show-bin-path)/$APP_NAME"
ok "Binary: $BINARY ($(du -sh "$BINARY" | cut -f1))"

# ── 3. Stage DMG contents ────────────────────────────────────────────────────
info "Staging DMG contents…"
rm -rf "$DMG_STAGING" "$DMG_FILE"
mkdir -p "$DMG_STAGING"

# Copy binary
cp "$BINARY" "$DMG_STAGING/$APP_NAME"
chmod +x "$DMG_STAGING/$APP_NAME"

# Copy README into DMG
cp "$ROOT/README.md" "$DMG_STAGING/README.md" 2>/dev/null || true

ok "Staged: $DMG_STAGING"

# ── 4. Create DMG ────────────────────────────────────────────────────────────
info "Creating DMG…"
mkdir -p "$DIST"
hdiutil create \
    -volname "procWatch $VERSION" \
    -srcfolder "$DMG_STAGING" \
    -ov \
    -format UDZO \
    -imagekey zlib-level=9 \
    -fs HFS+ \
    "$DMG_FILE" > /dev/null

rm -rf "$DMG_STAGING"
ok "DMG: $DMG_FILE ($(du -sh "$DMG_FILE" | cut -f1))"

# ── 5. GitHub Release ────────────────────────────────────────────────────────
info "Creating GitHub Release v${VERSION}…"

NOTES_FILE="$(mktemp)"
trap 'rm -f "$NOTES_FILE"' EXIT
cat > "$NOTES_FILE" <<RELEASE_NOTES
## procWatch v$VERSION

**Monitor process start and stop events from the terminal — live, timestamped, and beautifully colored.**

---

### ✨ Features

- **Zero-dependency CLI** — pure Swift, no external packages
- **Timestamped event log** — every `STARTED` and `STOPPED` event is stamped to the second
- **Color-coded output** — 🟢 green for starts, 🔴 red for stops, 🟡 yellow for pre-existing processes and status lines; color is automatically suppressed when piping
- **Startup snapshot** — already-running watched processes emit a \`RUNNING\` event at launch (yellow, not green) so you can see what's alive the moment you attach the watcher
- **Configurable poll interval** — default 1s; use \`--interval 0.5\` for sub-second responsiveness
- **Config file support** — list process names in \`~/.config/procwatch/config\` (one per line, \`#\` comments supported) so you never need to retype your watch list
- **Multiple PIDs** — correctly handles multiple instances of the same process name (e.g. many Terminal windows)
- **Graceful Ctrl-C** — prints a clean yellow \`[procWatch] stopped.\` and exits 0

---

### 🚀 Usage

\`\`\`
procWatch Xcode Safari
procWatch --interval 0.5 Xcode
procWatch --interval 2 Xcode Safari Terminal
procWatch                          # reads ~/.config/procwatch/config
\`\`\`

**Flags:**

| Flag | Default | Description |
|------|---------|-------------|
| \`--interval <s>\` | \`1.0\` | Poll interval in seconds (accepts decimals) |
| \`--version\` | — | Print version and exit |
| \`--help\` | — | Print usage and exit |

---

### 📋 Example output

\`\`\`
[procWatch] watching: Xcode, Safari  (interval: 1s)
[procWatch] 2025-08-11 14:32:00 RUNNING  Xcode                 PID 8821
[procWatch] 2025-08-11 14:32:01 STARTED  Safari                PID 9142
[procWatch] 2025-08-11 14:32:45 STOPPED  Safari                PID 9142
[procWatch] stopped.
\`\`\`

---

### ⚙️ Config file

Create \`~/.config/procwatch/config\`:

\`\`\`
# processes to watch
Xcode
Safari
Terminal
\`\`\`

---

### 📦 Install

1. Download \`procWatch-$VERSION.dmg\` from the assets below
2. Open the DMG and copy \`procWatch\` to \`/usr/local/bin/\` (or anywhere on your \`\$PATH\`)
3. Run: \`procWatch Xcode Safari\`

> **macOS 13+ required.**

---

*From the minds of IBM Bob & Daneyand*
RELEASE_NOTES

gh release create "v$VERSION" \
    "$DMG_FILE" \
    --title "procWatch v$VERSION" \
    --notes-file "$NOTES_FILE" \
    || fail "gh release create failed."

ok "GitHub Release v$VERSION published."
echo ""
echo "${GREEN}${BOLD}🎉  Release v$VERSION complete!${RESET}"
echo ""
echo "   DMG    : $DMG_FILE"
echo "   Release: https://github.com/$(gh repo view --json nameWithOwner -q .nameWithOwner)/releases/tag/v$VERSION"
