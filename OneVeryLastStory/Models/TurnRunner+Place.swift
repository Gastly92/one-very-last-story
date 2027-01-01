/// The Keeper's places: made while a turn
/// waits for one, or behind it.
extension TurnRunner {
  /// Has the Keeper make what `need` asks
  /// for, again while its answer can't be
  /// used (`readings`); after that `plain`
  /// says what to go on with. Fails if no
  /// answer came.
  private func build(
    _ site: Site
  ) async throws -> (
    made: [Setting]?, notes: [String]
  ) {
    var notes: [String] = []
    while notes.count < Self.readings {
      do {
        let made = try site.settings(
          from: await reviewer.building(site)
        )
        return (made: made, notes: notes)
      } catch let refused as Refused {
        notes.append(refused.note)
      }
    }
    return (made: nil, notes: notes)
  }

  /// What `need` asks for, in `turn`, which
  /// waits for it: its notes and its wait go
  /// in the turn. The Keeper gets the story
  /// as saved, from where they are now.
  func lay(
    _ need: Site.Need,
    _ turn: inout Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> [Setting] {
    let began = now()
    var known = save
    known.world = try save.applying(
      turn.effects
    )
    .world
    let site = Site(save: known, need: need)
    let built = try await build(site)
    guard campaign.save == save else {
      throw TurnError.stale
    }
    turn.waited.reviewing += since(began)
    turn.refused += built.notes
    return built.made ?? site.plain
  }

  /// The turn after the character went where
  /// `trip` says, or `nil` if they did
  /// already. If there's nothing made there
  /// yet, the Keeper lays it out first.
  func going(
    _ trip: Trip,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    guard !pending.stages.contains(where: {
      $0.action == trip.action
        && $0.effects.contains(
          where: \.isGoing
        )
    }) else { return nil }
    var turn = pending
    let world = try save.applying(
      turn.effects
    )
    .world
    let exit = world.exit(trip.goal)
    var goal = exit?.goal ?? trip.goal
    guard world.spot != goal.folded else {
      throw Refused(
        note: """
          `travel`: they're in \(goal) \
          already
          """,
        cause: LedgerError.missing(goal)
      )
    }
    var steps: [Setting] = []
    let isOpen = exit?.goal != nil
      || world.knows(goal)
      || save.plot.tells(of: goal)
    if !isOpen || world.place(goal) == nil {
      steps = try await lay(
        exit.map { .beyond([$0]) }
          ?? .toward(goal),
        &turn,
        save,
        in: campaign
      )
      goal = steps.last?.receipt ?? goal
    }
    let foot = exit?.minutes
      ?? save.at(world)
      .distance(to: trip.goal)
      ?? steps.last?.away ?? 0
    steps.append(trip.step(to: goal, foot))
    turn.stages.append(
      Stage(
        action: trip.action,
        effects: steps.map(Effect.place),
        isCost: true
      )
    )
    return turn
  }
}

/// Places the Keeper made between turns, and
/// what they were asked for.
struct Survey: Equatable, Sendable {
  let need: Site.Need
  /// Where the story said they were.
  let lead: String?
  let made: [Setting]
}

extension TurnRunner {
  /// Has the Keeper make what the story may
  /// need next, one thing after another,
  /// while the player reads: the place at
  /// hand, what's hidden in it, and what
  /// lies behind its exits. If a turn began
  /// meanwhile, the last one is given back,
  /// for when it's over. If no answer came,
  /// a turn that needs one asks again.
  func survey(
    _ campaign: Campaign,
    left: Int = Self.surveys
  ) async -> Survey? {
    guard left > 0, !campaign.isGone,
      let save = campaign.save,
      save.pending == nil, !save.isOver,
      let need = save.world.next,
      let made = try? await build(
        Site(save: save, need: need)
      )
      .made
    else { return nil }
    let found = Survey(
      need: need,
      lead: save.world.lead,
      made: made
    )
    guard campaign.isGone
      || campaign.save?.pending == nil
    else { return found }
    land(found, in: campaign)
    return await survey(
      campaign, left: left - 1
    )
  }

  /// The most requests between two turns.
  static let surveys = 3

  /// Puts what still fits of `found` in the
  /// story: nothing the character has seen
  /// or been told of since changes.
  func land(
    _ found: Survey,
    in campaign: Campaign
  ) {
    guard !campaign.isGone,
      let save = campaign.save,
      save.pending == nil,
      let next = try? save.applying(
        found.fitting(save)
          .map(Effect.place)
      ),
      next != save
    else { return }
    try? keep(next, in: campaign)
  }
}

extension Survey {
  /// What of it `save` can still take.
  func fitting(_ save: Save) -> [Setting] {
    let world = save.world
    switch need {
    case .here:
      return world.here == nil
        && world.lead == lead ? made : []
    case .filling(let old):
      let isOpen = world.place(old.name)?
        .isFilled == false
      return isOpen ? made : []
    case .beyond, .toward:
      let free = world
        .backrooms(after: save.words)
        .map(\.key)
      return made.filter {
        $0.fits(world, free: free)
      }
    }
  }
}

private extension Setting {
  /// Whether what lies behind its door is
  /// still open, and the place it reuses
  /// still one of the `free` ones.
  func fits(
    _ world: World,
    free: [String]
  ) -> Bool {
    guard
      case let .laid(_, door, old) = self,
      let door,
      let origin = world.place(door.origin)
    else { return false }
    let isBare = origin.exits.contains {
      $0.sign.folded == door.sign.folded
        && $0.goal == nil
    }
    let isFree = old.map {
      free.contains($0.folded)
    }
    return isBare && isFree != false
  }
}

extension World {
  /// What the Keeper still has to do for the
  /// place at hand.
  var lacking: Site.Need? {
    guard let here else {
      return .here
    }
    return here.isFilled
      ? nil : .filling(here)
  }

  /// What's still to be made around the
  /// character, soonest needed first.
  var next: Site.Need? {
    lacking ?? (
      bare.isEmpty ? nil : .beyond(bare)
    )
  }
}
