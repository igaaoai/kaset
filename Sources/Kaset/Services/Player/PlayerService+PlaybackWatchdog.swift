import Foundation

extension PlayerService {
    enum PlaybackWatchdogAction: Equatable {
        case none
        case requestPlay
        case reloadAtCurrentPosition
    }

    nonisolated static let playbackWatchdogInterval: Duration = .seconds(5)
    nonisolated static let playbackStallPlayThreshold: Duration = .seconds(20)
    nonisolated static let playbackStallReloadThreshold: Duration = .seconds(45)

    nonisolated static func playbackWatchdogAction(
        stalledFor: Duration,
        stage: Int,
        isNetworkConnected: Bool
    ) -> PlaybackWatchdogAction {
        if stage == 0, stalledFor >= self.playbackStallPlayThreshold {
            return .requestPlay
        }
        if stage == 1, stalledFor >= self.playbackStallReloadThreshold, isNetworkConnected {
            return .reloadAtCurrentPosition
        }
        return .none
    }

    var isPlaybackExpectedToProgress: Bool {
        guard self.shouldResumeAfterInterruption,
              !self.isExplicitPauseIntentActive,
              !self.isStoppingPlayback,
              !self.isShowingAd,
              !self.isRestoringPlaybackSession,
              !self.isPendingRestoredLoadDeferred,
              self.currentTrack != nil,
              self.progress >= Self.autoplayStallStartWindow
        else { return false }
        if self.duration > 0, self.progress >= self.duration - 3 {
            return false
        }
        switch self.state {
        case .playing, .buffering:
            return true
        case .idle, .loading, .paused, .ended, .error:
            return false
        }
    }

    func notePlaybackProgressForWatchdog(_ progress: Double, now: ContinuousClock.Instant = .now) {
        guard progress != self.playbackWatchdogLastProgress else { return }
        self.playbackWatchdogLastProgress = progress
        self.playbackWatchdogLastAdvanceAt = now
        self.playbackWatchdogStage = 0
    }

    func startPlaybackWatchdogIfNeeded() {
        guard self.playbackWatchdogTask == nil else { return }
        self.playbackWatchdogTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.playbackWatchdogInterval)
                guard let self else { return }
                self.evaluatePlaybackWatchdog()
            }
        }
    }

    func evaluatePlaybackWatchdog(now: ContinuousClock.Instant = .now) {
        guard self.isPlaybackExpectedToProgress,
              let lastAdvance = self.playbackWatchdogLastAdvanceAt
        else { return }
        let action = Self.playbackWatchdogAction(
            stalledFor: now - lastAdvance,
            stage: self.playbackWatchdogStage,
            isNetworkConnected: NetworkMonitor.shared.isConnected
        )
        switch action {
        case .none:
            return
        case .requestPlay:
            self.playbackWatchdogStage = 1
            self.logger.info("Playback stalled mid-track; requesting native playback")
            if let action = self.playbackWatchdogPlayAction {
                action()
            } else {
                SingletonPlayerWebView.shared.play()
            }
        case .reloadAtCurrentPosition:
            self.playbackWatchdogStage = 2
            guard let videoId = self.currentTrack?.videoId else { return }
            self.logger.info("Playback still stalled; reloading the track at its last position")
            if let action = self.playbackWatchdogReloadAction {
                action(videoId, self.progress)
                return
            }
            self.pendingRestoredSeek = self.progress
            self.beginRestoredPlaybackLoad(autoResumeAfterSeek: true)
            SingletonPlayerWebView.shared.loadVideo(videoId: videoId, strategy: .forceFullPageWhenSameVideoId)
        }
    }
}
