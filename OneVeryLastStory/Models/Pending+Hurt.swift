extension Pending {
  /// Holds this turn, `told` as corrected,
  /// to its blows, which are settled: brings
  /// back whoever they hit if `told` brought
  /// them in and the correction left that
  /// out. `false` if it can't stand: the
  /// ledger refuses it, or someone hurt is
  /// gone, or on the other side, so their
  /// blow would be lost or met by the wrong
  /// one.
  mutating func keepHurt(
    of told: Self,
    on save: Save
  ) -> Bool {
    let hurt = (told.draft?.strikes ?? [])
      .compactMap(\.who)
    guard
      let before = try? save.applying(
        told.effects
      ),
      let bare = try? save.applying(effects)
    else { return false }
    let arrivals = told.effects.filter {
      guard case .enter(let newcomer) = $0,
        let key = newcomer.sheet?.key
      else { return false }
      let isHere = bare.person(key)?
        .isAway == false
      return !isHere && !leaves(key)
        && hurt.contains {
          $0.lowercased() == key
        }
    }
    if !arrivals.isEmpty {
      stages.append(
        Stage(
          action: "enter", effects: arrivals
        )
      )
    }
    guard let after = try? save.applying(
      effects
    ) else { return false }
    return hurt.allSatisfy {
      after.person($0)?.isAway == false
        && after.isAlly($0)
          == before.isAlly($0)
    }
  }

  /// Whether this turn sends away the one
  /// whose name is `key`, lowercased.
  private func leaves(
    _ key: String
  ) -> Bool {
    effects.contains {
      guard case .leave(let who) = $0
      else { return false }
      return who.lowercased() == key
    }
  }
}
