@testable import OneVeryLastStory
import XCTest

/// Places where the story moved by itself,
/// and what may be used again.
@MainActor
final class PlaceEdgeTests: XCTestCase {
  private let kit = PlaceKit()
  private let door = Door(
    origin: "Crypt", sign: "A damp stair"
  )

  /// The crypt with the cave behind its
  /// stair, unseen.
  private func start() throws -> Save {
    try kit.save().applying([
      .place(
        .laid(PlaceKit.cave, behind: door)
      ),
    ])
  }

  /// `save` after a turn of `steps` that the
  /// Keeper's check says ended at `place`.
  private func strayed(
    _ place: String,
    from save: Save,
    _ steps: [Step] = [],
    _ built: [[Made]?] = []
  ) async throws -> Save {
    try await kit.play(
      steps,
      on: save,
      PlaceTable(
        built,
        reads: [
          .changes(
            [],
            evidence: "",
            asides: Asides(place: place)
          ),
        ]
      )
    )
  }

  /// Who's here, by name.
  private func here(
    _ save: Save
  ) -> [String] {
    save.here.map(\.name)
  }

  /// Moved by the story alone, the character
  /// still leaves people where they were,
  /// and finds them there, in places made
  /// or not. Whom the story just brought in
  /// is where it is.
  func testWhoStays() async throws {
    let first = try start()
    let old = here(first)
    XCTAssertFalse(old.isEmpty)
    let moor = try await strayed(
      "the Moor",
      from: first,
      [
        .stage(
          action: "meet",
          effects: [
            .enter(
              Newcomer(name: "Shepherd")
            ),
          ]
        ),
      ]
    )
    XCTAssertNil(moor.world.here)
    XCTAssertEqual(here(moor), ["Shepherd"])
    XCTAssertEqual(
      moor.party.count, first.party.count
    )
    let back = try await strayed(
      "Crypt", from: moor
    )
    XCTAssertEqual(here(back), old)
    let again = try await strayed(
      "the moor", from: back
    )
    XCTAssertEqual(here(again), ["Shepherd"])
    // Once it's made, whoever the Keeper had
    // there is met too.
    var cave = again
    cave.world.lead = "Cave"
    cave = try cave.applying([
      .place(.settled("Cave")),
    ])
    XCTAssertEqual(
      here(cave), ["Shepherd", "Hermit"]
    )
    XCTAssertEqual(cave.world.here?.folk, [])
  }

  /// Only those a turn brought in count as
  /// met in it.
  func testMet() {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(
        action: "a",
        effects: [
          .enter(Newcomer(name: "Shepherd")),
          .add(item: "wool", count: 1),
        ],
        isCost: true
      ),
    ]
    XCTAssertEqual(
      pending.met, ["shepherd"]
    )
  }

  /// An unseen place that's free to reuse.
  private let den = Place(
    name: "Den",
    look: "Snug.",
    spots: PlaceKit.crypt.spots
  )

  /// The crypt with the cave behind one of
  /// its exits and nothing behind two, the
  /// den, and an attic that was told of.
  private func rooms() throws -> Save {
    var save = try start()
    save.world.lay(den)
    save.world.lay(Place(name: "Attic"))
    save.world.places[0].exits += [
      Exit(sign: "A crack"),
      Exit(sign: "A chute"),
    ]
    save.journal = [
      Figure(
        name: "Ghost",
        kind: .person,
        note: "Haunts the attic."
      ),
    ]
    return save
  }

  /// Any but a free one stays as it was when
  /// the Keeper names it.
  func testWrongReuse() throws {
    let save = try rooms()
    for name in ["Attic", "Cave", "Crypt"] {
      let next = try save.applying(
        Site(
          save: save, need: .toward("Bay")
        )
        .settings(from: [
          Made(
            place: Place(name: "Bay"),
            instead: name
          ),
        ])
        .map(Effect.place)
      )
      XCTAssertEqual(
        next.world.places.map(\.name),
        save.world.places.map(\.name)
          + ["Bay"]
      )
      XCTAssertEqual(
        next.world.here?.exits,
        save.world.here?.exits
      )
    }
  }

  /// A free one is used once.
  func testReusedOnce() throws {
    let save = try rooms()
    let twice = try Site(
      save: save,
      need: .beyond(save.world.bare)
    )
    .settings(
      from: ["A crack", "A chute"].map {
        Made(
          place: Place(name: "Behind " + $0),
          sign: $0,
          instead: "Den"
        )
      }
    )
    let next = try save.applying(
      twice.map(Effect.place)
    )
    XCTAssertNil(next.world.place("Den"))
    XCTAssertEqual(
      next.world.place("Behind A crack")?
        .spots,
      den.spots
    )
    XCTAssertEqual(
      next.world.place("Behind A chute")?
        .spots,
      []
    )
  }
}
