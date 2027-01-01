/// Where the character is at some point of a
/// turn, and when.
struct Vantage: Equatable, Sendable {
  let spot: String?
  let clock: Int
}

extension Quest {
  /// How long before its time signs show, in
  /// minutes.
  static let warning = 120

  /// What it gives the narrator at `view`,
  /// if anything.
  func cue(at view: Vantage) -> Tip.Kind? {
    guard isLive else {
      return isNews ? .news : nil
    }
    if let span, isHere(view), !isMet {
      if isIn(view), !scene.isEmpty {
        return .scene
      }
      let left = span.from - view.clock
      if left > 0, left <= Self.warning,
        !sign.isEmpty {
        return .sign
      }
    }
    let isNear = haunt == nil
      || haunt?.folded == view.spot
    return stage == .open && !isHeard
      && !hook.isEmpty && isNear
      ? .hook : nil
  }

  /// Whether being at `view` is being there
  /// in time: while it happens, or before
  /// its time is up if nothing does.
  func isIn(_ view: Vantage) -> Bool {
    guard isHere(view), let span else {
      return false
    }
    return view.clock < span.until && (
      span.from <= view.clock
        || scene.isEmpty
    )
  }

  func isHere(_ view: Vantage) -> Bool {
    site.map {
      $0.place.folded == view.spot
    } ?? false
  }
}

/// What a quest gives the narrator to tell.
struct Tip: Equatable, Sendable {
  enum Kind: Equatable, Sendable {
    /// It could come to the character's
    /// ears.
    case hook
    /// Something is off where it will
    /// happen.
    case sign
    /// It happens, here and now.
    case scene
    /// It ended by itself: what came of it.
    case news
  }

  let quest: Quest
  let cue: Kind
}

extension Plot {
  /// What the narrator is given at `view`:
  /// one hook at a time, and none while
  /// something happens.
  func tips(at view: Vantage) -> [Tip] {
    let all = quests.compactMap { quest in
      quest.cue(at: view).map {
        Tip(quest: quest, cue: $0)
      }
    }
    let isOn = all.contains {
      $0.cue == .scene
    }
    let hook = all.first { $0.cue == .hook }
    return all.filter {
      $0.cue != .hook
        || !isOn && $0 == hook
    }
  }

  /// Notes what the narrator was given to
  /// tell, `tips`, as what the character
  /// knows, and what they were in time for.
  mutating func tell(
    _ tips: [Tip],
    at views: [Vantage]
  ) {
    for tip in tips {
      guard let slot = slot(
        of: tip.quest.name
      )
      else { continue }
      switch tip.cue {
      case .hook:
        quests[slot].isHeard = true
        quests[slot].note(tip.quest.hook)
      case .scene:
        quests[slot].note(tip.quest.scene)
      case .news:
        quests[slot].isNews = false
      case .sign:
        break
      }
    }
    for slot in quests.indices
    where views.contains(
      where: quests[slot].isIn
    ) {
      quests[slot].isMet = true
    }
  }

  /// Lets the clock pass what has a time, up
  /// to `view`, where the character has been
  /// since `arrival`. What began meanwhile
  /// finds them there, however long the turn
  /// was; coming too late doesn't count. One
  /// they're on doesn't end around them if
  /// they came in time. Anything else does,
  /// and is news.
  mutating func pass(
    to view: Vantage,
    since arrival: Int
  ) {
    for slot in quests.indices {
      let quest = quests[slot]
      guard quest.isLive,
        let span = quest.span,
        view.clock >= span.until
      else { continue }
      let isHere = quest.isHere(view)
      if isHere, !quest.isMet,
        arrival < span.until {
        quests[slot].span?.from = view.clock
        quests[slot].span?.until
          += view.clock - span.from
      } else if !isHere || !quest.isMet
        || quest.stage != .active {
        quests[slot].stage = .over
        quests[slot].isNews = true
      }
    }
  }
}

extension Pending {
  /// How long the ways it went took.
  var travelled: Int {
    trips.map(\.minutes).reduce(0, +)
  }

  /// The places the character went, each
  /// with how long the way there took.
  private var trips:
    [(place: String, minutes: Int)] {
    effects.compactMap {
      guard case let .place(
        .went(name, minutes, _)
      ) = $0 else { return nil }
      return (place: name, minutes: minutes)
    }
  }

  /// What the narrator is given to tell in
  /// the turn so far, begun in `save`.
  func cues(from save: Save) -> [Tip] {
    var all: [Tip] = []
    for view in views(from: save) {
      all += save.plot.tips(at: view)
        .filter { !all.contains($0) }
    }
    return all
  }

  /// Where the turn began in `save`, and
  /// each place it went, when it got there.
  func views(from save: Save) -> [Vantage] {
    var clock = save.upkeep.clock
    let start = Vantage(
      spot: save.world.whereabouts,
      clock: clock
    )
    return [start] + trips.map {
      clock += $0.minutes
      return Vantage(
        spot: $0.place.folded, clock: clock
      )
    }
  }
}

extension Save {
  /// The story with what the narrator was
  /// given to tell in `turn` known, before
  /// anything was done about it.
  func hearing(_ turn: Pending) -> Self {
    var next = self
    next.plot.tell(
      turn.cues(from: self),
      at: turn.views(from: self)
    )
    return next
  }

  /// Once `turn`, begun in `old`, is over:
  /// the clock passes what was to happen.
  mutating func unfold(
    after turn: Pending,
    from old: Self
  ) {
    let now = Vantage(
      spot: world.whereabouts,
      clock: upkeep.clock
    )
    // Moved by the story alone, they're
    // there only now.
    let last = turn.views(from: old).last
    plot.pass(
      to: now,
      since: last.flatMap {
        $0.spot == now.spot ? $0.clock : nil
      } ?? now.clock
    )
  }

  /// Whether a quest they took, whose time
  /// they know, has a quarter of it left.
  var isPressed: Bool {
    plot.at(.active).contains {
      guard let span = $0.hours,
        let taken = $0.taken
      else { return false }
      let left = span.until - upkeep.clock
      return left * 4 <= span.until - taken
    }
  }
}

extension World {
  /// How long the shortest way to `name` is
  /// on foot, by the ways the character
  /// could know; `nil` if none leads there.
  func walk(to name: String) -> Int? {
    guard let spot else {
      return nil
    }
    var found = [spot: 0]
    for _ in places {
      for place in places {
        guard let far = found[place.key]
        else { continue }
        for exit in place.exits {
          guard let goal = exit.goal?.folded
          else { continue }
          let way = far + exit.minutes
          found[goal] = min(
            found[goal] ?? way, way
          )
        }
      }
    }
    return found[name.folded]
  }
}

extension Save {
  /// How far `name` is on foot, in minutes,
  /// if the app can tell: by the ways it
  /// knows, or as the Keeper said.
  func distance(
    to name: String
  ) -> Int? {
    world.walk(to: name)
      ?? plot.quests.compactMap(\.site)
      .first {
        $0.place.folded == name.folded
          && $0.origin == world.whereabouts
      }?
      .minutes
  }
}
