# Automatic updates

Louly uses Sparkle to check the latest stable GitHub Release feed and update the
existing `.app` bundle in place. Automatic checks and downloads are enabled.
The menu bar also has **Güncellemeleri denetle…** for a manual check.

## Release signing modes

The release workflow always builds universal arm64 and x86_64 binaries and
requires the `SPARKLE_PRIVATE_KEY` Actions secret to sign the update feed.
Developer ID credentials are optional as a complete set:

- When all certificate and notarization credentials are configured, the
  workflow signs with Developer ID, notarizes the app, staples its ticket,
  and uploads a Sparkle update ZIP and `appcast.xml`.
- When none are configured, the workflow ad-hoc signs the app and uploads an
  `UNNOTARIZED` DMG alongside the Sparkle EdDSA-signed update ZIP and
  `appcast.xml`. Partial credential configuration fails before building.

## Opening an unnotarized download

Download Louly only from the [official GitHub releases](https://github.com/EgeSnyrt/Louly/releases).
This distribution is ad-hoc signed and not notarized by Apple. To approve it, open the DMG and
drag Louly to Applications, then attempt to open Louly from Applications. When
macOS blocks it, open **System Settings > Privacy & Security**, select **Open
Anyway** for Louly, and confirm **Open** in the dialog. After this first
approval, launch Louly normally. No Terminal command is needed.

The published `v0.1.0` release predates Sparkle and has no update-capable
appcast. Users on that version must install a newer DMG once before Sparkle
can deliver subsequent updates.

Signing and notarization credentials are configured in GitHub Actions repository
settings and are never stored in this repository.

The release workflow runs when a stable `vMAJOR.MINOR.PATCH` GitHub Release is
published. It attaches the update ZIP and `appcast.xml`; the ad-hoc path also
attaches the clearly named unnotarized DMG.
