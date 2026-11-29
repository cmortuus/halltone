import Foundation

/// The phone's "Play with iPhone audio" setting: the computer's stream plays together with the
/// iPhone's own audio (music, videos, other apps).
///
/// iOS doesn't let one app take another app's audio, so the two can't meet in `MixBus`. iOS's
/// own mixer blends them instead: with the setting on, Halltone's audio session mixes with other
/// apps (`.mixWithOthers`), and while something else is playing Halltone lowers its whole mix
/// (`MixBus.outputGain`) to the level the user picked. Each computer keeps its own volume inside
/// that mix, and the phone's audio keeps the iPhone's volume.
///
/// Pure logic, no audio: the app feeds it whether other audio is playing (polled from the audio
/// session about once a second) and applies the gain it returns.
public struct PhoneAudioBlend: Equatable {
    /// 0...1 as on the slider; the amplitude applied is its square, like the per-source volumes.
    /// 0.7 is about -6 dB: the phone's audio in front, the computer still clearly there.
    public static let defaultLevel: Float = 0.7
    /// Phone audio must have been quiet this long before the computer's audio comes back up, so a
    /// gap between tracks or a video paused to scrub doesn't make it pump.
    public static let releaseSeconds: TimeInterval = 3

    public var enabled: Bool { didSet { if !enabled { lastOtherAudioAt = nil } } }
    public var level: Float
    private var lastOtherAudioAt: TimeInterval?

    public init(enabled: Bool = false, level: Float = PhoneAudioBlend.defaultLevel) {
        self.enabled = enabled
        self.level = level
    }

    /// Whether the session should mix with other apps. `keepAlive`: the app is silent but must keep
    /// running (paused, headphones away, in a call), which already used a mixable session before
    /// this setting existed; with the setting off nothing else changes.
    public static func mixesWithOthers(enabled: Bool, keepAlive: Bool) -> Bool { enabled || keepAlive }

    /// The gain for the whole mix, given whether other audio is playing right now. 1 with the
    /// setting off, so the computer's audio is exactly what it was before.
    public mutating func gain(otherAudioPlaying: Bool, now: TimeInterval) -> Float {
        guard enabled else { lastOtherAudioAt = nil; return 1 }
        if otherAudioPlaying { lastOtherAudioAt = now }
        guard let at = lastOtherAudioAt, now - at < Self.releaseSeconds else {
            lastOtherAudioAt = nil
            return 1
        }
        let v = min(1, max(0, level))
        return v * v
    }

    /// Whether phone audio counts as playing for the gain (playing now, or within the release time).
    public var phoneAudioRecent: Bool { lastOtherAudioAt != nil }

    /// Paused by an interruption (Siri, an alarm; calls are handled separately), the app takes the
    /// output back once nothing else is playing. With the setting on, other audio playing is the
    /// point, so it doesn't have to stop first.
    public func mayResumeAfterInterruption(otherAudioPlaying: Bool) -> Bool { enabled || !otherAudioPlaying }
}
