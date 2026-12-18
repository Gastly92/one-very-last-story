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
    // The first account's models (held),
    // then signing out.
    let held = HeldTransport(
      [.models, .discovery, Reply(lines: [])]
    )
    let settings = ChatGPTLink(
      account: .fake(.signedIn(), held),
      defaults: defaults,
      problem: nil,
      models: []
    )
    let late = Task {
      await settings.loadModels()
    }
    await held.hold.sent()
    await settings.signOut()
    await settings.signIn { page in
      let asked = query(page)
      let nonce = asked["nonce"] ?? ""
      let state = asked["state"] ?? ""
      for reply in [
        .tokens(nonce: nonce),
        .discovery, .keys, Self.other,
      ] as [Reply] {
        await held.replies.add(reply)
      }
      _ = await visit(
        "/auth/callback?code=c"
          + "&state=\(state)"
          + "&client_id=oaiapp_test"
      )
      try await Task.sleep(for: .seconds(30))
    }
    XCTAssertEqual(settings.model, "other")
    await held.hold.release()
    await late.value
    XCTAssertNotNil(settings.session)
    XCTAssertEqual(
      settings.models.map(\.slug),
      ["other"]
    )
    XCTAssertEqual(settings.model, "other")
  }
}
