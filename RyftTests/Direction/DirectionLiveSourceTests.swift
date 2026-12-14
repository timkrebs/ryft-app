import Foundation
import Testing

@MainActor
struct DirectionLiveSourceTests {
    @Test func bothDirectionFoldersUseOnlyExistingReadAndWritePaths() throws {
        let live = try DirectionSources.files(under: "Ryft/DirectionLive")
        let sources = try DirectionSources.direction() + live
        let clients = #"\b(APIClient|PlatformAPI|URLSession|HealthKitManager|\w*Uploader|uploader|mealOutbox)\b"#
        for file in sources {
            #expect(try !DirectionSources.contains(clients, in: file.bare), "\(file.path)")
        }
        let root = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        #expect(root.bare.contains("AppRootContent") && root.bare.contains("pullToRefresh") && root.bare.contains("auth.signOut"))
    }

    @Test func liveViewsHoldNavigationAndClockStateOnly() throws {
        let live = try DirectionSources.files(under: "Ryft/DirectionLive")
        let viewLayer = try DirectionSources.direction().filter { !DirectionDebugOnlyRules.isDebugOnly($0.path) }
        let stateProperty = #"@State(?:\([^)]*\))?\s+(?:private\s+)?var\s+(\w+)"#
        let allowedLiveState: Set<String> = ["showsWelcome", "showsDeveloperFlags", "sheet", "clockTick"]
        let storedAccountData = #"(?m)^\s*(?:private\s+)?(?:let|var)\s+\w+\s*:\s*(?:User\b|DailyScore\b|DayDetail\b|AccountBinding\b|Session\b)(?:\?|\s*$)"#
        for file in live + viewLayer {
            #expect(try !DirectionSources.contains(storedAccountData, in: file.bare), "\(file.path)")
        }
        for file in live {
            let properties = Set(try DirectionSources.captures(stateProperty, in: file.bare))
            #expect(properties.isSubset(of: allowedLiveState), "\(file.path) stores \(properties.subtracting(allowedLiveState))")
            #expect(try !DirectionSources.contains(#"\b\w*Fixtures\b|\bDirectionRoot\b|\bDirectionAppData\b"#, in: file.bare), "\(file.path)")
        }
    }
}
