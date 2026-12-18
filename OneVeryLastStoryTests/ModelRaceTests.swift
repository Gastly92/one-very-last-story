@testable import OneVeryLastStory
import XCTest

/// Settings' model lookup racing a change
/// of account.
@MainActor
final class ModelRaceTests: XCTestCase {
  private let defaults = UserDefaults(
    suiteName: "ModelRaceTests"
  ) ?? .standard

  /// The second account's one model.
  private static let other = Reply(
    lines: [
      """
      {"models": [{"slug": "other", \
      "display_name": "Other", \
      "visibility": "list"}]}
      """,
    ]
  )

  /// A model lookup that comes back after
  /// signing out and in to another account
  /// is dropped, so the picker lists the
  /// new account's models.
  func testLateModels() async {
    defaults.removeObject(
      forKey: Narrators.modelKey
    )
    let rest = FakeTransport(
      [.discovery, Reply(lines: [])]
    )
    let transport = HeldTransport(rest: rest)
    let settings = ChatGPTLink(
      account: .fake(.signedIn(), transport),
      defaults: defaults,
      problem: nil,
      models: []
    )
    let late = Task {
      await settings.loadModels()
    }
    await transport.gate.arrived()
    await settings.signOut()
    await settings.signIn { page in
      let asked = query(page)
      let nonce = asked["nonce"] ?? ""
      let state = asked["state"] ?? ""
      for reply in [
        .tokens(nonce: nonce),
        .discovery, .keys, Self.other,
      ] as [Reply] {
        await rest.replies.add(reply)
      }
      _ = await visit(
        "/auth/callback?code=c"
          + "&state=\(state)"
          + "&client_id=oaiapp_test"
      )
      try await Task.sleep(for: .seconds(30))
    }
    XCTAssertEqual(settings.model, "other")
    await transport.gate.open()
    await late.value
    XCTAssertNotNil(settings.session)
    XCTAssertEqual(
      settings.models.map(\.slug), ["other"]
    )
    XCTAssertEqual(settings.model, "other")
  }
}

/// Holds the first request (a model
/// lookup) until the test opens `gate`,
/// then lists `gpt-test`; `rest` answers
/// the others.
private struct HeldTransport: Transport {
  let gate = Gate()
  let rest: FakeTransport

  func send(
    _ request: URLRequest,
    line: (Int, String) throws -> Void
  ) async throws -> Int {
    guard await gate.takeFirst() else {
      return try await rest.send(
        request, line: line
      )
    }
    await gate.hold()
    for text in Reply.models.lines {
      try line(200, text)
    }
    return 200
  }
}

/// Where `HeldTransport` waits.
private actor Gate {
  typealias Wake = CheckedContinuation<
    Void, Never
  >

  private var isFirst = true
  private var isHeld = false
  private var held: Wake?
  private var waiting: Wake?

  /// True only for the first request.
  func takeFirst() -> Bool {
    defer { isFirst = false }
    return isFirst
  }

  /// Waits until `open`.
  func hold() async {
    isHeld = true
    waiting?.resume()
    waiting = nil
    await withCheckedContinuation {
      held = $0
    }
  }

  /// Returns once a request is held.
  func arrived() async {
    guard !isHeld else {
      return
    }
    await withCheckedContinuation {
      waiting = $0
    }
  }

  /// Lets the held request answer.
  func open() {
    held?.resume()
    held = nil
  }
}
