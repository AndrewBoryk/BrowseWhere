#!/bin/bash
# Builds build/BrowseWhere.app.
#   --install     also copy it to /Applications
#   --universal   build for both Apple silicon and Intel (needs full Xcode)
#   --zip         also make build/BrowseWhere.zip and its checksum
# Optional environment variables:
#   VERSION          overrides the version in Resources/Info.plist
#   SIGN_IDENTITY    signs with this certificate, such as "Developer ID Application"
#   NOTARY_PROFILE   has Apple notarize the app, using this saved notarytool profile
set -euo pipefail
cd "$(dirname "$0")/.."

install=false universal=false zip=false
for option in "$@"; do
    case "$option" in
        --install) install=true ;;
        --universal) universal=true ;;
        --zip) zip=true ;;
        *) echo "Unknown option: $option" >&2; exit 2 ;;
    esac
done

build=(swift build -c release --product BrowseWhere)
if $universal; then build+=(--arch arm64 --arch x86_64); fi
"${build[@]}"
bin="$("${build[@]}" --show-bin-path)/BrowseWhere"

app=build/BrowseWhere.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
if [[ -n "${VERSION:-}" ]]; then
    plutil -replace CFBundleShortVersionString -string "$VERSION" "$app/Contents/Info.plist"
    plutil -replace CFBundleVersion -string "$VERSION" "$app/Contents/Info.plist"
fi
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
else
    codesign --force --sign - "$app"
fi
echo "Built $app"

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    ditto -c -k --keepParent "$app" build/notarize.zip
    xcrun notarytool submit build/notarize.zip --keychain-profile "$NOTARY_PROFILE" --wait
    # Fails if Apple rejected the app, which stops a release.
    xcrun stapler staple "$app"
    rm build/notarize.zip
fi

if $zip; then
    rm -f build/BrowseWhere.zip
    ditto -c -k --keepParent "$app" build/BrowseWhere.zip
    (cd build && shasum -a 256 BrowseWhere.zip > BrowseWhere.zip.sha256)
    echo "Packed build/BrowseWhere.zip"
fi

if $install; then
    installed=/Applications/BrowseWhere.app
    # Stop only the installed copy, so the new version is the one that runs next.
    pkill -f "^$installed/Contents/MacOS/BrowseWhere" || true
    rm -rf "$installed"
    ditto "$app" "$installed"
    # Keep one copy, so macOS cannot pick the build folder's when it opens a link.
    rm -rf "$app"
    echo "Installed $installed"
fi
