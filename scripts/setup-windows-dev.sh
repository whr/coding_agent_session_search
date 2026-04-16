#!/usr/bin/env bash
# setup-windows-dev.sh — One-shot setup for building cass on Windows
#
# Usage:
#   cd coding_agent_session_search
#   bash scripts/setup-windows-dev.sh
#
# Prerequisites:
#   - Rust nightly toolchain (rustup)
#   - Visual Studio Build Tools (MSVC)
#   - Git for Windows
#   - OpenSSL Dev: winget install ShiningLight.OpenSSL.Dev

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PARENT_DIR="$(cd "$PROJECT_DIR/.." && pwd)"

echo "=== Windows dev setup for cass ==="
echo "Project: $PROJECT_DIR"
echo "Sibling dir: $PARENT_DIR"
echo ""

# ── 1. Clone sibling dependencies ────────────────────────────────────────

clone_if_missing() {
    local name="$1"
    local url="$2"
    local target="$PARENT_DIR/$name"
    if [ -d "$target" ]; then
        echo "[ok] $name already exists"
    else
        echo "[clone] $name ..."
        git clone "$url" "$target"
    fi
}

clone_if_missing frankensqlite \
    https://github.com/Dicklesworthstone/frankensqlite

clone_if_missing franken_agent_detection \
    https://github.com/Dicklesworthstone/franken_agent_detection

clone_if_missing frankensearch \
    https://github.com/Dicklesworthstone/frankensearch

# ── 2. Patch esaxx-rs (CRT mismatch fix) ────────────────────────────────
#
# esaxx-rs v0.1.10 hardcodes .static_crt(true) in build.rs, which produces
# /MT objects that conflict with ort-sys (ONNX Runtime) compiled with /MD.
# We patch a local copy to use .static_crt(false).

ESAXX_PATCHED="$PARENT_DIR/esaxx-rs-patched"
if [ -d "$ESAXX_PATCHED" ]; then
    echo "[ok] esaxx-rs-patched already exists"
else
    echo "[patch] Creating esaxx-rs-patched ..."
    # Find the cached crate in cargo registry
    ESAXX_SRC=$(find "$HOME/.cargo/registry/src" -maxdepth 2 -type d -name "esaxx-rs-0.1.*" 2>/dev/null | head -1)
    if [ -z "$ESAXX_SRC" ]; then
        # Trigger download by running cargo fetch first
        echo "  Fetching esaxx-rs from crates.io ..."
        (cd "$PROJECT_DIR" && cargo fetch 2>/dev/null || true)
        ESAXX_SRC=$(find "$HOME/.cargo/registry/src" -maxdepth 2 -type d -name "esaxx-rs-0.1.*" 2>/dev/null | head -1)
    fi
    if [ -z "$ESAXX_SRC" ]; then
        echo "  ERROR: Could not find esaxx-rs in cargo registry cache."
        echo "  Run 'cargo fetch' in the project first, then re-run this script."
        exit 1
    fi
    cp -r "$ESAXX_SRC" "$ESAXX_PATCHED"
    # Patch .static_crt(true) → .static_crt(false)
    sed -i 's/\.static_crt(true)/.static_crt(false)/g' "$ESAXX_PATCHED/build.rs"
    echo "  Patched: $ESAXX_PATCHED/build.rs"
fi

# ── 3. Check OpenSSL installation ────────────────────────────────────────

OPENSSL_DIR="C:/Program Files/OpenSSL-Win64"
if [ -d "$OPENSSL_DIR" ]; then
    echo "[ok] OpenSSL Dev found at $OPENSSL_DIR"
else
    echo ""
    echo "WARNING: OpenSSL Dev not found at $OPENSSL_DIR"
    echo "Install it with:  winget install ShiningLight.OpenSSL.Dev"
    echo "Then re-run this script."
    echo ""
fi

# ── 4. Summary ───────────────────────────────────────────────────────────

echo ""
echo "=== Setup complete ==="
echo ""
echo "To build, set these environment variables (add to your shell profile):"
echo ""
echo '  export OPENSSL_DIR="C:/Program Files/OpenSSL-Win64"'
echo '  export OPENSSL_LIB_DIR="C:/Program Files/OpenSSL-Win64/lib/VC/x64/MD"'
echo '  export OPENSSL_INCLUDE_DIR="C:/Program Files/OpenSSL-Win64/include"'
echo '  export OPENSSL_NO_VENDOR=1'
echo ""
echo "Then build:"
echo ""
echo "  cargo build --bin cass"
echo ""
echo "Sibling layout:"
ls -1d "$PARENT_DIR"/{frankensqlite,franken_agent_detection,frankensearch,esaxx-rs-patched} 2>/dev/null | while read d; do
    echo "  ✓ $(basename "$d")"
done
