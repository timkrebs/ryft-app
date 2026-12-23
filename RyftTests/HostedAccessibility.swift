import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// New callers queue behind existing waiters, including when a suite immediately opens its next window.
@MainActor
final class HostedWindowAdmission {
    private struct Waiter {
        let id: UUID
        let continuation: CheckedContinuation<Void, Error>
    }

    private var busy = false
    private var waiters: [Waiter] = []

    func acquire() async throws {
        try Task.checkCancellation()
        guard busy else {
            busy = true
            return
        }
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                guard !Task.isCancelled else {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                waiters.append(Waiter(id: id, continuation: continuation))
            }
        } onCancel: {
            Task { @MainActor in
                if let index = self.waiters.firstIndex(where: { $0.id == id }) {
                    self.waiters.remove(at: index).continuation.resume(throwing: CancellationError())
                }
            }
        }
        if Task.isCancelled {
            release()
            throw CancellationError()
        }
    }

    func release() {
        if waiters.isEmpty { busy = false } else { waiters.removeFirst().continuation.resume() }
    }
}

/// Real views in a real window, measured through the accessibility tree: the frames VoiceOver would use, in screen points.
/// SwiftUI builds that tree only while the system's accessibility automation is on, which a test process has to switch on
/// itself (the same switch UI tests flip from outside), and it stays on: see `automationEnabled`. One window at a time: `run`
/// waits for the one before, so suites running side by side can't read each other's frames.
@MainActor
final class HostedWindow {
    /// UIKit's accessibility calls are main-actor: nesting in the class doesn't carry its isolation over.
    @MainActor
    struct Node {
        let label: String
        let value: String?
        /// What VoiceOver reads after the label and value, nil or empty when the element has none.
        let hint: String?
        let frame: CGRect
        let traits: UIAccessibilityTraits
        fileprivate let object: NSObject

        var isEnabled: Bool { !traits.contains(.notEnabled) }
        var isSelected: Bool { traits.contains(.selected) }

        /// A tap as VoiceOver's double tap does it.
        @discardableResult
        func activate() -> Bool { object.accessibilityActivate() }

        /// VoiceOver starts at the focused element and lets its containers handle an unconsumed escape.
        func escape() -> Bool {
            var current: NSObject? = object
            var seen = Set<ObjectIdentifier>()
            while let element = current, seen.insert(ObjectIdentifier(element)).inserted {
                if element.accessibilityPerformEscape() { return true }
                // SwiftUI's nodes aren't `UIAccessibilityElement`s but answer `accessibilityContainer`; views end in
                // their superview, as UIKit's own walk does.
                let selector = NSSelectorFromString("accessibilityContainer")
                if let container = (element as? UIAccessibilityElement)?.accessibilityContainer as? NSObject {
                    current = container
                } else if element.responds(to: selector), let container = element.perform(selector)?.takeUnretainedValue() as? NSObject {
                    current = container
                } else {
                    current = (element as? UIView)?.superview
                }
            }
            return false
        }

        var isAdjustable: Bool { traits.contains(.adjustable) }
        /// SwiftUI's `.accessibilityAddTraits(.isModal)`: the rest of the screen is hidden from VoiceOver while it is there.
        var isModal: Bool { object.accessibilityViewIsModal }
        /// The UI tests' handle (`.accessibilityIdentifier`).
        var identifier: String? { object.value(forKey: "accessibilityIdentifier") as? String }
        /// What Voice Control takes for this element.
        var inputLabels: [String] { object.accessibilityUserInputLabels ?? [] }
        func increment() { object.accessibilityIncrement() }
        func decrement() { object.accessibilityDecrement() }

        /// The names VoiceOver's actions rotor offers.
        var actionNames: [String] { (object.accessibilityCustomActions ?? []).map(\.name) }

        /// What VoiceOver's Links rotor reaches inside this element, in order: a `Text`'s inline links, each with its own
        /// label and frame.
        var links: [Node] {
            guard let rotor = object.accessibilityCustomRotors?.first(where: { $0.systemRotorType == .link }) else { return [] }
            var found: [Node] = []
            var current = UIAccessibilityCustomRotorItemResult(targetElement: object, targetRange: nil)
            for _ in 0..<20 {
                let predicate = UIAccessibilityCustomRotorSearchPredicate()
                predicate.searchDirection = .next
                predicate.currentItem = current
                guard let next = rotor.itemSearchBlock(predicate), let element = next.targetElement as? NSObject,
                      !found.contains(where: { $0.object === element }) else { break }
                found.append(Node(label: element.accessibilityLabel ?? "", value: element.accessibilityValue,
                                  hint: element.accessibilityHint, frame: element.accessibilityFrame,
                                  traits: element.accessibilityTraits, object: element))
                current = next
            }
            return found
        }

        @discardableResult
        func perform(action name: String) -> Bool {
            guard let action = object.accessibilityCustomActions?.first(where: { $0.name == name }) else { return false }
            if let handler = action.actionHandler { return handler(action) }
            if let target = action.target { _ = (target as AnyObject).perform(action.selector, with: action) }
            return true
        }
    }

    let window: UIWindow
    let host: UIHostingController<AnyView>
    private static let admission = HostedWindowAdmission()

    /// Roots that supply their own dependencies can skip creating a second graph with `usesPreviewEnvironment: false`.
    /// `typeSize`: the Dynamic Type size, as the shots set it.
    static func run<Content: View>(width: CGFloat, height: CGFloat, bottomInset: CGFloat = 34,
                                   typeSize: DynamicTypeSize = .large, category: UIContentSizeCategory = .large,
                                   deviceInsets: UIEdgeInsets? = nil, usesPreviewEnvironment: Bool = true,
                                   _ content: Content, body: (HostedWindow) async throws -> Void) async throws {
        try await admission.acquire()
        defer { admission.release() }
        // The app's store, opened once per test process before any window, not by a view mid-wait: without the App Group
        // (an unsigned build, as on the free macos-26) CoreData is denied the file and falls back to memory only after ~33 s
        // of diagnostics on the main thread, which a wait's first check then paid for (run 47469617858: "0 polls in 37.5 s").
        _ = TrainStore.shared
        let scene = try await windowScene()
        let root = usesPreviewEnvironment
            ? AnyView(content.previewEnvironment().environment(\.dynamicTypeSize, typeSize))
            : AnyView(content.environment(\.dynamicTypeSize, typeSize))
        let hosted = HostedWindow(scene: scene, root: root, size: CGSize(width: width, height: height),
                                  bottomInset: bottomInset, category: category, deviceInsets: deviceInsets)
        defer { hosted.close() }
        let result: Result<Void, Error>
        do {
            try await body(hosted)
            result = .success(())
        } catch {
            result = .failure(error)
        }
        await hosted.waitForTransitionsBeforeClosing()
        try result.get()
    }

    private init(scene: UIWindowScene, root: AnyView, size: CGSize, bottomInset: CGFloat,
                 category: UIContentSizeCategory, deviceInsets: UIEdgeInsets? = nil) {
        Self.automationEnabled = true
        host = UIHostingController(rootView: root)
        host.traitOverrides.preferredContentSizeCategory = category
        if deviceInsets == nil {
            host.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 0, bottom: bottomInset, right: 0)
        }
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.windowLevel = .alert + 1
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = host
        window.isHidden = false
        if let deviceInsets {
            window.layoutIfNeeded()
            // The test window may already inherit some of the simulator's insets.
            let inherited = host.view.safeAreaInsets
            host.additionalSafeAreaInsets = UIEdgeInsets(top: deviceInsets.top - inherited.top, left: deviceInsets.left - inherited.left,
                                                         bottom: deviceInsets.bottom - inherited.bottom, right: deviceInsets.right - inherited.right)
            window.layoutIfNeeded()
        }
    }

    /// The setting while a window is open and once it has gone, with `before` set first. For `HostedWindowTests`; the real
    /// value is back afterwards, and it waits its turn so no window of another suite sees the change.
    static func automationAroundAWindow(before: Bool) async throws -> (during: Bool, after: Bool) {
        try await admission.acquire()
        defer { admission.release() }
        let real = automationEnabled
        defer { automationEnabled = real }
        automationEnabled = before
        let hosted = try await HostedWindow(scene: windowScene(), root: AnyView(EmptyView()), size: CGSize(width: 100, height: 100),
                                            bottomInset: 0, category: .large)
        let during = automationEnabled
        hosted.close()
        return (during, automationEnabled)
    }

    private func close() {
        window.isHidden = true
        window.rootViewController = nil
    }

    private func waitForTransitionsBeforeClosing() async {
        // Closing mid-transition breaks UIKit keyboard handling for later windows in this process.
        // The cleanup wait runs even if the body was cancelled.
        await Task { @MainActor in
            do {
                try await waitForTransitions()
            } catch {
                Issue.record(error)
            }
        }.value
    }

    private static func isTransitioning(_ controller: UIViewController) -> Bool {
        controller.transitionCoordinator != nil || controller.isBeingPresented || controller.isBeingDismissed
            || controller.children.contains(where: isTransitioning)
            || controller.presentedViewController.map(isTransitioning) == true
    }

    private static func windowScene() async throws -> UIWindowScene {
        for _ in 0..<100 {
            if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first { return scene }
            try await Task.sleep(for: .milliseconds(50))
        }
        throw HostError.noScene
    }

    enum HostError: Error { case noScene, timeout(String) }

    /// The simulator's setting, through the same library UI tests use from outside. No window switches it off, and only
    /// `automationAroundAWindow` writes false, for its test, then puts it back. It reads false on a fresh simulator, so putting
    /// back the earlier value would be the same as switching it off, and a UI run after that can fail with "Timed out waiting
    /// for AX loaded notification". That leaving it on prevents this is inferred from a few serial runs, not shown; they are in
    /// the focused session's `ui-test-plan.md`. The symbols are looked up at run time, so a runtime without them fails every hosted test
    /// at its first `nodes()` (no elements) instead of skipping quietly.
    private static var automationEnabled: Bool {
        get {
            guard let lib = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW), let symbol = dlsym(lib, "_AXSAutomationEnabled") else { return false }
            return unsafeBitCast(symbol, to: (@convention(c) () -> Bool).self)()
        }
        set {
            guard let lib = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW), let symbol = dlsym(lib, "_AXSSetAutomationEnabled") else { return }
            unsafeBitCast(symbol, to: (@convention(c) (Bool) -> Void).self)(newValue)
        }
    }

    // MARK: the accessibility tree

    /// Every named element of the sheet presented over the host, in tree order; nil when nothing is presented. A presented
    /// sheet's views live beside the host's, so `nodes()` doesn't see them.
    func presentedNodes() -> [Node]? {
        host.presentedViewController.flatMap { $0.view }.map { nodes(in: $0) }
    }

    /// Every named element on screen, in tree order; `root`: only those under a view of the window, such as a sheet's
    /// (`presentedView`). The walk also descends the view hierarchy, which VoiceOver does not do under a view with
    /// `accessibilityElementsHidden` (SwiftUI sets it on the UIKit container of a hidden `NavigationStack`), so a hidden
    /// root's elements are listed too. `exposedOnly` stops at such a view: what VoiceOver can reach.
    func nodes(in root: UIView? = nil, exposedOnly: Bool = false) -> [Node] {
        var found: [Node] = []
        var seen = Set<ObjectIdentifier>()
        func walk(_ object: NSObject, depth: Int) {
            guard depth < 40, seen.insert(ObjectIdentifier(object)).inserted else { return }
            if exposedOnly, let view = object as? UIView, view.accessibilityElementsHidden { return }
            if String(describing: type(of: object)) == "AccessibilityNode", let label = object.accessibilityLabel, !label.isEmpty {
                found.append(Node(label: label, value: object.accessibilityValue, hint: object.accessibilityHint,
                                  frame: object.accessibilityFrame, traits: object.accessibilityTraits, object: object))
            }
            if let elements = object.accessibilityElements {
                for case let child as NSObject in elements { walk(child, depth: depth + 1) }
            } else {
                let count = object.accessibilityElementCount()
                if count != NSNotFound, count > 0 {
                    for i in 0..<count { if let child = object.accessibilityElement(at: i) as? NSObject { walk(child, depth: depth + 1) } }
                }
            }
            if let view = object as? UIView { for sub in view.subviews { walk(sub, depth: depth + 1) } }
        }
        walk(root ?? host.view, depth: 0)
        return found
    }

    /// The view of the controller presented last over the host (a sheet, a cover); nil while nothing is presented.
    var presentedView: UIView? {
        var top = host.presentedViewController
        while let next = top?.presentedViewController { top = next }
        return top?.view
    }

    /// The first element whose label is `label` (`exactly`) or starts with it.
    func node(_ label: String, exactly: Bool = false) -> Node? {
        nodes().first { exactly ? $0.label == label : $0.label.hasPrefix(label) }
    }

    /// A menu item on screen, in any of the scene's windows: UIKit draws a menu outside the host. It can be seen, not chosen:
    /// a menu runs an item only from a real touch, so `FocusedSessionUITests` does that part.
    func menuItem(_ label: String) -> NSObject? {
        func find(_ view: UIView) -> NSObject? {
            if view.accessibilityLabel == label { return view }
            for sub in view.subviews { if let hit = find(sub) { return hit } }
            return nil
        }
        return window.windowScene?.windows.lazy.compactMap { find($0) }.first
    }

    /// The colour at `point`, in window points, as drawn: sRGB components from 0 to 1.
    func pixel(at point: CGPoint) -> (r: Double, g: Double, b: Double)? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = true
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        guard let cg = image.cgImage, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var bytes = [UInt8](repeating: 0, count: 4)
        let x = Int(point.x * 3), y = Int(point.y * 3)
        let drew = bytes.withUnsafeMutableBytes { raw in
            let context = CGContext(data: raw.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space,
                                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            context?.draw(cg, in: CGRect(x: -x, y: y + 1 - cg.height, width: cg.width, height: cg.height))
            return context != nil
        }
        return drew ? (Double(bytes[0]) / 255, Double(bytes[1]) / 255, Double(bytes[2]) / 255) : nil
    }

    /// The page's vertical scroll view: the tall one as wide as the window, not the pager.
    func pageScrollView() -> UIScrollView? {
        var best: UIScrollView?
        func walk(_ view: UIView) {
            if let scroll = view as? UIScrollView, !(view is UICollectionView) {
                let frame = scroll.convert(scroll.bounds, to: window)
                if frame.width >= window.bounds.width - 1, frame.height >= 90, frame.minX >= -0.5, frame.minX < 1,
                   scroll.contentSize.height > 0, best == nil || frame.height > best!.convert(best!.bounds, to: window).height {
                    best = scroll
                }
            }
            for sub in view.subviews { walk(sub) }
        }
        walk(host.view)
        return best
    }

    /// The page's viewport in screen points: where the pill row, the toast or the keypad begins is its bottom edge.
    func pageViewport() -> CGRect? {
        pageScrollView().map { $0.convert($0.bounds, to: window) }
    }

    // MARK: waiting

    /// Waits until `condition` holds, polling the run loop (SwiftUI lays out between turns; a window gives no event).
    /// `timeout` is how long it may poll when nothing stalls; a slow runner gets the same number of polls (`HostedSettling`).
    func wait(_ what: String, timeout: Duration = .seconds(5), until condition: () -> Bool) async throws {
        try await HostedSettling.until(what, polls: Int(timeout / HostedSettling.pollInterval), condition: condition)
    }

    func waitForTransitions() async throws {
        try await wait("hosted window transitions to finish") { !Self.isTransitioning(host) }
    }

    /// Waits until the layout stopped moving: every frame and the page's scroll offset the same for 500 ms (twice a scroll's
    /// 250 ms animation) and for 5 samples, so a runner that stalls in the middle of one doesn't read as quiet. `timeout` is
    /// how long the layout may keep moving when nothing stalls; a slow runner takes fewer samples in the same time, not more
    /// moving ones, so it gets as long as it needs up to `HostedSettling.wallLimit`. A layout that never rests fails naming
    /// what moved.
    func settle(timeout: Duration = .seconds(6)) async throws {
        try await HostedSettling.untilQuiet(movingSamples: Int(timeout / HostedSettling.interval)) {
            nodes().map { HostedSettling.Entry(label: $0.label, frame: "\($0.frame)") }
                + [HostedSettling.Entry(label: "page scroll", frame: "\(pageScrollView()?.contentOffset ?? .zero)")]
        }
    }
}
