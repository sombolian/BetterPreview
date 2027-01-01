import AppKit
import ApplicationServices

/// Reports which app icon in Apple's Dock the pointer is on.
///
/// The Dock announces every change of its hovered icon, so nothing runs while
/// the pointer is elsewhere. It has one gap: after leaving, the icon counts as
/// hovered until its label has faded, and returning before that is silent. For
/// that one second the pointer is checked.
final class DockWatcher {
    var onEnter: (DockIcon) -> Void = { _ in }
    var onLeave: () -> Void = {}

    private let queue = DispatchQueue(label: "dock.watch", qos: .userInteractive)
    private var observer: AXObserver?
    private var list: AXUIElement?
    private var exit: DispatchSourceProcess?
    private var isRunning = false
    private var isOnIcon = false
    private var checks = 0
    private var timer: Timer?

    func start() {
        guard !isRunning else { return }
        isRunning = true
        attach()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        detach()
    }

    // MARK: Following the Dock process

    private func attach() {
        guard isRunning, observer == nil else { return }
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            retry()
            return
        }
        let pid = dock.processIdentifier
        let app = AXUIElementCreateApplication(pid).limited()
        queue.async { [weak self] in
            let list = (app.value(kAXChildrenAttribute) as? [AXUIElement])?
                .first { $0.value(kAXRoleAttribute) as? String == kAXListRole }?.limited()
            DispatchQueue.main.async { self?.attach(pid, list) }
        }
    }

    private func attach(_ pid: pid_t, _ list: AXUIElement?) {
        guard isRunning, observer == nil else { return }
        var made: AXObserver?
        let changed: AXObserverCallback = { _, _, _, context in
            guard let context else { return }
            Unmanaged<DockWatcher>.fromOpaque(context).takeUnretainedValue().hoverChanged()
        }
        guard let list, AXObserverCreate(pid, changed, &made) == .success, let made,
              AXObserverAddNotification(made, list, kAXSelectedChildrenChangedNotification as CFString,
                                        Unmanaged.passUnretained(self).toOpaque()) == .success
        else { retry(); return }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(made), .commonModes)
        observer = made
        self.list = list
        // The Dock restarts now and then, for example after a change to its settings.
        let exit = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        exit.setEventHandler { [weak self] in
            self?.detach()
            self?.retry()
        }
        exit.resume()
        self.exit = exit
    }

    private func retry() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.attach() }
    }

    private func detach() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        list = nil
        exit?.cancel()
        exit = nil
        timer?.invalidate()
        timer = nil
        leave()
    }

    // MARK: Following the pointer

    private func hoverChanged() {
        read()
        // Also catches icons that are still moving: a Dock sliding in, or magnification.
        checks = 12
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] timer in
            guard let self, self.checks > 0 else { timer.invalidate(); self?.timer = nil; return }
            self.checks -= 1
            self.read()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func read() {
        guard let list else { return }
        let top = ScreenSpace.top
        let screens = NSScreen.screens.map(\.frame)
        queue.async { [weak self] in
            let icon = Self.hoveredIcon(in: list, top: top, screens: screens)
            DispatchQueue.main.async { self?.take(icon) }
        }
    }

    private func take(_ icon: DockIcon?) {
        guard isRunning else { return }
        if let icon, icon.frame.insetBy(dx: -1, dy: -1).contains(NSEvent.mouseLocation) {
            isOnIcon = true
            onEnter(icon)
        } else {
            leave()
        }
    }

    private func leave() {
        guard isOnIcon else { return }
        isOnIcon = false
        onLeave()
    }

    private static func hoveredIcon(in list: AXUIElement, top: CGFloat, screens: [CGRect]) -> DockIcon? {
        guard let item = (list.value(kAXSelectedChildrenAttribute) as? [AXUIElement])?.first?.limited(),
              item.value(kAXSubroleAttribute) as? String == kAXApplicationDockItemSubrole,
              var frame = item.frame, !frame.isEmpty else { return nil }
        frame.origin.y = top - frame.maxY
        let screen = screens.first { $0.contains(CGPoint(x: frame.midX, y: frame.midY)) } ?? screens.first ?? .zero
        let isVertical = list.value(kAXOrientationAttribute) as? String == kAXVerticalOrientationValue
        let title = item.value(kAXTitleAttribute) as? String ?? ""
        let url = item.value(kAXURLAttribute) as? URL
        return DockIcon(key: "\(url?.path ?? title)#\(CFHash(item))", title: title, url: url, frame: frame,
                        edge: DockIcon.edge(of: frame, isVertical: isVertical, screen: screen))
    }
}
