<h1 align="center">Kaset — igaaoai fork</h1>

<p align="center">A personal fork of <a href="https://github.com/sozercan/kaset">sozercan/kaset</a>, the native macOS client for YouTube Music and YouTube. It focuses on reliable background listening and lower CPU and memory use.</p>

<table>
  <tr>
    <th>YouTube Music</th>
    <th>YouTube</th>
  </tr>
  <tr>
    <td><img src="docs/screenshot-ytm.png" alt="Kaset YouTube Music screenshot"></td>
    <td><img src="docs/screenshot-yt.png" alt="Kaset YouTube screenshot"></td>
  </tr>
</table>

<sub>Screenshots are from the upstream project.</sub>

## Why this fork

I listen to music with the Kaset window hidden behind other apps, on an 8 GB Mac. Two things got in the way:

- **The next song didn't start.** When the window was hidden, a finished track loaded the next one and left it paused at 0:00. Pressing Play and switching away before it started had the same result. Reported upstream as [#653](https://github.com/sozercan/kaset/issues/653).
- **It was heavy.** On a long playlist the app could sit at 35–50% CPU, even with the window closed.

This fork fixes both and adds a few things on top. Everything else is upstream Kaset.

## What's different

### Background playback that keeps going

- A newly loaded track always starts, even when the window is hidden, minimized or behind other apps. WebKit won't start or keep media playing in a hidden page on its own, so Kaset now starts it from the native side.
- If a song stalls mid-track, Kaset resumes it after 20 s. If it's still stalled at 45 s and there's network, Kaset reloads the song at the same position.
- A track that never starts, for example because it's unavailable in your region, is skipped instead of blocking the queue.
- YouTube Music's "still listening?" pause is kept away while you're listening.
- The hidden playback page is refreshed every 90 minutes, at a track change, so its memory doesn't keep growing over long sessions.

### Lighter

Measured on an 8 GB Apple Silicon Mac running macOS 27.3:

| | Upstream | This fork |
|---|---|---|
| Kaset process, long playlist page | 35–50% CPU | ~2% CPU |
| Everything, window hidden, playing | ~12% CPU | ~7% CPU |

- The big Liquid Glass surfaces (player bar, side panels) are no longer "interactive". Their flex animation kept running and redrew the whole window every frame.
- While the window is hidden, the app talks to the playback page less often.
- Ad checks are batched, and the queue isn't copied on every update.
- Audio quality is now re-applied correctly while the window is hidden.

### Small UI improvements

- **Menu bar controls:** the current song, play/pause, next, previous, like, and open/quit. You can turn it off in Settings → Music.
- A **Shuffle** button on album and playlist pages.
- Album and playlist headers have bigger artwork, a larger title and the playlist description.
- Tooltips on player bar buttons, and more room for the song title on wide windows.
- YouTube video cards keep the same size, and empty screens are consistent.
- Now Playing has larger text and smooth transitions between songs, and respects Reduce Motion.

All new text is translated into the app's 18 languages. [FORK.md](FORK.md) has the technical details, what was deliberately left out, and the current status.

## Upstream

The hidden-window playback fix was sent back as [sozercan/kaset#654](https://github.com/sozercan/kaset/pull/654). The fork is built on upstream `main` and was last synced on November 30, 2026, so it includes upstream's features and fixes up to that date. Syncing is a `git fetch upstream` and a `git rebase upstream/main` away.

## Installation

There are no prebuilt downloads. You build the app on your own Mac. It takes a few minutes.

**Requirements**

- macOS 15.4 or later (Apple Intelligence features need macOS 26).
- The full [Xcode](https://apps.apple.com/app/xcode/id497799835), opened once to accept its license. The Command Line Tools alone are not enough.
- A Google account for YouTube Music and YouTube.

**Build and install**

```bash
git clone https://github.com/igaaoai/kaset.git
cd kaset
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer Scripts/build-fork.sh install
```

The script builds a release version and signs it for your own Mac. If the official Kaset is in `/Applications`, it moves it to `~/Applications/Kaset (upstream <version>).app` as a backup, then installs the fork in its place.

**Good to know**

- The fork has its own app ID (`com.igaaoai.Kaset`), so it never mixes settings or sign-in with the official app. You'll sign in once on first launch.
- Without an Apple developer certificate, the app can't use the Keychain. Your YouTube sign-in backup is kept in a private file inside the app's own sandbox container instead.
- Automatic updates are off, so the official app can't overwrite the fork. To update, pull and run the same command again:

  ```bash
  git pull
  ```

  ```bash
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer Scripts/build-fork.sh install
  ```

- To go back to the official app, delete `/Applications/Kaset.app` and move the backup from `~/Applications` back into `/Applications`, or install it from the [upstream releases](https://github.com/sozercan/kaset/releases/latest).

## Features

Everything from upstream Kaset is here:

- YouTube Music playback with your existing account.
- Regular YouTube, with search, subscriptions, Shorts, comments and picture in picture.
- Lyrics, an equalizer, queue management and Smart Shuffle.
- Podcasts and library access.
- Now Playing and media keys, Shortcuts, Siri and Spotlight, AppleScript and a URL scheme.
- Web extensions such as uBlock Origin Lite and SponsorBlock.
- 18 languages.

See the [upstream README](https://github.com/sozercan/kaset#readme) and [docs/](docs/) for the full list.

## Credits and license

Kaset is created and maintained by [sozercan](https://github.com/sozercan) and its contributors. This fork only adds the changes described above. It's released under the same [MIT License](LICENSE).

## Disclaimer

Kaset is an unofficial application and is not affiliated with YouTube or Google Inc. in any way. "YouTube", "YouTube Music" and the "YouTube Logo" are registered trademarks of Google Inc.
