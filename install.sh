#!/bin/bash
# Installs the latest BrowseWhere release in /Applications. Run it again to update.
set -euo pipefail

# Everything is in a function so a download cut off halfway runs nothing.
main() {
    local base="${BROWSEWHERE_URL:-https://github.com/AndrewBoryk/BrowseWhere/releases/latest/download}"
    local folder="${BROWSEWHERE_DIR:-/Applications}"
    local installed="$folder/BrowseWhere.app"

    if [[ "$(uname)" != Darwin ]] || (( $(sw_vers -productVersion | cut -d. -f1) < 14 )); then
        echo "BrowseWhere needs macOS 14 or later." >&2
        exit 1
    fi

    temp="$(mktemp -d)"
    trap 'rm -rf "$temp"' EXIT
    cd "$temp"
    echo "Downloading BrowseWhere..."
    curl -fsSL -O "$base/BrowseWhere.zip" -O "$base/BrowseWhere.zip.sha256"
    shasum -a 256 -c BrowseWhere.zip.sha256 >/dev/null
    ditto -x -k BrowseWhere.zip unpacked
    codesign --verify unpacked/BrowseWhere.app

    pkill -f "^$installed/Contents/MacOS/BrowseWhere" || true
    rm -rf "$installed"
    ditto unpacked/BrowseWhere.app "$installed"
    echo "Installed $installed"
    echo "Next: open it and click Make Default."
}

main
