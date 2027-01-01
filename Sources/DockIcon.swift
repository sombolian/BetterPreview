import AppKit

/// An app's icon in Apple's Dock.
struct DockIcon: Equatable {
    /// Two icons of the same app are two keys.
    var key: String
    var title: String
    var url: URL?
    /// AppKit screen coordinates.
    var frame: CGRect
    var edge: PeekEdge

    /// Every running instance of this app, whichever icon it has. An app that
    /// is open twice shows all its windows on either icon.
    func runningApps() -> [NSRunningApplication] {
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && !$0.isTerminated }
        let path = url?.standardizedFileURL.path
        let id = url.flatMap { Bundle(url: $0)?.bundleIdentifier }
            ?? apps.first { $0.bundleURL?.standardizedFileURL.path == path }?.bundleIdentifier
        if let id { return apps.filter { $0.bundleIdentifier == id } }
        if path != nil { return apps.filter { $0.bundleURL?.standardizedFileURL.path == path } }
        // A program without a bundle only has its name.
        return apps.filter { $0.localizedName == title }
    }

    /// The icon together with the name Apple shows beside it, so the popup
    /// opens clear of both.
    var anchor: CGRect {
        var area = frame
        switch edge {
        case .bottom:
            area.size.height += 32
        case .left, .right:
            let font = NSFont.systemFont(ofSize: 13)
            let label = (title as NSString).size(withAttributes: [.font: font]).width.rounded(.up) + 32
            if edge == .right { area.origin.x -= label }
            area.size.width += label
        }
        return area
    }

    /// `isVertical` is what the Dock says about itself.
    static func edge(of frame: CGRect, isVertical: Bool, screen: CGRect) -> PeekEdge {
        guard isVertical else { return .bottom }
        return frame.midX < screen.midX ? .left : .right
    }
}
