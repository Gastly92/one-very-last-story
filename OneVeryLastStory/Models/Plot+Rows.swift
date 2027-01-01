/// The quests as the Journal shows them:
/// only those the character took.
struct QuestGroup: Identifiable {
  let stage: Quest.Stage
  let quests: [QuestRow]

  var id: Quest.Stage { stage }

  var title: String {
    switch stage {
    case .open, .active:
      String(localized: "Quests")
    case .done:
      String(localized: "Quests done")
    case .dropped:
      String(localized: "Quests let go")
    case .over:
      String(
        localized: "Ended without you"
      )
    }
  }
}

/// A quest as the character knows it.
struct QuestRow: Identifiable {
  let name: String
  let giver: String?
  let notes: [String]
  /// When it starts or its time is up, if
  /// they know and it isn't over.
  let time: String?

  var id: String { name }
}

extension Save {
  /// What the character took up, newest
  /// first. One that ended without them is
  /// still on until the story told them.
  var quests: [QuestGroup] {
    let taken = plot.quests.reversed()
      .filter { $0.taken != nil }
    let stages: [Quest.Stage] = [
      .active, .done, .dropped, .over,
    ]
    return stages.compactMap { stage in
      let found = taken.filter {
        $0.shown == stage
      }
      guard !found.isEmpty else {
        return nil
      }
      return QuestGroup(
        stage: stage,
        quests: found.map(row)
      )
    }
  }

  private func row(
    _ quest: Quest
  ) -> QuestRow {
    QuestRow(
      name: quest.name,
      giver: quest.giver,
      notes: quest.notes,
      time: quest.time(at: upkeep.clock)
    )
  }
}

private extension Quest {
  /// The stage the player knows of.
  var shown: Stage {
    stage == .over && isNews
      ? .active : stage
  }

  func time(at clock: Int) -> String? {
    guard shown == .active, let span,
      span.isKnown, clock < span.until
    else { return nil }
    guard span.from > clock else {
      let left = Way.time(
        span.until - clock
      )
      return String(
        localized: "Time left: \(left)"
      )
    }
    let wait = Way.time(span.from - clock)
    return String(
      localized: "Starts in \(wait)"
    )
  }
}
