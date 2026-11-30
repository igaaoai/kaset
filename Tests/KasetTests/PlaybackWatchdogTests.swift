import Foundation
import Testing
@testable import Kaset

@Suite("Playback watchdog", .serialized, .tags(.service))
@MainActor
struct PlaybackWatchdogTests {
    private func makePlayingService(progress: Double = 60, duration: Double = 240) -> PlayerService {
        let playerService = PlayerService()
        playerService.currentTrack = Song(id: "song", title: "Song", artists: [], videoId: "watchdog-video")
        playerService.state = .playing
        playerService.shouldResumeAfterInterruption = true
        playerService.isExplicitPauseIntentActive = false
        playerService.duration = duration
        playerService.progress = progress
        return playerService
    }

    @Test("Escalation order is play, then reload once the network is up")
    func escalationOrder() {
        #expect(PlayerService.playbackWatchdogAction(stalledFor: .seconds(10), stage: 0, isNetworkConnected: true) == .none)
        #expect(PlayerService.playbackWatchdogAction(stalledFor: .seconds(21), stage: 0, isNetworkConnected: true) == .requestPlay)
        #expect(PlayerService.playbackWatchdogAction(stalledFor: .seconds(30), stage: 1, isNetworkConnected: true) == .none)
        #expect(PlayerService.playbackWatchdogAction(stalledFor: .seconds(46), stage: 1, isNetworkConnected: false) == .none)
        #expect(PlayerService.playbackWatchdogAction(stalledFor: .seconds(46), stage: 1, isNetworkConnected: true) == .reloadAtCurrentPosition)
        #expect(PlayerService.playbackWatchdogAction(stalledFor: .seconds(300), stage: 2, isNetworkConnected: true) == .none)
    }

    @Test("A stalled playing track gets a play request")
    func stalledTrackRequestsPlay() {
        let playerService = self.makePlayingService()
        var playRequests = 0
        playerService.playbackWatchdogPlayAction = { playRequests += 1 }
        let start = ContinuousClock.now
        playerService.notePlaybackProgressForWatchdog(60, now: start)

        playerService.evaluatePlaybackWatchdog(now: start.advanced(by: .seconds(25)))
        playerService.evaluatePlaybackWatchdog(now: start.advanced(by: .seconds(30)))

        #expect(playRequests == 1)
        #expect(playerService.playbackWatchdogStage == 1)
    }

    @Test("Progress resets the escalation")
    func progressResetsEscalation() {
        let playerService = self.makePlayingService()
        var playRequests = 0
        playerService.playbackWatchdogPlayAction = { playRequests += 1 }
        let start = ContinuousClock.now
        playerService.notePlaybackProgressForWatchdog(60, now: start)
        playerService.evaluatePlaybackWatchdog(now: start.advanced(by: .seconds(25)))
        playerService.notePlaybackProgressForWatchdog(61, now: start.advanced(by: .seconds(26)))

        #expect(playerService.playbackWatchdogStage == 0)
        playerService.evaluatePlaybackWatchdog(now: start.advanced(by: .seconds(30)))
        #expect(playRequests == 1)
    }

    @Test("A paused, ad, or near-end track is never touched")
    func pausedAdAndTailAreIgnored() {
        let start = ContinuousClock.now
        for configure in [
            { (service: PlayerService) in service.state = .paused },
            { (service: PlayerService) in service.isExplicitPauseIntentActive = true },
            { (service: PlayerService) in service.isShowingAd = true },
            { (service: PlayerService) in service.progress = 238.5 },
            { (service: PlayerService) in service.progress = 1 },
        ] {
            let playerService = self.makePlayingService()
            var actions = 0
            playerService.playbackWatchdogPlayAction = { actions += 1 }
            playerService.playbackWatchdogReloadAction = { _, _ in actions += 1 }
            playerService.notePlaybackProgressForWatchdog(playerService.progress, now: start)
            configure(playerService)
            playerService.evaluatePlaybackWatchdog(now: start.advanced(by: .seconds(120)))
            #expect(actions == 0)
        }
    }
}
