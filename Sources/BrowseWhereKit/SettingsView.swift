import AppKit
import SwiftUI

@MainActor @Observable
final class DefaultBrowserStatus {
    private(set) var isDefault = false
    private(set) var message: String?

    init() { refresh() }

    func refresh() {
        let current = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://example.com")!)
        isDefault = current.flatMap { Bundle(url: $0)?.bundleIdentifier } == Bundle.main.bundleIdentifier
        if isDefault { message = nil }
    }

    func makeDefault() async {
        message = nil
        do {
            // macOS asks once for "http" and applies the answer to "https" as well.
            try await NSWorkspace.shared.setDefaultApplication(
                at: Bundle.main.bundleURL, toOpenURLsWithScheme: "http")
        } catch {
            message = "Not changed. You can also set it in System Settings, Desktop & Dock, Default web browser."
        }
        refresh()
    }
}

struct SettingsView: View {
    let store: BrowserStore
    let status: DefaultBrowserStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            defaultBrowser
            Divider()
            VStack(alignment: .leading, spacing: 2) {
                Text("Browsers to show").font(.headline)
                Text("Drag to reorder. The first nine get number keys 1 to 9.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            List {
                ForEach(store.browsers) { browser in row(browser) }
                    .onMove { store.move(from: $0, to: $1) }
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
            if !store.rules.isEmpty { siteRules }
        }
        .padding(20)
        .frame(minWidth: 420, minHeight: 380)
    }

    private var defaultBrowser: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                if status.isDefault {
                    Label("Links open with BrowseWhere", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Text("BrowseWhere is not your default browser, so links skip it.")
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button("Make Default") { Task { await status.makeDefault() } }
                        .buttonStyle(.borderedProminent)
                }
            }
            if let message = status.message {
                Text(message).font(.callout).foregroundStyle(.secondary)
            }
        }
    }

    private var siteRules: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sites that skip the picker").font(.headline)
            List(store.rules) { rule in
                HStack {
                    Text(rule.site).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Text(browserName(for: rule)).foregroundStyle(.secondary).lineLimit(1)
                    Button { store.removeRule(site: rule.site) } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                        .help("Ask again for \(rule.site)")
                        .accessibilityLabel("Ask again for \(rule.site)")
                }
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
            .frame(height: 110)
        }
    }

    private func browserName(for rule: SiteRule) -> String {
        guard let browser = store.browsers.first(where: { $0.id == rule.browserID }) else {
            return "Browser not found, will ask"
        }
        return browser.name + (rule.isPrivate ? ", private" : "")
    }

    private func row(_ browser: Browser) -> some View {
        HStack(spacing: 10) {
            Toggle(browser.name, isOn: Binding(
                get: { store.enabledIDs.contains(browser.id) },
                set: { store.setEnabled($0, id: browser.id) }))
                .labelsHidden()
            Image(nsImage: browser.icon).resizable().frame(width: 28, height: 28)
            Text(browser.name).lineLimit(1)
            Spacer()
            Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary).accessibilityHidden(true)
        }
        .padding(.vertical, 3)
    }
}
