import Foundation

/// A campaign's state: the character, what
/// they carry (coins too: gold is an item
/// like any other), the story so far and
/// any turn still being played. Stored as
/// JSON in `Campaign.data`.
struct Save: Codable, Equatable, Sendable {
  enum CodingKeys: String, CodingKey {
    case health, maxHealth, items
    case intro, log, scene, suggestions
    case revision, pending, journal
    case party
  }

  /// Keys only older saves have: 0.2.0's
  /// turns, and gold kept apart from the
  /// items before 0.5.6.
  private enum Legacy: String, CodingKey {
    case turns
  }

  var health: Int
  var maxHealth: Int
  var items: [Stack]
  /// How the story opened.
  var intro: [String]
  /// Every finished turn, oldest first.
  var log: [Entry]
  /// Where the scripted sample is.
  var scene: Int
  /// What the narrator suggests next. None
  /// means the story has ended.
  var suggestions: [String]
  /// Goes up with each finished turn, so a
  /// turn started on an older save can't
  /// finish over a newer one.
  var revision: Int
  /// The turn being played, if any.
  var pending: Pending?
  /// Who and what the character met
  /// (since 0.5.11), oldest noted first.
  var journal: [Figure]
  /// Who travels with the character, and
  /// what they carry (since 0.5.12).
  var party: [Companion]

  init(
    health: Int,
    maxHealth: Int,
    items: [Stack],
    intro: [String],
    log: [Entry],
    scene: Int,
    suggestions: [String],
    revision: Int,
    pending: Pending? = nil,
    journal: [Figure] = [],
    party: [Companion] = []
  ) {
    self.health = health
    self.maxHealth = maxHealth
    self.items = items
    self.intro = intro
    self.log = log
    self.scene = scene
    self.suggestions = suggestions
    self.revision = revision
    self.pending = pending
    self.journal = journal
    self.party = party
  }

  /// Reads this version's saves, older
  /// ones' gold as a gold item, and 0.2.0's
  /// (sample turns as scene and choice
  /// numbers), rebuilding their story from
  /// the sample.
  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    let old = try decoder.container(
      keyedBy: Legacy.self
    )
    health = try keys.decode(
      Int.self, forKey: .health
    )
    maxHealth = try keys.decode(
      Int.self, forKey: .maxHealth
    )
    items = try Self.items(from: decoder)
    scene = try keys.decode(
      Int.self, forKey: .scene
    )
    journal = try keys.decodeIfPresent(
      [Figure].self, forKey: .journal
    ) ?? []
    party = try keys.decodeIfPresent(
      [Companion].self, forKey: .party
    ) ?? []
    guard keys.contains(.log) else {
      let turns = try old.decode(
        [Turn].self, forKey: .turns
      )
      intro = [Sample.beat(0).text]
      log = turns.enumerated().compactMap {
        Sample.entry(for: $1, id: "v1-\($0)")
      }
      suggestions = Sample.labels(scene)
      revision = turns.count
      pending = nil
      return
    }
    intro = try keys.decode(
      [String].self, forKey: .intro
    )
    log = try keys.decode(
      [Entry].self, forKey: .log
    )
    suggestions = try keys.decode(
      [String].self, forKey: .suggestions
    )
    revision = try keys.decode(
      Int.self, forKey: .revision
    )
    pending = try keys.decodeIfPresent(
      Pending.self, forKey: .pending
    )
  }

  /// A new character at the sample's first
  /// scene.
  static func start() -> Self {
    Self(
      health: 10,
      maxHealth: 10,
      items: [
        Stack(.gold, count: 5),
        Stack(.lantern, count: 1),
        Stack(.lockpicks, count: 2),
        Stack(
          .dagger,
          count: 1,
          place: String(
            localized: "sheathed at your hip"
          )
        ),
      ],
      intro: [Sample.beat(0).text],
      log: [],
      scene: 0,
      suggestions: Sample.labels(0),
      revision: 0
    )
  }
}

/// Some of one kind of item, and where it
/// is.
struct Stack: Codable, Equatable,
  Identifiable, Sendable {
  private enum CodingKeys: String,
    CodingKey {
    case item, count, place
    /// 0.2.0's name for `item`.
    case gear
  }

  /// A `Gear` raw value, or the narrator's
  /// own name for the item.
  let item: String
  var count: Int
  /// Where it is, as the story tells it,
  /// if it's out of the pack: "in your
  /// hand", "sheathed at your hip",
  /// "balanced on your head". `nil`: in
  /// the pack.
  var place: String?

  var id: String { item }

  /// The most of one item a model's list
  /// (a starting kit) may hold: counts
  /// from 1 to this are kept.
  static let most = 999_999

  /// Whether a model's list may hold this
  /// many: at least one, at most `most`.
  var isCounted: Bool {
    (1...Self.most).contains(count)
  }

  /// The item's name to show.
  var name: String { Self.name(of: item) }

  init(
    item: String,
    count: Int,
    place: String? = nil
  ) {
    self.item = item
    self.count = count
    self.place = place
  }

  init(
    _ gear: Gear,
    count: Int,
    place: String? = nil
  ) {
    self.init(
      item: gear.rawValue,
      count: count,
      place: place
    )
  }

  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    let named = try keys.decodeIfPresent(
      String.self, forKey: .item
    )
    item = try named ?? keys.decode(
      String.self, forKey: .gear
    )
    count = try keys.decode(
      Int.self, forKey: .count
    )
    place = try keys.decodeIfPresent(
      String.self, forKey: .place
    )
  }

  func encode(
    to encoder: any Encoder
  ) throws {
    var keys = encoder.container(
      keyedBy: CodingKeys.self
    )
    try keys.encode(item, forKey: .item)
    try keys.encode(count, forKey: .count)
    try keys.encodeIfPresent(
      place, forKey: .place
    )
  }

  /// `item`'s name: the gear's, translated,
  /// or the narrator's as it wrote it.
  static func name(
    of item: String
  ) -> String {
    Gear(rawValue: item)?.name ?? item
  }
}

/// Things the sample's character can carry.
enum Gear: String, Codable, CaseIterable {
  case gold, lantern, lockpicks, dagger
  case rope, charm

  var name: String {
    switch self {
    case .gold:
      String(localized: "Gold")
    case .lantern:
      String(localized: "Lantern")
    case .lockpicks:
      String(localized: "Lockpicks")
    case .dagger:
      String(localized: "Dagger")
    case .rope:
      String(localized: "Rope")
    case .charm:
      String(localized: "Lucky charm")
    }
  }
}

/// A d20 rolled for an action, saved before
/// anyone sees it.
struct Roll: Codable, Equatable, Sendable {
  /// The action it settles, unique within
  /// its turn.
  let action: String
  let label: String
  let target: Int
  let result: Int
  /// How many paragraphs of the turn's
  /// narration were told before it, so the
  /// story keeps its place. `nil` before
  /// 0.5.0: those rolls come first.
  var after: Int?

  var passed: Bool { result >= target }
}

/// A finished turn.
struct Entry: Codable, Equatable, Sendable {
  let id: String
  /// What the player did.
  let message: String
  let rolls: [Roll]
  /// The narration, a paragraph each.
  let text: [String]
  /// What changed, as committed.
  let effects: [Effect]
  /// The narrator's short summary of the
  /// turn (since 0.5.11): what the story
  /// must remember of it once the turn is
  /// too old to send in full.
  var gist: String?

  /// The longest summary kept, in
  /// characters.
  static let gistLength = 400
}

/// A turn being played: its rolls, the
/// changes staged so far, and once the
/// narrator finishes, its draft for review.
/// None of it touches the character until
/// the turn is committed.
struct Pending: Codable, Equatable,
  Sendable {
  enum CodingKeys: String, CodingKey {
    case id, start, message, rolls, stages
    case told, draft, question, answers
    case corrected
  }

  let id: String
  /// The save's revision when it began.
  let start: Int
  let message: String
  var rolls: [Roll] = []
  var stages: [Stage] = []
  /// The narration written so far, a
  /// paragraph each, saved with each step.
  var told: [String] = []
  /// The narration, waiting for review.
  var draft: Ending?
  /// The reviewer's question for the
  /// player, waiting for an answer.
  var question: String?
  /// The player's answers so far.
  var answers: [String] = []
  /// Whether the narrator had its one try
  /// at correcting the draft (used, or
  /// refused), so another disagreement is
  /// disputed.
  var corrected = false

  /// Every staged change, in order.
  var effects: [Effect] {
    stages.flatMap(\.effects)
  }

  /// The roll that settled `action`, if any.
  func roll(for action: String) -> Roll? {
    rolls.first { $0.action == action }
  }

  /// Whether `action`'s changes are staged.
  /// A roll's cost doesn't count: it's paid
  /// with the roll, apart from them.
  func isStaged(_ action: String) -> Bool {
    stages.contains {
      $0.action == action && !$0.isCost
    }
  }
}

/// Changes staged for one action, or the
/// cost of its roll.
struct Stage: Codable, Equatable, Sendable {
  let action: String
  let effects: [Effect]
  var isCost = false
}

/// A turn as 0.2.0 saved it: a sample
/// choice and its roll.
struct Turn: Codable, Equatable, Sendable {
  let scene: Int
  let choice: Int
  let roll: Int?
}

/// The dice.
enum Dice {
  /// A twenty-sided die.
  static func d20() -> Int {
    Int.random(in: 1...20)
  }
}
