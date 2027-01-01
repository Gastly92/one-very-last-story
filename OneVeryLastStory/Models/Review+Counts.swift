extension Effect {
  /// Whether it changes what the character
  /// has or how much harm they can still
  /// take (`move` only moves things,
  /// companions' things and skills are
  /// their own, what's spent and learned,
  /// a layer gained or lost
  /// or a lasting harm begun is the
  /// narrator's alone).
  var counts: Bool {
    switch self {
    case .add, .use, .hurt, .heal,
      .relieve, .soul:
      true
    case .layer(let cover):
      !cover.reshapes
    case .move, .join, .leave, .ally,
      .teach, .detail, .limit, .afflict,
      .need, .enter, .sheet, .search,
      .place, .quest, .game:
      false
    case .power:
      restored != nil
    }
  }

  /// Whether it's a layer gained or lost.
  var reshapes: Bool {
    guard case .layer(let cover) = self
    else { return false }
    return cover.reshapes
  }

  /// Whether it's a layer gained.
  var isGain: Bool {
    guard case .layer(let cover) = self
    else { return false }
    return cover.isGain
  }

  /// Whether it's harm or mending.
  var wounds: Bool {
    switch self {
    case .hurt, .heal:
      true
    case .layer(let cover):
      !cover.reshapes
    case .add, .use, .move, .join, .leave,
      .ally, .power, .teach, .detail,
      .limit, .afflict, .relieve, .need,
      .enter, .sheet, .search, .place,
      .soul, .quest, .game:
      false
    }
  }
}

extension [Effect] {
  /// The layers these changes (the
  /// narrator's) gain or lose, split into
  /// those before their harm and mending
  /// and those after, to go round another
  /// reading's (`own`). `nil` if their
  /// order to that reading's harm can't
  /// be told: there's no harm here to
  /// place them by, one sits between two
  /// hurts, or a roll's cost does harm
  /// too (`costly`).
  func framing(
    around own: Self,
    costly: Bool
  ) -> (before: Self, after: Self)? {
    let made = indices.filter {
      self[$0].reshapes
    }
    let wounds = indices.filter {
      self[$0].wounds
    }
    let read = own.contains(where: \.wounds)
    guard !made.isEmpty, read || costly
    else {
      return (made.map { self[$0] }, [])
    }
    guard !costly,
      let first = wounds.first,
      let last = wounds.last,
      !made.contains(where: {
        $0 > first && $0 < last
      })
    else { return nil }
    let before = made.filter { $0 < first }
    let after = made.filter { $0 > last }
    return (
      before.map { self[$0] },
      after.map { self[$0] }
    )
  }
}
