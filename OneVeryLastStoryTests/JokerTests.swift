@testable import OneVeryLastStory
import XCTest

/// What the Joker may do to the story, and
/// when it stirs.
@MainActor
final class JokerTests: XCTestCase {
  private let kit = JokerKit()

  /// What it does is told on the next turn,
  /// once; a way on shows, and only the
  /// Keeper hears what's really there.
  func testBends() throws {
    var save = try kit.save()
    save.bend(by: kit.light)
    XCTAssertEqual(
      save.mischief.stir,
      Stir(what: "A faint light")
    )
    XCTAssertEqual(
      save.world.here?.exits.count, 2
    )
    let sheet = ChatGPT.sheet(save)
    XCTAssertTrue(
      sheet.contains(
        "A faint light (20 min)"
      )
    )
    XCTAssertFalse(sheet.contains("Wolf"))
    let need = try XCTUnwrap(save.world.next)
    XCTAssertTrue(
      ChatGPT.wanted(
        Site(save: save, need: need)
      )
      .contains("there: Wolf hunters.")
    )
    try checkTruth(save)
    save.calm(
      after: Pending(
        id: "t", start: 5, message: ""
      )
    )
    XCTAssertNil(save.mischief.stir)
  }

  /// The truth stays with the place made
  /// there, until what's hidden in it is.
  private func checkTruth(
    _ start: Save
  ) throws {
    var save = start
    save.world.lay(
      Place(name: "Camp"),
      behind: Door(
        origin: "Crypt",
        sign: "A faint light"
      )
    )
    let camp = save.world.place("Camp")
    XCTAssertEqual(
      camp?.truth, "Wolf hunters."
    )
    let need = try XCTUnwrap(
      camp.map(Site.Need.filling)
    )
    XCTAssertTrue(
      ChatGPT.wanted(
        Site(save: save, need: need)
      )
      .contains("there: Wolf hunters.")
    )
  }

  /// An idea is someone's own, and a hidden
  /// thing is found only by a search.
  func testIdeaAndThing() throws {
    var save = try kit.save()
    save.bend(
      by: Prank(
        act: .idea("guard"),
        notice: "The door is cursed."
      )
    )
    XCTAssertEqual(
      save.mischief.stir?.who, "Guard"
    )
    save.mischief.stir = nil
    save.bend(by: kit.hiding("antidote"))
    XCTAssertNil(save.mischief.stir)
    XCTAssertEqual(
      save.world.here?.spots[1].secrets
        .map(\.stack.item),
      ["needle", "antidote"]
    )
    XCTAssertFalse(
      ChatGPT.sheet(save)
        .contains("antidote")
    )
    // There already now: nothing changes.
    let once = save
    save.bend(by: kit.hiding("Antidote"))
    XCTAssertEqual(save, once)
  }

  /// What's known stays, and nothing hidden
  /// is given away.
  func testFlaws() throws {
    var save = try kit.save()
    save.world.lay(Place(name: "Attic"))
    save.world.places[0].spots[2]
      .searched = 1
    var gone = kit.place.fight.bram
    gone.isAway = true
    gone.haunt = "moor"
    save.others.append(gone)
    save.party = []
    let same = Exit(sign: "a damp stair")
    let told = Exit(sign: "The attic")
    for prank in [
      Prank(act: .event),
      Prank(
        act: .event, notice: "A ring glints."
      ),
      Prank(
        act: .event, notice: "The Attic!"
      ),
      Prank(act: .idea("Guard")),
      Prank(
        act: .idea("Bram"), notice: "Go"
      ),
      Prank(act: .idea("Eve"), notice: "Go"),
      Prank(act: .way(same)),
      Prank(act: .way(told)),
      kit.hiding("gold"),
      kit.hiding(" Gold "),
      kit.hiding("key", "Shelf"),
      kit.hiding("key", "Desk"),
      kit.hiding("key", of: "Moor"),
      kit.hiding("candle"),
      kit.hiding("key", notice: "A key!"),
    ] {
      XCTAssertNotNil(save.flaw(in: prank))
    }
    XCTAssertNil(save.flaw(in: kit.bell))
    // The story has told of the attic.
    save.intro = ["The attic creaks."]
    XCTAssertNil(
      save.flaw(in: Prank(act: .way(told)))
    )
  }

  /// A hidden thing's sign, which a careful
  /// look shows before it's found, doesn't
  /// name it or anything else hidden, and
  /// nor does its note name anything else:
  /// not when it's thought of, nor when it
  /// lands.
  func testSigns() throws {
    var save = try kit.save()
    save.world.lay(Place(name: "Attic"))
    let start = save
    for prank in [
      kit.antidote(
        sign: "The Antidote is here"
      ),
      kit.antidote(sign: "A needle glints"),
      kit.antidote(sign: "Attic dust"),
      kit.antidote(
        sign: "Fresh wax",
        note: "Bitter; the attic has more"
      ),
    ] {
      XCTAssertNotNil(save.flaw(in: prank))
      save.bend(by: prank)
      XCTAssertEqual(save, start)
    }
    save.bend(
      by: kit.antidote(
        sign: "Fresh wax",
        note: "This antidote burns"
      )
    )
    XCTAssertEqual(
      save.world.here?.spots[1].secrets.last?
        .sign,
      "Fresh wax"
    )
  }

  /// It rests between two times, and stirs
  /// more when it's quiet or there's
  /// trouble.
  func testOdds() throws {
    var save = try kit.save()
    XCTAssertEqual(save.odds, 2)
    var quiet = save
    quiet.log[2...4] = [
      kit.entry([.gainGold(1)]),
      kit.entry(),
      kit.entry(),
    ]
    XCTAssertNil(quiet.trouble)
    XCTAssertEqual(quiet.odds, 5)
    save.mischief.last = 3
    XCTAssertEqual(save.odds, 0)
    save.mischief.last = 2
    XCTAssertEqual(save.odds, 2)
    save.suggestions = []
    XCTAssertEqual(save.odds, 0)
  }

  /// What counts as trouble.
  func testTrouble() throws {
    let save = try kit.save()
    XCTAssertNil(save.trouble)
    var hurt = save
    hurt.layers[0].now = 0
    hurt.layers[1].now = 2
    XCTAssertEqual(hurt.trouble, .wasting)
    XCTAssertEqual(hurt.odds, 5)
    var ill = save
    ill.conditions = [
      kit.place.fight.harm.chill,
    ]
    XCTAssertEqual(ill.trouble, .wasting)
    var hungry = save
    hungry.upkeep.needs = LivesKit().save
      .needs
    XCTAssertNil(hungry.trouble)
    hungry.upkeep.needs[0].since = 9999
    XCTAssertEqual(hungry.trouble, .wasting)
    for (effects, trouble) in [
      ([.gainGold(1)], nil),
      ([.search(Found(who: "x"))], .stuck),
      (
        [
          .search(
            Found(who: "x", signs: ["y"])
          ),
        ],
        nil
      ),
      (
        [.place(.went("x", minutes: 1))], nil
      ),
      ([.heal(1)], .stuck),
    ] as [([Effect], Trouble?)] {
      var next = save
      next.log[4].effects = effects
      XCTAssertEqual(next.trouble, trouble)
    }
  }

  /// A way back whose time is nearly up is
  /// trouble too.
  func testLate() throws {
    let lives = LivesKit()
    var save = lives.mourning(lives.way)
    _ = try save.take(.seek("Bram"))
    XCTAssertNil(save.trouble)
    save.upkeep.clock += 451
    XCTAssertEqual(save.trouble, .late)
  }

  /// A save from before the Joker opens.
  func testOldSave() throws {
    let save = try kit.save()
    let data = try JSONEncoder().encode(save)
    var json = try XCTUnwrap(
      JSONSerialization.jsonObject(
        with: data
      )
        as? [String: Any]
    )
    XCTAssertNotNil(
      json.removeValue(forKey: "mischief")
    )
    let old = try JSONDecoder().decode(
      Save.self,
      from: JSONSerialization.data(
        withJSONObject: json
      )
    )
    XCTAssertEqual(old, save)
  }
}
