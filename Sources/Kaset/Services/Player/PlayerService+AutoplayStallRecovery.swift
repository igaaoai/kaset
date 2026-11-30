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

    var isAutoplayStalled: Bool {
        guard self.shouldAutoplayPlaybackDocument,
              self.isAwaitingPlaybackConfirmation,
              !self.isExplicitPauseIntentActive,
              !self.isStoppingPlayback,
              !self.isShowingAd
        else { return false }
        return self.state == .loading || self.state == .paused || self.state == .idle
    }

    var autoplayStallSnapshot: AutoplayStallSnapshot {
        AutoplayStallSnapshot(
            nativeGeneration: self.currentNativeMusicPlaybackGeneration,
            videoId: self.pendingPlayVideoId ?? self.currentTrack?.videoId
        )
    }

    func scheduleAutoplayStallRecovery(
        delays: [Duration] = PlayerService.autoplayStallRecoveryDelays
    ) {
        self.autoplayStallRecoveryTask?.cancel()
        guard self.isAutoplayStalled else {
            self.autoplayStallRecoveryTask = nil
            return
        }
        let snapshot = self.autoplayStallSnapshot
        self.autoplayStallRecoveryTask = Task { @MainActor [weak self] in
            for delay in delays {
                try? await Task.sleep(for: delay)
                guard !Task.isCancelled, let self else { return }
                guard self.autoplayStallSnapshot == snapshot, self.isAutoplayStalled else { return }
                self.logger.info("Autoplay stalled after load; requesting native playback")
                if let action = self.autoplayStallRecoveryPlayAction {
                    action()
                } else {
                    SingletonPlayerWebView.shared.play()
                }
            }
        }
    }

    func cancelAutoplayStallRecovery() {
        self.autoplayStallRecoveryTask?.cancel()
        self.autoplayStallRecoveryTask = nil
    }
}
