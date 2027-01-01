/// The seeded character's skills and
/// pools, and who travels with them. Their
/// names, layers and notes stand for what
/// an AI wrote (`LocalizationTests` lets
/// them through).
extension SeedData {
  static let party = [
    bram,
    ally(
      Companion(name: "Soot", items: []),
      [Layer("Feathers", 2)]
    ),
  ]

  private static let bram = ally(
    Companion(
      name: "Bram",
      items: [Stack(.charm, count: 1)],
      traits: [
        trait(
          "Nimble",
          .skill,
          "Light on their feet.",
          bonus: 4
        ),
        trait(
          "Heavy sleeper",
          .passive,
          "",
          bonus: -2
        ),
      ]
    ),
    [Layer("Oilskin", 3), Layer("Nerve", 5)]
  )

  private static func ally(
    _ one: Companion,
    _ layers: [Layer]
  ) -> Companion {
    var made = one
    made.layers = layers
    return made
  }

  static let pools = [
    Pool(
      name: "Mana",
      now: 4,
      full: 6,
      refill: Refill(
        how: "with sleep", need: "Sleep"
      )
    ),
    Pool(name: "Stamina", now: 5, full: 5),
  ]

  /// Hungry enough to tell, and rested.
  /// Their names and words stand for what
  /// an AI wrote.
  static let needs = [
    Need(
      name: "Hunger",
      lasts: 480,
      words: [
        "Well fed", "Peckish", "Starving",
      ],
      weighs: ["Stamina", "Lockpicking"],
      since: 600
    ),
    Need(
      name: "Sleep",
      lasts: 960,
      words: ["Rested", "Weary", "Spent"],
      weighs: []
    ),
  ]

  /// What the first turn's roll leaned on.
  static let picks = trait(
    "Lockpicking",
    .skill,
    "Steady hands with a pick.",
    bonus: 2
  )

  static let traits = [
    trait(
      "Spark",
      .ability,
      "Lights a small flame.",
      mana: 2
    ),
    picks,
    trait(
      "Night eyes",
      .passive,
      "You see well in the dark."
    ),
  ]

  /// Harm that lasts. Its name and its end
  /// stand for what an AI wrote.
  static let chill = Condition(
    name: "Chill",
    die: Dice.sizes[0],
    every: Condition.slow,
    ends: "a fire and dry clothes"
  )

  /// The harm of a fall, met by the
  /// character's grit.
  static let fall = Hit(
    what: String(
      localized: "the top step"
    ),
    dice: [4],
    layer: Save.start().layers[0].name,
    defense: 1,
    after: 2
  )

  /// The harm of the same fall to Bram, met
  /// by their nerve.
  static let tumble = Hit(
    what: fall.what,
    dice: [3],
    layer: party[0].layers[1].name,
    defense: 1,
    after: fall.after,
    who: party[0].name
  )

  /// Bram's roll beside the character's,
  /// as they draw the dagger.
  static let beside = Roll(
    action: "dagger",
    label: Sample.labels(1)[1],
    target: 12,
    result: 5,
    who: party[0].name,
    strength: party[0].traits[0].name,
    bonus: party[0].traits[0].bonus
  )

  /// Bram going through the stranger's
  /// pockets, with what turned up.
  static let frisk = Roll(
    action: "rob",
    label: Sample.robbing,
    target: 10,
    result: 9,
    who: party[0].name,
    strength: party[0].traits[0].name,
    bonus: party[0].traits[0].bonus,
    search: Sweep(
      who: journal[2].name,
      found: [Sample.button.stack],
      isOpen: false
    )
  )

  /// Straws drawn with Bram and the stranger
  /// for a coin.
  static let straws = Roll(
    action: "straws",
    label: Sample.straws.game?.game ?? "",
    target: 0,
    result: 17,
    game: Draw(
      others: [
        Draw.Lot(
          who: party[0].name, number: 4
        ),
        Draw.Lot(
          who: journal[2].name, number: 11
        ),
      ],
      goods: [Stack(.gold, count: 2)]
    )
  )

  private static func trait(
    _ name: String,
    _ kind: Trait.Kind,
    _ note: String,
    mana: Int? = nil,
    bonus: Int? = nil
  ) -> Trait {
    Trait(
      name: name,
      kind: kind,
      note: note,
      pool: mana.map { _ in "Mana" },
      cost: mana,
      bonus: bonus
    )
  }
}
