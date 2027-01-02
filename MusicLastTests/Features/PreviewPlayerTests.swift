import Foundation
import Testing
@testable import MusicLast

@MainActor
struct PreviewPlayerTests {
    private final class SilentAudio: PreviewAudio {
        var onEvent: ((PreviewEvent) -> Void)?
        var calls: [String] = []
        
        func start(_ url: URL) { calls.append("start \(url.lastPathComponent)") }
        func resume() { calls.append("resume") }
        func pause() { calls.append("pause") }
        func stop() { calls.append("stop") }
    }
    
    private let audio = SilentAudio()
    private let player: PreviewPlayer
    private let one = track("1"), two = track("2")
    
    init() {
        player = PreviewPlayer(audio: audio)
    }
    
    private static func track(_ id: String) -> Track {
        Track(id: id, title: id, artistName: "", previewURL: URL(string: "https://example.org/\(id)"))
    }
    
    private func send(_ events: PreviewEvent...) {
        events.forEach { audio.onEvent?($0) }
    }
    
    @Test func playsPausesAndGoesOn() {
        player.toggle(one)
        #expect(player.state(of: one) == .loading)
        send(.waiting, .playing, .progress(0.5))
        #expect(player.state(of: one) == .playing && player.progress == 0.5)
        player.toggle(one)
        #expect(player.state(of: one) == .paused && player.progress == 0.5)
        player.toggle(one)
        send(.playing)
        #expect(player.state(of: one) == .playing)
        #expect(audio.calls == ["start 1", "pause", "resume"])
    }
    
    @Test func anotherTrackTakesOver() {
        player.toggle(one)
        send(.playing, .progress(0.5))
        player.toggle(two)
        #expect(player.state(of: one) == nil && player.state(of: two) == .loading && player.progress == 0)
        #expect(audio.calls == ["start 1", "start 2"])
    }
    
    @Test func staysAtTheEndAndCanStartAgain() {
        player.toggle(one)
        send(.playing, .progress(1), .paused, .finished)
        // Late reports change nothing.
        send(.progress(1), .paused)
        #expect(player.state(of: one) == .ended && player.progress == 0)
        player.toggle(one)
        #expect(player.state(of: one) == .loading)
        #expect(audio.calls == ["start 1", "stop", "start 1"])
    }
    
    @Test func showsWhenTheSystemPausesIt() {
        player.toggle(one)
        send(.playing, .paused)
        #expect(player.state(of: one) == .paused)
    }
    
    @Test func aFailedPreviewCanBeTriedAgain() {
        player.toggle(one)
        send(.failed, .paused)
        #expect(player.state(of: one) == .failed)
        player.toggle(one)
        #expect(player.state(of: one) == .loading)
        #expect(audio.calls == ["start 1", "start 1"])
    }
    
    @Test func ignoresATrackWithoutAPreview() {
        player.toggle(Track(id: "3", title: "", artistName: ""))
        #expect(player.track == nil && audio.calls.isEmpty)
    }
    
    @Test func closingStopsTheSound() {
        player.toggle(one)
        player.close()
        // A late report must not bring it back.
        send(.progress(1), .playing)
        #expect(player.track == nil && player.progress == 0 && audio.calls == ["start 1", "stop"])
    }
}
