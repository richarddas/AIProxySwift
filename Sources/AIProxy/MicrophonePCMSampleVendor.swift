//
//  MicrophonePCMSampleVendor.swift
//  AIProxy
//
//  Created by Lou Zell on 5/29/25.
//

import AVFoundation

@AIProxyActor protocol MicrophonePCMSampleVendor: AnyObject {
    func start() throws -> AsyncStream<AVAudioPCMBuffer>
    func finishCapture()
    func disableVoiceProcessingIfNeeded() throws
}

extension MicrophonePCMSampleVendor {
    /// Ends a stream while leaving the controller available for playback or another stream.
    func stopStreaming(engineIsRunning: @autoclosure () -> Bool) {
        finishCapture()
        if !engineIsRunning() {
            try? disableVoiceProcessingIfNeeded()
        }
    }
}
