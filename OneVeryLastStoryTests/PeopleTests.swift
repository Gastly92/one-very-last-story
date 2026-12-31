@testable import OneVeryLastStory
import XCTest

/// Sheets for everyone who isn't the
/// character: who's here, who left, and
/// the ledger's rules for them.
@MainActor
final class PeopleTests: XCTestCase {
  private let fight = FightKit()

  private func enter(
    _ name: String,
    _ count: Int = 1
  ) -> Effect {
    .enter(
      Newcomer(
        name: name,
        count: count,
        note: " wet "
      )
    )
  }

  /// Someone comes in once, by name in any
  /// case, held to the bounds, and with
  /// nothing on their sheet yet.
  func testEnter() throws {
    let save = try fight.save.applying(
      [
        enter(" Hounds ", 4000),
        enter("hounds", 2),
        enter("BRAM"),
      ]
    )
    XCTAssertEqual(
      save.here.map(\.name),
      ["Guard", "Hounds"]
    )
    XCTAssertEqual(save.party, [fight.bram])
    let hounds = save.here[1]
    XCTAssertEqual(hounds.count, 999)
    XCTAssertEqual(hounds.note, "wet")
    XCTAssertEqual(save.unmade, [hounds])
    XCTAssertThrowsError(
      try save.applying([enter(" ")])
    )
  }

  /// Who leaves keeps their sheet and comes
  /// back as they were, a companion too; no
  /// one deals with them meanwhile. One
  /// with nothing on their sheet is let go.
  func testLeaves() throws {
    let coin = Trade.add(
      item: "coin", count: 1
    )
    var save = try fight.save.applying(
      [
        .ally("Guard", coin),
        enter("Boy"),
        .leave("guard"),
        .leave("Bram"),
        .leave("Boy"),
      ]
    )
    XCTAssertTrue(save.here.isEmpty)
    XCTAssertTrue(save.party.isEmpty)
    XCTAssertEqual(
      save.others.map(\.name),
      ["Guard", "Bram"]
    )
    XCTAssertEqual(
      ChatGPT.gone(save.others),
      "Guard, Bram"
    )
    XCTAssertThrowsError(
      try save.applying(
        [.ally("Guard", coin)]
      )
    )
    save = try save.applying(
      [enter("GUARD"), .join("bram")]
    )
    XCTAssertEqual(save.party, [fight.bram])
    XCTAssertEqual(
      save.here[0].items.map(\.count), [1]
    )
    XCTAssertEqual(
      save.here[0].layers,
      fight.guardsman.layers
    )
  }

  /// Twelve at once, and the first to have
  /// left is let go past the most kept.
  func testBounds() throws {
    var save = fight.save
    save.others = []
    let crowd = (1...Companion.most).map {
      enter("c\($0)")
    }
    let full = try save.applying(crowd)
    XCTAssertThrowsError(
      try full.applying([enter("Last")])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError, .tooMany("Last")
      )
    }
    save.others = (1...Save.known).map {
      var gone = FightKit.sheet(
        "g\($0)", [Layer("Grit", 1)]
      )
      gone.isAway = true
      return gone
    }
    save = try save.applying([enter("New")])
    XCTAssertEqual(
      save.others.count, Save.known
    )
    XCTAssertEqual(save.others[0].name, "g2")
  }

  /// Their layers and skills change by
  /// name, once the Keeper made them.
  func testLayers() throws {
    var hurt = fight.save
    hurt.others[0].layers[1].now = 1
    hurt = try hurt.applying(
      [
        .ally("Guard", .heal(2)),
        .ally(
          "Guard",
          .layer(
            .gain(layer: "Ward", amount: 4)
          )
        ),
        .teach(
          "Guard",
          .learn(
            Trait(
              name: "Watchful",
              kind: .skill,
              note: "",
              bonus: 3
            )
          )
        ),
      ]
    )
    let sheet = try XCTUnwrap(
      hurt.person("guard")
    )
    XCTAssertEqual(
      sheet.layers.map(\.now), [4, 3, 3]
    )
    let backing = try hurt.backing(
      Request.Try(
        who: "guard",
        label: "Spot you",
        strength: "watchful"
      )
    )
    XCTAssertEqual(backing.who, "Guard")
    XCTAssertEqual(backing.skill?.bonus, 3)
  }

  /// A layer is no thing: a list of things
  /// lets it by.
  func testNoThing() throws {
    var items = [Stack(item: "a", count: 1)]
    try items.apply(.heal(1))
    XCTAssertEqual(items.count, 1)
  }

  /// Nothing goes on a sheet that isn't
  /// made.
  func testUnmadeLayers() throws {
    let bare = try fight.save.applying(
      [enter("Boy")]
    )
    XCTAssertThrowsError(
      try bare.applying(
        [
          .ally(
            "Boy",
            .layer(
              .gain(
                layer: "Ward", amount: 4
              )
            )
          ),
        ]
      )
    )
  }

  /// A crowd's layers are for all of it: as
  /// they go, fewer stand.
  func testStanding() {
    var hounds = Companion(
      name: "Hounds", items: []
    )
    XCTAssertEqual(hounds.title, "Hounds")
    XCTAssertFalse(hounds.isDown)
    hounds.count = 4
    XCTAssertEqual(hounds.standing, 4)
    hounds.layers = [
      Layer("Hide", 4), Layer("Hunger", 8),
    ]
    hounds.layers[0].now = 0
    XCTAssertEqual(
      hounds.title, "Hounds: 3 of 4"
    )
    hounds.layers[1].now = 0
    XCTAssertEqual(hounds.standing, 0)
    XCTAssertTrue(hounds.isDown)
  }
}
