# HackEx2 Tools — iOS sync viewer (sideload)

Sync **viewing only**. No auto collection: no accessibility, no OCR, no
game input, no automation. Data is collected on PC/Android and pulled
from the sync server (`GET /sync/pull`, Bearer `db:read`). The only
outbound traffic is auth + pull. Server is not deployed yet, so the app
starts in demo mode (fictional data) until an endpoint + token are set.

## Screens

- Home summary (players, Spam /69, Expected total, Proxy expiry, sync state, feed)
- Players list (FW / ENC / Expected) + search
- Profile: name + crew tag, large IP, wallet small under IP,
  Expected Crypto with the same items as PC (Hot, Crypto/hr, Peak,
  Last reset, info icon for basis), LVL/REP/SCORE/LIFETIME centered,
  SYSTEM / APP / STATUS tiles (APP grey when no data),
  Crypto by hour 24h bar chart (peak 3h accent)
- Rankings (DEC / NOV / 3 MONTHS / REBOOT, paginated, tied ranks kept)
- Crews (members + chat read-only; game time UTC → device local)
- Queue read-only
- Settings: White / Dark / HackEx2 themes (flowing scanline on HackEx2,
  off under Reduce Motion), endpoint, token (Keychain), storage usage

JetBrains Mono Regular/Bold bundled (OFL, `HackEx2Viewer/Fonts/OFL.txt`,
~230 KB total). Design cap: app + DB ≤ 30 MB; cache is a single SQLite
snapshot row, latest only.

## Sync

- Endpoint + token in Settings. Token is stored in Keychain only.
- Manual refresh (button / pull-to-refresh). Last synced shown on Home.
- Offline cache in SQLite (`Application Support/cache.db`).
- Merge is tolerant: unknown screens/fields ignored; masked IPs and
  `0.0.0.0` never stored as real IPs; ranking period scores never
  enter player Score.
- PC LAN: point the endpoint at the PC/server on the local network
  (`NSAllowsLocalNetworking` is on; arbitrary loads are off, so a
  public endpoint must be HTTPS). USB has no direct iOS equivalent of
  `adb forward`; use LAN or the deployed server.

## Build / sideload

This VM has no Xcode/Swift toolchain, so the IPA is **not built here**.
Two routes:

1. **GitHub Actions** (`.github/workflows/ios-unsigned-ipa.yml`,
   manual dispatch): builds on macos-14 with signing disabled and
   uploads `HackEx2Viewer-unsigned.ipa` as an artifact.
2. **Mac with Xcode**: open `ios/HackEx2Viewer.xcodeproj`, select your
   team for signing, run on device; or archive unsigned the same way
   the workflow does.

Install the unsigned IPA with **AltStore / SideStore** (they re-sign
with your Apple ID; free-account installs expire after 7 days and
AltStore refreshes them). Bundle ID: `tools.hackex2.viewer`,
deployment target iOS 17, entitlements minimal (none).

Note: AltStore auth on Маша's PC expired 2026-12-26
(`invalid anisette data`) and the fix was postponed — resume steps are
in `~/memory/topics/pc-and-devices.md`. Not chased here.

## Status / gaps

- Source-complete first slice; **not compile-verified** (no Swift
  toolchain in VM). First CI/Mac build is the verification step.
- Expected Crypto values arrive precomputed in sync records
  (`expected_crypto`, `crypto_per_hour`, `peak_hours`, `hour_bars`);
  the viewer does not recompute them.
- Discord OAuth login flow in-app is not implemented; token is pasted
  manually until the server is deployed.

<!-- CI retrigger: runner acquisition retry -->

<!-- CI retrigger: run #5 runner acquisition retry -->

<!-- CI retrigger: run #6 runner acquisition retry -->

<!-- CI retrigger: run #7 runner acquisition retry -->
