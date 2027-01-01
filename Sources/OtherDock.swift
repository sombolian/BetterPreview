import AppKit
import Combine

/// BetterDock replaces Apple's Dock and has these previews built in.
final class OtherDock: ObservableObject {
    @Published private(set) var isRunning = false
    private var observation: NSKeyValueObservation?

    init(bundleID: String = "com.sombolian.betterdock") {
        observation = NSWorkspace.shared.observe(\.runningApplications, options: .initial) { [weak self] workspace, _ in
            let found = workspace.runningApplications.contains { $0.bundleIdentifier == bundleID }
            DispatchQueue.main.async { if self?.isRunning != found { self?.isRunning = found } }
        }
    }
}
