/// The judge's ruling on a character with
/// nothing left in any layer (since 0.9.0).
struct Fate: Codable, Equatable, Sendable {
  /// Whether they die; otherwise they live,
  /// barely.
  let isDead: Bool
  let reason: String
  /// The harm that lasts, if they live.
  var condition: Condition?
  /// The way back the judge allows, if the
  /// Keeper named one (since 0.12.0);
  /// `nil`: the death is final.
  var way: Way?
}

/// What the judge sees of a turn that may
/// have killed the character: the story,
/// how the turn was told, the harm, and
/// the Guardian's plea.
struct Trial: Sendable {
  let save: Save
  let message: String
  let text: [String]
  let hits: [Hit]
  let plea: String
  /// The way back the Keeper named, if any.
  var way: Way?
  /// What the Joker did (since 0.15.0), and
  /// its darker way back.
  var jest = Jest()
}

/// A turn's harm once it's rolled. Kept
/// with an unfinished turn only while the
/// judge must rule on it, so its dice are
/// never rolled twice.
struct Toll: Codable, Equatable, Sendable {
  /// How the turn's review came out.
  let outcome: Mark.Outcome
  var hits: [Hit] = []
  /// What the layers lost, and what the
  /// ruling left.
  var effects: [Effect] = []
  /// Each condition's minutes since it was
  /// last rolled.
  var worn: [String: Int] = [:]
  /// The turn's end as told up to the harm.
  var draft: Ending?
  var fate: Fate?
}

extension Toll {
  /// The harm rolled, if any was.
  var struck: [Hit]? {
    hits.isEmpty ? nil : hits
  }
}

extension Pending {
  /// The blow `asked` for with `finish`, if
  /// the turn can still take one, with the
  /// narrator's view of the play: the
  /// turn's first roll's, if it rolled.
  func judged(_ asked: Blow?) -> Blow? {
    guard toll == nil, var blow = asked
    else { return nil }
    if let first = rolls.first {
      blow.play = first.play ?? 0
    }
    return blow
  }

  /// What the Guardian is asked, if the
  /// turn ends on a blow for the character
  /// or anyone with them, starts a lasting
  /// harm or had one that isn't over, or a
  /// need is critical.
  func peril(
    _ ending: Ending,
    on save: Save
  ) -> Peril? {
    let sheet = try? save.applying(effects)
    let lasting = (sheet?.conditions ?? [])
      + (sheet?.wasting ?? [])
    let others = ending.targets(
      on: sheet ?? save, allied: true
    )
    guard ending.blow != nil
      || !lasting.isEmpty
      || !others.isEmpty
    else { return nil }
    return Peril(
      message: message,
      text: ending.text,
      layers: sheet?.layers ?? [],
      items: sheet?.items ?? [],
      blow: ending.blow?.what,
      conditions: lasting,
      others: others
    )
  }

  /// What the Guardian must still answer:
  /// `peril`, unless it has, and what the
  /// character has against it is the same
  /// (a correction or the judge may change
  /// it).
  func unguarded(
    _ ending: Ending,
    on save: Save
  ) -> Peril? {
    guard let peril = peril(
      ending, on: save
    ) else { return nil }
    let answered = guarded != nil
      && sighted?.fits(peril) == true
    return answered ? nil : peril
  }

  /// The lasting harm this turn starts:
  /// staged, and not there before.
  func begun(on save: Save) -> [Condition] {
    stages.flatMap(\.effects).compactMap {
      guard case .afflict(let entry) = $0,
        save.conditions
          .slot(of: entry.name) == nil
      else { return nil }
      return entry
    }
  }

  /// The turn with its harm rolled
  /// (`toll`), if anything could hurt
  /// anyone, and whether that leaves the
  /// character with nothing in any layer:
  /// what lasted through the turn, a
  /// critical need included, wears at the
  /// innermost layers, by the Keeper's
  /// minutes, then the blows land, all at
  /// once. Harm a layer keeps off never
  /// starts, and with no usable answer from
  /// the Guardian nothing hurts the
  /// character or those with them.
  func weighing(
    _ ending: Ending,
    on save: Save,
    as outcome: Mark.Outcome,
    cast: (Int) -> Int
  ) throws -> (turn: Self, fatal: Bool) {
    var turn = self
    var toll = Toll(outcome: outcome)
    let staged = try save.applying(effects)
    if let guarded {
      toll.hits = turn.holdOff(
        guarded, on: save, staged.layers
      )
    }
    var sheet = try save.applying(
      turn.effects
    )
    let usable = guarded?.dropped == false
    let lasting = usable ? sheet.lasting(
      from: save, over: minutes
    ) : []
    for harm in lasting {
      toll.wear(
        harm,
        for: minutes,
        stop: guarded?.stop(of: harm.name),
        on: &sheet,
        cast: cast
      )
    }
    for blow in ending.blows {
      guard let defense = turn.defense(
        for: blow, on: sheet
      ) else { continue }
      toll.land(
        blow,
        against: defense,
        on: &sheet,
        cast: cast
      )
    }
    guard usable || !toll.hits.isEmpty else {
      return (turn: turn, fatal: false)
    }
    for slot in toll.hits.indices {
      toll.hits[slot].after = ending.text
        .count
    }
    turn.toll = toll
    return (
      turn: turn,
      fatal: toll.isFatal(on: sheet)
    )
  }

  /// Takes the lasting harm this turn
  /// starts out of its changes where
  /// `guarding` keeps it off, or couldn't be
  /// read, and gives a line for each that a
  /// layer stopped.
  private mutating func holdOff(
    _ guarding: Guarding,
    on save: Save,
    _ layers: [Layer]
  ) -> [Hit] {
    var hits: [Hit] = []
    for entry in begun(on: save) {
      let layer = guarding.stop(
        of: entry.name
      )
      guard guarding.dropped || layer != nil
      else { continue }
      drop(entry.name)
      if let layer {
        hits.append(
          Hit(
            what: entry.name,
            layer: layers.proper(layer),
            stopped: true
          )
        )
      }
    }
    return hits
  }

  /// Takes the lasting harm named `name`
  /// out of the staged changes, its end
  /// too.
  private mutating func drop(
    _ name: String
  ) {
    let key = name.lowercased()
    stages = stages.map { stage in
      Stage(
        action: stage.action,
        effects: stage.effects.filter {
          $0.lasting?.lowercased() != key
        },
        isCost: stage.isCost
      )
    }
  }
}

private extension Save {
  /// The harm of its critical needs.
  var wasting: [Condition] {
    needs.filter { $0.stage == .critical }
      .map(\.harm)
  }

  /// What wears at the character through a
  /// turn of `minutes` that began as `old`:
  /// the lasting harm there was that isn't
  /// over, and the needs still critical,
  /// unless they had time to see to them.
  func lasting(
    from old: Save,
    over minutes: Int
  ) -> [Condition] {
    let kept = old.conditions.compactMap {
      conditions.slot(of: $0.name)
        .map { conditions[$0] }
    }
    return kept + needs.filter {
      $0.stage == .critical
        && !$0.eases(over: minutes)
    }
    .map(\.harm)
  }
}

private extension Effect {
  /// The lasting harm it starts or ends.
  var lasting: String? {
    switch self {
    case .afflict(let condition):
      condition.name
    case .relieve(let name):
      name
    default:
      nil
    }
  }
}

private extension Toll {
  /// Whether the harm leaves the character
  /// of `sheet` with nothing, or no die fit
  /// it. Anyone else out of the fight is the
  /// narrator's to tell.
  func isFatal(on sheet: Save) -> Bool {
    let own = hits.filter { $0.who == nil }
    return own.contains(where: \.isDeadly)
      || sheet.health == 0
      && own.contains { $0.harm > 0 }
  }

  /// Rolls `condition` as often as
  /// `minutes` bring round, off the
  /// innermost layer first, unless a layer
  /// keeps it off (`stop`).
  mutating func wear(
    _ condition: Condition,
    for minutes: Int,
    stop: String?,
    on sheet: inout Save,
    cast: (Int) -> Int
  ) {
    let due = condition.due(after: minutes)
    worn[condition.name] = due.worn
    guard due.rolls > 0 else {
      return
    }
    var hit = Hit(what: condition.name)
    if let stop {
      hit.layer = sheet.layers.proper(stop)
      hit.stopped = true
    } else {
      hit.dice = (0..<due.rolls).map { _ in
        cast(condition.die)
      }
    }
    hits.append(hit)
    effects += sheet.lose(
      hit.harm,
      over: sheet.layers.indices.reversed()
    )
  }

  /// Rolls `blow` against `defense`: what's
  /// left comes off the layer that met it,
  /// then the ones under it. One no die
  /// fits takes everything.
  mutating func land(
    _ blow: Blow,
    against defense: Defense,
    on sheet: inout Save,
    cast: (Int) -> Int
  ) {
    let layers = sheet.layers(of: blow.who)
    guard !layers.isEmpty else {
      return
    }
    var slot = layers.slot(
      of: defense.layer
    ) ?? 0
    var hit = Hit(what: blow.what)
    hit.who = blow.who
    if defense.answer == .immune {
      hit.layer = layers.proper(
        defense.layer
      )
      hit.stopped = true
      hits.append(hit)
      return
    }
    guard let die = blow.die else {
      hits.append(hit)
      effects += sheet.strike(
        blow.who,
        layers.left,
        over: Array(layers.indices)
      )
      return
    }
    hit.dice = [cast(die)]
    hit.play = blow.play == 0
      ? nil : blow.play
    if case .die(let sides)
      = defense.answer {
      hit.layer = layers.proper(
        defense.layer
      )
      hit.defense = cast(sides)
    } else {
      slot = layers.indices.first {
        $0 > slot && layers[$0].now > 0
      } ?? slot
    }
    hits.append(hit)
    effects += sheet.strike(
      blow.who,
      hit.harm,
      over: Array(layers.indices[slot...])
    )
  }
}
