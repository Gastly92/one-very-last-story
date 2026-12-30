import Foundation

/// What the reviewer (the Keeper: see
/// docs/GAME.md) sees of a turn: what
/// the player did, the character before it,
/// the saved rolls by label, the draft text
/// and the player's answers. Never the
/// narrator's proposed changes or roll
/// costs: it reads the story for itself.
struct ReviewRequest: Equatable, Sendable {
  let message: String
  /// The character's layers before the
  /// turn.
  let layers: [Layer]
  let items: [Stack]
  let rolls: [Roll]
  let text: [String]
  let answers: [String]
  /// The character's companions and what
  /// they carry, before the turn.
  var party: [Companion] = []
  /// The harm that lasts, before the turn.
  var conditions: [Condition] = []
  /// The blow the turn ends on, if any,
  /// which the app settles by itself.
  var blow: String?
}

extension ReviewRequest {
  /// How many questions a reviewer may ask
  /// the player in one turn. After that it
  /// must report, so a turn never waits on
  /// questions for good.
  static let questions = 2

  /// Whether the reviewer may still ask.
  var canAsk: Bool {
    answers.count < Self.questions
  }
}

/// The reviewer's reading of a turn.
enum Review: Equatable, Sendable {
  /// What was spent, used, gained or lost
  /// (none if nothing changed), and the
  /// text that shows it.
  /// `minutes`: how long the turn took in
  /// the story.
  case changes(
    [Effect],
    evidence: String,
    minutes: Int = 0
  )
  /// A question for the player, about a
  /// fact no roll settled.
  case unclear(String)
}

/// Reads a finished turn's text for what it
/// changed, before the turn is saved. It
/// has no tools and can't write the save.
/// It also stands in for the others who
/// have a say once a turn is told, each
/// asked apart and never shown another's
/// answer: the judge, and the Guardian.
protocol Reviewer: Sendable {
  /// Fails as `Refused` if its answer
  /// can't be used: the turn asks once
  /// more, then goes on without a review.
  func review(
    _ request: ReviewRequest
  ) async throws -> Review

  /// Settles a turn the narrator's
  /// correction didn't: a fresh reading
  /// picks the narrator's changes or the
  /// review's, so the player never has to.
  func judge(
    _ dispute: Dispute
  ) async throws -> Ruling

  /// The Guardian's answer to what could
  /// hurt the character. Fails as
  /// `Refused` if it can't be used: the
  /// turn asks once more, then nothing
  /// hurts them.
  func guarding(
    _ peril: Peril
  ) async throws -> Guarding

  /// The judge's ruling on a character with
  /// nothing left. Fails as `Refused` if it
  /// can't be used: nobody dies of that.
  func sentence(
    _ trial: Trial
  ) async throws -> Fate
}

extension Reviewer {
  /// Keeps the narrator's changes: the
  /// sample's, and any reviewer that
  /// doesn't judge.
  func judge(_: Dispute) -> Ruling {
    .narrator
  }

  /// Meets a blow plainly: the sample's.
  func guarding(
    _ peril: Peril
  ) -> Guarding {
    peril.plain
  }

  /// Ends the story, with no reason: the
  /// sample's, which never comes to it.
  func sentence(_: Trial) -> Fate {
    Fate(isFinal: true, reason: "")
  }
}

/// What the judge sees of a turn the
/// narrator and the review still read
/// differently: the turn as the reviewer
/// saw it, both readings (each with the
/// rolls' costs) and the review's evidence.
struct Dispute: Equatable, Sendable {
  let turn: ReviewRequest
  let told: [Effect]
  let read: [Effect]
  let evidence: String
}

/// Whose changes the judge keeps.
enum Ruling: Equatable, Sendable {
  case narrator, review
}

/// The narrator's answer to a mismatch: the
/// changes to stage in place of its own (a
/// roll's cost stays as it was), and the
/// text.
struct Correction: Equatable, Sendable {
  let effects: [Effect]
  let text: [String]
  /// Where each roll now goes in `text`
  /// (`Roll.after`), in order, if the text
  /// moved them; `nil` keeps them.
  var places: [Int]?
  /// The turn's summary, if the correction
  /// changes it; `nil` keeps the draft's.
  var gist: String?
  /// The turn's journal entries, if the
  /// correction changes them (none drops
  /// them); `nil` keeps the draft's.
  var met: [Figure]?

  /// The turn as the narrator wrote it.
  static func keeping(
    _ context: TurnContext
  ) -> Self {
    let pending = context.pending
    return Self(
      effects: pending.stages
        .filter { !$0.isCost }
        .flatMap(\.effects),
      text: pending.draft?.text ?? []
    )
  }
}

/// What a turn's changes come to: how much
/// was mended less what was lost, and the
/// items and lasting harm there after.
private struct Tally {
  let swing: Int
  let stock: [String: Int]
  let lasting: [String]

  func matches(_ other: Self) -> Bool {
    swing == other.swing
      && stock == other.stock
      && lasting == other.lasting
  }
}

extension Save {
  /// Whether `reviewed` leaves the
  /// character as `proposed` does, by the
  /// ledger's rules: the same items (by
  /// exact name, in any order) and as
  /// much really lost and mended across
  /// the layers, whichever layer the
  /// narrator named. Each side is played
  /// on the real layers, so harm past
  /// what a layer holds or mending past
  /// whole counts as what it did. The
  /// layers `proposed` gains or loses are
  /// the narrator's: its own are played
  /// in its order, and the review's
  /// reading goes between those before
  /// the narrator's harm and those after
  /// (`framing`). Where things are
  /// doesn't count: the story places
  /// them, and either reading's `move` is
  /// left out. Lasting harm counts by
  /// whether what was there before the turn
  /// is over. Changes the ledger refuses
  /// never agree.
  func agrees(
    _ reviewed: [Effect],
    with proposed: [Effect]
  ) -> Bool {
    let made = proposed.filter(\.reshapes)
    let read = reviewed.filter(\.counts)
    let ours = try? tallying(
      proposed.filter {
        ($0.counts || $0.reshapes)
          && !isBrief($0)
      }
    )
    guard let ours else {
      return false
    }
    // Where the order can't be told,
    // either end will do.
    let frame = proposed.framing(
      around: read, costly: false
    )
    let frames = frame.map { [$0] } ?? [
      (before: made, after: []),
      (before: [], after: made),
    ]
    return frames.contains { ends in
      let theirs = try? tallying(
        ends.before + read + ends.after
      )
      return theirs?.matches(ours) == true
    }
  }

  /// Whether `effect` ends a lasting harm
  /// that wasn't there before the turn: the
  /// narrator's alone, like its start.
  func isBrief(_ effect: Effect) -> Bool {
    guard case .relieve(let name) = effect
    else { return false }
    return conditions.slot(of: name) == nil
  }

  /// Plays `effects` one by one: how
  /// much harm and mending really moved
  /// what's left in the layers, and the
  /// items and lasting harm there after.
  private func tallying(
    _ effects: [Effect]
  ) throws -> Tally {
    var save = self
    var swing = 0
    for effect in effects {
      let before = save.health
      save = try save.applying([effect])
      if !effect.reshapes {
        swing += save.health - before
      }
    }
    return Tally(
      swing: swing,
      stock: save.stock,
      lasting: save.conditions.map(\.name)
    )
  }

  /// How many of each item, by name.
  private var stock: [String: Int] {
    Dictionary(
      items.map { ($0.item, $0.count) },
      uniquingKeysWith: +
    )
  }
}

/// The scripted sample's reviewer: it finds
/// the outcome whose text the draft opens
/// with and reports that outcome's changes.
struct SampleReviewer: Reviewer {
  func review(
    _ request: ReviewRequest
  ) -> Review {
    Sample.review(request)
  }
}

extension Effect {
  /// Whether it changes what the character
  /// has or how much harm they can still
  /// take (`move` only moves things,
  /// companions' things and skills are
  /// their own, and a layer gained or lost
  /// or a lasting harm begun is the
  /// narrator's alone).
  var counts: Bool {
    switch self {
    case .add, .use, .hurt, .heal,
      .relieve:
      true
    case .layer(let cover):
      !cover.reshapes
    case .move, .join, .leave, .ally,
      .power, .teach, .detail, .limit,
      .afflict:
      false
    }
  }

  /// Whether it's a layer gained or lost.
  var reshapes: Bool {
    guard case .layer(let cover) = self
    else { return false }
    return cover.reshapes
  }

  /// Whether it's a layer gained.
  var isGain: Bool {
    guard case .layer(let cover) = self
    else { return false }
    return cover.isGain
  }

  /// Whether it's harm or mending.
  var wounds: Bool {
    switch self {
    case .hurt, .heal:
      true
    case .layer(let cover):
      !cover.reshapes
    case .add, .use, .move, .join, .leave,
      .ally, .power, .teach, .detail,
      .limit, .afflict, .relieve:
      false
    }
  }
}

extension [Effect] {
  /// The layers these changes (the
  /// narrator's) gain or lose, split into
  /// those before their harm and mending
  /// and those after, to go round another
  /// reading's (`own`). `nil` if their
  /// order to that reading's harm can't
  /// be told: there's no harm here to
  /// place them by, one sits between two
  /// hurts, or a roll's cost does harm
  /// too (`costly`).
  func framing(
    around own: Self,
    costly: Bool
  ) -> (before: Self, after: Self)? {
    let made = indices.filter {
      self[$0].reshapes
    }
    let wounds = indices.filter {
      self[$0].wounds
    }
    let read = own.contains(where: \.wounds)
    guard !made.isEmpty, read || costly
    else {
      return (made.map { self[$0] }, [])
    }
    guard !costly,
      let first = wounds.first,
      let last = wounds.last,
      !made.contains(where: {
        $0 > first && $0 < last
      })
    else { return nil }
    let before = made.filter { $0 < first }
    let after = made.filter { $0 > last }
    return (
      before.map { self[$0] },
      after.map { self[$0] }
    )
  }
}
