import Foundation
import Testing
@testable import HalltoneCore

struct PhoneAudioBlendTests {
    @Test func offLeavesTheMixAlone() {
        var b = PhoneAudioBlend(enabled: false, level: 0.3)
        #expect(b.gain(otherAudioPlaying: true, now: 0) == 1)
        #expect(b.gain(otherAudioPlaying: false, now: 1) == 1)
        #expect(!b.phoneAudioRecent)
    }

    @Test func onButNothingElsePlayingIsFullLevel() {
        var b = PhoneAudioBlend(enabled: true)
        #expect(b.gain(otherAudioPlaying: false, now: 0) == 1)
        #expect(!b.phoneAudioRecent)
    }

    @Test func lowersToTheSquareOfTheLevelWhilePhoneAudioPlays() {
        var b = PhoneAudioBlend(enabled: true, level: 0.5)
        #expect(b.gain(otherAudioPlaying: true, now: 0) == 0.25)
        #expect(b.phoneAudioRecent)
        b.level = PhoneAudioBlend.defaultLevel
        #expect(abs(b.gain(otherAudioPlaying: true, now: 1) - 0.49) < 1e-6)
    }

    @Test func levelIsClamped() {
        var b = PhoneAudioBlend(enabled: true, level: 1.5)
        #expect(b.gain(otherAudioPlaying: true, now: 0) == 1)
        b.level = -1
        #expect(b.gain(otherAudioPlaying: true, now: 0) == 0)
    }

    /// A gap between tracks mustn't make the computer jump up and back down.
    @Test func comesBackUpOnlyAfterPhoneAudioHasBeenQuietAWhile() {
        var b = PhoneAudioBlend(enabled: true, level: 0.5)
        #expect(b.gain(otherAudioPlaying: true, now: 10) == 0.25)
        #expect(b.gain(otherAudioPlaying: false, now: 11) == 0.25)
        #expect(b.gain(otherAudioPlaying: false, now: 12.9) == 0.25)
        #expect(b.gain(otherAudioPlaying: true, now: 13) == 0.25, "playing again restarts the hold")
        #expect(b.gain(otherAudioPlaying: false, now: 15.9) == 0.25)
        #expect(b.gain(otherAudioPlaying: false, now: 13 + PhoneAudioBlend.releaseSeconds) == 1)
        #expect(!b.phoneAudioRecent)
    }

    @Test func turningItOffForgetsRecentPhoneAudio() {
        var b = PhoneAudioBlend(enabled: true, level: 0.5)
        _ = b.gain(otherAudioPlaying: true, now: 0)
        b.enabled = false
        #expect(!b.phoneAudioRecent)
        b.enabled = true
        #expect(b.gain(otherAudioPlaying: false, now: 0.5) == 1)
    }

    /// With the setting off the session is mixable only when it already was (kept alive while silent).
    @Test func sessionMixesWithOthers() {
        #expect(!PhoneAudioBlend.mixesWithOthers(enabled: false, keepAlive: false))
        #expect(PhoneAudioBlend.mixesWithOthers(enabled: false, keepAlive: true))
        #expect(PhoneAudioBlend.mixesWithOthers(enabled: true, keepAlive: false))
        #expect(PhoneAudioBlend.mixesWithOthers(enabled: true, keepAlive: true))
    }

    @Test func resumingAfterAnInterruption() {
        let off = PhoneAudioBlend(enabled: false), on = PhoneAudioBlend(enabled: true)
        #expect(!off.mayResumeAfterInterruption(otherAudioPlaying: true), "off: wait for the other audio to stop, as before")
        #expect(off.mayResumeAfterInterruption(otherAudioPlaying: false))
        #expect(on.mayResumeAfterInterruption(otherAudioPlaying: true), "on: play alongside it")
        #expect(on.mayResumeAfterInterruption(otherAudioPlaying: false))
    }
}
