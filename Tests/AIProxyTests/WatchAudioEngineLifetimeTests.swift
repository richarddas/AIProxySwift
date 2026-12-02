import Foundation
import Testing
@testable import AIProxy

@AIProxyActor
struct WatchAudioEngineLifetimeTests {
    @AIProxyActor private final class AudioResources {
        var engineIsRunning = true
        var voiceProcessingIsEnabled = true
        var disableError: NSError?
        var operations: [String] = []

        func stop(using lifetime: WatchAudioEngineLifetime) throws {
            try lifetime.stop(
                finishIO: { self.operations.append("finishIO") },
                engineIsRunning: engineIsRunning,
                stopEngine: {
                    self.operations.append("stopEngine")
                    self.engineIsRunning = false
                },
                voiceProcessingIsEnabled: voiceProcessingIsEnabled,
                disableVoiceProcessing: {
                    self.operations.append("disableVoiceProcessing")
                    if let error = self.disableError { throw error }
                    self.voiceProcessingIsEnabled = false
                }
            )
        }
    }

    @Test func runningEngineStopsBeforeDisablingVoiceProcessing() throws {
        let resources = AudioResources()
        let lifetime = WatchAudioEngineLifetime()
        resources.engineIsRunning = false
        lifetime.start { resources.engineIsRunning = true }
        try resources.stop(using: lifetime)
        try resources.stop(using: lifetime)
        #expect(resources.operations == ["finishIO", "stopEngine", "disableVoiceProcessing"])
        #expect(!resources.engineIsRunning)
        #expect(!resources.voiceProcessingIsEnabled)
    }

    @Test func idleEngineWithVoiceProcessingOffOnlyFinishesIO() throws {
        let resources = AudioResources()
        resources.engineIsRunning = false
        resources.voiceProcessingIsEnabled = false
        try resources.stop(using: WatchAudioEngineLifetime())
        #expect(resources.operations == ["finishIO"])
    }

    @Test func disablingFailurePreservesTheErrorAfterStoppingIOAndEngine() throws {
        let resources = AudioResources()
        let lifetime = WatchAudioEngineLifetime()
        resources.disableError = NSError(domain: "test.audio", code: 17)
        do {
            try resources.stop(using: lifetime)
            Issue.record("Expected the voice-processing error")
        } catch {
            #expect((error as NSError).domain == "test.audio")
            #expect((error as NSError).code == 17)
        }
        try resources.stop(using: lifetime)
        #expect(resources.operations == ["finishIO", "stopEngine", "disableVoiceProcessing"])
        #expect(!resources.engineIsRunning)
    }

    @Test func aDeferredStartCannotReopenAStoppedEngine() throws {
        let resources = AudioResources()
        let lifetime = WatchAudioEngineLifetime()
        resources.engineIsRunning = false
        try resources.stop(using: lifetime)
        lifetime.start { resources.engineIsRunning = true }
        #expect(!resources.engineIsRunning)
        #expect(resources.operations == ["finishIO", "disableVoiceProcessing"])
    }
}
