//
//  StreamedPreviewAudio.swift
//  MusicLast
//

import AVFoundation
import Combine

/// Streams previews without keeping them, as Apple asks.
@MainActor
final class StreamedPreviewAudio: PreviewAudio {
    var onEvent: ((PreviewEvent) -> Void)?
    
    private let player = AVPlayer()
    private let session = AudioSession()
    /// The user wants sound. It starts once the audio session is ready.
    private var isWanted = false
    private var isStarting = false
    private var subscriptions = Set<AnyCancellable>()
    
    init() {
        player.publisher(for: \.timeControlStatus)
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.statusChanged() } }
            .store(in: &subscriptions)
        player.publisher(for: \.currentItem?.status)
            .filter { $0 == .failed }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    // Another preview may have been started meanwhile.
                    if self?.player.currentItem?.status == .failed { self?.fail() }
                }
            }
            .store(in: &subscriptions)
        observe(AVPlayerItem.didPlayToEndTimeNotification) { $0.onEvent?(.finished) }
        observe(AVPlayerItem.failedToPlayToEndTimeNotification) { $0.fail() }
        player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 5), queue: .main) { [weak self] time in
            MainActor.assumeIsolated { self?.report(time) }
        }
    }
    
    func start(_ url: URL) {
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        resume()
    }
    
    func resume() {
        isWanted = true
        isStarting = true
        session.activate { [weak self] in
            guard let self, isWanted, isStarting else { return }
            isStarting = false
            player.play()
        }
    }
    
    func pause() {
        isWanted = false
        isStarting = false
        player.pause()
        session.deactivate()
    }
    
    func stop() {
        pause()
        player.replaceCurrentItem(with: nil)
    }
    
    private func fail() {
        pause()
        onEvent?(.failed)
    }
    
    private func statusChanged() {
        // Changing tracks also reports a pause.
        guard !isStarting, player.currentItem != nil else { return }
        switch player.timeControlStatus {
        case .playing:
            onEvent?(.playing)
        case .waitingToPlayAtSpecifiedRate:
            onEvent?(.waiting)
        case .paused:
            if isWanted { pause() }
            onEvent?(.paused)
        @unknown default:
            break
        }
    }
    
    private func report(_ time: CMTime) {
        guard let duration = player.currentItem?.duration, duration.isNumeric, duration.seconds > 0 else { return }
        onEvent?(.progress(time.seconds / duration.seconds))
    }
    
    private func observe(_ name: Notification.Name, perform action: @escaping @MainActor (StreamedPreviewAudio) -> Void) {
        NotificationCenter.default.publisher(for: name)
            .compactMap { ($0.object as? AVPlayerItem).map(ObjectIdentifier.init) }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] item in
                MainActor.assumeIsolated {
                    guard let self, let current = self.player.currentItem, ObjectIdentifier(current) == item else { return }
                    action(self)
                }
            }
            .store(in: &subscriptions)
    }
}

/// Changing the audio session can take a while, so it happens away from the main thread, one change after the other.
private struct AudioSession: Sendable {
    private let queue = DispatchQueue(label: "AudioSession")
    
    func activate(then action: @escaping @MainActor () -> Void) {
        queue.async {
            // Previews are audible with the ring switch off, like in other music apps.
            try? AVAudioSession.sharedInstance().setCategory(.playback)
            try? AVAudioSession.sharedInstance().setActive(true)
            DispatchQueue.main.async(execute: action)
        }
    }
    
    /// Lets the music of another app go on.
    func deactivate() {
        queue.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}
