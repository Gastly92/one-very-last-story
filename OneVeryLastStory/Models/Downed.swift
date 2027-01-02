import Foundation

/// Someone a turn left with nothing in any
/// layer (since 0.19.0): out of the fight.
struct Downed: Codable, Equatable,
  Sendable {
  let who: String
  /// Whether they're dead, and the character
  /// can tell. Otherwise all that shows is
  /// that they're down.
  var isDead = false

  /// The story's line for it.
  var summary: String {
    isDead
      ? String(localized: "\(who): dead")
      : String(localized: "\(who): down")
  }

  /// The same alone, for its card.
  var verdict: String {
    isDead
      ? String(localized: "Dead")
      : String(localized: "Down")
  }
}

extension Save {
  /// Who is out of the fight now and wasn't
  /// in `old`, after a turn that ended as
  /// `ending`. One with the character is
  /// never said to be dead: the story tells
  /// that.
  func downed(
    since old: Save,
    by ending: Ending
  ) -> [Downed]? {
    let fell = (party + here).filter {
      $0.isDown
        && old.person($0.name)?.isDown
        != true
    }
    let downed = fell.map { one in
      Downed(
        who: one.name,
        isDead: !isAlly(one.name)
          && ending.kills(one.name)
      )
    }
    return downed.isEmpty ? nil : downed
  }
}

private extension Ending {
  /// Whether what it ends on for `who` would
  /// kill them in plain sight.
  func kills(_ who: String) -> Bool {
    blows.contains {
      $0.who?.lowercased()
        == who.lowercased() && $0.kills
    }
  }
}
