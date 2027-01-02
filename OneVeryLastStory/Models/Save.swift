import Foundation

/// A campaign's state: the character, what
/// they carry (coins too: gold is an item
/// like any other), the story so far and
/// any turn still being played. Stored as
/// JSON in `Campaign.data`.
struct Save: Codable, Equatable, Sendable {
  enum CodingKeys: String, CodingKey {
    case layers, items
    case intro, log, scene, suggestions
    case revision, pending, journal
    case party, pools, traits, limit
    case style, flagged, conditions
    case upkeep, others, lives, world
    case mischief, plot, games, mishaps
  }

  /// Keys only older saves have: 0.2.0's
  /// turns, gold kept apart from the
  /// items before 0.5.6, and health
  /// before 0.6.0's layers.
  private enum Legacy: String, CodingKey {
    case turns, health, maxHealth
  }

  /// What keeps the character in the
  /// fight, outermost first (`Layer`).
  var layers: [Layer]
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
  /// What the character's abilities draw
  /// on (mana, stamina: the story's own),
  /// and their skills, abilities and
  /// passives (since 0.5.13).
  var pools: [Pool]
  var traits: [Trait]
  /// The most the character can carry
  /// by themselves (`Save.room`); `nil`:
  /// no limit.
  var limit: Double?
  /// How the story is told (since 0.6.0);
  /// `nil`: as the narrator sees fit.
  var style: Style?
  /// The turns (`Entry.id`) the player
  /// flagged as ones the story got wrong
  /// (since 0.7.0).
  var flagged: [String] = []
  /// The harm that lasts (since 0.9.0).
  var conditions: [Condition] = []
  /// The clock and the needs (since
  /// 0.10.0).
  var upkeep = Upkeep()
  /// Those met who aren't with the
  /// character, here or gone, with a sheet
  /// each (since 0.11.0). Foes too.
  var others: [Companion] = []
  /// Whom the player has played, and those
  /// of them who died (since 0.12.0).
  var lives = Lives()
  /// The places the Keeper made, and where
  /// the character is (since 0.14.0).
  var world = World()
  /// What the Joker is up to (since
  /// 0.15.0).
  var mischief = Mischief()
  /// What the character may take up, and did
  /// (since 0.16.0).
  var plot = Plot()
  /// What's played for (since 0.17.0).
  var games = Games()
  /// The tries at a turn that stopped or
  /// were dropped (since 0.18.0), oldest
  /// first.
  var mishaps: [Mishap] = []

  init(
    layers: [Layer],
    items: [Stack],
    intro: [String],
    log: [Entry],
    scene: Int,
    suggestions: [String],
    revision: Int,
    pending: Pending? = nil,
    journal: [Figure] = [],
    party: [Companion] = [],
    pools: [Pool] = [],
    traits: [Trait] = []
  ) {
    self.layers = layers
    self.items = items
    self.intro = intro
    self.log = log
    self.scene = scene
    self.suggestions = suggestions
    self.revision = revision
    self.pending = pending
    self.journal = journal
    self.party = party
    self.pools = pools
    self.traits = traits
  }

  /// Reads this version's saves, older
  /// ones' gold as a gold item and health
  /// as one layer, and 0.2.0's
  /// (sample turns as scene and choice
  /// numbers), rebuilding their story from
  /// the sample.
  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    layers = try Self.layers(
      keys, from: decoder
    )
    items = try Self.items(from: decoder)
    scene = try keys.need(.scene)
    journal = try Self.list(keys, .journal)
    party = try Self.list(keys, .party)
    pools = try Self.list(keys, .pools)
    traits = try Self.list(keys, .traits)
    flagged = try Self.list(keys, .flagged)
    conditions = try keys
      .maybe(.conditions) ?? []
    limit = try keys.maybe(.limit)
    style = try keys.maybe(.style)
    upkeep = try keys.maybe(.upkeep)
      ?? Upkeep()
    others = try Self.list(keys, .others)
    lives = try keys.maybe(.lives) ?? .init()
    world = try keys.maybe(.world) ?? .init()
    mischief = try keys.maybe(.mischief)
      ?? .init()
    plot = try keys.maybe(.plot) ?? .init()
    games = try keys.maybe(.games) ?? .init()
    mishaps = try Self.list(keys, .mishaps)
    guard keys.contains(.log) else {
      let turns = try Self
        .turns(from: decoder)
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
    revision = try keys.need(.revision)
    pending = try keys.maybe(.pending)
  }

  /// 0.2.0's turns.
  private static func turns(
    from decoder: any Decoder
  ) throws -> [Turn] {
    try decoder
      .container(keyedBy: Legacy.self)
      .decode([Turn].self, forKey: .turns)
  }

  /// The layers, or the one a save from
  /// before 0.6.0 kept as health. One from
  /// before 0.9.0 could lose its last: it
  /// gets a broken one, for harm to meet.
  private static func layers(
    _ keys: KeyedDecodingContainer<
      CodingKeys
    >,
    from decoder: any Decoder
  ) throws -> [Layer] {
    if keys.contains(.layers) {
      let kept = try keys.decode(
        [Layer].self, forKey: .layers
      )
      var bare = start().layers
      bare[0].now = 0
      return kept.isEmpty ? bare : kept
    }
    let old = try decoder.container(
      keyedBy: Legacy.self
    )
    var body = Layer(
      String(localized: "Health"),
      try old.decode(
        Int.self, forKey: .maxHealth
      )
    )
    body.now = try old.decode(
      Int.self, forKey: .health
    )
    return [body]
  }

  /// The list saved under `key`, empty
  /// in a save from before it had one.
  private static func list<Kept: Decodable>(
    _ keys: KeyedDecodingContainer<
      CodingKeys
    >,
    _ key: CodingKeys
  ) throws -> [Kept] {
    try keys.decodeIfPresent(
      [Kept].self, forKey: key
    ) ?? []
  }

  /// A new character at the sample's first
  /// scene.
  static func start() -> Self {
    Self(
      layers: [
        Layer(String(localized: "Grit"), 10),
      ],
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

/// A finished turn.
struct Entry: Codable, Equatable, Sendable {
  let id: String
  /// What the player did.
  let message: String
  let rolls: [Roll]
  /// The narration, a paragraph each.
  let text: [String]
  /// What changed, as committed.
  var effects: [Effect]
  /// The narrator's short summary of the
  /// turn (since 0.5.11): what the story
  /// must remember of it once the turn is
  /// too old to send in full.
  var gist: String?
  /// How the turn's review went (since
  /// 0.7.0); `nil` on turns from before.
  var mark: Mark?
  /// The harm rolled at its end (since
  /// 0.9.0; `nil` with none).
  var hits: [Hit]?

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
    case corrected, refused, waited, fixed
    case revised, minutes, guarded, toll
    case sighted, made, wards, way
    case sprung, strayed, jest
    case paid, isHalted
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
  /// The narrator's steps the app refused
  /// (since 0.5.19), each as the narrator
  /// is told of it (`Refused.note`).
  var refused: [String] = []
  /// How long the turn has kept the
  /// player waiting so far (since 0.7.0).
  var waited = Wait()
  /// Whether the narrator's correction
  /// was used and changed the turn (since
  /// 0.7.0): `corrected` says only that
  /// its one try is spent.
  var fixed = false
  /// What that correction changed (since
  /// 0.7.5; `nil` when none was used).
  var revised: Revision?
  /// How long the turn took in the story,
  /// as the Keeper last read it (since
  /// 0.9.0).
  var minutes = 0
  /// The Guardian's answer, once it came
  /// (since 0.9.0).
  var guarded: Guarding?
  /// What the character had when it
  /// answered (`unguarded`).
  var sighted: Peril.Sight?
  /// The turn's harm, once it's rolled and
  /// the judge must rule on it (since
  /// 0.9.0).
  var toll: Toll?
  /// The sheets the Keeper made in the
  /// turn's course, for someone it hurts
  /// (since 0.11.0).
  var made: [Companion] = []
  /// How each foe it hurts meets that, as
  /// the Keeper last read it.
  var wards: [Ward] = []
  /// The way back the Keeper names, if the
  /// turn kills them (since 0.12.0).
  var way: Way?
  /// The traps that went off, each as the
  /// blow the turn ends on (since 0.14.0).
  var sprung: [Blow] = []
  /// Where the Keeper last read that the
  /// character ended up, if the app doesn't
  /// have them there.
  var strayed: String?
  /// What the Joker did before the ruling,
  /// once it had its chance (since 0.15.0).
  var jest: Jest?
  /// What others gave (since 0.18.1).
  var paid: [Payment] = []
  /// Whether its last try stopped for good,
  /// and it waits for the player (since
  /// 0.18.1). Unfinished without it, it was
  /// cut off (`isCutOff`).
  var isHalted = false

  /// Every staged change, in order, the
  /// sheets made, then the harm rolled.
  var effects: [Effect] {
    stages.flatMap(\.effects) + closing
  }

  /// What comes after the staged changes.
  var closing: [Effect] {
    made.map(Effect.sheet)
      + (toll?.effects ?? [])
  }
}
