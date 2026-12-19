import Foundation
import Testing
import UIKit
@testable import Ryft

@MainActor
struct LaunchScreenColorTests {
    private struct ColorSet: Decodable {
        struct Entry: Decodable {
            let idiom: String
            let appearances: [[String: String]]?
            let color: ColorValue
        }

        struct ColorValue: Decodable {
            let space: String
            let components: [String: String]

            enum CodingKeys: String, CodingKey {
                case space = "color-space"
                case components
            }
        }

        let colors: [Entry]
    }

    @Test func launchScreenUsesOneUniversalCloudColor() throws {
        let launch = try #require(Bundle.main.infoDictionary?["UILaunchScreen"] as? [String: Any])
        let name = try #require(launch["UIColorName"] as? String)
        #expect(name == "LaunchCloud")
        #expect(UIColor(named: name, in: .main, compatibleWith: nil) != nil)

        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let url = repo.appendingPathComponent("Ryft/Assets.xcassets/LaunchCloud.colorset/Contents.json")
        let colors = try JSONDecoder().decode(ColorSet.self, from: Data(contentsOf: url)).colors
        #expect(colors.count == 1)
        let entry = try #require(colors.first)
        #expect(entry.idiom == "universal" && entry.appearances == nil)
        #expect(entry.color.space == "srgb")
        let cloud = DirectionColorToken.cloud.hex
        #expect(cloud == 0xF2F2F4)
        #expect(entry.color.components == [
            "red": String(format: "0x%02X", (cloud >> 16) & 0xFF),
            "green": String(format: "0x%02X", (cloud >> 8) & 0xFF),
            "blue": String(format: "0x%02X", cloud & 0xFF),
            "alpha": "1.000",
        ])
    }
}
