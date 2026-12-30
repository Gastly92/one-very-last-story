import Foundation

/// What time does to the character (since
/// 0.10.0): the story's clock and their
/// needs. The app does the sums, by the
/// minutes the Keeper reads in each turn.
struct Upkeep: Codable, Equatable,
  Sendable {
  /// When a story starts if it doesn't say:
  /// eight in the morning.
  static let morning = 8 * 60
  static let day = 24 * 60
  /// The most time one turn takes: a
  /// century, in minutes.
  static let spans = 0...52_560_000
  /// The time in one turn that skills fade
  /// in: a season.
  static let season = 90 * 24 * 60

  var needs: [Need] = []
  /// The minutes since the midnight before
  /// the story began.
  var clock = morning
  /// How long the last turn took, if it was
  /// a season or more: the narrator looks
  /// at the skills again.
  var gone: Int?
}

extension Save {
  var needs: [Need] { upkeep.needs }

  /// The need that weighs most on the pool
  /// or skill named `name` now, if any does.
  func burden(on name: String) -> Need? {
    let key = name.lowercased()
    return needs.filter { need in
      need.stage != .fine
        && need.weighs.contains {
          $0.lowercased() == key
        }
    }
    .max {
      $0.stage.rawValue < $1.stage.rawValue
    }
  }

  /// `pool` as the character can use it now.
  func weighed(_ pool: Pool) -> Pool {
    guard let need = burden(on: pool.name)
    else { return pool }
    var held = pool
    held.full = need.stage.share(
      of: pool.full
    )
    held.now = min(pool.now, held.full)
    return held
  }

  /// The character's `skill` as a roll leans
  /// on it now.
  func weighed(_ skill: Trait) -> Trait {
    guard let need = burden(on: skill.name)
    else { return skill }
    var held = skill
    held.bonus = (
      (skill.bonus ?? 0) - need.stage.loss
    )
    .held(to: Trait.bounds)
    return held
  }

  /// What the skills screen says of a need
  /// weighing on `pool`.
  func strain(on pool: Pool) -> String? {
    burden(on: pool.name).map {
      String(localized: """
        \($0.word): holds less for now
        """)
    }
  }

  /// The same, of one weighing on `skill`.
  func strain(on skill: Trait) -> String? {
    burden(on: skill.name).map {
      let loss = (-$0.stage.loss).signed
      return String(localized: """
        \($0.word): \(loss) for now
        """)
    }
  }

  /// Adds the need `want` gives, or changes
  /// the one of its name.
  mutating func apply(
    _ want: Want
  ) throws {
    let slot = needs.slot(of: want.name)
    let old = slot.map { needs[$0] }
    guard let need = want.need(
      changing: old
    ) else {
      throw LedgerError.missing(want.name)
    }
    if let slot {
      upkeep.needs[slot] = need
      return
    }
    guard needs.count < Need.most,
      !hasPool(need.name)
    else {
      throw LedgerError.tooMany(need.name)
    }
    upkeep.needs.append(need)
  }

  /// The save `minutes` later: its needs and
  /// its clock.
  func later(_ minutes: Int) -> Self {
    var next = self
    for slot in needs.indices {
      next.upkeep.needs[slot].pass(minutes)
    }
    next.upkeep.clock += minutes
    next.upkeep.gone
      = minutes >= Upkeep.season
      ? minutes : nil
    return next
  }

  /// Lets the turn's `minutes` pass, once
  /// `effects` were applied to `old` to make
  /// this save, and gives them as the story
  /// shows them: a need that was met by its
  /// word, and the pools that came back.
  /// Time passes before anything is met, so
  /// a night's sleep ends rested.
  mutating func elapse(
    _ minutes: Int,
    with effects: [Effect],
    from old: Self
  ) -> [Effect] {
    var timed = old.later(minutes)
    for effect in effects
    where effect.isUpkeep(on: timed) {
      timed = (try? timed.applying([effect]))
        ?? timed
    }
    upkeep = timed.upkeep
    let back = refill(
      minutes, with: effects, from: old
    )
    return effects.map(worded) + back
  }

  /// Refills each pool whose way came round
  /// in the turn, and gives what came back.
  private mutating func refill(
    _ minutes: Int,
    with effects: [Effect],
    from old: Self
  ) -> [Effect] {
    var back: [Effect] = []
    for slot in pools.indices {
      let pool = pools[slot]
      guard let way = pool.refill else {
        continue
      }
      var points = effects
        .compactMap(\.restored)
        .filter { way.comes(with: $0.name) }
        .reduce(0) {
          $0 + $1.amount.held(
            to: 0...Need.whole
          )
        }
      let eased = old.needs.contains {
        way.comes(with: $0.name)
          && $0.eases(over: minutes)
      }
      let due = way.comes(
        after: old.upkeep.clock,
        by: upkeep.clock
      )
      points = eased || due
        ? Need.whole
        : min(points, Need.whole)
      let gain = (
        pool.full * points + Need.whole - 1
      ) / Need.whole
      let room = weighed(pool).full
        - pool.now
      let more = min(gain, room)
      guard more > 0 else {
        continue
      }
      pools[slot].now += more
      back.append(
        .power(
          .restore(
            pool: pool.name, amount: more
          )
        )
      )
    }
    return back
  }

  /// `effect` as the story shows it: a need
  /// met by the word it's at now.
  private func worded(
    _ effect: Effect
  ) -> Effect {
    guard let (name, amount)
      = effect.restored,
      let slot = needs.slot(of: name)
    else { return effect }
    return .power(
      .restore(
        pool: needs[slot].name,
        amount: amount,
        word: needs[slot].word
      )
    )
  }

  /// The last turns no review could read,
  /// in short: the next one counts their
  /// time too.
  var untimed: [String] {
    let missed = log.reversed().prefix {
      $0.mark?.outcome == .unread
    }
    return missed.prefix(Self.recalled)
      .reversed()
      .map {
        $0.gist ?? $0.text
          .joined(separator: " ")
          .cut(to: Entry.gistLength)
      }
  }

  /// The most of those turns told.
  private static let recalled = 5
}

extension Effect {
  /// The need or pool it restores, and by
  /// how much.
  var restored:
    (name: String, amount: Int)? {
    guard case let .power(
      .restore(name, amount, _)
    ) = self else { return nil }
    return (name: name, amount: amount)
  }

  /// Whether it changes one of the needs of
  /// `save`, or meets it.
  func isUpkeep(on save: Save) -> Bool {
    if case .need = self {
      return true
    }
    return restored.map {
      save.needs.slot(of: $0.name) != nil
    } ?? false
  }
}
