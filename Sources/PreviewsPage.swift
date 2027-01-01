import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct PreviewsPage: View {
    @ObservedObject var preferences: Preferences
    @ObservedObject var otherDock: OtherDock

    var body: some View {
        if otherDock.isRunning {
            SettingsGroup {
                SettingsRow("BetterDock is showing the previews",
                            detail: "They are built in there. BetterPreview takes over when you quit BetterDock.",
                            symbol: "dock.rectangle") {}
            }
        }
        SettingsGroup {
            SliderRow("Hover delay", $preferences.hoverDelay, in: Preferences.delays, step: 50) { "\(Int($0)) ms" }
            SettingsDivider()
            ChoiceRow("Preview size", $preferences.size, Preferences.Size.allCases.map { ($0, $0.rawValue.capitalized) })
            SettingsDivider()
            ToggleRow("Show the window at full size", $preferences.showsFullWindow,
                      detail: "Rest on a preview to see the window where it is.")
            SettingsDivider()
            ToggleRow("Include minimized windows", $preferences.includesMinimized)
        }
        SettingsGroup("Ignored apps") {
            ForEach(preferences.ignored, id: \.self) { id in
                IgnoredApp(id: id) { preferences.stopIgnoring(id) }
                SettingsDivider()
            }
            ActionRow("No previews for these apps", button: "Add app…", action: addApp)
        }
        SettingsGroup { LoginItemRow() }
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.prompt = "Ignore"
        guard panel.runModal() == .OK else { return }
        panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier }.forEach(preferences.ignore)
    }
}

private struct IgnoredApp: View {
    var id: String
    var remove: () -> Void

    private var url: URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) }
    private var name: String { url.map { FileManager.default.displayName(atPath: $0.path) } ?? id }

    var body: some View {
        HStack(spacing: 10) {
            if let url {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 22, height: 22)
            }
            Text(name).font(.system(size: 13, weight: .medium)).lineLimit(1)
            Spacer(minLength: 12)
            Button("Remove", action: remove).systemGlassButton().accessibilityLabel("Remove \(name)")
        }
        .padding(.horizontal, 16).padding(.vertical, 7)
        .frame(minHeight: Glass.rowHeight - 4)
    }
}
