/// Quests the Keeper made between turns, and
/// where the story was then.
struct Yarn: Equatable, Sendable {
  let hero: String?
  let revision: Int
  let quests: [Quest]
}

extension TurnRunner {
  /// Has the Keeper make quests, if it's
  /// time for more, while the player reads.
  /// If a turn began meanwhile, they're
  /// given back, for when that's over. With
  /// no answer, it's asked after the next
  /// turn.
  func weave(
    _ campaign: Campaign
  ) async -> Yarn? {
    guard !campaign.isGone,
      let save = campaign.save,
      save.pending == nil, !save.isOver,
      save.plot.isDue(at: save.revision),
      let quests = try? await spun(save)
    else { return nil }
    let made = Yarn(
      hero: save.lives.name,
      revision: save.revision,
      quests: quests
    )
    guard campaign.isGone
      || campaign.save?.pending == nil
    else { return made }
    land(made, in: campaign)
    return nil
  }

  /// What the Keeper makes for `save`, asked
  /// again while none of it can be used
  /// (`readings`); none after that.
  private func spun(
    _ save: Save
  ) async throws -> [Quest] {
    for _ in 0..<Self.readings {
      do {
        let fit = try await reviewer
          .plotting(save)
          .compactMap(save.fitted)
        if !fit.isEmpty {
          return fit
        }
      } catch is Refused {
        continue
      }
    }
    return []
  }

  /// Puts `made` in the story, if it's still
  /// the same one's.
  func land(
    _ made: Yarn,
    in campaign: Campaign
  ) {
    guard !campaign.isGone,
      let save = campaign.save,
      save.pending == nil, !save.isOver,
      made.hero == save.lives.name
    else { return }
    var next = save
    next.plot.last = made.revision
    next.plot.add(
      made.quests.compactMap(save.fitted)
    )
    try? keep(next, in: campaign)
  }
}
