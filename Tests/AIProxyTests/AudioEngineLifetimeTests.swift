import AVFoundation
import Testing
@testable import AIProxy

@AIProxyActor
struct AudioEngineLifetimeTests {
    @AIProxyActor private final class Resources: MicrophonePCMSampleVendor {
        let lifetime = AudioEngineLifetime()
        var engineIsRunning = true
        var disableError: NSError?
        var operations: [String] = []

        func start() throws -> AsyncStream<AVAudioPCMBuffer> {
            Issue.record("Shutdown must never start capture")
            return AsyncStream { $0.finish() }
        }

        func finishCapture() { operations.append("finishCapture") }

        func disableVoiceProcessingIfNeeded() throws {
            #expect(!engineIsRunning)
            operations.append("checkVoiceProcessing")
            if let disableError { throw disableError }
        }

        func stop(microphone: MicrophonePCMSampleVendor?) throws {
            try lifetime.stop(
                microphone: microphone,
                interruptPlayback: { self.operations.append("interruptPlayback") },
                engineIsRunning: engineIsRunning,
                stopEngine: {
                    self.operations.append("stopEngine")
                    self.engineIsRunning = false
                }
            )
        }
    }

    @Test func stopsCaptureAndPlaybackBeforeEngineAndVoiceProcessing() throws {
        let resources = Resources()
        try resources.stop(microphone: resources)
        try resources.stop(microphone: resources)
        #expect(resources.operations == ["finishCapture", "interruptPlayback", "stopEngine", "checkVoiceProcessing"])
    }

    @Test func stoppingAStreamPreservesTheRunningEngineUntilTerminalShutdown() throws {
        let resources = Resources()
        resources.stopStreaming(engineIsRunning: resources.engineIsRunning)
        #expect(resources.engineIsRunning)
        #expect(resources.operations == ["finishCapture"])
        try resources.stop(microphone: resources)
        #expect(resources.operations == [
            "finishCapture", "finishCapture", "interruptPlayback", "stopEngine", "checkVoiceProcessing"
        ])
    }

    @Test func playbackOnlyStopsTheEngineWithoutAccessingAnInputNode() throws {
        let resources = Resources()
        try resources.stop(microphone: nil)
        #expect(resources.operations == ["interruptPlayback", "stopEngine"])
    }

    @Test func idleEngineStillReleasesCaptureAndChecksProcessing() throws {
        let resources = Resources()
        resources.engineIsRunning = false
        try resources.stop(microphone: resources)
        #expect(resources.operations == ["finishCapture", "interruptPlayback", "checkVoiceProcessing"])
    }

    @Test func disablingFailurePreservesTheErrorAfterStoppingIOAndEngine() throws {
        let resources = Resources()
        let expected = NSError(domain: "test.audio", code: 17)
        resources.disableError = expected
        do {
            try resources.stop(microphone: resources)
            Issue.record("Expected the voice-processing error")
        } catch {
            #expect((error as NSError) === expected)
        }
        try resources.stop(microphone: resources)
        #expect(resources.operations == ["finishCapture", "interruptPlayback", "stopEngine", "checkVoiceProcessing"])
    }

    @Test func aDeferredStartCannotReopenAStoppedEngine() throws {
        let resources = Resources()
        resources.engineIsRunning = false
        try resources.stop(microphone: resources)
        resources.lifetime.start { resources.engineIsRunning = true }
        #expect(!resources.engineIsRunning)
    }

    #if os(macOS) || os(iOS)
    @Test func audioToolboxCaptureCanBeRetiredBeforeFirstStream() throws {
        let resources = Resources()
        let microphone = MicrophonePCMSampleVendorAT()
        try resources.stop(microphone: microphone)
        #expect(resources.operations == ["interruptPlayback", "stopEngine"])
    }
    #endif
}
