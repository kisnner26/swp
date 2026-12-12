# SWP - Selective Window Privacy
Stack: mac/ Swift 5.9+, Metal, ScreenCaptureKit, CoreBluetooth (Xcode 15+, macOS 14/15). firmware/ C++ ESP-IDF 5.x via PlatformIO (rig = ESP32-S3, glasses = ESP32-C3). tools/ Python 3.11+, numpy, scipy, matplotlib, pyserial.

Physical premises (do not contradict; if one is infeasible, say so and propose an alternative):
1. Cancellation in linear light: L_inv = Lmax - L (sRGB -> linear, invert, -> sRGB), with contrast-compression parameter k. Target neutral = 0.5 linear.
2. The pair (original, inverse) uses the SAME captured frame; latch texture only at pair boundaries.
3. ProMotion is variable: force 120 Hz with continuous rendering; measure real frame pacing.
4. Sync time comes from the drawable's real presentation time (addPresentedHandler), not the display-link tick.
5. Shutter state and LCD polarity are independent. OPEN_ACTIVE_LEVEL is a config flag (TN cells are often normally white). Polarity alternates only between periods with voltage applied (DC balance).
6. Firmware is a PLL against sync events, never a free-running PWM.
7. Sync route B (base): BLE presentation timestamps + clock-offset estimation (min-delay filter) + PLL in the glasses. Route A (fallback): corner patch + photodiode; visible patch contradicts privacy. Route choice decided by measured p99 jitter (~0.5 ms target after PLL); this is a hypothesis.
8. LCD scanout and pixel response mean a global shutter sees only a fraction of rows clean (rough 25-35% with ~3 ms response). Unverified; Gate 0 measures it.
9. Limits to document: does not defeat screen-capture software; a camera with exposure < 1/120 s reveals it; rest of screen at ~50% brightness through glasses; peripheral flicker risk.

Rules: compilable modular code, no placeholders/pseudocode/TODO stubs. State explicitly what could not be verified. Each deliverable ends with build commands, minimal test, open risks. No emojis anywhere (code, comments, docs, UI, commits). Docs dense and minimal. Cite external technical claims with a direct URL or mark unverified. One phase at a time; never start the next without explicit "continue". No allocations in the render hot path; one draw per refresh.

Distribution v1: Developer ID + notarization + hardened runtime, no sandbox, outside the Mac App Store. Screen Recording is TCC at runtime (CGPreflightScreenCaptureAccess / CGRequestScreenCaptureAccess). Prefer SCContentSharingPicker (macOS 14+); verify it yields a usable contentRect. Overlay: orderWindow(.above, relativeTo: targetWindowNumber), not a floating level (unverified for other-process windows). Bluetooth: NSBluetoothAlwaysUsageDescription.
