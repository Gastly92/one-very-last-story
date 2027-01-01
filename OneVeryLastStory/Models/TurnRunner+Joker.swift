/// What the Joker is asked between turns:
/// the story as saved, never what the player
/// is doing now.
struct Antic: Sendable {
  let save: Save
  /// What the Guardian asks for, if the
  /// player is in trouble.
  var plea: String?
}

/// What the Guardian is asked when the
/// player is in trouble between turns.
struct Plight: Sendable {
  let save: Save
  let trouble: Trouble
}

/// What came of asking the Joker, and where
/// the story was then.
struct Trick: Equatable, Sendable {
  let spot: String?
  let hero: String?
  var prank: Prank?

  init(_ prank: Prank?, on save: Save) {
    self.prank = prank
    spot = save.world.whereabouts
    hero = save.lives.name
  }

  /// Whether the character is who and where
  /// they were.
  func fits(_ save: Save) -> Bool {
    spot == save.world.whereabouts
      && hero == save.lives.name
  }
}

extension TurnRunner {
  /// Has the Joker stir, if a hidden roll
  /// says so, while the player reads. If a
  /// turn began meanwhile, what it did is
  /// given back, for when that's over.
  func trick(
    _ campaign: Campaign
  ) async -> Trick? {
    guard !campaign.isGone,
      let save = campaign.save,
      save.pending == nil,
      save.odds > 0, prank() <= save.odds
    else { return nil }
    let found = Trick(
      await stirred(save), on: save
    )
    guard campaign.isGone
      || campaign.save?.pending == nil
    else { return found }
    land(found, in: campaign)
    return nil
  }

  /// Puts `found` in the story, if it still
  /// fits, and notes that the Joker was
  /// asked.
  func land(
    _ found: Trick,
    in campaign: Campaign
  ) {
    guard !campaign.isGone,
      let save = campaign.save,
      save.pending == nil, !save.isOver
    else { return }
    var next = save
    next.mischief.last = save.revision
    if found.fits(save),
      let prank = found.prank {
      next.bend(by: prank)
    }
    try? keep(next, in: campaign)
  }

  /// What the Joker does, after hearing the
  /// Guardian if there's trouble; `nil` for
  /// nothing, as with no usable answer.
  private func stirred(
    _ save: Save
  ) async -> Prank? {
    var antic = Antic(save: save)
    if let trouble = save.trouble {
      let plight = Plight(
        save: save, trouble: trouble
      )
      guard let plea = try? await reviewer
        .pleading(plight)
      else { return nil }
      antic.plea = plea
    }
    for _ in 0..<Self.readings {
      do {
        let prank = try await reviewer
          .stirring(antic)
        guard let prank else {
          return nil
        }
        if save.flaw(in: prank) == nil {
          return prank
        }
      } catch is Refused {
        continue
      } catch {
        return nil
      }
    }
    return nil
  }

  /// What the Joker does before the judge
  /// rules in `trial`. With no usable answer
  /// it does nothing.
  func jested(
    _ trial: Trial
  ) async -> Jest {
    guard var jest = try? await reviewer
      .jesting(trial)
    else { return Jest() }
    let save = trial.save
    if save.givesAway(jest.gust) {
      jest.gust = ""
    }
    jest.way = jest.way.flatMap {
      trial.way?.darkened(by: $0)
    }
    if let way = jest.way,
      save.givesAway(way.how + way.mark) {
      jest.way = nil
    }
    return jest
  }
}
