import Foundation
import Testing
@testable import MusicLast

struct APIClientTests {
    private struct Answer: Decodable, Equatable { var value: Int }
    
    @Test func buildsTheRequest() async throws {
        let transport = StubTransport { _, _ in .json(#"{"value": 1}"#) }
        let answer: Answer = try await APIClient.test(transport).get("artist", query: [
            URLQueryItem(name: "query", value: "Florence + the Machine & AC/DC")
        ])
        #expect(answer == Answer(value: 1))
        let request = try #require(await transport.requests.first)
        #expect(request.url?.path() == "/api/artist")
        #expect(request.queryValue("query") == "Florence + the Machine & AC/DC")
        // Servers read a plain "+" as a space.
        #expect(request.url?.query()?.contains("+") == false)
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "Tests/1.0")
    }
    
    @Test(arguments: [429, 503]) func retriesWhenBusyAndFollowsRetryAfter(status: Int) async throws {
        let transport = StubTransport { _, index in
            index < 2 ? .status(status, headers: ["Retry-After": "3"]) : .json(#"{"value": 7}"#)
        }
        let waits = Recorder()
        let client = APIClient.test(transport) { await waits.add("\($0.components.seconds)") }
        let answer: Answer = try await client.get("x")
        #expect(answer.value == 7)
        #expect(await transport.requests.count == 3)
        #expect(await waits.values == ["3", "3"])
    }
    
    @Test func limitsHowLongItWaits() async throws {
        let transport = StubTransport { _, index in
            index == 0 ? .status(503, headers: ["Retry-After": "600"]) : .json(#"{"value": 7}"#)
        }
        let waits = Recorder()
        let _: Answer = try await APIClient.test(transport) { await waits.add("\($0.components.seconds)") }.get("x")
        #expect(await waits.values == ["5"])
    }
    
    @Test func givesUpWhenTheServiceStaysBusy() async throws {
        let transport = StubTransport { _, _ in .status(503) }
        await #expect(throws: MusicServiceError.busy) {
            let _: Answer = try await APIClient.test(transport, maxAttempts: 3).get("x")
        }
        #expect(await transport.requests.count == 3)
    }
    
    @Test(arguments: [
        (StubTransport.Reply.status(404), MusicServiceError.notFound),
        (.status(500), .server(status: 500)),
        (.failure(.notConnectedToInternet), .offline),
        (.failure(.timedOut), .timedOut),
        (.json("<html>"), .invalidResponse),
        (.json(#"{"other": 1}"#), .invalidResponse)
    ]) func reportsOtherErrorsWithoutRetrying(reply: StubTransport.Reply, expected: MusicServiceError) async throws {
        let transport = StubTransport { _, _ in reply }
        await #expect(throws: expected) {
            let _: Answer = try await APIClient.test(transport).get("x")
        }
        #expect(await transport.requests.count == 1)
    }
    
    @Test func cancellationIsNotAnError() async throws {
        let transport = StubTransport { _, _ in .failure(.cancelled) }
        await #expect(throws: CancellationError.self) {
            let _: Answer = try await APIClient.test(transport).get("x")
        }
    }
}
