// Inter 4 for the Direction prototype (D-A9).
#if DEBUG
import CoreText
import Foundation

// Stored properties are immutable, NSCache is thread-safe, CT fonts and descriptors are immutable,
// and Swift initializes the shared static let once.
final class DirectionInterVariable: @unchecked Sendable {
    static let bundled = DirectionInterVariable(url: Bundle.main.url(forResource: "DirectionInterVariable", withExtension: "ttf"))

    static let opticalSize: CGFloat = 14

    private let descriptor: CTFontDescriptor
    private let fonts = NSCache<NSString, CTFont>()

    init?(url: URL?) {
        guard let url else { return nil }
        var error: Unmanaged<CFError>?
        if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
            guard let error = error?.takeRetainedValue(),
                  CFEqual(CFErrorGetDomain(error), kCTFontManagerErrorDomain),
                  CFErrorGetCode(error) == CTFontManagerError.alreadyRegistered.rawValue else { return nil }
        }
        guard let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              let descriptor = descriptors.first else { return nil }
        self.descriptor = descriptor
    }

    func font(weight: Int, scaledSize: CGFloat) -> CTFont {
        let key = "\(weight)/\(scaledSize)" as NSString
        if let cached = fonts.object(forKey: key) { return cached }

        // opsz stays at 14, the font's default instance, at every size (D-L33): measured against 48 Figma runs it fits
        // best (max 3.6 pt, mean 1.1 pt), while opsz = size narrows titles and scores by up to 6.5 pt.
        let axes: [Int: CGFloat] = [0x77676874: CGFloat(weight), 0x6F70737A: Self.opticalSize]
        let varied = CTFontDescriptorCreateCopyWithAttributes(descriptor, [kCTFontVariationAttribute: axes] as CFDictionary)
        let font = CTFontCreateWithFontDescriptor(varied, scaledSize, nil)
        fonts.setObject(font, forKey: key)
        return font
    }
}
#endif
