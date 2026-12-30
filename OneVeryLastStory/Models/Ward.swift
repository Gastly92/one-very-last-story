/// How someone other than the character
/// meets the blow coming at them (since
/// 0.11.0): the Guardian's answer for those
/// with the character, the Keeper's for
/// anyone else.
struct Ward: Codable, Equatable, Sendable {
  let who: String
  var defense: Defense
}

/// Someone other than the character whom a
/// turn ends on a blow for, as whoever
/// answers for them sees it: never the size
/// of its die.
struct Target: Codable, Equatable,
  Sendable {
  let who: String
  let what: String
  let layers: [Layer]
  let items: [Stack]
  /// Whether it's meant to end them
  /// outright.
  let isFinal: Bool

  /// Met plainly, by the outermost layer
  /// still holding, with the smallest die.
  var plain: Ward {
    Ward(
      who: who, defense: layers.plain
    )
  }
}

extension [Layer] {
  /// Why the layer named `name` can't meet
  /// anything: there's none, or it's broken
  /// while another still holds.
  func flaw(_ name: String) -> String? {
    guard let slot = slot(of: name) else {
      return "there's no layer \(name)"
    }
    let broken = self[slot].now == 0
      && left > 0
    return broken
      ? "\(name) is broken" : nil
  }

  /// The plain defense.
  var plain: Defense {
    let layer = first { $0.now > 0 }
    return Defense(
      layer: layer?.name ?? "",
      answer: .die(Dice.sizes[0])
    )
  }
}

extension [Ward] {
  /// The one for `who`, in any case.
  func of(_ who: String) -> Defense? {
    let key = who.lowercased()
    return first {
      $0.who.lowercased() == key
    }?.defense
  }
}

extension [Target] {
  /// Why `wards` don't answer for all of
  /// these, if they don't.
  func problem(
    with wards: [Ward]
  ) -> String? {
    lazy.compactMap { target in
      guard let met = wards.of(target.who)
      else {
        return """
          no defense for \(target.who)
          """
      }
      return target.layers.flaw(met.layer)
        .map { "\(target.who): \($0)" }
    }
    .first
  }
}

extension Ending {
  /// Those its strikes are for, with what
  /// they have on `sheet`: the ones with the
  /// character (`allied`), or the others.
  func targets(
    on sheet: Save,
    allied: Bool
  ) -> [Target] {
    (strikes ?? []).compactMap { blow in
      guard let who = blow.who,
        sheet.isAlly(who) == allied,
        let person = sheet.person(who)
      else { return nil }
      return Target(
        who: who,
        what: blow.what,
        layers: person.layers,
        items: person.items,
        isFinal: blow.die == nil
      )
    }
  }
}

extension Pending {
  /// `strikes` as the turn can take them,
  /// with the turn so far (`staged`): one
  /// for each person, by the name on their
  /// sheet, none for someone already out of
  /// the fight. Someone not here yet comes
  /// in with it. The narrator's view of the
  /// play is the turn's first roll's, if it
  /// rolled, and counts against a foe.
  func aiming(
    _ strikes: [Blow],
    on staged: Save
  ) -> (turn: Self, strikes: [Blow]) {
    var turn = self
    var sheet = staged
    var aimed: [Blow] = []
    for asked in strikes {
      guard toll == nil, let who = asked.who
      else { continue }
      if sheet.person(who)?.isAway != false {
        let arrival = Effect.enter(
          Newcomer(name: who)
        )
        guard let next = try? sheet
          .applying([arrival])
        else { continue }
        sheet = next
        turn.stages.append(
          Stage(
            action: "enter",
            effects: [arrival]
          )
        )
      }
      guard let person = sheet.person(who),
        !person.isDown,
        !aimed.contains(where: {
          $0.who == person.name
        })
      else { continue }
      var blow = asked
      blow.who = person.name
      let view = rolls.first.map {
        $0.play ?? 0
      } ?? asked.play
      blow.play = sheet.isAlly(person.name)
        ? view : -view
      aimed.append(blow)
    }
    return (turn: turn, strikes: aimed)
  }

  /// How `blow` is met: as the Guardian
  /// said for the character and those with
  /// them, if it could be read (`nil` drops
  /// it); as the Keeper said for anyone
  /// else, or plainly if that can't be
  /// used.
  func defense(
    for blow: Blow,
    on sheet: Save
  ) -> Defense? {
    guard let who = blow.who else {
      return guarded?.defense
    }
    if sheet.isAlly(who) {
      return guarded?.others?.of(who)
    }
    let layers = sheet.layers(of: who)
    let met = wards.of(who)
    let flaw = met.flatMap {
      layers.flaw($0.layer)
    }
    return flaw == nil
      ? met ?? layers.plain : layers.plain
  }
}
