import Combine
import Foundation

final class Preferences: ObservableObject {
    enum Size: String, CaseIterable {
        case small, medium, large
        var height: CGFloat {
            switch self {
            case .small: 104
            case .medium: 132
            case .large: 176
            }
        }
    }

    /// Milliseconds.
    @Published var hoverDelay: Double { didSet { store.set(hoverDelay, forKey: "hoverDelay") } }
    @Published var size: Size { didSet { store.set(size.rawValue, forKey: "previewSize") } }
    @Published var showsFullWindow: Bool { didSet { store.set(showsFullWindow, forKey: "largePreview") } }
    @Published var includesMinimized: Bool { didSet { store.set(includesMinimized, forKey: "includeMinimized") } }
    @Published private(set) var ignored: [String] { didSet { store.set(ignored, forKey: "excludedBundles") } }

    static let delays = 0.0...1000.0

    private let store: UserDefaults

    init(_ store: UserDefaults = .standard) {
        self.store = store
        let delay = store.object(forKey: "hoverDelay") as? Double ?? 400
        hoverDelay = delay.isFinite ? min(Self.delays.upperBound, max(Self.delays.lowerBound, delay)) : 400
        size = store.string(forKey: "previewSize").flatMap(Size.init) ?? .medium
        showsFullWindow = store.object(forKey: "largePreview") as? Bool ?? true
        includesMinimized = store.object(forKey: "includeMinimized") as? Bool ?? true
        ignored = store.stringArray(forKey: "excludedBundles") ?? []
    }

    var peek: PeekSettings {
        PeekSettings(delay: hoverDelay / 1000, previewHeight: size.height,
                     showsFullWindow: showsFullWindow, includesMinimized: includesMinimized)
    }

    func ignores(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return ignored.contains { $0.caseInsensitiveCompare(bundleID) == .orderedSame }
    }

    func ignore(_ bundleID: String) { if !ignores(bundleID) { ignored.append(bundleID) } }
    func stopIgnoring(_ bundleID: String) { ignored.removeAll { $0.caseInsensitiveCompare(bundleID) == .orderedSame } }
}
