#if DEBUG
import SwiftUI

struct RyftLightPreviewScreen: View {
    // Read the enclosing root's latch before the catalog sets its own appearance.
    @Environment(\.designRyft) private var designRyft

    init() {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(6)) {
                VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                    Text(verbatim: "Ryft light preview").ryftType(.heading)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: "The colours and type of the Ryft light system (ADR 0031). This screen always draws them; "
                         + "the rest of the app switches to the light look only with app.design_ryft on, after a restart.")
                        .ryftType(.bodySmall).foregroundStyle(Theme.Ryft.muted)
                    Text(verbatim: "app.design_ryft this launch: \(designRyft ? "on" : "off")").ryftType(.utility)
                }
                RyftSwatchCatalog()
                RyftTypeScale()
                Text(verbatim: "Components").ryftType(.headingSmall).accessibilityAddTraits(.isHeader)
                RyftComponentsCatalog()
                // PR3-B: RyftNavigationCatalog()
            }
            .foregroundStyle(Theme.Ryft.ink)
            .padding(Theme.Ryft.screenPadding)
        }
        .navigationTitle(Text(verbatim: "Ryft light"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        // No scheme of its own: pushed inside the Profile sheet, it would turn the whole sheet light (review of PR 2).
        .ryftDesignContent()
    }
}

#Preview("Ryft light preview screen") {
    NavigationStack { RyftLightPreviewScreen() }.ryftDesignPreview()
}
#endif
