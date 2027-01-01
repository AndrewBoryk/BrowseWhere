# BrowseWhere design

A small macOS app that asks which browser should open each link.

## Behavior

- BrowseWhere is registered for `http`, `https` and HTML files, so macOS can use it as the default browser.
- Opening a link shows a panel at the mouse pointer with the link's address and a vertical list of browsers.
- Pick by click, number keys 1-9, or arrow keys and Return. Esc or a click outside the panel cancels.
- The pointer starts over the first browser, except near a screen edge, where the panel shifts to stay visible.
- Clicks on the panel are ignored until the double-click time has passed since the click that opened the link, so the
  second half of a double-click cannot pick a browser.
- Links that arrive while the panel is open join it, and all open in the browser picked.
- Holding Shift opens a private window. Browsers without a way to do that are dimmed and cannot be picked, so a link
  meant to be private never opens in an ordinary window.
- "Always for this site" saves a rule for the exact host, ignoring `www.` and including any port. A link with a rule
  skips the picker, unless the rule's browser is gone.
- If a browser fails to open, an alert says so and the panel comes back with the same links.
- The app has no Dock icon and keeps running between links. Opening it directly shows Settings.
- A link closes Settings if it was left open, so only the picker comes forward.
- Settings lists every installed app that handles `https`. Each can be turned on or off and dragged into order.
  A button makes BrowseWhere the default browser (macOS asks for confirmation).
- First run turns on Safari and Chrome. If neither is installed, every browser is on.
- BrowseWhere never lists itself, or the older MultiBrowser picker, because picking either could loop.

## Structure

- `BrowseWhereKit`: all logic and views, testable without launching the app.
- `BrowseWhere`: the executable, which only starts the app delegate.
- `scripts/build-app.sh`: builds, assembles and signs `build/BrowseWhere.app`.
- `install.sh`: downloads the latest release and copies it to `/Applications`.
- `Casks/browsewhere.rb`: lets Homebrew install the latest release.

macOS 14 or later, no third-party dependencies. Releases run on Apple silicon and Intel.

## Left out

Browser profiles, rules by path or by the app a link came from.
