/// Changes staged for one action, or the
/// cost of its roll.
struct Stage: Codable, Equatable, Sendable {
  let action: String
  let effects: [Effect]
  var isCost = false
}

extension Pending {
  /// Whether the turn can be dropped: not
  /// once a die is saved, or a blow is
  /// told.
  var canDrop: Bool {
    rolls.isEmpty && toll == nil
      && sprung.isEmpty
      && draft?.blows.isEmpty != false
  }

  /// The roll that settled `action`, if any.
  func roll(for action: String) -> Roll? {
    rolls.first { $0.action == action }
  }

  /// Whether `action`'s changes are staged.
  /// A roll's cost doesn't count: it's paid
  /// with the roll, apart from them.
  func isStaged(_ action: String) -> Bool {
    stages.contains {
      $0.action == action && !$0.isCost
    }
  }
}
