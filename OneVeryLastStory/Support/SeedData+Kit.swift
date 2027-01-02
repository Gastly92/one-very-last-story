/// What the seeded character has, and left
/// behind.
extension SeedData {
  /// What's known of the seeded
  /// character's things, and how much
  /// they can carry. The satchel's name
  /// and the note stand for what an AI
  /// wrote.
  static let kit: [Effect] = [
    .afflict(chill),
    .limit(30),
    .add(item: "satchel", count: 1),
    .detail(
      item: "satchel",
      Detail(weight: 1, holds: 10)
    ),
    .detail(
      item: Gear.lantern.rawValue,
      noted("Burns for six hours.", 2)
    ),
    .detail(
      item: Gear.gold.rawValue,
      Detail(weight: 0.01)
    ),
  ]

  /// A lockpick left in the chest.
  static func stocked(
    _ save: Save
  ) -> Save {
    let chest = journal[0].name
    let pick = Gear.lockpicks.rawValue
    let moves: [Effect] = [
      .place(.spotted(Nook(name: chest))),
      .use(item: pick, count: 1),
      .ally(
        chest, .add(item: pick, count: 1)
      ),
    ]
    guard var next = try? save
      .applying(moves)
    else { return save }
    next.stow(moves, from: save)
    return next
  }

  private static func noted(
    _ note: String,
    _ weight: Double
  ) -> Detail {
    Detail(note: note, weight: weight)
  }
}
