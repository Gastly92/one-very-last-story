@testable import OneVeryLastStory
import XCTest

/// Every place of a story: what's kept, what
/// fills in and what's used again.
@MainActor
final class WorldTests: XCTestCase {
  private let kit = PlaceKit()
  private let door = Door(
    origin: "Crypt", sign: "A damp stair"
  )

  /// A save keeps its places, and one from
  /// before them reads with none.
  func testCoding() throws {
    var save = try kit.save()
    save.party[0].haunt = "crypt"
    let data = try JSONEncoder().encode(save)
    let read = try JSONDecoder().decode(
      Save.self, from: data
    )
    XCTAssertEqual(read, save)
    var json = try XCTUnwrap(
      JSONSerialization.jsonObject(
        with: data
      ) as? [String: Any]
    )
    json["world"] = nil
    let old = try JSONDecoder().decode(
      Save.self,
      from: try JSONSerialization.data(
        withJSONObject: json
      )
    )
    XCTAssertEqual(old.world, World())
  }

  /// The oldest are let go of past the most
  /// kept, the unseen apart from those the
  /// character was in, and never the place
  /// at hand. An exit to one that's gone has
  /// nothing behind it.
  func testLimits() throws {
    var world = try kit.save().world
    world.lay(PlaceKit.cave, behind: door)
    XCTAssertTrue(world.bare.isEmpty)
    for number in 0..<World.unseen {
      world.lay(
        Place(name: "Room \(number)")
      )
    }
    XCTAssertEqual(
      world.places.count, World.unseen + 1
    )
    XCTAssertNil(world.place("Cave"))
    XCTAssertEqual(world.bare.count, 1)
    for number in 0...World.known {
      var hall = Place(
        name: "Hall \(number)"
      )
      hall.isSeen = true
      world.lay(hall)
    }
    XCTAssertNotNil(world.here)
    XCTAssertNil(world.place("Hall 0"))
    XCTAssertNotNil(world.place("Hall 1"))
  }

  /// What was found, or not, in a spot stays
  /// so when the rest comes in; so does the
  /// look. New spots come only where none
  /// were told of.
  func testFill() throws {
    var place = PlaceKit.bare
    place.spots[1].searched = 1
    place.spots[2].items = [
      Stack(item: "Ring", count: 1),
    ]
    var world = try kit.save(in: place).world
    var made = PlaceKit.crypt
    made.look = "Warm."
    made.spots.append(PlaceKit.spot("Urn"))
    world.lay(made)
    let here = try XCTUnwrap(world.here)
    XCTAssertEqual(
      here.look, "Low and cold."
    )
    XCTAssertEqual(
      here.spots.map(\.secrets.count),
      [1, 0, 0]
    )
    // It comes in once.
    world.lay(PlaceKit.crypt)
    XCTAssertEqual(world.here, here)
    place.spots = []
    world = try kit.save(in: place).world
    world.lay(made)
    XCTAssertEqual(
      world.here?.spots.count, 4
    )
  }

  /// A place the player left behind without
  /// seeing it.
  private let den = Place(
    name: "Den",
    look: "Snug.",
    spots: PlaceKit.crypt.spots,
    exits: [Exit(sign: "A crack")]
  )

  /// What's asked for behind the stair, with
  /// the den and an attic that was told of.
  private func site() throws -> Site {
    var save = try kit.save()
    save.world.lay(
      PlaceKit.cave, behind: door
    )
    save.world.lay(den)
    save.world.lay(Place(name: "Attic"))
    save.journal = [
      Figure(
        name: "Ghost",
        kind: .person,
        note: "Haunts the attic."
      ),
    ]
    return Site(
      save: save,
      need: .beyond(PlaceKit.crypt.exits)
    )
  }

  /// A place left behind unseen and untold
  /// is used again, with what's in it, under
  /// a name that suits where it is now.
  func testBackrooms() throws {
    let site = try site()
    XCTAssertEqual(
      site.spare.map(\.name), ["Den"]
    )
    let made = try site.settings(
      from: [
        Made(
          place: Place(name: "Cellar"),
          sign: "A damp stair",
          instead: "den"
        ),
      ]
    )
    let next = try site.save.applying(
      made.map(Effect.place)
    )
    let cellar = try XCTUnwrap(
      next.world.place("Cellar")
    )
    XCTAssertEqual(cellar.spots, den.spots)
    XCTAssertEqual(cellar.exits, den.exits)
    XCTAssertNil(next.world.place("Den"))
    XCTAssertEqual(
      next.world.here?.exits[0].goal,
      "Cellar"
    )
  }

  /// Changed, it has what it was given.
  func testChanged() throws {
    let site = try site()
    var own = PlaceKit.cave
    own.exits = [Exit(sign: "A gate")]
    let kept = try site.settings(
      from: [
        Made(
          place: own,
          sign: "A damp stair",
          instead: "Den"
        ),
      ]
    )
    XCTAssertEqual(
      kept,
      [
        .laid(
          own, behind: door, instead: "Den"
        ),
      ]
    )
    XCTAssertTrue(
      Site(save: site.save, need: .here)
        .spare.isEmpty
    )
  }
}
