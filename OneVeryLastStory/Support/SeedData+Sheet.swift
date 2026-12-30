/// The seeded character's skills and
/// pools, and who travels with them. Their
/// names and notes stand for what an AI
/// wrote (`LocalizationTests` lets them
/// through).
extension SeedData {
  static let party = [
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
    Companion(name: "Soot", items: []),
  ]

  static let pools = [
    Pool(name: "Mana", now: 4, full: 6),
    Pool(name: "Stamina", now: 5, full: 5),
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
