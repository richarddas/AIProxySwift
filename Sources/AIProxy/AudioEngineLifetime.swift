/// Orders terminal teardown on the SDK actor and prevents a deferred start after shutdown.
@AIProxyActor
final class AudioEngineLifetime {
    private var hasStopped = false

    func start(_ operation: () throws -> Void) rethrows {
        guard !hasStopped else { return }
        try operation()
    }

    func stop(
        microphone: MicrophonePCMSampleVendor?,
        interruptPlayback: () -> Void,
        engineIsRunning: @autoclosure () -> Bool,
        stopEngine: () -> Void
    ) throws {
        guard !hasStopped else { return }
        hasStopped = true
        microphone?.finishCapture()
        interruptPlayback()
        if engineIsRunning() { stopEngine() }
        try microphone?.disableVoiceProcessingIfNeeded()
    }
}
