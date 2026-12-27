import Foundation
import Testing
@testable import MusicLast

struct ResponseCacheTests {
    private let cache = ResponseCache()
    private let calls = Recorder()
    
    @Test func remembersAResult() async throws {
        for _ in 0..<2 {
            let value = try await cache.value(for: "a", lifetime: .seconds(60)) { [calls] in await calls.add(); return 1 }
            #expect(value == 1)
        }
        #expect(await calls.values.count == 1)
    }
    
    @Test func forgetsAnExpiredResult() async throws {
        for _ in 0..<2 {
            _ = try await cache.value(for: "a", lifetime: .zero) { [calls] in await calls.add(); return 1 }
        }
        #expect(await calls.values.count == 2)
    }
    
    @Test func doesNotRememberAFailure() async throws {
        await #expect(throws: MusicServiceError.busy) {
            try await cache.value(for: "a", lifetime: .seconds(60)) { () -> Int in throw MusicServiceError.busy }
        }
        let value = try await cache.value(for: "a", lifetime: .seconds(60)) { 2 }
        #expect(value == 2)
    }
    
    @Test func sharesOneRequestAndSurvivesOneCancelledCaller() async throws {
        let gate = Gate()
        func start() -> Task<Int, any Error> {
            Task { [cache, calls] in
                try await cache.value(for: "a", lifetime: .seconds(60)) {
                    await calls.add()
                    await gate.wait()
                    try Task.checkCancellation()
                    return 5
                }
            }
        }
        let first = start(), second = start()
        try await eventually { await calls.values.count == 1 }
        try await Task.sleep(for: .milliseconds(50))
        first.cancel()
        try await Task.sleep(for: .milliseconds(50))
        await gate.open()
        #expect(try await second.value == 5)
        await #expect(throws: CancellationError.self) { try await first.value }
        #expect(await calls.values.count == 1)
    }
    
    @Test func stopsTheRequestWhenNobodyWaits() async throws {
        let outcome = Recorder()
        let caller = Task { [cache, calls] in
            try await cache.value(for: "a", lifetime: .seconds(60)) {
                await calls.add()
                do {
                    try await Task.sleep(for: .seconds(30))
                } catch {
                    await outcome.add("cancelled")
                    throw error
                }
                return 1
            }
        }
        try await eventually { await calls.values.count == 1 }
        caller.cancel()
        try await eventually { await outcome.values == ["cancelled"] }
    }
}
