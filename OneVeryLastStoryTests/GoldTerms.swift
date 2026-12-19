@testable import OneVeryLastStory

/// Shorthand for tests written when gold
/// was kept apart: it's the item `gold`
/// now, like any other.
extension Effect {
  /// `count` gold coins gained.
  static func gainGold(
    _ count: Int
  ) -> Self {
    .add(
      item: Gear.gold.rawValue,
      count: count
    )
  }

  /// `count` gold coins spent.
  static func spendGold(
    _ count: Int
  ) -> Self {
    .use(
      item: Gear.gold.rawValue,
      count: count
    )
  }
}

extension Save {
  /// How many gold coins the character has
  /// (setting 0 takes them all).
  var gold: Int {
    get {
      items.first {
        $0.item == Gear.gold.rawValue
      }?
      .count ?? 0
    }
    set {
      items.removeAll {
        $0.item == Gear.gold.rawValue
      }
      if newValue > 0 {
        items.insert(
          Stack(.gold, count: newValue),
          at: 0
        )
      }
    }
  }
}
