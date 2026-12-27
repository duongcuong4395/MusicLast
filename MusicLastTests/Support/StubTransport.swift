import Foundation
import Testing
@testable import MusicLast

/// Answers requests from a script instead of the network, and remembers what was asked.
actor StubTransport: HTTPTransport {
    enum Reply: Sendable {
        case json(String)
        case fixture(String)
        case status(Int, headers: [String: String] = [:])
        case failure(URLError.Code)
    }
    
    typealias Handler = @Sendable (URLRequest, Int) -> Reply
    
    private(set) var requests: [URLRequest] = []
    private let handler: Handler
    
    /// - Parameter handler: gets the request and how many came before it.
    init(_ handler: @escaping Handler) {
        self.handler = handler
    }
    
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let reply = handler(request, requests.count)
        requests.append(request)
        switch reply {
        case .json(let text):
            return (Data(text.utf8), response(request, 200))
        case .fixture(let name):
            return (try Fixture.data(name), response(request, 200))
        case .status(let status, let headers):
            return (Data(), response(request, status, headers))
        case .failure(let code):
            throw URLError(code)
        }
    }
    
    private func response(_ request: URLRequest, _ status: Int, _ headers: [String: String] = [:]) -> HTTPURLResponse {
        HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: headers)!
    }
}

/// Responses recorded from the real services and cut down to a few items.
enum Fixture {
    private final class Token {}
    
    static func data(_ name: String) throws -> Data {
        let url = try #require(Bundle(for: Token.self).url(forResource: name, withExtension: "json"))
        return try Data(contentsOf: url)
    }
}

extension APIClient {
    /// A client without waiting times.
    static func test(_ transport: StubTransport, maxAttempts: Int = 8,
                     sleep: @escaping @Sendable (Duration) async throws -> Void = { _ in }) -> APIClient {
        APIClient(baseURL: URL(string: "https://example.org/api")!, userAgent: "Tests/1.0",
                  limiter: RateLimiter(interval: .zero), transport: transport, maxAttempts: maxAttempts, sleep: sleep)
    }
}

extension URLRequest {
    func queryValue(_ name: String) -> String? {
        url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
            .queryItems?.first { $0.name == name }?.value
    }
}
