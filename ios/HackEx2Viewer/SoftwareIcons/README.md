# Software icon slot (placeholder)

Place local software icons here / in `Assets.xcassets/SoftwareIcons`
as image sets named `sw-<slug>` (e.g. `sw-bypasser`, `sw-spam`,
`sw-rootkit`, `sw-siphon`, `sw-firewall`, `sw-password-cracker`,
`sw-password-encryptor`, `sw-proxy`, `sw-antivirus`, `sw-keygen`,
`sw-trace`, `sw-message-encryptor`, `sw-notepad`).
Template rendering is applied, so single-color vector PDF/PNG works.

If no `sw-<slug>` asset exists, the app draws the common
Material Symbols Rounded fallback (Apache-2.0) from
`CommonIcons.swift` — same icons as Windows/Android.

Original game icons are intentionally NOT included and must not be
committed/pushed to the public GitHub repo. They are local-only,
temporary, and must be removed/replaced before any distribution
(see docs/distribution.md checklist).
