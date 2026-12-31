@testable import OneVeryLastStory
import XCTest

/// Other people's sheets and fights, as
/// ChatGPT is asked about them, with fake
/// answers.
@MainActor
final class ChatGPTPeopleTests: XCTestCase {
  private let fight = FightKit()

  private func reviewer(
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

  private var casting: Casting {
    var hounds = Companion(
      name: "Hounds",
      items: [Stack(item: "bone", count: 1)]
    )
    hounds.count = 3
    hounds.note = "half starved"
    return Casting(
      save: fight.save, people: [hounds]
    )
  }

  private var claim: Claim {
    Claim(
      save: fight.save,
      message: "I wait in the rafters.",
      text: ["You drop."],
      target: Target(
        who: "Guard",
        what: "your knife",
        layers: fight.guardsman.layers,
        items: [],
        isFinal: true
      )
    )
  }

  /// The Keeper's sheets are held to the
  /// app's bounds. It's told who they are
  /// and which sheets there are.
  func testMakes() async throws {
    let (keeper, transport) = reviewer(
      [
        reply("make", """
          {"sheets": [{"name": " Hounds ", \
          "layers": [ \
          {"name": "Hide", "size": 4}, \
          {"name": "Hunger", "size": 900}, \
          {"name": "hide", "size": 7}, \
          {"name": " ", "size": 1}], \
          "skills": [ \
          {"name": "Bite", "bonus": 30}, \
          {"name": ""}], \
          "items": [ \
          {"item": "Collar", "count": 3}, \
          {"item": " collar", "count": 1}, \
          {"item": "", "count": 1}, \
          {"item": "flea", "count": 0}]}]}
          """),
      ]
    )
    let made = try await keeper
      .making(casting)
    XCTAssertEqual(
      made.map(\.name), ["Hounds"]
    )
    XCTAssertEqual(
      made[0].layers,
      [
        Layer("Hunger", 100),
        Layer("hide", 7),
      ]
    )
    XCTAssertEqual(
      made[0].traits.map(\.bonus), [10]
    )
    XCTAssertEqual(
      made[0].items.map(\.item), ["Collar"]
    )
    let sent = await transport.replies
      .requests.last
    let prompt = try XCTUnwrap(sent)
      .prompt()
    for part in [
      "Hounds (3): half starved. Has: "
        + "bone ×1",
      "Guard:  (layers Helm 3 of 3",
    ] {
      XCTAssertTrue(prompt.contains(part))
    }
  }

  /// The judge's word on a plan, and what it
  /// hears.
  func testDecides() async throws {
    let (judge, transport) = reviewer(
      [
        reply("decide", """
          {"reason": "Unseen.", \
          "defense": "none"}
          """),
        reply(
          "decide", #"{"defense": "some"}"#
        ),
      ]
    )
    let plan = claim
    let first = try await judge
      .finishing(plan)
    let second = try await judge
      .finishing(plan)
    XCTAssertTrue(first)
    XCTAssertFalse(second)
    let sent = await transport.replies
      .requests.last
    let prompt = try XCTUnwrap(sent)
      .prompt()
    for part in [
      "I wait in the rafters.",
      "Guard: your knife (meant to end "
        + "them outright). Layers Helm 3",
    ] {
      XCTAssertTrue(prompt.contains(part))
    }
  }

  /// An answer that isn't theirs, or doesn't
  /// fit, is refused.
  func testRefused() {
    func call(
      _ name: String
    ) -> ToolCall {
      ToolCall(
        name: name,
        arguments: Data("{}".utf8)
      )
    }
    for (name, error) in [
      ("fly", ToolError.unknown("fly")),
      ("make", .invalid("make")),
    ] {
      XCTAssertThrowsError(
        try ChatGPTReviewer.sheets(
          call(name)
        )
      ) {
        XCTAssertEqual(
          $0 as? ToolError, error
        )
      }
    }
    for (name, error) in [
      ("fly", ToolError.unknown("fly")),
      ("decide", .invalid("decide")),
    ] {
      XCTAssertThrowsError(
        try ChatGPTReviewer.isEnd(
          call(name)
        )
      ) {
        XCTAssertEqual(
          $0 as? ToolError, error
        )
      }
    }
  }

  /// The Keeper's defenses come with its
  /// report, and the Guardian's for others
  /// with theirs; one that says none is left
  /// out.
  func testDefenses() throws {
    let all = """
      [{"who": "Guard", "layer": "Helm", \
      "answer": "die", "die": 6}, \
      {"who": "Guard", "layer": "Helm", \
      "answer": "die"}, \
      {"who": "Guard", "layer": "Helm", \
      "answer": "dodge"}, \
      {"who": "Guard", "answer": "immune"}]
      """
    let review = try ChatGPTReviewer.review(
      ToolCall(
        name: "report",
        arguments: Data("""
          {"effects": [], "evidence": "", \
          "defenses": \(all)}
          """.utf8)
      )
    )
    let met = fight.met(
      "Guard", "Helm", .die(6)
    )
    XCTAssertEqual(
      review,
      .changes(
        [],
        evidence: "",
        asides: Asides(wards: met)
      )
    )
    let guarding = try ChatGPTReviewer
      .guarding(
        ToolCall(
          name: "defend",
          arguments: Data(
            "{\"others\": \(all)}".utf8
          )
        ),
        for: Peril(
          message: "",
          text: [],
          layers: [],
          items: [],
          blow: nil,
          conditions: []
        )
      )
    XCTAssertEqual(
      guarding, Guarding(others: met)
    )
  }

  /// The tools' schemas are JSON.
  func testSchemas() throws {
    for tools in [
      ChatGPT.makeTools, ChatGPT.claimTools,
      ChatGPT.guardianTools, ChatGPT.tools,
      ChatGPT.reviewTools,
    ] {
      XCTAssertNoThrow(
        try JSONSerialization.jsonObject(
          with: Data(tools.utf8)
        )
      )
    }
  }
}
