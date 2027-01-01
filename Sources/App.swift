import AppKit
import Combine

@main struct Main {
    static func main() { let app = PreviewApp(); BetterApp.run(app) }
}

final class PreviewApp: BetterApp {
    private let preferences = Preferences()
    private let dock = DockWatcher()
    private let peek = PeekController()
    private let otherDock = OtherDock()
    private var subscriptions: Set<AnyCancellable> = []

    override var info: AppInfo {
        AppInfo(name: "BetterPreview",
                tagline: "See an app’s open windows when you point at it in the Mac’s Dock.",
                howTo: "Point at any open app in the Dock to see its windows.",
                needs: [
                    PermissionNeed(permission: .accessibility, reason: "Find the icon under the pointer and switch windows.",
                                   needsAllApps: "Previews need all apps."),
                    PermissionNeed(permission: .screen, reason: "Show a picture of each window.")
                ])
    }

    /// The previews go on without the settings.
    override var outlivesItsWindows: Bool { true }

    override func makePages() -> [SettingsPage] {
        [SettingsPage("Previews", symbol: "rectangle.on.rectangle") {
            PreviewsPage(preferences: preferences, otherDock: otherDock)
        }]
    }

    override func launch() {
        dock.onEnter = { [weak self] icon in self?.entered(icon) }
        dock.onLeave = { [weak self] in self?.peek.pointerLeft() }
        preferences.objectWillChange.sink { [weak self] in
            // The new value is only stored after this fires.
            DispatchQueue.main.async { self?.applyPreferences() }
        }.store(in: &subscriptions)
        otherDock.$isRunning.dropFirst().sink { [weak self] _ in
            DispatchQueue.main.async { self?.updateWatching() }
        }.store(in: &subscriptions)
        applyPreferences()
        updateWatching()
    }

    override func permissionsChanged() { updateWatching() }

    private func applyPreferences() { peek.settings = preferences.peek }

    private func updateWatching() {
        guard permissions.isGranted(.accessibility), !otherDock.isRunning else {
            dock.stop()
            peek.dismiss()
            return
        }
        WindowEngine.shared.start()
        dock.start()
    }

    private func entered(_ icon: DockIcon) {
        let apps = icon.runningApps()
        guard !apps.isEmpty, !apps.contains(where: { preferences.ignores($0.bundleIdentifier) }),
              let screen = NSScreen.screens.first(where: { $0.frame.contains(CGPoint(x: icon.frame.midX, y: icon.frame.midY)) })
        else { peek.pointerLeft(); return }
        peek.pointerEntered(PeekTarget(
            key: icon.key, title: icon.title, icon: apps[0].icon, pids: Set(apps.map(\.processIdentifier)),
            anchor: icon.anchor, edge: icon.edge, screen: screen))
    }
}
