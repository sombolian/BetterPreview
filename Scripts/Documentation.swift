import AppKit
import SwiftUI

@MainActor @main struct Documentation {
    static let folder = CommandLine.arguments[1]
    static let stage = CGRect(x: 230, y: 160, width: 1040, height: 420)

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.finishLaunching()
        let backdrop = NSWindow(contentRect: stage, styleMask: .borderless, backing: .buffered, defer: false)
        backdrop.level = .popUpMenu
        backdrop.isReleasedWhenClosed = false
        backdrop.contentView = NSHostingView(rootView: Backdrop())
        backdrop.orderFrontRegardless()

        previews()
        list()
        settings()
    }

    /// Handles events as a running app would, so the window can become active.
    static func wait(_ seconds: Double) {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            if let event = NSApp.nextEvent(matching: .any, until: end, inMode: .default, dequeue: true) { NSApp.sendEvent(event) }
        }
    }

    static func capture(_ area: CGRect, _ name: String) {
        wait(0.5)
        let q = ScreenSpace.flip(area)
        let tool = Process()
        tool.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        tool.arguments = ["-x", "-R", "\(Int(q.minX)),\(Int(q.minY)),\(Int(q.width)),\(Int(q.height))", "\(folder)/\(name).png"]
        try? tool.run()
        while tool.isRunning { wait(0.01) }
    }

    static func show(_ windows: [Sample], app: String, anchor: CGRect, highlighted: Int, _ then: () -> Void) {
        let icon = NSWorkspace.shared.icon(forFile: app)
        let items = windows.enumerated().map { index, sample in
            PeekItem(window: WindowInfo(id: "1:\(index)", pid: 1, windowID: 1, bundleID: "", appName: "Sample", title: sample.title,
                                        frame: CGRect(origin: .zero, size: sample.size)), icon: icon)
        }
        let widths = windows.map { ($0.title as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 12)]).width }
        let model = PeekModel(), events = Nothing(), screen = NSScreen.main!
        let panel = PeekPanel(model: model, events: events)
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
        panel.cover(screen)
        model.origin = CGPoint(x: screen.frame.minX, y: screen.frame.maxY)
        for (item, sample) in zip(items, windows) {
            let renderer = ImageRenderer(content: sample)
            renderer.scale = 1
            model.pictures[item.id] = renderer.cgImage
        }
        model.scene = .init(key: "docs", items: items, layout: PeekLayout(
            windows: windows.map(\.size), titleWidths: widths, anchor: anchor, edge: .bottom,
            area: stage.insetBy(dx: -8, dy: 0), previewHeight: 132))
        model.highlighted = items[highlighted].id
        panel.present()
        then()
        panel.orderOut(nil)
    }

    static func previews() {
        let anchor = CGRect(x: stage.midX - 28, y: stage.minY + 20, width: 56, height: 74)
        let dock = FloatingPanel(level: NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1))
        let apps = ["Notes", "Mail", "Calendar", "TextEdit", "Music", "Photos", "Maps"].map { "/System/Applications/\($0).app" }
        dock.setFrame(CGRect(x: stage.midX - 260, y: stage.minY, width: 520, height: 100), display: false)
        dock.contentView = NSHostingView(rootView: SampleDock(apps: apps))
        dock.orderFrontRegardless()
        show([
            Sample(title: "Trip to the coast", size: CGSize(width: 1100, height: 720), tint: .blue),
            Sample(title: "Packing list", size: CGSize(width: 620, height: 720), tint: .orange),
            Sample(title: "Recipes", size: CGSize(width: 980, height: 720), tint: .green)
        ], app: "/System/Applications/TextEdit.app", anchor: anchor, highlighted: 1) {
            capture(CGRect(x: stage.minX + 130, y: stage.minY, width: stage.width - 260, height: 340), "previews")
        }
        dock.orderOut(nil)
    }

    static func list() {
        let titles = ["Trip to the coast", "Packing list", "Recipes", "Garden plan", "Letter to the school", "Reading list", "Ideas", "Shopping"]
        show(titles.map { Sample(title: $0, size: CGSize(width: 1100, height: 720), tint: .blue) },
             app: "/System/Applications/TextEdit.app",
             anchor: CGRect(x: stage.midX - 28, y: stage.minY - 10, width: 56, height: 40), highlighted: 2) {
            capture(CGRect(x: stage.midX - 210, y: stage.minY + 14, width: 420, height: 330), "list")
        }
    }

    static func settings() {
        let defaults = UserDefaults(suiteName: "BetterPreview.docs")!
        defaults.removePersistentDomain(forName: "BetterPreview.docs")
        PermissionCenter.shared.simulate([], [.accessibility: .granted, .screen: .granted])
        let window = MainWindow()
        window.contentViewController = NSHostingController(rootView: WindowContent(
            info: AppInfo(name: "BetterPreview", tagline: "", howTo: "", needs: []),
            pages: [SettingsPage("Previews", symbol: "rectangle.on.rectangle") {
                PreviewsPage(preferences: Preferences(defaults), otherDock: OtherDock())
            }], router: WindowRouter(), close: {}))
        window.setContentSize(NSSize(width: 720, height: 480))
        window.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
        window.center()
        // Controls only show their colours in the active app. Hand it back after.
        let front = NSWorkspace.shared.frontmostApplication
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        wait(0.6)
        defer { front?.activate(options: []) }
        let tool = Process()
        tool.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        tool.arguments = ["-x", "-o", "-l", "\(window.windowNumber)", "\(folder)/settings.png"]
        try? tool.run()
        while tool.isRunning { wait(0.01) }
    }
}

private final class Nothing: PeekPanelEvents {
    func clicked(at point: CGPoint) {}
    func middleClicked(at point: CGPoint) {}
    func menu(at point: CGPoint) -> NSMenu? { nil }
    func menuClosed() {}
    func dragged(to point: CGPoint?) {}
}

private struct Backdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.36, green: 0.47, blue: 0.58), Color(red: 0.70, green: 0.68, blue: 0.66)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(.white.opacity(0.16)).frame(width: 520).offset(x: -300, y: 120)
            Circle().fill(.black.opacity(0.10)).frame(width: 420).offset(x: 330, y: -110)
        }
    }
}

private struct SampleDock: View {
    var apps: [String]
    var body: some View {
        HStack(spacing: 8) {
            ForEach(apps, id: \.self) { Image(nsImage: NSWorkspace.shared.icon(forFile: $0)).resizable().frame(width: 48, height: 48) }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .glassSlab(cornerRadius: 22)
        .padding(.bottom, 12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

/// An invented document window.
struct Sample: View {
    var title: String
    var size: CGSize
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                ForEach([Color.red, .yellow, .green], id: \.self) { Circle().fill($0).frame(width: 20) }
                Text(title).font(.system(size: 24, weight: .semibold)).foregroundStyle(.black.opacity(0.7)).padding(.leading, 10)
            }
            .padding(.horizontal, 24).frame(height: 72)
            Divider()
            VStack(alignment: .leading, spacing: 22) {
                Text(title).font(.system(size: 54, weight: .bold)).foregroundStyle(.black.opacity(0.85))
                RoundedRectangle(cornerRadius: 14).fill(tint.opacity(0.55).gradient).frame(height: 190)
                ForEach(0..<7) { line in
                    RoundedRectangle(cornerRadius: 6).fill(.black.opacity(0.16))
                        .frame(width: (size.width - 100) * [0.96, 0.88, 0.93, 0.6][line % 4], height: 15)
                }
            }
            .padding(50)
            Spacer(minLength: 0)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 26))
    }
}
