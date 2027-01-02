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
  /// What its changes say others gave; `nil`
  /// keeps what its gains came with.
  var paid: [Payment]?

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
