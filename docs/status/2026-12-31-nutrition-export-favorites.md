## Nutrition export favourites · 2026-12-31

Branch `fix/nutrition-export-favorites`

- **Done.** Follow up on the #386 device-build record: carry D284 first-page favourites into the shared nutrition diary JSON, preserving IDs, empty names, order, original timestamp precision and empty-versus-absent fields. Added real-file regression coverage over two pages, including older-server compatibility.
- **Open.** Exact-head iOS simulator CI; confirm the shared file on the next approved signed iPhone build with synthetic favourites. No live export or user data used.
- **Blocked on Apple, Supabase or the owner.** No App Store/TestFlight distribution or platform consent/write change from this PR.
