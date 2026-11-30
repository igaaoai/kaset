import Foundation

extension PlayerService {
    struct AutoplayStallSnapshot: Equatable {
        let nativeGeneration: UInt64
        let videoId: String?
    }

    nonisolated static let autoplayStallRecoveryDelays: [Duration] = [
        .milliseconds(1500),
        .seconds(3),
        .seconds(6),
        .seconds(12),
    ]

    nonisolated static let autoplayStallStartWindow: TimeInterval = 3

    var isAutoplayStalled: Bool {
        guard self.shouldAutoplayPlaybackDocument,
              !self.isExplicitPauseIntentActive,
              !self.isStoppingPlayback,
              !self.isShowingAd,
              self.progress < Self.autoplayStallStartWindow
        else { return false }
        return self.state == .loading || self.state == .paused || self.state == .idle
    }

    var autoplayStallSnapshot: AutoplayStallSnapshot {
        AutoplayStallSnapshot(
            nativeGeneration: self.currentNativeMusicPlaybackGeneration,
            videoId: self.pendingPlayVideoId ?? self.currentTrack?.videoId
        )
    }

    nonisolated static let autoplayStallSkipGrace: Duration = .seconds(8)

    func scheduleAutoplayStallRecovery(
        delays: [Duration] = PlayerService.autoplayStallRecoveryDelays,
        skipsTrackWhenExhausted: Bool = true,
        skipGrace: Duration = PlayerService.autoplayStallSkipGrace
    ) {
        self.autoplayStallRecoveryTask?.cancel()
        guard self.isAutoplayStalled else {
            self.autoplayStallRecoveryTask = nil
            return
        }
        let snapshot = self.autoplayStallSnapshot
        self.autoplayStallRecoveryToken &+= 1
        let token = self.autoplayStallRecoveryToken
        self.autoplayStallRecoveryTask = Task { @MainActor [weak self] in
            await self?.runAutoplayStallRecovery(
                snapshot: snapshot,
                delays: delays,
                skipsTrackWhenExhausted: skipsTrackWhenExhausted,
                skipGrace: skipGrace
            )
            guard let self, !Task.isCancelled, self.autoplayStallRecoveryToken == token else { return }
            self.autoplayStallRecoveryTask = nil
        }
    }

    private func runAutoplayStallRecovery(
        snapshot: AutoplayStallSnapshot,
        delays: [Duration],
        skipsTrackWhenExhausted: Bool,
        skipGrace: Duration
    ) async {
        for delay in delays {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            guard self.autoplayStallSnapshot == snapshot, self.isAutoplayStalled else { return }
            self.logger.info("Autoplay stalled after load; requesting native playback")
            if let action = self.autoplayStallRecoveryPlayAction {
                action()
            } else {
                SingletonPlayerWebView.shared.play()
            }
        }
        guard skipsTrackWhenExhausted else { return }
        try? await Task.sleep(for: skipGrace)
        guard !Task.isCancelled,
              self.autoplayStallSnapshot == snapshot,
              self.isAutoplayStalled,
              NetworkMonitor.shared.isConnected,
              self.hasQueuedTrackAfterCurrent
        else { return }
        self.logger.warning("Track never started after recovery; skipping to the next track")
        if let action = self.autoplayStallSkipAction {
            action()
        } else {
            await self.next()
        }
    }

    nonisolated static let autoplayStallUnexpectedPauseLimit = 2

    var hasQueuedTrackAfterCurrent: Bool {
        self.queueStorageHasEntry(after: self.currentIndex)
    }

    func scheduleAutoplayStallRecoveryAfterUnexpectedPause() {
        guard self.isAutoplayStalled, self.autoplayStallRecoveryTask == nil else { return }
        let snapshot = self.autoplayStallSnapshot
        let previousCount = self.autoplayStallUnexpectedPauseCount
        let count = previousCount?.snapshot == snapshot ? previousCount?.count ?? 0 : 0
        guard count < Self.autoplayStallUnexpectedPauseLimit else { return }
        self.autoplayStallUnexpectedPauseCount = (snapshot, count + 1)
        self.scheduleAutoplayStallRecovery()
    }

    func cancelAutoplayStallRecovery() {
        self.autoplayStallRecoveryTask?.cancel()
        self.autoplayStallRecoveryTask = nil
    }
}
