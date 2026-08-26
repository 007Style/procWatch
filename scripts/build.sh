#!/usr/bin/env bash
# ═══════════════════════════════════════════════════
#  procWatch — build.sh
#  Compiles a release binary via Swift Package Manager
# ═══════════════════════════════════════════════════
set -euo pipefail

# ── Colors ──────────────────────────────────────────
BOLD=$(tput bold 2>/dev/null || true)
RESET=$(tput sgr0 2>/dev/null || true)
GREEN=$(tput setaf 2 2>/dev/null || true)
RED=$(tput setaf 1 2>/dev/null || true)
CYAN=$(tput setaf 6 2>/dev/null || true)

info()  { echo "${CYAN}${BOLD}▶ $*${RESET}"; }
ok()    { echo "${GREEN}${BOLD}✓ $*${RESET}"; }
fail()  { echo "${RED}${BOLD}✗ $*${RESET}" >&2; exit 1; }

# ── Main ─────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$ROOT_DIR"

info "Running tests…"
swift test --quiet || fail "Tests failed — aborting build."
ok "All tests passed."

info "Building release binary…"
swift build --configuration release 2>&1 | grep -v "^Build complete" || true
swift build --configuration release --quiet || fail "Build failed."
ok "Build complete → .build/release/procWatch"
