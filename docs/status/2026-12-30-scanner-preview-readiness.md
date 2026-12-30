# 2026-12-30 · Scanner startup readiness

Branch: `fix/scanner-preview-readiness`

**Done:** Separate capture-session startup from preview-layer rendering, use the public AVFoundation rendering state without reading video frames, and bound the post-permission startup wait. An expired or stopped lifetime cannot re-enable capture. Reuse the existing unavailable, retry and manual/search controls. Detach an old preview layer when its surface is dismantled. The local-only shutter and catalog routing are unchanged.

**Open:** Exact-head CI and signed iPhone tests: system Camera baseline, first open, close/reopen, return after background, timeout/retry and manual entry in both languages; compare the preview's visible movement separately from AVFoundation's rendering state. Test both code and photo modes with authorized scope and no real image/log data. The underlying device-camera freeze and independent online catalog miss are not diagnosed by this change.

**Blocked:** No local Xcode or paired iPhone was available. No camera records, account information, or telemetry collected.
