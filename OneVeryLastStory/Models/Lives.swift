/// A way back from death (since 0.12.0), as
/// the Keeper names it when the turn could
/// kill the character: how, what it takes
/// and how long there is. The judge allows
/// it or not, and can't change it.
struct Way: Codable, Equatable, Sendable {
  /// The longest words, name and list kept.
  static let length = 200
  static let nameLength = 80
  static let most = 4
  /// The most of one thing it takes.
  static let counts = 1...99

  /// What must be done, in a sentence.
  var how: String
  /// What it takes, used up by it.
  var things: [Stack] = []
  /// How long there is, in minutes.
  var minutes: Int
  /// What stays with them after, in the
  /// story's words.
  var mark: String
  /// Their skill or layer that's weaker for
  /// good; the innermost layer if they've
  /// no such thing.
  var weakens = ""
  /// Whether the fallen walk it themselves
  /// (an underworld), and not someone who
  /// was with them.
  var isWalked = false
  /// Whether the Joker made a bargain of it
  /// (since 0.15.0): what it costs is worse.
  var isDark = false

  /// The way held to the app's bounds;
  /// `nil` if it doesn't say how, or what
  /// it leaves: none is free.
  var kept: Self? {
    var next = self
    next.how = how.cut(to: Self.length)
    next.mark = mark
      .cut(to: Self.nameLength)
    guard !next.how.isEmpty,
      !next.mark.isEmpty
    else { return nil }
    next.minutes = minutes
      .held(to: Need.spans)
    let named = things.map {
      Stack(
        item: $0.item
          .cut(to: Self.nameLength),
        count: $0.count
          .held(to: Self.counts)
      )
    }
    .filter { !$0.item.isEmpty }
    next.things = Array(
      named.prefix(Self.most)
    )
    return next
  }
}

/// A character the player had who died
/// (since 0.12.0).
struct Fallen: Codable, Equatable,
  Sendable {
  enum Stage: String, Codable, Sendable {
    /// The player hasn't said what's next.
    case waiting
    /// Someone looks for the way back.
    case sought
    /// They walk it themselves.
    case walking
    /// Brought back by the turn being
    /// played.
    case returning
    case back, gone
  }

  let name: String
  /// How they died.
  var how: String
  /// The way back, while it's open.
  var way: Way?
  /// When it closes, by the clock.
  var due: Int?
  var stage = Stage.waiting
  /// What someone else's sheet has no room
  /// for, while there's a way back.
  var hero: Hero?
  /// What everyone was to them, by name.
  var bonds: [String: String] = [:]

  /// What they're matched by.
  var key: String { name.lowercased() }

  /// Whether the way back is being tried.
  var isSought: Bool {
    stage == .sought || stage == .walking
  }

  /// Whether it's settled if they live.
  var isOver: Bool {
    stage == .back || stage == .gone
  }

  /// Closes the way back for good.
  mutating func close() {
    stage = .gone
    way = nil
    due = nil
    hero = nil
  }
}

/// The part of a character's sheet that
/// only the player's character has.
struct Hero: Codable, Equatable, Sendable {
  let layers: [Layer]
  let traits: [Trait]
  let pools: [Pool]
  let needs: [Need]
  let limit: Double?

  init(_ save: Save) {
    layers = save.layers
    traits = save.traits
    pools = save.pools
    needs = save.needs
    limit = save.limit
  }
}

/// Whom the player has played in a story
/// (since 0.12.0).
struct Lives: Codable, Equatable,
  Sendable {
  /// Whom they play now, once anyone died;
  /// before that the story has no name for
  /// the app.
  var name: String?
  /// Those who died, oldest first.
  var fallen: [Fallen] = []
  /// What the player chose last, as their
  /// next turn says it.
  var opening: String?
}

/// Someone brought back, or whose time to
/// be brought back ran out (the app's own).
enum Soul: Codable, Equatable, Sendable {
  case back(String)
  case lost(String)

  var receipt: String {
    switch self {
    case .back(let who):
      String(localized: "\(who) is back")
    case .lost(let who):
      String(localized: """
        Time ran out for \(who)
        """)
    }
  }
}
