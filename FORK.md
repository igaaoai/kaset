# Kaset fork (igaaoai)

A personal fork of [sozercan/kaset](https://github.com/sozercan/kaset), built locally and installed on one Mac.

## What's different

- **Next track starts while the window is hidden.** Upstream issue: [sozercan/kaset#653](https://github.com/sozercan/kaset/issues/653). When a newly loaded track should autoplay but playback isn't confirmed, `PlayerService+AutoplayStallRecovery.swift` asks the playback WebView to play through the native `evaluateJavaScript` path. That path works while the page is hidden. It retries at 1.5, 3, 6 and 12 seconds, and again when the app becomes active. It never overrides an explicit pause, an ad, or a newer track load.
- **Diagnostics.** The log now shows why router navigation falls back to a full page load, and why Up Next injection fails.
- **Local build without a Developer ID** (`Scripts/build-fork.sh`):
  - It uses its own bundle ID (`com.igaaoai.Kaset`), so it never shares a container, settings or session with the upstream app.
  - It's signed ad hoc. Sandboxed ad-hoc builds hang in the Keychain, so it's compiled with `KASET_LOCAL_COOKIE_STORAGE`. The auth-cookie backup then lives in the app container (`Application Support/Kaset/cookies.dat`, mode 0600) instead of the Keychain, the same way debug builds work.
  - Sparkle automatic checks are off, and the feed points at `fork-appcast.xml`, which publishes nothing. Upstream updates can't replace the fork.

## Build and install

Requires the full Xcode. The Command Line Tools alone lack `actool` and the App Intents metadata processor.

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer Scripts/build-fork.sh install
```

`install` quits Kaset, moves an upstream `/Applications/Kaset.app` to `~/Applications/Kaset (upstream <version>).app`, and copies the fork into `/Applications`. The first launch needs a fresh sign-in, because it's a different bundle ID.

## Syncing with upstream

```bash
git fetch upstream
git rebase upstream/main
```
