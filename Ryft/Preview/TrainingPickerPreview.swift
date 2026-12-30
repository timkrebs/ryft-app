#if DEBUG
import SwiftUI

struct TrainingPickerPreview: View {
    @State private var favorites: [Sport] = [.running, .yoga]
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionSelectActivity(catalog: { query, filter in
            var data = DirectionLiveTrain.catalog(recents: [.cycling], query: query, filter: filter, locale: locale,
                                                  purpose: .start(favorites), gpsSports: [.walking, .running])
            data.setFavorite = { id, selected in
                favorites.removeAll { $0.rawValue == id }
                if selected, let sport = Sport(rawValue: id) { favorites.insert(sport, at: 0) }
            }
            return data
        }, choose: { _ in }, close: {})
            .directionPresented()
    }
}

#Preview("Training · Sportarten") {
    TrainingPickerPreview()
}
#endif
