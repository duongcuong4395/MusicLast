//
//  HTTPTransport.swift
//  MusicLast
//

import Foundation

/// Sends one request. Tests replace this to run without a network.
protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

struct URLSessionTransport: HTTPTransport {
    var session: URLSession = .shared
    
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw MusicServiceError.invalidResponse
        }
        return (data, response)
    }
}
