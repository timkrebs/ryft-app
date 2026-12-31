# RYFT symbols

`symbols.json` is the artwork source for both targets. The original Direction export stays in the design handover. New drawings keep its 61 identifiers and its square coordinate system.

## Drawing

- Draw on a 20 × 20 grid. Allow room for the 1.65-unit line with round caps and joins. Check at 14, 20 and 28 pt.
- Use one recognisable silhouette and a small detail where it helps identification, such as the two summits inside Today. Keep counters open. Use solid dots for small accents.
- Each entry contains an SVG fragment. Paths, circles and rounded rectangles are supported. Add a solid detail with `fill="currentColor" stroke="none"`. Keep holes wound opposite to the surrounding shape. Use separate shapes for distinct details.
- Keep colour, the tap target, the accessible name and the action in the caller. The German names in the design source are catalogue metadata only. App copy lives in the existing English and German string catalogues.

## Using the art

- In Direction use `DirectionIconView(.home)` or an existing `DirectionGlyph`. Generated paths scale with the frame. Views stay independent of app models.
- Native controls outside Direction can use typed resources, for example `Label("Workout", image: .ryftDumbbell)`. Model-supplied tokens go through `Image(ryftSymbol:)` and the generated alias table. The original strings are stable identifiers. Apple provider branding has a single explicit exception. Unknown tokens show a RYFT question mark.
- The token initializer creates decorative images. For an icon that speaks on its own, use `Image(RyftSymbol.asset(token), label: Text(title))`. For a button with a decorative icon, give the button its accessible name.
- Each sport in the activity picker has its own motif. Older history entries may identify only the sport family. Keep the family motif when the precise sport is unknown.
- Only the app and widget targets own asset catalogues. The generator detects typed resource references and literal state tokens in the widget sources. When adding a computed token, make sure each possible value appears as a literal there. Shared Swift code stays in `Shared/`.

## Verification

Run `make direction-icons` on macOS to regenerate Swift and symbol assets. The Swift helper converts strokes to closed outlines for the native asset compiler. The template supplies the baseline, cap height and advance at all three SwiftUI image scales. Small and large outlines scale around the cap-height midline at 80% and 120%. Keep generated files under version control. Remove obsolete symbol sets when retiring a token. `python3 scripts/direction-icons.py --check` compares the generated Swift, templates, source fingerprints and outlines without requiring a graphics runtime.

Run `DirectionIconTests` on an iOS simulator. Creating `build/SymbolShots/` before the run also saves a local comparison of SwiftUI paths and the compiled native symbols. Check the tab bar and activity picker in the context of their cards, ordinary and accessibility text sizes, and the widget on a device.
