import Foundation
import SwiftData

/// A campaign for tests and screenshots: the
/// sample one turn in, with or without a
/// second turn left unfinished (just begun,
/// rolled and half told, or drafted and
/// waiting on the reviewer's question), or
/// one whose save can't be read.
enum SeedData {
  enum Kind {
    case played, pending, telling
    case question, damaged, ended
    /// Ended, its first and last
    /// paragraphs taller than the screen.
    case long
  }

  /// The reviewer's question. It stands for
  /// what an AI wrote, so it isn't
  /// translated (`LocalizationTests` lets
  /// it through).
  static let question =
    "Which pouch holds the coins?"

  /// The idea typed on the new-adventure
  /// screen. It stands for what the player
  /// typed (`LocalizationTests` lets it
  /// through).
  static let idea = "A stolen queen bee"

  /// Who and what the seeded character
  /// met. It stands for what an AI wrote
  /// (`LocalizationTests` lets it
  /// through).
  static let journal = [
    figure("Iron chest", .thing, ""),
    figure(
      "Soot",
      .animal,
      "A crow that follows you."
    ),
    figure(
      "The stranger",
      .person,
      "Came in from the rain."
    ),
  ]

  /// Who travels with the seeded
  /// character. Their names stand for what
  /// an AI wrote.
  static let party = [
    Companion(
      name: "Bram",
      items: [Stack(.charm, count: 1)]
    ),
    Companion(name: "Soot", items: []),
  ]

  /// The seeded character's pools and
  /// what they can do. Their names and
  /// notes stand for what an AI wrote.
  static let pools = [
    Pool(name: "Mana", now: 4, full: 6),
    Pool(name: "Stamina", now: 5, full: 5),
  ]
  static let traits = [
    trait(
      "Spark",
      .ability,
      "Lights a small flame.",
      2
    ),
    trait(
      "Lockpicking",
      .skill,
      "Steady hands with a pick."
    ),
    trait(
      "Night eyes",
      .passive,
      "You see well in the dark."
    ),
  ]

  /// What's known of the seeded
  /// character's things, and how much
  /// they can carry. The satchel's name
  /// and the note stand for what an AI
  /// wrote.
  static let kit: [Effect] = [
    .limit(30),
    .add(item: "satchel", count: 1),
    .detail(
      item: "satchel",
      Detail(weight: 1, holds: 10)
    ),
    .detail(
      item: Gear.lantern.rawValue,
      noted("Burns for six hours.", 2)
    ),
    .detail(
      item: Gear.gold.rawValue,
      Detail(weight: 0.01)
    ),
  ]

  private static func noted(
    _ note: String,
    _ weight: Double
  ) -> Detail {
    Detail(note: note, weight: weight)
  }

  private static func trait(
    _ name: String,
    _ kind: Trait.Kind,
    _ note: String,
    _ mana: Int? = nil
  ) -> Trait {
    Trait(
      name: name,
      kind: kind,
      note: note,
      pool: mana.map { _ in "Mana" },
      cost: mana
    )
  }

  private static func figure(
    _ name: String,
    _ kind: Figure.Kind,
    _ note: String
  ) -> Figure {
    Figure(
      name: name,
      kind: kind,
      note: note,
      bond: kind == .thing ? nil : "wary"
    )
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
    guard var entry = Sample.entry(
      for: turn, id: "seed"
    ) else { return save }
    entry.mark = Mark(
      outcome: .agreed,
      questions: 0,
      refused: 0,
      waited: Wait(telling: 9, reviewing: 4)
    )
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
    switch kind {
    case .pending:
      save.pending = Pending(
        id: "seed-pending",
        start: save.revision,
        message: Sample.labels(1)[1]
      )
    case .telling:
      save.pending = telling(save)
    case .question:
      save.pending = drafted(save)
    case .ended:
      save.suggestions = []
    case .long:
      save = lengthy(save)
    case .played, .damaged:
      break
    }
    save.journal = journal
    save.party = party
    save.pools = pools
    save.traits = traits
    save = (try? save.applying(kit)) ?? save
    campaign.keep(save)
    if kind == .damaged {
      campaign.data = unreadable
    }
    context.insert(campaign)
  }

  /// The story ended after one more turn,
  /// with a first and a last paragraph
  /// each taller than the screen: what
  /// the jump buttons must still get
  /// right (a long telling, large text).
  private static func lengthy(
    _ save: Save
  ) -> Save {
    var save = save
    save.intro = [long(0)]
    save.log.append(
      Entry(
        id: "seed-long",
        message: Sample.labels(1)[0],
        rolls: [],
        text: [long(1)],
        effects: []
      )
    )
    save.suggestions = []
    return save
  }

  /// A scene's words, twenty times over.
  private static func long(
    _ scene: Int
  ) -> String {
    Array(
      repeating: Sample.beat(scene).text,
      count: 20
    )
    .joined(separator: " ")
  }

  /// Drawing the dagger on the stranger:
  /// rolled, and its outcome told so far.
  private static func telling(
    _ save: Save
  ) -> Pending? {
    let turn = Turn(
      scene: 1, choice: 1, roll: roll
    )
    guard let entry = Sample.entry(
      for: turn, id: "seed-telling"
    ) else { return nil }
    var pending = Pending(
      id: entry.id,
      start: save.revision,
      message: entry.message
    )
    pending.rolls = entry.rolls
    pending.told = [entry.text[0]]
    return pending
  }

  /// Listening to the stranger's story,
  /// drafted, with the reviewer's question.
  private static func drafted(
    _ save: Save
  ) -> Pending? {
    let turn = Turn(
      scene: 1, choice: 0, roll: nil
    )
    guard let entry = Sample.entry(
      for: turn, id: "seed-draft"
    ) else { return nil }
    var pending = Pending(
      id: entry.id,
      start: save.revision,
      message: entry.message
    )
    pending.stages = [
      Stage(
        action: "outcome",
        effects: entry.effects
      ),
    ]
    pending.draft = Ending(
      text: entry.text,
      suggestions: Sample.labels(2),
      scene: 2
    )
    pending.question = question
    return pending
  }
}
