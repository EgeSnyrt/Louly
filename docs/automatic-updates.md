# Automatic updates

iPet uses Sparkle to check the latest stable GitHub Release feed and update the
existing `.app` bundle in place. Automatic checks and downloads are enabled.
The menu bar also has **Güncellemeleri denetle…** for a manual check.

## One-time release setup

The currently installed build on this maintainer Mac now includes Sparkle and
was placed in the existing `/Applications/iPet.app` location. The published
`v0.1.0` release DMG predates Sparkle and does not include `appcast.xml`; users
who install that DMG need one update-capable build installed before later
versions can update automatically.

Sparkle's private EdDSA key was generated into the maintainer Mac's login
Keychain. Its public key is embedded in `Scripts/Info.plist`. Export the private
key from Sparkle's package tool and add its contents as the repository Actions
secret `SPARKLE_PRIVATE_KEY`:

```sh
swift package resolve
.build/artifacts/sparkle/Sparkle/bin/generate_keys -x "$TMPDIR/ipet-sparkle-private-key"
```

Copy the file contents directly into GitHub repository **Settings → Secrets and
variables → Actions**, then securely delete the temporary file. Never commit or
paste the private key into source code or an issue.

Add these additional Actions secrets:

| Secret | Value |
| --- | --- |
| `APPLE_CERTIFICATE_P12` | Base64-encoded Developer ID Application certificate exported as a `.p12` |
| `APPLE_CERTIFICATE_PASSWORD` | Password used when exporting that certificate |
| `KEYCHAIN_PASSWORD` | Temporary password for the CI keychain |
| `APPLE_ID` | Apple ID used for notarization |
| `APPLE_TEAM_ID` | Apple Developer team ID |
| `APPLE_APP_SPECIFIC_PASSWORD` | App-specific password for `notarytool` |

After configuring the secrets, publish a GitHub Release with a tag such as
`v0.1.1`. The workflow builds a universal arm64/x86_64 app, signs and notarizes
it, signs the update archive with Sparkle's EdDSA key, and attaches both the
ZIP and `appcast.xml` to the release.

The release workflow has not run yet. GitHub repository secrets and a Developer
ID certificate are required before the first release can be published through
it.
