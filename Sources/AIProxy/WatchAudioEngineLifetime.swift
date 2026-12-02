/// Serializes the deferred watchOS engine start with terminal teardown on the SDK actor.
@AIProxyActor
final class WatchAudioEngineLifetime {
    private var hasStopped = false

    func start(_ operation: () throws -> Void) rethrows {
        guard !hasStopped else { return }
        try operation()
    }

    func stop(
        finishIO: () -> Void,
        engineIsRunning: @autoclosure () -> Bool,
        stopEngine: () -> Void,
        voiceProcessingIsEnabled: @autoclosure () -> Bool,
        disableVoiceProcessing: () throws -> Void
    ) rethrows {
        guard !hasStopped else { return }
        hasStopped = true
        finishIO()
        if engineIsRunning() { stopEngine() }
        if voiceProcessingIsEnabled() { try disableVoiceProcessing() }
    }
}
