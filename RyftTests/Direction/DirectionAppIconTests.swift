#if DEBUG
import Testing
@testable import Ryft

@MainActor
final class DirectionTestAppIconClient: DirectionAppIconClient {
    var supportsAlternates: Bool
    var activeName: String?
    private(set) var requests: [String?] = []
    var onRequest: ((String?) async throws -> Void)?

    init(supported: Bool = true, activeName: String? = nil) {
        supportsAlternates = supported
        self.activeName = activeName
    }

    func request(_ name: String?) async throws {
        requests.append(name)
        if let onRequest { try await onRequest(name) } else { activeName = name }
    }
}

@MainActor
struct DirectionAppIconTests {
    @Test("Fresh profile stores each own an in-memory selection")
    func independentSelections() async {
        let first = DirectionProfileStore().appIcons
        let second = DirectionProfileStore().appIcons
        #expect(first.active == .standard && second.active == .standard)
        await first.selectIcon(.dark)
        #expect(first.active == .dark && second.active == .standard)
    }

    @Test("The three choices map to the shipped set, preview and iOS alternate name")
    func choiceNames() {
        let choices = DirectionAppIconChoice.allCases
        #expect(choices.map(\.rawValue) == ["AppIcon", "AppIconDark", "AppIconTinted"])
        #expect(choices.map(\.alternateName) == [nil, "AppIconDark", "AppIconTinted"])
        #expect(choices.map(\.previewName) == ["DirectionIconDefault", "DirectionIconDark", "DirectionIconTinted"])
    }

    @Test("Selection reads the system name and sends nil to restore the primary icon")
    func selection() async {
        let client = DirectionTestAppIconClient(activeName: "AppIconDark")
        let picker = DirectionAppIconPicker(client: client)
        #expect(picker.active == .dark)
        await picker.selectIcon(.tinted)
        #expect(picker.active == .tinted)
        await picker.selectIcon(.standard)
        #expect(picker.active == .standard)
        #expect(client.requests == ["AppIconTinted", nil])
        client.activeName = "AppIconDark"
        #expect(picker.active == .dark)
        client.activeName = "other"
        #expect(picker.active == nil)
    }

    @Test("After a refusal the picker shows the OS selection, including a change during the request")
    func refusal() async {
        struct Refused: Error {}
        let client = DirectionTestAppIconClient(activeName: "AppIconDark")
        let picker = DirectionAppIconPicker(client: client)
        client.onRequest = { _ in
            #expect(picker.active == .dark)
            client.activeName = nil
            throw Refused()
        }
        var failures = 0
        await picker.selectIcon(.tinted) { failures += 1 }
        #expect(failures == 1)
        #expect(client.requests == ["AppIconTinted"])
        #expect(picker.active == .standard && !picker.isChanging)
        client.onRequest = nil
        await picker.selectIcon(.dark)
        #expect(picker.active == .dark)
    }

    @Test("An unsupported device, the active row and an in-flight request produce no additional requests")
    func guards() async {
        let client = DirectionTestAppIconClient(supported: false)
        let picker = DirectionAppIconPicker(client: client)
        #expect(!picker.isSupported)
        await picker.selectIcon(.dark)
        client.supportsAlternates = true
        await picker.selectIcon(.standard)
        #expect(client.requests.isEmpty)
        client.onRequest = { name in
            client.onRequest = nil
            #expect(picker.isChanging)
            await picker.selectIcon(.tinted)
            client.activeName = name
        }
        await picker.selectIcon(.dark)
        #expect(client.requests == ["AppIconDark"] && picker.active == .dark)
    }
}
#endif
