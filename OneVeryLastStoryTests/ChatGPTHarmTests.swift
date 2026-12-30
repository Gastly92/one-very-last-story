@testable import OneVeryLastStory
import XCTest

/// ChatGPT's Guardian, and its judge of a
/// character's life, with fake answers:
/// what each is sent and what its answers
/// say.
@MainActor
final class ChatGPTHarmTests: XCTestCase {
  private typealias Ask =
    @MainActor () async throws -> Void

  private let harm = HarmKit()

  private func peril(
    _ blow: String? = "an arrow"
  ) -> Peril {
    Peril(
      message: "I dive behind the cart.",
      text: ["It flies."],
      layers: harm.save.layers,
      items: harm.save.items,
      blow: blow,
      conditions: [harm.chill]
    )
  }

  private func table(
    _ replies: [Reply]
  ) -> (ChatGPTReviewer, FakeTransport) {
    let transport = FakeTransport(
      [.models] + replies
    )
    let made = ChatGPTReviewer(
      access: FakeAccess(),
      transport: transport
    )
    return (made, transport)
  }

  private func reply(
    _ name: String,
    _ json: String
  ) -> Reply {
    .answer([SSE.function(name, json)])
  }

  /// A defense, what's kept off, and the
  /// plea. The request names the blow, and
  /// not how hard it hits.
  func testDefends() async throws {
    let (guardian, transport) = table(
      [
        reply("defend", """
          {"layer": "Mail", \
          "answer": "die", "die": 6, \
          "stops": [{"name": "Chill", \
          "layer": "Mail"}], \
          "plea": "They were brave."}
          """),
      ]
    )
    let answer = try await guardian
      .guarding(peril())
    XCTAssertEqual(
      answer,
      harm.met(
        by: "Mail",
        .die(6),
        stops: [
          Guarding.Stop(
            name: "Chill", layer: "Mail"
          ),
        ]
      )
    )
    let sent = await transport.replies
      .requests.last
    let prompt = try XCTUnwrap(sent)
      .prompt()
    XCTAssertTrue(
      prompt.contains("The blow: an arrow")
    )
    XCTAssertTrue(
      prompt.contains("Lasting harm: Chill")
    )
    XCTAssertTrue(
      ChatGPT.danger(peril(nil))
        .contains("The blow: none this turn")
    )
    XCTAssertFalse(
      prompt.contains("d8")
    )
  }

  /// The other ways to meet a blow, and
  /// none needed without one.
  func testDefenses() throws {
    func read(
      _ json: String,
      _ blow: String? = "an arrow"
    ) throws -> Guarding {
      try ChatGPTReviewer.guarding(
        ToolCall(
          name: "defend",
          arguments: Data(json.utf8)
        ),
        for: peril(blow)
      )
    }
    XCTAssertEqual(
      try read("""
        {"layer":"Mail","answer":"through"}
        """)
        .defense?.answer,
      .through
    )
    XCTAssertEqual(
      try read("""
        {"layer":"Mail","answer":"immune"}
        """)
        .defense?.answer,
      .immune
    )
    XCTAssertEqual(
      try read("{}", nil), Guarding()
    )
    for json in [
      "{}", "[]",
      #"{"layer":"Mail","answer":"die"}"#,
      #"{"answer":"through"}"#,
    ] {
      XCTAssertThrowsError(try read(json)) {
        XCTAssertEqual(
          $0 as? ToolError,
          .invalid("defend")
        )
      }
    }
  }

  /// An answer that isn't theirs, or none,
  /// is refused with who gave it.
  func testRefused() async throws {
    let (made, _) = table(
      [
        reply("fly", "{}"),
        .answer([]),
        reply("fly", "{}"),
        reply("sentence", "{}"),
      ]
    )
    let trial = Trial(
      save: harm.save,
      message: "",
      text: [],
      hits: [],
      plea: ""
    )
    let danger = peril()
    let defend: Ask = {
      _ = try await made.guarding(danger)
    }
    let judge: Ask = {
      _ = try await made.sentence(trial)
    }
    let asks = [
      defend, defend, judge, judge,
    ]
    var notes: [String] = []
    for ask in asks {
      do {
        try await ask()
      } catch let refused as Refused {
        notes.append(refused.note)
      }
    }
    XCTAssertEqual(
      notes,
      [
        "`fly`: there's no such tool",
        "the Guardian called no tool",
        "`fly`: there's no such tool",
        "`sentence`: its arguments don't "
          + "fit: {}",
      ]
    )
  }

  private var charge: Trial {
    Trial(
      save: harm.save,
      message: "I charge.",
      text: ["It flies."],
      hits: [Hit(what: "the drop")],
      plea: "They were brave."
    )
  }

  /// Both rulings, and what the judge hears.
  func testSentences() async throws {
    let (judge, transport) = table(
      [
        reply("sentence", """
          {"reason": "Brave.", \
          "fate": "spared", "condition": \
          {"name": "Torn side", "die": 4, \
          "every": 300, "ends": "a healer"}}
          """),
        reply("sentence", """
          {"reason": "Why?", \
          "fate": "final", "condition": \
          {"name": ""}}
          """),
      ]
    )
    let trial = charge
    var fate = try await judge
      .sentence(trial)
    XCTAssertEqual(
      fate,
      Fate(
        isFinal: false,
        reason: "Brave.",
        condition: Condition(
          name: "Torn side",
          die: 4,
          every: 300,
          ends: "a healer"
        )
      )
    )
    fate = try await judge.sentence(trial)
    XCTAssertEqual(
      fate,
      Fate(isFinal: true, reason: "Why?")
    )
    let sent = await transport.replies
      .requests.last
    let prompt = try XCTUnwrap(sent)
      .prompt()
    for part in [
      "I charge.", "The drop: deadly",
      "They were brave.",
    ] {
      XCTAssertTrue(prompt.contains(part))
    }
  }
}
