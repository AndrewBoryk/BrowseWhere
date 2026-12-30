#!/bin/bash
# Tests, builds, signs, notarizes and publishes a release: scripts/release.sh 1.0.0
set -euo pipefail
cd "$(dirname "$0")/.."

version="${1:-}"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Usage: scripts/release.sh 1.0.0" >&2
    exit 2
fi
if [[ -n "$(git status --porcelain)" ]]; then
    echo "Commit your changes first." >&2
    exit 1
fi
git fetch origin main
if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
    echo "Release from an up-to-date main." >&2
    exit 1
fi

swift test
VERSION="$version" \
    SIGN_IDENTITY="${SIGN_IDENTITY:-Developer ID Application}" \
    NOTARY_PROFILE="${NOTARY_PROFILE:-browsewhere}" \
    scripts/build-app.sh --universal --zip
gh release create "v$version" build/BrowseWhere.zip build/BrowseWhere.zip.sha256 \
    --target "$(git rev-parse HEAD)" --title "v$version" --generate-notes
