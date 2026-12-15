import Foundation

/// Sends a request and reads the answer as
/// it comes (`URLSession` in the app, a fake
/// in tests).
protocol Transport: Sendable {
  /// Sends `request`, passing each line of
  /// the answer's body to `line` with the
  /// answer's status; returns the status.
  func send(
    _ request: URLRequest,
    line: (Int, String) throws -> Void
  ) async throws -> Int
}

extension URLSession: Transport {
  func send(
    _ request: URLRequest,
    line: (Int, String) throws -> Void
  ) async throws -> Int {
    let (body, answer) = try await bytes(
      for: request
    )
    let http = answer as? HTTPURLResponse
    let status = http?.statusCode ?? 0
    for try await text in body.lines {
      try line(status, text)
    }
    return status
  }
}
