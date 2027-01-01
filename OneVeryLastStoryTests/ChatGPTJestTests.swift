@testable import OneVeryLastStory
import XCTest

/// The Guardian asking the Joker for help,
/// and the Joker before a ruling, as ChatGPT
/// is asked, with fake answers.
@MainActor
final class ChatGPTJestTests: XCTestCase {
  private let kit = JokerKit()

  private func call(
    _ name: String,
    _ json: String
  ) -> ToolCall {
    ToolCall(
      name: name, arguments: Data(json.utf8)
    )
  }

  private func table(
    _ name: String,
    _ json: String
  ) -> ChatGPTReviewer {
    ChatGPTReviewer(
      access: FakeAccess(),
      transport: FakeTransport([
        .models,
        .answer([SSE.function(name, json)]),
      ])
    )
  }

  /// The Guardian says what would be fair.
  func testPleads() async throws {
    let save = try kit.save()
    let plea = try await table(
      "plead", #"{"ask": " Warmth. "}"#
    )
    .pleading(
      Plight(save: save, trouble: .late)
    )
    XCTAssertEqual(plea, "Warmth.")
    for (trouble, part) in [
      (.wasting, "wasting away."),
      (.late, "running out."),
      (.stuck, "getting nowhere."),
    ] as [(Trouble, String)] {
      XCTAssertTrue(
        ChatGPT.plight(
          Plight(
            save: save, trouble: trouble
          )
        )
        .contains(part)
      )
    }
  }

  /// The gust and the bargain reach the
  /// judge, who can allow only what was
  /// offered; the narrator tells the gust.
  func testJests() async throws {
    let lives = LivesKit()
    var trial = Trial(
      save: lives.save,
      message: "",
      text: [],
      hits: [],
      plea: "",
      way: lives.way
    )
    let jest = try await table("jest", """
      {"gust": "A gust.", "bargain": \
      {"how": "Swear.", "minutes": 900, \
      "who": "companion", "leaves": "His"}}
      """)
      .jesting(trial)
    XCTAssertEqual(jest.way?.mark, "His")
    trial.jest = jest
    let heard = ChatGPT.hearing(trial)
    XCTAssertTrue(
      heard.contains("Just then: A gust.")
    )
    XCTAssertTrue(
      heard.contains("bargain: Swear.")
    )
    try checkRuling(jest)
    let none = try ChatGPTReviewer.jest(
      call("jest", "{}")
    )
    XCTAssertFalse(none.isPlayed)
  }

  private func checkRuling(
    _ jest: Jest
  ) throws {
    let ruled = call(
      "sentence",
      #"{"fate": "bargain"}"#
    )
    let fate = try ChatGPTReviewer.fate(
      ruled, bargain: jest.way
    )
    XCTAssertEqual(fate.way, jest.way)
    XCTAssertTrue(fate.isDead)
    XCTAssertThrowsError(
      try ChatGPTReviewer.fate(
        ruled, way: jest.way
      )
    )
    let told = ChatGPT.aftermath(
      Toll(outcome: .agreed),
      fate,
      gust: jest.gust
    )
    XCTAssertTrue(
      told.contains("tell it: A gust.")
    )
  }
}
