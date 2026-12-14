@testable import OneVeryLastStory
import XCTest

/// Answers every request with a 429 and two
/// lines, without the network.
final class StubProtocol: URLProtocol {
  override static func canInit(
    with _: URLRequest
  ) -> Bool {
    true
  }

  override static func canonicalRequest(
    for request: URLRequest
  ) -> URLRequest {
    request
  }

  override func startLoading() {
    let answer = HTTPURLResponse(
      url: request.url ?? URL(filePath: "/"),
      statusCode: 429,
      httpVersion: nil,
      headerFields: nil
    )
    if let answer {
      client?.urlProtocol(
        self,
        didReceive: answer,
        cacheStoragePolicy: .notAllowed
      )
    }
    client?.urlProtocol(
      self, didLoad: Data("one\ntwo".utf8)
    )
    client?.urlProtocolDidFinishLoading(
      self
    )
  }

  override func stopLoading() {
    // Everything was sent at once.
  }
}

/// The app's transport: a URL session,
/// read a line at a time.
final class TransportTests: XCTestCase {
  /// Each line comes with the answer's
  /// status.
  func testReadsLines() async throws {
    let setup = URLSessionConfiguration
      .ephemeral
    setup.protocolClasses = [
      StubProtocol.self,
    ]
    let session = URLSession(
      configuration: setup
    )
    var lines: [String] = []
    var statuses: Set<Int> = []
    let status = try await session.send(
      try ChatGPT.request(
        "models", token: "t"
      )
    ) { code, line in
      statuses.insert(code)
      lines.append(line)
    }
    XCTAssertEqual(status, 429)
    XCTAssertEqual(statuses, [429])
    XCTAssertEqual(lines, ["one", "two"])
  }

  /// An address that can't be read fails
  /// the request.
  func testBadAddress() {
    XCTAssertThrowsError(
      try ChatGPT.url("")
    ) { error in
      XCTAssertEqual(
        error as? ChatGPTError, .failed("")
      )
    }
  }
}
