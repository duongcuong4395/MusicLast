//
//  APIClient.swift
//  MusicLast
//

import Foundation
import OSLog

/// JSON over HTTP for one service: waits its turn, retries when the service is busy, and maps errors.
struct APIClient: Sendable {
    let baseURL: URL
    let userAgent: String
    let limiter: RateLimiter
    var transport: any HTTPTransport = URLSessionTransport()
    /// MusicBrainz turned away about two in three requests when measured, so fewer attempts fail too many searches.
    var maxAttempts = 8
    var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MusicLast", category: "network")
    
    func get<Response: Decodable & Sendable>(_ path: String, query: [URLQueryItem] = []) async throws -> Response {
        try await send(request(path, query: query))
    }
    
    func post<Response: Decodable & Sendable>(_ path: String, body: some Encodable) async throws -> Response {
        var request = request(path, query: [])
        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await send(request)
    }
    
    private func request(_ path: String, query: [URLQueryItem]) -> URLRequest {
        var url = baseURL.appending(path: path)
        if !query.isEmpty {
            url.append(queryItems: query)
            // A plain "+" would be read as a space.
            if var components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                let query = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
                components.percentEncodedQuery = query
                url = components.url ?? url
            }
        }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
    
    private func send<Response: Decodable & Sendable>(_ request: URLRequest) async throws -> Response {
        for attempt in 1...maxAttempts {
            try await limiter.waitForTurn()
            let (data, response) = try await perform(request)
            
            switch response.statusCode {
            case 200..<300:
                do {
                    return try JSONDecoder().decode(Response.self, from: data)
                } catch {
                    Self.logger.error("Unexpected response from \(request.url?.path() ?? "", privacy: .public): \(error, privacy: .public)")
                    throw MusicServiceError.invalidResponse
                }
            case 429, 503:
                Self.logger.notice("\(request.url?.host() ?? "", privacy: .public) busy, attempt \(attempt) of \(maxAttempts)")
                if attempt < maxAttempts {
                    try await sleep(Self.retryDelay(from: response))
                }
            case 404:
                throw MusicServiceError.notFound
            default:
                throw MusicServiceError.server(status: response.statusCode)
            }
        }
        throw MusicServiceError.busy
    }
    
    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        do {
            return try await transport.send(request)
        } catch let error as URLError {
            switch error.code {
            case .cancelled:
                throw CancellationError()
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                throw MusicServiceError.offline
            case .timedOut:
                throw MusicServiceError.timedOut
            default:
                throw MusicServiceError.server(status: error.errorCode)
            }
        }
    }
    
    /// Follows the server's `Retry-After`, within limits a person would still wait for.
    private static func retryDelay(from response: HTTPURLResponse) -> Duration {
        let seconds = response.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) ?? 1
        return .seconds(min(max(seconds, 0.5), 5))
    }
}
