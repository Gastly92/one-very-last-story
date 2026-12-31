/// The seeded character's death, and what
/// may come after. Names and terms stand for
/// what an AI wrote (`LocalizationTests`
/// lets them through).
extension SeedData {
  private static let toll =
    "Bring the ferryman his toll."
  private static let cost = "Cold hands"
  private static let end =
    "Fell from the tower."

  private static let way = Way(
    how: toll,
    things: [
      Stack(item: "moonflower", count: 3),
    ],
    minutes: 3 * Upkeep.day,
    mark: cost,
    weakens: picks.name
  )

  /// The character died of the fall, with
  /// two companions and the stranger there,
  /// and a way back. The story is cut to its
  /// last words, as a snapshot draws from
  /// the top and must reach the choices.
  static func mourned(
    _ save: Save
  ) -> Save {
    var next = save
    next.intro = []
    next.log = next.log.suffix(1).map {
      Entry(
        id: $0.id,
        message: $0.message,
        rolls: [],
        text: $0.text.suffix(1),
        effects: []
      )
    }
    for slot in next.layers.indices {
      next.layers[slot].now = 0
    }
    var stranger = Companion(
      name: journal[2].name, items: []
    )
    stranger.layers = [Layer("Nerve", 5)]
    next.others = [stranger]
    next.lives.fallen = [
      Fallen(
        name: "Mara",
        how: end,
        way: way
      ),
    ]
    return next
  }

  /// Bram looks for the way back.
  static func sought(
    _ save: Save
  ) -> Save {
    var next = save
    _ = try? next.take(
      .seek(party[0].name)
    )
    return next
  }
}
