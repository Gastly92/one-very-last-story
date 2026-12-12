import Foundation
import SwiftData

/// A campaign for tests and screenshots: the
/// sample one turn in, with or without a
/// second turn left unfinished, or one whose
/// save can't be read.
enum SeedData {
  enum Kind {
    case played, pending, damaged
  }

  /// The d20 the first turn rolled.
  static let roll = 14

  /// A save from a newer version.
  static let unreadable = Data(
    #"{"version":3}"#.utf8
  )

  /// The sample after picking the chest's
  /// lock.
  static func played() -> Save {
    var save = Save.start()
    let turn = Turn(
      scene: 0, choice: 0, roll: roll
    )
    guard let entry = Sample.entry(
      for: turn, id: "seed"
    ) else { return save }
    save = (try? save.applying(
      entry.effects
    )) ?? save
    save.log = [entry]
    save.scene = 1
    save.suggestions = Sample.labels(1)
    save.revision = 1
    return save
  }

  /// Adds the sample campaign, started at
  /// `now`, set up as `kind`.
  static func insert(
    into context: ModelContext,
    now: Date = .now,
    kind: Kind = .played
  ) {
    let campaign = Campaign.sample(at: now)
    var save = played()
    if kind == .pending {
      save.pending = Pending(
        id: "seed-pending",
        start: save.revision,
        message: Sample.labels(1)[1]
      )
    }
    campaign.keep(save)
    if kind == .damaged {
      campaign.data = unreadable
    }
    context.insert(campaign)
  }
}
