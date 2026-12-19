@testable import OneVeryLastStory
import SwiftUI
import XCTest

/// Who plays turns: ChatGPT with the
/// picked model once signed in, the sample
/// in UI and snapshot tests.
@MainActor
final class NarratorsTests: XCTestCase {
  private let kit = TurnKit()
  private let defaults = UserDefaults(
    suiteName: "NarratorsTests"
  ) ?? .standard

  /// Starts from empty settings.
  private func clean() {
    defaults.removePersistentDomain(
      forName: "NarratorsTests"
    )
  }

  /// Two listed models: `first`, then
  /// `second`.
  private let two = Reply(
    lines: [
      """
      {"models": [{"slug": "first", \
      "display_name": "First", \
      "visibility": "list"}, \
      {"slug": "second", \
      "display_name": "Second", \
      "visibility": "list"}]}
      """,
    ]
  )

  /// ChatGPT, unless tests asked for the
  /// sample.
  func testMake() {
    clean()
    defaults.set(
      "second", forKey: Narrators.modelKey
    )
    let live = Narrators.make(
      access: FakeAccess(),
      defaults: defaults
    ) as? ModelNarrator
    let model = live?.model as? ChatGPTModel
    XCTAssertEqual(
      model?.preferred, "second"
    )
    defaults.set(
      true, forKey: Narrators.sampleKey
    )
    let sample = Narrators.make(
      access: FakeAccess(),
      defaults: defaults
    ) as? ModelNarrator
    XCTAssertNotNil(sample)
    XCTAssertFalse(
      sample?.model is ChatGPTModel
    )
  }

  /// ChatGPT reviews with the picked model,
  /// unless tests asked for the sample.
  func testReviewer() {
    clean()
    defaults.set(
      "second", forKey: Narrators.modelKey
    )
    let live = Narrators.reviewer(
      access: FakeAccess(),
      defaults: defaults
    ) as? ChatGPTReviewer
    XCTAssertEqual(live?.preferred, "second")
    defaults.set(
      true, forKey: Narrators.sampleKey
    )
    XCTAssertTrue(
      Narrators.reviewer(
        access: FakeAccess(),
        defaults: defaults
      ) is SampleReviewer
    )
  }

  /// Turns need a sign-in, or the sample;
  /// one that ended (here ChatGPT refuses a
  /// refresh for good) stops the turn.
  func testCanPlay() async {
    clean()
    let soon = Session.sample(
      expiry: testNow.addingTimeInterval(30)
    )
    let account = ChatGPTAccount.fake(
      .signedIn(soon),
      FakeTransport(
        [.oauth(400, "invalid_grant")]
      )
    )
    XCTAssertTrue(canPlay(account))
    await kit.refuse(
      "Go",
      in: kit.campaign(),
      with: Narrators.make(
        access: account, defaults: defaults
      ),
      as: ChatGPTError.signedOut
    )
    XCTAssertFalse(canPlay(account))
    XCTAssertFalse(canPlay(NoAccess()))
    defaults.set(
      true, forKey: Narrators.sampleKey
    )
    XCTAssertTrue(canPlay(NoAccess()))
    XCTAssertThrowsError(
      try NoAccess().token()
    )
    // Screens have no account unless one
    // is passed in.
    XCTAssertTrue(
      EnvironmentValues().chatGPT
        is NoAccess
    )
  }

  private func canPlay(
    _ access: any ChatGPTAccess
  ) -> Bool {
    Narrators.canPlay(
      access: access, defaults: defaults
    )
  }

  /// The plan notice shows once for a
  /// signed-in player, including one who
  /// upgraded from 0.5.2 with a saved
  /// sign-in and its switch off; not for
  /// one who turned the switch on, or for
  /// the sample.
  func testNeedsNotice() {
    clean()
    XCTAssertFalse(needsNotice(NoAccess()))
    defaults.set(
      false, forKey: Narrators.liveKey
    )
    let upgraded = ChatGPTAccount.fake(
      .signedIn()
    )
    XCTAssertTrue(needsNotice(upgraded))
    defaults.set(
      true, forKey: Narrators.noticeKey
    )
    XCTAssertFalse(needsNotice(upgraded))
    clean()
    defaults.set(
      true, forKey: Narrators.liveKey
    )
    XCTAssertFalse(needsNotice(upgraded))
    clean()
    defaults.set(
      true, forKey: Narrators.sampleKey
    )
    XCTAssertFalse(needsNotice(upgraded))
  }

  private func needsNotice(
    _ access: any ChatGPTAccess
  ) -> Bool {
    Narrators.needsNotice(
      access: access, defaults: defaults
    )
  }

  /// Turns use the picked model while it's
  /// listed, else the first.
  func testPickedModel() async throws {
    let picked = try await sentModel(
      "second"
    )
    XCTAssertEqual(picked, "second")
    let gone = try await sentModel("gone")
    XCTAssertEqual(gone, "first")
    let none = try await sentModel(nil)
    XCTAssertEqual(none, "first")
    let empty: [ListedModel] = []
    XCTAssertEqual(empty.pick(nil), "")
  }

  /// The model a turn's answer asked for,
  /// with `preferred` picked.
  private func sentModel(
    _ preferred: String?
  ) async throws -> String? {
    let finish = SSE.call(
      .finish(kit.done)
    )
    let transport = FakeTransport(
      [two, .answer([finish])]
    )
    let narrator = ModelNarrator(
      model: ChatGPTModel(
        access: FakeAccess(),
        transport: transport,
        preferred: preferred
      )
    )
    try await kit.runner(narrator)
      .play("Go", in: kit.campaign())
    let sent = await transport.replies
      .requests
    return try sent.last?.json()["model"]
      as? String
  }
}
