import SwiftUI

struct PickerView: View {
    static let width: CGFloat = 300
    static let headerHeight: CGFloat = 52
    static let rowHeight: CGFloat = 60
    static let footerHeight: CGFloat = 38
    static let padding: CGFloat = 8
    static let maxVisibleRows = 8
    /// Distance from the top of the picker to the middle of the first browser.
    static let firstRowCenter = headerHeight + padding + rowHeight / 2

    static func height(browserCount: Int) -> CGFloat {
        headerHeight + CGFloat(min(max(browserCount, 1), maxVisibleRows)) * rowHeight + padding * 2
            + footerHeight
    }

    let model: PickerModel
    let onPick: (Browser) -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if model.browsers.isEmpty {
                Text("No browsers found").foregroundStyle(.secondary).frame(maxHeight: .infinity)
            } else {
                list
            }
            Divider()
            footer
        }
        .frame(width: Self.width, height: Self.height(browserCount: model.browsers.count))
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.15)))
    }

    private var header: some View {
        let label = LinkLabel(urls: model.urls)
        return VStack(alignment: .leading, spacing: 1) {
            Text(label.title).font(.headline).truncationMode(.head)
            if !label.detail.isEmpty {
                Text(label.detail).font(.caption).foregroundStyle(.secondary).truncationMode(.middle)
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: Self.headerHeight - 1)
        .contentShape(Rectangle())
        .help(model.urls.map(\.absoluteString).joined(separator: "\n"))
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        HStack {
            if model.site != nil {
                Toggle("Always for this site", isOn: Binding(
                    get: { model.alwaysForSite }, set: { model.alwaysForSite = $0 }))
                    .toggleStyle(.checkbox)
                    .help("Open \(model.site ?? "") in the browser you pick from now on, without asking. Shortcut: A")
            }
            Spacer()
            Text("\u{21E7} Private")
                .fontWeight(model.isPrivate ? .semibold : .regular)
                .foregroundStyle(model.isPrivate ? Color.accentColor : .secondary)
                .help("Hold Shift while you pick to open a private window")
                .accessibilityLabel("Hold Shift for a private window")
        }
        .font(.callout)
        .padding(.horizontal, 14)
        .frame(height: Self.footerHeight - 1)
    }

    private var list: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(model.browsers.enumerated()), id: \.element.id) { index, browser in
                        row(browser, index: index).id(index)
                    }
                }
                .padding(Self.padding)
            }
            .scrollBounceBehavior(.basedOnSize)
            .onChange(of: model.selection) { _, new in scroll.scrollTo(new) }
        }
    }

    private func row(_ browser: Browser, index: Int) -> some View {
        let selected = index == model.selection
        return Button { onPick(browser) } label: {
            HStack(spacing: 12) {
                Image(nsImage: browser.icon).resizable().frame(width: 48, height: 48)
                Text(browser.name).font(.title3).lineLimit(1)
                Spacer(minLength: 4)
                if index < 9 {
                    Text("\(index + 1)")
                        .font(.body.monospacedDigit())
                        .foregroundStyle(selected ? AnyShapeStyle(.white.opacity(0.8)) : AnyShapeStyle(.secondary))
                }
            }
            .padding(.horizontal, 10)
            .frame(height: Self.rowHeight)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background(selected ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!model.canPick(browser))
        .opacity(model.canPick(browser) ? 1 : 0.35)
        .onHover { if $0 { model.selection = index } }
        .accessibilityLabel(browser.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
