import Foundation

/// A try at a turn that stopped, or a turn
/// the player dropped (since 0.18.0), kept
/// for the report: neither leaves a trace in
/// the story.
struct Mishap: Codable, Equatable,
  Sendable {
  /// The most kept.
  static let most = 20
  /// The code of a dropped turn.
  static let dropped = "dropped"
  /// The code of a turn cut off as the app
  /// closed (since 0.18.1).
  static let cut = "cut"
  /// How often a turn cut off goes on by
  /// itself, in case it's what closes the
  /// app.
  static let cuts = 3

  /// What stopped it (`Diagnosis`).
  let code: String
  /// The story's revision then.
  let revision: Int
  /// What the player had written, if the
  /// turn began.
  var message: String?
  /// The steps the app refused in it.
  var refused: [String] = []
  /// How many steps and rolls were saved.
  var steps = 0
  var rolls = 0
  /// How long it had taken, in seconds.
  var waited = 0.0
  /// Whether it had its draft already.
  var isDrafted = false
  /// Which turn it was (`Pending.id`), and
  /// when (since 0.18.1).
  var turn: String?
  var date: Date?
}

extension Save {
  /// Keeps why a try at a turn ended.
  mutating func note(_ code: String) {
    var made = Mishap(
      code: code, revision: revision
    )
    made.date = Date()
    if let pending {
      made.turn = pending.id
      made.message = pending.message
      made.refused = pending.refused
      made.steps = pending.stages.count
      made.rolls = pending.rolls.count
      made.waited = pending.waited.total
      made.isDrafted = pending.draft != nil
    }
    mishaps = (mishaps + [made])
      .suffix(Mishap.most)
  }

  /// How many tries stopped, of those kept.
  var stops: Int {
    mishaps.filter {
      $0.code != Mishap.dropped
    }.count
  }
}

extension TurnRunner {
  /// Keeps why a turn in `campaign` stopped.
  func note(
    _ problem: TurnProblem,
    in campaign: Campaign
  ) {
    guard !campaign.isGone,
      var save = campaign.save
    else { return }
    save.note(problem.code)
    try? keep(save, in: campaign)
  }
}

extension TurnProblem {
  /// A short code for the report.
  var code: String {
    detail ?? "\(self)"
  }
}
