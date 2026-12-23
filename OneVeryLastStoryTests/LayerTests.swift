@testable import OneVeryLastStory
import XCTest

/// Layers: what keeps the character in
/// the fight, in place of health.
final class LayerTests: XCTestCase {
  /// Mail over a coat over grit.
  private var save: Save {
    var start = Save.start()
    start.layers = [
      Layer("Mail", 3), Layer("Coat", 2),
      Layer("Grit", 5),
    ]
    return start
  }

  private func left(_ kept: Save) -> [Int] {
    kept.layers.map(\.now)
  }

  private func heal(
    _ layer: String,
    _ amount: Int
  ) -> Effect {
    .layer(
      .heal(layer: layer, amount: amount)
    )
  }

  private func gain(
    _ layer: String,
    _ amount: Int
  ) -> Effect {
    .layer(
      .gain(layer: layer, amount: amount)
    )
  }

  /// Harm comes off the outermost layer
  /// in, and what's past the last is
  /// lost; mending fills the innermost
  /// out and stops at whole.
  func testHarmAndMending() throws {
    var hit = try save.applying([.hurt(4)])
    XCTAssertEqual(left(hit), [0, 1, 5])
    XCTAssertEqual(hit.health, 6)
    XCTAssertEqual(hit.maxHealth, 10)
    hit = try hit.applying([.heal(2)])
    XCTAssertEqual(left(hit), [1, 2, 5])
    let down = try save.applying(
      [.hurt(99)]
    )
    XCTAssertEqual(down.health, 0)
    let whole = try down.applying(
      [.heal(99)]
    )
    XCTAssertEqual(whole, save)
    XCTAssertEqual(
      save.layers.map(\.label),
      ["3 of 3", "2 of 2", "5 of 5"]
    )
  }

  /// A named layer takes only its own
  /// harm and mending, whatever its case.
  func testNamedLayer() throws {
    let hurt = Effect.layer(
      .hurt(layer: "grit", amount: 9)
    )
    var hit = try save.applying([hurt])
    XCTAssertEqual(left(hit), [3, 2, 0])
    hit = try hit.applying([
      heal("Grit", 2),
    ])
    XCTAssertEqual(left(hit), [3, 2, 2])
    hit = try hit.applying([
      heal("Grit", 9),
    ])
    XCTAssertEqual(left(hit), [3, 2, 5])
  }

  /// A new layer goes on the outside,
  /// whole; a known one grows, up to the
  /// ceiling; one lost is gone.
  func testGainAndLose() throws {
    var next = try save.applying([
      gain(" Ward ", 4), gain("coat", 1),
      .layer(.lose(layer: "Mail")),
    ])
    XCTAssertEqual(
      next.layers.map(\.name),
      ["Ward", "Coat", "Grit"]
    )
    XCTAssertEqual(left(next), [4, 3, 5])
    next = try next.applying([
      gain("Grit", 500), gain("Aura", 500),
    ])
    XCTAssertEqual(
      next.layers.map(\.full),
      [100, 4, 3, 100]
    )
  }

  /// What the ledger refuses.
  func testRefused() {
    let ward = LedgerError.missing("Ward")
    let refused: [(Cover, LedgerError)] = [
      (
        .hurt(layer: "Ward", amount: 1),
        ward
      ),
      (
        .heal(layer: "Grit", amount: 0),
        .notPositive
      ),
      (
        .hurt(layer: "Grit", amount: 0),
        .notPositive
      ),
      (
        .gain(layer: "Ward", amount: 0),
        .notPositive
      ),
      (
        .gain(layer: " ", amount: 1),
        .missing(" ")
      ),
      (.lose(layer: "Ward"), ward),
    ]
    for (cover, expected) in refused {
      XCTAssertThrowsError(
        try save.applying([.layer(cover)])
      ) {
        XCTAssertEqual(
          $0 as? LedgerError, expected
        )
      }
    }
    // One layer too many.
    var full = save
    full.layers += [
      Layer("A", 1), Layer("B", 1),
      Layer("C", 1),
    ]
    XCTAssertThrowsError(
      try full.applying([gain("Ward", 1)])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError, .tooMany("Ward")
      )
    }
  }

  private let covers: [Cover] = [
    .gain(layer: "Ward", amount: 4),
    .lose(layer: "Mail"),
    .hurt(layer: "Grit", amount: 2),
    .heal(layer: "Grit", amount: 1),
  ]

  /// Each reads back from the tools and
  /// from a save as it was written.
  func testRoundTrips() throws {
    let effects = covers.map(Effect.layer)
      + [.hurt(1), .heal(1)]
    let step = Step.stage(
      action: "a", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    let kept = try JSONDecoder().decode(
      [Effect].self,
      from: JSONEncoder().encode(effects)
    )
    XCTAssertEqual(kept, effects)
    XCTAssertEqual(
      covers.map(Effect.layer)
        .map(\.receipt),
      [
        "Ward +4 layer", "Mail lost",
        "Grit −2", "Grit +1",
      ]
    )
  }

  /// `shield` and `shed` need a layer.
  func testNamelessCalls() {
    let nameless = [
      #"{"kind":"shield","amount":1}"#,
      #"{"kind":"shed"}"#,
    ]
    for change in nameless {
      let call = ToolCall(
        name: "change",
        arguments: Data(
          """
          {"action":"a","effects":\
          [\(change)]}
          """.utf8
        )
      )
      XCTAssertThrowsError(
        try Tools.step(for: call, scene: 0)
      )
    }
  }

  /// Harm and mending count for the
  /// review; a layer gained or lost is
  /// the narrator's.
  func testCounts() {
    let effects = covers.map(Effect.layer)
    XCTAssertEqual(
      effects.map(\.counts),
      [false, false, true, true]
    )
    XCTAssertEqual(
      effects.map(\.reshapes),
      [true, true, false, false]
    )
    XCTAssertEqual(
      effects.map(\.isGain),
      [true, false, false, false]
    )
    XCTAssertEqual(
      effects.map(\.wounds),
      [false, false, true, true]
    )
    let plain: [Effect] = [
      .hurt(1), .heal(1),
      .add(item: "gold", count: 1),
    ]
    XCTAssertEqual(
      plain.map(\.wounds),
      [true, true, false]
    )
    XCTAssertEqual(
      plain.map(\.reshapes),
      [false, false, false]
    )
    XCTAssertEqual(
      plain.map(\.isGain),
      [false, false, false]
    )
  }

  /// The narrator sees each layer, or that
  /// none is left.
  func testPrompt() throws {
    XCTAssertEqual(
      ChatGPT.layers(save.layers),
      "Mail 3 of 3, Coat 2 of 2, "
        + "Grit 5 of 5"
    )
    let down = try save.applying(
      [.hurt(10)]
    )
    XCTAssertEqual(
      ChatGPT.layers(down.layers),
      "none left (out of the fight)"
    )
  }

  /// A save from before 0.6.0 keeps its
  /// health as one layer.
  func testOldSave() throws {
    let old = """
      {"health":7,"maxHealth":10,\
      "items":[],"intro":[],"log":[],\
      "scene":0,"suggestions":[],\
      "revision":0}
      """
    let kept = try JSONDecoder().decode(
      Save.self, from: Data(old.utf8)
    )
    XCTAssertEqual(
      kept.layers.map(\.name), ["Health"]
    )
    XCTAssertEqual(kept.health, 7)
    XCTAssertEqual(kept.maxHealth, 10)
    let again = try JSONDecoder().decode(
      Save.self,
      from: JSONEncoder().encode(kept)
    )
    XCTAssertEqual(again, kept)
  }
}
