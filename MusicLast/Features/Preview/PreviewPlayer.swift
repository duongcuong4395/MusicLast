//
//  PreviewPlayer.swift
//  MusicLast
//

import Foundation

/// Plays one preview at a time, for the whole app.
@MainActor
@Observable
final class PreviewPlayer {
    enum State {
        case loading
        case playing
        case paused
        /// The preview is over. The bar stays, because now the user may want the whole song.
        case ended
        case failed
    }
    
    /// What the player bar shows. Nil when nothing was started, or when the user closed it.
    private(set) var track: Track?
    private(set) var state = State.paused
    /// From 0 to 1. Changes several times a second, so only views that draw it should read it.
    private(set) var progress = 0.0
    
    @ObservationIgnored private let audio: any PreviewAudio
    
    init(audio: any PreviewAudio) {
        self.audio = audio
        audio.onEvent = { [weak self] in self?.handle($0) }
    }
    
    /// Nil for every track but the current one.
    func state(of track: Track) -> State? {
        track.id == self.track?.id ? state : nil
    }
    
    /// Starts the track, or pauses and resumes it if it is the current one.
    func toggle(_ track: Track) {
        switch state(of: track) {
        case .loading, .playing:
            pause()
        case .paused:
            state = .loading
            audio.resume()
        case .ended, .failed, nil:
            guard let url = track.previewURL else { return }
            self.track = track
            state = .loading
            progress = 0
            audio.start(url)
        }
    }
    
    func pause() {
        guard state == .loading || state == .playing else { return }
        state = .paused
        audio.pause()
    }
    
    func close() {
        audio.stop()
        track = nil
        state = .paused
        progress = 0
    }
    
    private func handle(_ event: PreviewEvent) {
        guard track != nil else { return }
        switch event {
        case .waiting: state = .loading
        case .playing: state = .playing
        // A call came in, or the headphones were unplugged.
        case .paused: if state == .loading || state == .playing { state = .paused }
        case .progress(let value): if state != .ended { progress = min(max(value, 0), 1) }
        case .finished:
            audio.stop()
            state = .ended
            progress = 0
        case .failed: state = .failed
        }
    }
}

enum PreviewEvent: Equatable, Sendable {
    case waiting
    case playing
    case paused
    case progress(Double)
    case finished
    case failed
}

/// What makes the sound. Tests replace it.
@MainActor
protocol PreviewAudio: AnyObject {
    var onEvent: ((PreviewEvent) -> Void)? { get set }
    /// Replaces whatever was playing.
    func start(_ url: URL)
    func resume()
    func pause()
    func stop()
}
