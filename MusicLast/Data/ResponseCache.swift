//
//  ResponseCache.swift
//  MusicLast
//

import Foundation

/// Keeps results in memory and shares one request between callers that want the same thing.
actor ResponseCache {
    private struct Entry {
        let value: any Sendable
        let expires: ContinuousClock.Instant
    }
    
    private struct Request {
        let id = UUID()
        let task: Task<any Sendable, any Error>
        var waiters = 1
    }
    
    private var entries: [String: Entry] = [:]
    private var requests: [String: Request] = [:]
    
    func value<Value: Sendable>(
        for key: String,
        lifetime: Duration,
        fetch: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        if let entry = entries[key], entry.expires > .now, let value = entry.value as? Value {
            return value
        }
        
        let request: Request
        if var running = requests[key] {
            running.waiters += 1
            requests[key] = running
            request = running
        } else {
            request = Request(task: Task { try await fetch() })
            requests[key] = request
        }
        
        let result = await withTaskCancellationHandler {
            await request.task.result
        } onCancel: {
            Task { await self.leave(key, request.id) }
        }
        
        if requests[key]?.id == request.id {
            requests[key] = nil
        }
        if case .success(let value) = result {
            entries = entries.filter { $0.value.expires > .now }
            entries[key] = Entry(value: value, expires: .now + lifetime)
        }
        try Task.checkCancellation()
        guard let value = try result.get() as? Value else {
            throw MusicServiceError.invalidResponse
        }
        return value
    }
    
    /// Stops the request once nobody is waiting for it.
    private func leave(_ key: String, _ id: UUID) {
        guard var request = requests[key], request.id == id else { return }
        request.waiters -= 1
        if request.waiters == 0 {
            request.task.cancel()
            requests[key] = nil
        } else {
            requests[key] = request
        }
    }
}
