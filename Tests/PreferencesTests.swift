import AppKit

@main struct PreferencesTests {
    static func main() {
        let name = "BetterPreview.tests.\(ProcessInfo.processInfo.processIdentifier)"
        let store = UserDefaults(suiteName: name)!
        defer { store.removePersistentDomain(forName: name) }

        let fresh = Preferences(store)
        precondition(fresh.peek == PeekSettings())
        precondition(abs(fresh.peek.delay - 0.4) < 0.0001)

        // Values from 1.x carry over. Nonsense does not.
        store.set(250.0, forKey: "hoverDelay")
        store.set(false, forKey: "largePreview")
        store.set(false, forKey: "includeMinimized")
        store.set(["com.example.One"], forKey: "excludedBundles")
        let old = Preferences(store)
        precondition(old.peek.delay == 0.25 && !old.peek.showsFullWindow && !old.peek.includesMinimized)
        precondition(old.ignores("COM.example.one") && !old.ignores("com.example.two") && !old.ignores(nil))
        store.set(1500.0, forKey: "hoverDelay")
        store.set("huge", forKey: "previewSize")
        precondition(Preferences(store).hoverDelay == 1000 && Preferences(store).size == .medium)
        store.set(Double.nan, forKey: "hoverDelay")
        precondition(Preferences(store).hoverDelay == 400)

        old.ignore("com.example.two")
        old.ignore("com.example.Two")
        old.stopIgnoring("com.example.ONE")
        old.size = .large
        let again = Preferences(store)
        precondition(again.ignored == ["com.example.two"] && again.size == .large)

        // The popup keeps clear of the name Apple shows beside the icon.
        let frame = CGRect(x: 100, y: 5, width: 57, height: 73)
        func icon(_ edge: PeekEdge) -> DockIcon { DockIcon(key: "a", title: "Notes", url: nil, frame: frame, edge: edge) }
        precondition(icon(.bottom).anchor.maxY > frame.maxY && icon(.bottom).anchor.minY == frame.minY)
        precondition(icon(.left).anchor.maxX > frame.maxX + 40 && icon(.left).anchor.minX == frame.minX)
        precondition(icon(.right).anchor.minX < frame.minX - 40 && icon(.right).anchor.maxX == frame.maxX)
        let screen = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
        precondition(DockIcon.edge(of: CGRect(x: -1900, y: 500, width: 57, height: 57), isVertical: true, screen: screen) == .left)
        precondition(DockIcon.edge(of: CGRect(x: -70, y: 500, width: 57, height: 57), isVertical: true, screen: screen) == .right)
        precondition(DockIcon.edge(of: frame, isVertical: false, screen: screen) == .bottom)
        print("PreferencesTests passed")
    }
}
