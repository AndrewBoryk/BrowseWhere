# BrowseWhere

Click a link, pick which browser opens it. A small native macOS app with no tracking, no network access of its own
and no third-party code.

<img src="docs/picker.png" width="300" alt="The picker, showing a link's address above Safari and Google Chrome">

Needs macOS 14 (Sonoma) or later, on Apple silicon or Intel.

## Install

Pick one way, then follow [Set up](#set-up).

### Homebrew

```sh
brew tap AndrewBoryk/browsewhere https://github.com/AndrewBoryk/BrowseWhere
brew install --cask AndrewBoryk/browsewhere/browsewhere
```

### Install script

```sh
curl -fsSL https://raw.githubusercontent.com/AndrewBoryk/BrowseWhere/main/install.sh | bash
```

It downloads the latest release, checks the download against its checksum and copies the app to `/Applications`.
You can [read it first](install.sh).

### Download

1. Download `BrowseWhere.zip` from the [latest release](https://github.com/AndrewBoryk/BrowseWhere/releases/latest).
2. Open the zip, then drag **BrowseWhere** into **Applications**.
3. Open it. macOS asks once whether to open an app from the internet: click **Open**.

### Build it yourself

Needs Xcode 16 or later.

```sh
git clone https://github.com/AndrewBoryk/BrowseWhere.git
cd BrowseWhere
scripts/build-app.sh --install
```

## Set up

1. Open **BrowseWhere** from Applications. Its settings window appears.
2. Click **Make Default**. macOS asks whether to change your default browser: choose BrowseWhere.
3. Tick the browsers you want to see, and drag them into the order you want. Safari and Chrome start ticked.
4. Close the window and click a link in another app, such as Notes or Mail. The picker appears at your pointer.

You do not need to add BrowseWhere to your login items. macOS starts it when you click a link.

## Use

| Action | How |
| --- | --- |
| Open in a browser | Click it, press its number, or use the arrow keys and Return |
| Open in a private window | Hold Shift while you pick. Browsers that cannot do this are dimmed |
| Always use one browser for a site | Tick **Always for this site**, or press A, then pick |
| Cancel | Press Esc, or click outside the picker |
| Change which browsers show, or their order | Open BrowseWhere from Applications |
| Quit | Open BrowseWhere from Applications, then press Command-Q |

If more links arrive while the picker is open, they join it and all open in the browser you pick.

Links you click inside a browser stay in that browser. Only links from other apps go through the picker.

### Sites that skip the picker

After you tick **Always for this site**, links to that site open straight in the browser you picked, in a private window
if you held Shift. The choice covers that exact site: one for `example.com` also covers `www.example.com`, but not
`mail.example.com`. To be asked again, open BrowseWhere and remove the site from **Sites that skip the picker**.

### Private windows

Works with Chrome, Edge, Brave, Vivaldi, Chromium and Firefox. Safari gives other apps no way to open a
private window, so it is dimmed while you hold Shift.

## Update

- **Homebrew:** `brew upgrade --cask --greedy browsewhere`
- **Install script:** run it again.
- **Download:** quit BrowseWhere, then replace the app in Applications.
- **Built yourself:** `git pull`, then `scripts/build-app.sh --install`.

Your settings are kept.

## Uninstall

1. In **System Settings > Desktop & Dock > Default web browser**, choose another browser.
2. With Homebrew, run `brew uninstall --cask --zap browsewhere`. Otherwise, quit BrowseWhere, move it from
   Applications to the Trash, and run `defaults delete org.browsewhere.BrowseWhere` to remove its settings.

## Troubleshooting

### The picker does not appear

- Open BrowseWhere and check that it says "Links open with BrowseWhere". If not, click **Make Default**.
- Some apps have a built-in browser, or their own setting for which browser to use. Try a link in Notes to compare.

### A browser is missing

Open BrowseWhere and check that the browser is ticked. If it is not in the list, open that browser once so macOS
notices it, then come back to the settings window.

## Develop

| Command | What it does |
| --- | --- |
| `swift test` | Runs the tests (needs Xcode) |
| `scripts/build-app.sh` | Builds `build/BrowseWhere.app` |
| `scripts/browsewhere-run` | Builds, installs and opens the app. To run it from any folder, link it once: `ln -s "$PWD/scripts/browsewhere-run" /opt/homebrew/bin/` |
| `scripts/build-app.sh --universal --zip` | Builds what a release contains, for Apple silicon and Intel |
| `swift scripts/make-icon.swift AppIcon.iconset` | Draws the icon. `iconutil -c icns` turns it into `Resources/AppIcon.icns` |

[docs/design.md](docs/design.md) describes how the app behaves and how the code is laid out. Issues and pull requests
are welcome. Please add a test when you change behavior.

### Publish a release

Releases are signed and notarized on a maintainer's Mac, so the signing key never leaves it. You need a Developer ID
Application certificate, the [GitHub CLI](https://cli.github.com), and a notarization profile, saved once with:

```sh
xcrun notarytool store-credentials browsewhere
```

Then, on an up-to-date `main` with nothing uncommitted:

```sh
scripts/release.sh 1.0.0
```

## License

[MIT](LICENSE)
