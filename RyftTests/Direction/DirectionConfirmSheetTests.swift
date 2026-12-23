#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionConfirmSheetTests {
    @Test(arguments: ["Discard", "Keep editing", "Close"])
    func onlyTheFirstChoiceRuns(_ first: String) async throws {
        var actions = 0, cancels = 0
        let sheet = DirectionConfirmSheet(copy: .discard, action: { actions += 1 }, cancel: { cancels += 1 })
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, sheet) { window in
            try await window.wait("Discard sheet") { window.node("Discard your answers?", exactly: true) != nil }
            let choice = try #require(window.node(first, exactly: true))
            try #require(choice.activate())
            choice.activate()
            window.node(first == "Discard" ? "Keep editing" : "Discard", exactly: true)?.activate()
            #expect(actions == (first == "Discard" ? 1 : 0))
            #expect(cancels == (first == "Discard" ? 0 : 1))
        }
    }

    @Test func journalKeepsFailedEditOnCancelAndSwipeThenDiscardsToRequestedDay() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        // Exercise an online rejection. An unresolved recovery gate can prevent the PUT.
        rig.env.recoveryGate = { _ in nil }
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let model = adapter.makeModel()
        await model.load()
        let row = try #require(model.groups.flatMap(\.rows).first)
        model.set(row.id, on: !row.on)
        let draft = model.put
        let day = model.day
        let previous = model.stripDays[1]
        rig.api.faults["putJournal"] = .init(.status(422, retryAfter: nil), times: 2)
        try #require(!(await model.save()))
        try #require(rig.api.count("putJournal") == 1)
        #expect(model.error == JournalSheetModel.message(for: APIError.http(422, "")))
        #expect(adapter.store.pending(day) == nil && adapter.store.draft(day)?.entries == draft.entries)
        var finishes: [Bool] = []
        let page = DirectionLiveJournalPage(adapter: adapter, model: model) { model.isCurrent }
            .environment(\.directionFinishEntry) { finishes.append($0) }
            .directionPresented().environment(\.locale, rig.locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("Journal close button") { window.node("Close", exactly: true) != nil }
            try #require(window.node("Close", exactly: true)?.activate() == true)
            try await choose("Keep editing", in: window)
            #expect(model.pendingDiscard == nil && model.isDirty && model.put == draft && model.error != nil)

            await model.requestSelect(previous)
            try await window.wait("Discard before switching days") { window.presentedView != nil }
            try await window.waitForTransitions()
            // The same binding write SwiftUI makes when the user pulls the sheet down.
            DirectionLiveJournalPage.discardPresentation(model).wrappedValue = false
            try await window.wait("Dismissed by swipe") { window.presentedView == nil }
            #expect(model.pendingDiscard == nil && model.day == day && model.isDirty && model.put == draft)

            #expect(finishes.isEmpty && rig.api.count("putJournal") == 1)
            try #require(!(await model.save()))
            try #require(rig.api.count("putJournal") == 2)
            #expect(model.error == JournalSheetModel.message(for: APIError.http(422, "")))
            #expect(model.day == day && model.isDirty && model.put == draft && !model.saved)
            #expect(adapter.store.pending(day) == nil && adapter.store.draft(day)?.entries == draft.entries)

            await model.requestSelect(previous)
            try await choose("Discard", in: window)
            #expect(model.day == previous && !model.isDirty && model.pendingDiscard == nil)
            #expect(finishes.isEmpty && rig.api.count("putJournal") == 2)
            #expect(adapter.store.draft(day) == nil && adapter.store.pending(day) == nil)
            #expect(rig.api.journalPuts[day] == nil)
        }
    }

    @Test func discardOnCloseFinishesOnceWithoutSaving() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let model = adapter.makeModel()
        await model.load()
        let row = try #require(model.groups.flatMap(\.rows).first)
        model.set(row.id, on: !row.on)
        var finishes: [Bool] = []
        let page = DirectionLiveJournalPage(adapter: adapter, model: model) { model.isCurrent }
            .environment(\.directionFinishEntry) { finishes.append($0) }
            .directionPresented().environment(\.locale, rig.locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try #require(!model.requestClose())
            try await choose("Discard", in: window)
            #expect(finishes == [false] && model.pendingDiscard == nil)
            #expect(rig.api.count("putJournal") == 0)
        }
    }

    private func choose(_ label: String, in window: HostedWindow) async throws {
        try await window.wait(label) { window.presentedNodes()?.contains { $0.label == label } == true }
        try await window.waitForTransitions()
        let button = try #require(window.presentedNodes()?.first { $0.label == label })
        try #require(button.activate())
        try await window.wait("Confirmation dismissed") { window.presentedView == nil }
    }

    @Test(arguments: ["en", "de"])
    func allThreeSheetsShowWholeLabels(_ language: String) async throws {
        let german = language == "de"
        let locale = Locale(identifier: language)
        let size: DynamicTypeSize = german ? .accessibility5 : .large
        let category: UIContentSizeCategory = german ? .accessibilityExtraExtraExtraLarge : .large
        let message = german
            ? "Du löschst deine Weckzeiten, dein Schlafziel und die Zeit zum Abschalten von diesem iPhone. "
                + "Die Erinnerung und der Wecker werden ausgeschaltet."
            : "This removes your wake-up times, sleep goal and wind-down time from this iPhone. It also turns off your bedtime reminder and alarm."
        let cancel = german ? "Abbrechen" : "Cancel"
        let cases: [(String, DirectionConfirmSheet.Copy, String, String?, String, String)] = [
            ("253-3592", .logOut, german ? "Von RYFT abmelden?" : "Log out of RYFT?", nil, german ? "Abmelden" : "Log out", cancel),
            ("253-3661", .discard, german ? "Antworten verwerfen?" : "Discard your answers?", nil, german ? "Verwerfen" : "Discard",
             german ? "Weiter bearbeiten" : "Keep editing"),
            ("253-3766", .turnOff, german ? "Bettzeit und Aufwachen ausschalten?" : "Turn off Bedtime and wake?", message,
             german ? "Ausschalten" : "Turn off", cancel),
        ]
        for (frame, copy, title, detail, action, quiet) in cases {
            let sheet = DirectionConfirmSheet(copy: copy, action: {}, cancel: {})
                .background(DirectionColor.cloud).directionPresented().environment(\.locale, locale)
            // Expose the full scroll content, including the bottom controls of the AX5 schedule sheet.
            try await HostedWindow.run(width: 393, height: 2200, typeSize: size, category: category, deviceInsets: .zero, sheet) { window in
                try await window.settle()
                let labels = try [title, detail, action, quiet, german ? "Schließen" : "Close"].compactMap { $0 }.map { label in
                    try #require(window.node(label, exactly: true), "\(frame) missing \(label): \(window.nodes().map(\.label))")
                }
                let heading = try #require(labels.first)
                #expect(heading.traits.contains(.header))
                for node in labels.suffix(3) {
                    #expect(node.traits.contains(.button) && node.frame.width >= 44 && node.frame.height >= 44)
                }
                for node in labels.dropLast() {
                    let style: DirectionTextStyle = node.label == title ? .titleSheet : node.label == detail ? .bodyLParagraph
                        : node.label == action ? .button : .bodyLMedium
                    checkWhole(node, style: style, size: size, locale: locale)
                }
                for (above, below) in zip(labels.dropLast(), labels.dropFirst().dropLast()) {
                    #expect(above.frame.maxY <= below.frame.minY + 1)
                }
                try capture(window, name: frame + (german ? "-de-ax5" : "-en"), bottom: labels.map(\.frame.maxY).max() ?? 0)
            }
        }
    }

    private func checkWhole(_ node: HostedWindow.Node, style: DirectionTextStyle, size: DynamicTypeSize, locale: Locale) {
        let inset = node.traits.contains(.button) ? DirectionSpacing.controlPadding : 0
        let width = node.frame.width - 2 * inset
        func measure(_ text: String, width: CGFloat) -> CGSize {
            let view = Text(verbatim: text).directionText(style).fixedSize(horizontal: false, vertical: true)
                .environment(\.dynamicTypeSize, size).environment(\.locale, locale)
            return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 10000))
        }
        let needed = measure(node.label, width: width + 1)
        #expect(node.frame.height + 1 >= needed.height, "Truncated \(node.label) in \(node.frame), needs \(needed)")
        for word in node.label.split(separator: " ") {
            let natural = measure(String(word), width: 10000)
            #expect(width + 1 >= natural.width, "Broken word \(word) needs \(natural.width), has \(width)")
        }
        #expect(node.frame.minX >= -1 && node.frame.maxX <= 394)
    }

    private func capture(_ window: HostedWindow, name: String, bottom: CGFloat) throws {
        let size = CGSize(width: window.window.bounds.width, height: ceil(bottom) + 34)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
        }
        // The top edge blur leaves the accessibility frames intact but washes out the grabber.
        // Its 18% carbon fill on cloud should darken the centre by about 0.16 in sRGB.
        let pixels = try WindowPixels(image: image)
        let x = size.width / 2
        let y = DirectionControlMetrics.grabberTop + DirectionControlMetrics.grabberHeight / 2
        let background = pixels.at(x + DirectionControlMetrics.grabberWidth, y)
        #expect(background.r - pixels.at(x, y).r > 0.10, "Blurred confirmation header in \(name)")

        guard let path = ProcessInfo.processInfo.environment["DIRECTION_CONFIRM_SHOTS"] else { return }
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"), options: .atomic)
    }
}
#endif
