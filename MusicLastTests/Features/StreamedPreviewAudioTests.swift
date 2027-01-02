import Foundation
import Testing
@testable import MusicLast

@MainActor
struct StreamedPreviewAudioTests {
    @Test func reportsAPreviewThatCannotBeLoaded() async throws {
        let audio = StreamedPreviewAudio()
        var events: [PreviewEvent] = []
        audio.onEvent = { events.append($0) }
        audio.start(URL(filePath: "/missing.m4a"))
        try await eventually { events.contains(.failed) }
        #expect(!events.contains(.playing))
    }
}
