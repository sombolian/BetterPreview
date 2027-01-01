import AppKit
import Combine

/// What counts as a window, and pictures that cannot be taken.
@main struct EngineTests {
    static func facts(_ subrole: String?, _ change: (inout WindowRules.Facts) -> Void = { _ in }) -> Bool {
        var facts = WindowRules.Facts(role: "AXWindow", subrole: subrole, title: "Notes", size: CGSize(width: 800, height: 600))
        facts.hasButtons = true
        facts.hasMinimizeButton = true
        facts.layer = 0
        change(&facts)
        return WindowRules.isWindow(facts)
    }

    static func rules() {
        precondition(facts("AXStandardWindow"))
        precondition(facts("AXStandardWindow") { $0.title = "" })
        precondition(facts("AXStandardWindow") { $0.layer = 3 }) // always on top
        precondition(!facts("AXStandardWindow") { $0.role = "AXScrollArea" }) // Finder's desktop
        precondition(!facts("AXStandardWindow") { $0.role = "AXPopover" })
        precondition(!facts("AXStandardWindow") { $0.size = .zero })
        precondition(!facts("AXStandardWindow") { $0.alpha = 0 })
        precondition(!facts("AXStandardWindow") { $0.layer = 101 })
        // Dialogs count, bare overlays that call themselves dialogs do not.
        precondition(facts("AXDialog"))
        precondition(facts("AXDialog") { $0.title = ""; $0.hasButtons = false; $0.isModal = true })
        precondition(!facts("AXDialog") { $0.title = ""; $0.hasButtons = false })
        // Tool palettes cannot be minimized.
        precondition(!facts("AXFloatingWindow") { $0.hasMinimizeButton = false })
        // Qt, Java and games.
        precondition(facts("AXUnknown") { $0.hasButtons = false })
        precondition(facts(nil))
        precondition(!facts(nil) { $0.title = ""; $0.hasButtons = false })
        precondition(WindowInfo.pid(ofKey: WindowInfo.key(812, 90)) == 812)
    }

    static func gate() {
        var time = 100.0
        let gate = CaptureGate(clock: { time })
        for _ in 0..<2 { gate.end(gate.begin()!, worked: false) }
        gate.end(gate.begin()!, worked: true) // one success clears it
        for _ in 0..<3 { precondition(gate.isOpen); gate.end(gate.begin()!, worked: false) }
        precondition(!gate.isOpen && gate.begin() == nil)
        // One try after the pause, then a longer pause.
        time += 5.1
        let probe = gate.begin()!
        precondition(gate.begin() == nil)
        gate.end(probe, worked: false)
        time += 5.1
        precondition(!gate.isOpen)
        // Never so long that a "yes" from the user goes unnoticed for minutes.
        for _ in 0..<12 { time += CaptureGate.longestPause + 0.1; gate.end(gate.begin()!, worked: false) }
        time += CaptureGate.longestPause + 0.1
        gate.end(gate.begin()!, worked: true)
        precondition(gate.begin() != nil && gate.begin() != nil)

        // A capture that never returns closes the gate until it does.
        let hung = CaptureGate(clock: { time })
        let ticket = hung.begin()!
        precondition(hung.isOpen)
        time += CaptureGate.patience + 0.1
        precondition(!hung.isOpen)
        hung.end(ticket, worked: true)
        precondition(hung.isOpen)
    }

    static func wait(_ seconds: Double, until done: () -> Bool = { false }) {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end, !done() { RunLoop.main.run(until: Date().addingTimeInterval(0.005)) }
    }

    static func pictures() {
        let windows = (1...8).map { i in
            WindowInfo(id: "9:\(i)", pid: 9, windowID: CGWindowID(i), bundleID: "", appName: "A", title: "", frame: CGRect(x: 0, y: 0, width: 400, height: 300))
        }
        let limit = CGSize(width: 200, height: 100)
        let image = CGContext(data: nil, width: 400, height: 300, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!.makeImage()!
        let lock = NSLock()
        var answers = false, calls = 0, time = 0.0
        let thumbnails = WindowThumbnails(gate: CaptureGate(clock: { time }), isAllowed: { true }) { _, _ in
            lock.lock(); defer { lock.unlock() }
            calls += 1
            return answers ? image : nil
        }
        // Refused: a handful of tries, however often it is asked, and no picture.
        var arrived = 0
        var tokens: [AnyCancellable] = []
        for _ in 0..<50 { tokens.append(thumbnails.load(windows, maxPixels: limit) { _, _ in arrived += 1 }); wait(0.005) }
        precondition(arrived == 0 && calls <= CaptureGate.failuresToClose + 1)
        precondition(thumbnails.cached(windows[0]) == nil)
        // Allowed again: the same calls simply start to work.
        lock.lock(); answers = true; time += 6; lock.unlock()
        for _ in 0..<5 { tokens.append(thumbnails.load(windows, maxPixels: limit) { _, _ in arrived += 1 }); wait(0.05) }
        precondition(arrived >= 8 && windows.allSatisfy { thumbnails.cached($0) != nil })
        precondition(thumbnails.cached(windows[0])!.height == 100 && thumbnails.cached(windows[0])!.width == 133)
        // Cancelled: nothing arrives any more.
        arrived = 0
        thumbnails.load(windows, maxPixels: CGSize(width: 300, height: 200)) { _, _ in arrived += 1 }.cancel()
        wait(0.1)
        precondition(arrived == 0)

        // Hanging: asking returns at once and does not pile up threads.
        let release = DispatchSemaphore(value: 0)
        var started = 0, now = 0.0
        let stuck = WindowThumbnails(gate: CaptureGate(clock: { lock.lock(); defer { lock.unlock() }; return now }), isAllowed: { true }) { _, _ in
            lock.lock(); started += 1; lock.unlock()
            release.wait()
            return image
        }
        tokens.append(stuck.load(windows, maxPixels: limit) { _, _ in })
        wait(0.1)
        lock.lock(); now = 10; lock.unlock()
        let begun = Date()
        for _ in 0..<200 { tokens.append(stuck.load(windows, maxPixels: limit) { _, _ in }) }
        precondition(Date().timeIntervalSince(begun) < 0.1 && started <= 2)
        for _ in 0..<20 { release.signal() }
        wait(1) { stuck.cached(windows[0]) != nil }
        precondition(stuck.cached(windows[0]) != nil)

        // Kept only as long as someone asks.
        thumbnails.keepsFor = 0.2
        let brief = WindowThumbnails(isAllowed: { true }) { _, _ in image }
        brief.keepsFor = 0.3
        tokens.append(brief.load(windows, maxPixels: limit) { _, _ in })
        wait(0.2)
        precondition(brief.cached(windows[0]) != nil)
        wait(0.6)
        precondition(brief.cached(windows[0]) == nil)
        _ = tokens
    }

    static func main() {
        rules()
        gate()
        pictures()
        print("EngineTests passed")
    }
}
