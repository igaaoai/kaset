import AppKit
import SwiftUI

struct MenuBarControlsMenu: View {
    @Environment(PlayerService.self) private var playerService
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if let track = self.playerService.currentTrack {
            Text(track.title)
            if !track.artistsDisplay.isEmpty {
                Text(track.artistsDisplay)
            }
        } else {
            Text(String(localized: "Not Playing"))
        }

        Divider()

        Button(self.playerService.isPlaying ? String(localized: "Pause") : String(localized: "Play")) {
            Task { await self.playerService.playPause() }
        }
        .disabled(self.playerService.currentTrack == nil)

        Button(String(localized: "Next")) {
            Task { await self.playerService.next() }
        }
        .disabled(self.playerService.currentTrack == nil)

        Button(String(localized: "Previous")) {
            Task { await self.playerService.previous() }
        }
        .disabled(self.playerService.currentTrack == nil)

        Toggle(String(localized: "Like"), isOn: self.likeBinding)
            .disabled(self.playerService.currentTrack == nil)

        Divider()

        Button(String(localized: "Open Kaset")) {
            NSApp.activate()
            self.openWindow(id: MainWindowLayout.sceneIdentifier)
        }

        Button(String(localized: "Quit Kaset")) {
            NSApp.terminate(nil)
        }
    }

    private var likeBinding: Binding<Bool> {
        Binding(
            get: { self.playerService.currentTrackLikeStatus == .like },
            set: { _ in self.playerService.likeCurrentTrack() }
        )
    }
}
