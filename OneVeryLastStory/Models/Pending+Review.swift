/// What a turn tells its reviewer, and what
/// it keeps of the answer.
extension Pending {
  /// What the narrator reads as evidence
  /// against someone brought back too late.
  static let late = """
    By the time this turn took, the way \
    back closed before it was done: they \
    aren't back. Tell it so, without \
    `revive`.
    """

  /// Notes the Keeper's minutes, its
  /// defenses for those hurt, the way back
  /// it names, and where they are.
  mutating func hear(
    _ time: Int,
    _ asides: Asides
  ) {
    // No way is shorter than it is.
    minutes = max(time, travelled)
      .held(to: Upkeep.spans)
    wards = asides.wards
    way = asides.way?.kept
    strayed = asides.place?.filled(
      Companion.nameLength
    )
  }

  /// The two readings of the turn, as
  /// `asked` and `read`: the
  /// review's never has someone brought
  /// back too late.
  func dispute(
    _ asked: ReviewRequest,
    read: [Effect],
    _ evidence: String,
    on save: Save
  ) -> Dispute {
    let isLost = isLate(on: save)
    return Dispute(
      turn: asked,
      told: effects,
      read: read.filter {
        !save.isBrief($0)
          && !(isLost && $0.isReturn)
      },
      evidence: isLost
        ? Self.late : evidence
    )
  }

  /// Whether the turn brings someone back
  /// after the time for it, by the Keeper's
  /// minutes.
  func isLate(on save: Save) -> Bool {
    effects.contains(where: \.isReturn)
      && save.isLate(after: minutes)
  }

  /// The turn without a return that came too
  /// late: no telling of it counts.
  func punctual(on save: Save) -> Self {
    guard isLate(on: save) else {
      return self
    }
    var turn = self
    turn.stages = stages.map { stage in
      Stage(
        action: stage.action,
        effects: stage.effects.filter {
          !$0.isReturn
        },
        isCost: stage.isCost
      )
    }
    return turn
  }

  /// What the reviewer gets of the turn
  /// drafted as `draft`: no proposals,
  /// receipts or roll costs.
  func asking(
    _ draft: Ending,
    _ save: Save
  ) -> ReviewRequest {
    let sheet = (
      try? save.applying(effects)
    ) ?? save
    // Who's there and what's on them, before
    // anything was done about it.
    let met = (
      try? save.applying(
        effects.filter {
          $0.isMeeting || $0.isGoing
        }
      )
    ) ?? save
    return ReviewRequest(
      message: message,
      layers: save.layers,
      items: save.items,
      rolls: rolls,
      text: draft.text,
      answers: answers,
      party: met.party,
      conditions: save.conditions,
      blow: draft.blow?.what,
      upkeep: save.upkeep,
      pools: save.pools,
      untimed: save.untimed,
      foes: draft.targets(
        on: sheet, allied: false
      ),
      lives: save.lives,
      isGrave: draft.isGrave(on: sheet),
      others: met.here,
      place: met.world.here?.name,
      spots: met.world.here?.spots ?? []
    )
  }
}

extension Effect {
  /// Whether it brings someone back.
  var isReturn: Bool {
    if case .soul(.back) = self {
      return true
    }
    return false
  }
}

private extension Ending {
  /// Whether it could kill the character of
  /// `sheet`: its blow, at its worst, could
  /// take what's left, or something wears at
  /// them. With a way back open already,
  /// another isn't asked for.
  func isGrave(on sheet: Save) -> Bool {
    guard sheet.quest == nil else {
      return false
    }
    let wearing = !sheet.conditions.isEmpty
      || sheet.needs.contains {
        $0.stage == .critical
      }
    guard let blow else {
      return wearing
    }
    let worst = blow.die.map {
      $0 - min(blow.play, 0)
    } ?? .max
    return wearing || worst >= sheet.health
  }
}
