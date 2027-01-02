/// Taking things from a place's spots, and
/// leaving them there.
extension TurnRunner {
  /// The turn after `work`, which stages
  /// `step`: the place is made first if a
  /// thing is left in it, and filled in if
  /// it touches a spot, and a trap
  /// nobody noticed goes off. One spot at a
  /// time, and none after a trap went off on
  /// the character: each trap that goes off
  /// does its harm.
  func touching(
    _ step: Stage,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign,
    _ work: (Pending) throws -> Pending?
  ) async throws -> Pending? {
    let isDone = pending
      .isStaged(step.action)
      || pending.roll(for: step.action)
        != nil
    let staged = try save.applying(
      pending.effects
    )
    let spots = staged.owned(step.effects)
      .compactMap(\.touched)
    if !isDone, staged.isLeaving(
      step.effects
    ) {
      return try await laying(
        pending, save, in: campaign, work
      )
    }
    guard !isDone, let name = spots.first
    else {
      return try work(pending)
    }
    guard Set(spots).count == 1 else {
      throw Refused(
        note: """
          `change`: take from or open one \
          spot in each `change`
          """,
        cause: LedgerError.missing(name)
      )
    }
    try pending.spared(nil)
    return try await opening(
      name, pending, save, in: campaign, work
    )
  }

  /// The turn after `work`, which touches
  /// the spot `name`, once the place is
  /// filled in.
  private func opening(
    _ name: String,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign,
    _ work: (Pending) throws -> Pending?
  ) async throws -> Pending? {
    var turn = pending
    try await ground(
      &turn, save, in: campaign
    )
    return try Self.keeping(
      turn, over: pending, save
    ) {
      var next = turn
      let here = try save.applying(
        turn.arrival
      )
      if let spot = here.nook(name)
        .map({ here[keyPath: $0] }),
        let trap = spot.missed(at: 0) {
        next.spring(
          trap,
          on: spot.name,
          in: here.world.spot,
          by: nil
        )
      }
      return try work(next)
    }
  }

  /// The turn after `work`, which leaves a
  /// thing in a place that isn't made: it's
  /// made first.
  private func laying(
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign,
    _ work: (Pending) throws -> Pending?
  ) async throws -> Pending? {
    var turn = pending
    try await ground(
      &turn, save, in: campaign
    )
    let made = turn
    return try Self.keeping(
      made, over: pending, save
    ) {
      try work(made)
    }
  }

  /// What `work` gives; if the app refuses
  /// it once the Keeper has made the place
  /// in `turn` (it wasn't in `before`), that
  /// turn with the note, so the place stays
  /// as made. The words written with it are
  /// dropped.
  static func keeping(
    _ turn: Pending,
    over before: Pending,
    _ save: Save,
    _ work: () throws -> Pending?
  ) throws -> Pending? {
    do {
      return try work()
    } catch let refused as Refused {
      guard turn.stages != before.stages
      else { throw refused }
      var kept = turn
      kept.refused.append(refused.note)
      kept.told = save.pending?.told ?? []
      return kept
    }
  }
}
