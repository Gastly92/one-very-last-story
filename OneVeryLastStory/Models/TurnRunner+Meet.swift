/// Why the narrator needs someone here, with
/// a sheet: to go through their things, or
/// to play with them.
struct Errand {
  let who: String
  let action: String
  /// The tool it came by, for a refusal.
  let tool: String
}

extension TurnRunner {
  /// Whom `errand` is about, on their sheet
  /// as `turn` finds them; brought in, and
  /// their sheet made, if that's still to
  /// do.
  func meet(
    _ errand: Errand,
    _ turn: inout Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Companion {
    let staged = try save.applying(
      turn.effects
    )
    let known = staged.person(errand.who)
    let start = try save.applying(
      turn.arrival
    )
    var met: [Effect] = []
    if start.person(errand.who)?.isAway
      != false {
      met = [
        .enter(
          Newcomer(
            name: known?.name ?? errand.who,
            count: known?.count ?? 1,
            note: known?.note ?? ""
          )
        ),
      ]
    }
    let here = try start.taking(
      met, for: errand.tool
    )
    let seat = try here.seated(errand.who)
    var one = here[keyPath: seat]
    if !one.isMade {
      let began = now()
      let casting = Casting(
        save: save, people: [one]
      )
      let drawn = try await draw(casting)
      guard campaign.save == save else {
        throw TurnError.stale
      }
      turn.waited.reviewing += since(began)
      turn.refused += drawn.notes
      for made in drawn.made {
        one.fill(from: made)
        met.append(.sheet(made))
      }
    }
    if !met.isEmpty {
      turn.meet(met, for: errand.action)
    }
    _ = try save.taking(
      turn.effects, for: errand.tool
    )
    return one
  }
}
